#!/usr/bin/env python3
"""Builds the official lists the app bundles in Rules/Data, from public sources only.

  medicines.json  AIFA: every authorised pack and whether it needs a prescription. CC BY 4.0
  sellers.json    the online sellers authorised by the Ministry of Health: their addresses, and the
                  names a page or an account may show instead, compacted to letters and digits

The sellers come from the Ministry's own database, its search page CercaSitoEComm: --ministero
downloads every region, ten sellers a page, about one request a second, into data/raw/ministero-sellers.json.
Any other file in data/raw/ whose name starts with "ministero-" is read too, as JSON entries with host,
name and company, or as any text holding the addresses. Files starting with "demo-" add made-up sellers
on .example for demos. The regional open data of Puglia is always added.

Run: python3 scripts/build_official_lists.py [--refresh] [--ministero]
"""
import csv
import html
import http.cookiejar
import io
import json
import os
import re
import ssl
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "data", "raw")
OUT = os.path.join(ROOT, "Rules", "Data")

AIFA = "https://drive.aifa.gov.it/farmaci/confezioni_fornitura.csv"
MINISTERO = "https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm"
PUGLIA = ("https://dati.puglia.it/ckan/dataset/47326aa4-5377-496f-bc40-441b03050a1c/resource/"
          "ef7f6edb-c278-45a7-b524-7daafcaf0515/download/"
          "dataset-risorsa-farmacie-autorizzate-alla-vendita-online.xlsx-al-16-set-2025.csv")
ADDRESS = re.compile(r"(?:https?://)?(?:www\.)?((?:[a-z0-9-]+\.)+(?:it|com|eu|net|org|shop|store|online|info|biz|example))\b")
INSTITUTIONS = ("gov.it", "w3.org")
# Shorter names are everyday words, like «salute» or «farma».
MIN_NAME = 8
# Python from python.org ships without certificates: the system's work everywhere else.
TLS = ssl.create_default_context(cafile="/etc/ssl/cert.pem" if os.path.exists("/etc/ssl/cert.pem") else None)
BROWSER = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Safari/605.1.15"


def download(url, name, refresh):
    path = os.path.join(RAW, name)
    if refresh or not os.path.exists(path):
        os.makedirs(RAW, exist_ok=True)
        request = urllib.request.Request(url, headers={"User-Agent": "FarmacoSicuro lists"})
        with urllib.request.urlopen(request, timeout=180, context=TLS) as response, open(path, "wb") as file:
            file.write(response.read())
    return path


def ministero():
    """Every authorised online seller, region by region, from the Ministry's search page."""
    def session():
        opener = urllib.request.build_opener(
            urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()), urllib.request.HTTPSHandler(context=TLS))
        page = opener.open(urllib.request.Request(MINISTERO, headers={"User-Agent": BROWSER}), timeout=60).read().decode("utf-8", "ignore")
        # The page sends this header with every request it makes, and refuses requests without it.
        shield = re.search(r'"X-SHIELD-AID",o="([0-9a-f]+)"', page)
        headers = {"User-Agent": BROWSER, "Referer": MINISTERO, **({"X-SHIELD-AID": shield.group(1)} if shield else {})}

        def search(form):
            time.sleep(1)
            data = urllib.parse.urlencode({"prv": "-1", "com": "-1", "tipologia": "-1", **form}).encode()
            return opener.open(urllib.request.Request(MINISTERO, data=data, headers=headers), timeout=60).read().decode("utf-8", "ignore")
        return page, search

    def cell(text):
        return html.unescape(re.sub(r"<[^>]+>", "", text)).strip()

    first, _ = session()
    regions = re.findall(r'<option value="(\d+)" >([^<]+)', first.split('name="prv"')[0])
    sellers = []
    for code, region in regions:
        region = region.strip()
        # A fresh session for each region: the site loses its place after paging through one.
        _, search = session()
        page = search({"reg": code, "TODO": "Cerca"})
        found = []
        while True:
            for row in re.findall(r"<tr>(.*?)</tr>", page, re.S):
                cells = re.findall(r'<td class="tabella01_cella_SX">(.*?)</td>', row, re.S)
                if len(cells) >= 10 and addresses(cell(cells[9])):
                    found.append({"host": cell(cells[9]), "name": cell(cells[1]), "company": cell(cells[2]), "regione": region})
            # The page keeps its place in hidden fields, sent back to turn to the next one.
            number = re.search(r'name="PAGE_NUMBER"\s+value="(\d+)"', page)
            total = re.search(r'name="TOTAL_PAGES"\s+value="(\d+)"', page)
            if not number or not total or int(number.group(1)) >= int(total.group(1)):
                break
            page = search({"reg": code, "TODO": "AVANTI", "PAGE_NUMBER": number.group(1), "TOTAL_PAGES": total.group(1)})
        # Every region has sellers: none means the site refused, and a partial list would flag real pharmacies.
        if not found:
            sys.exit(f"{region.title()}: no sellers, the site may be refusing requests. The saved list is unchanged.")
        print(f"  {region.title()}: {len(found)}")
        sellers += found
    os.makedirs(RAW, exist_ok=True)
    with open(os.path.join(RAW, "ministero-sellers.json"), "w", encoding="utf-8") as file:
        json.dump(sellers, file, ensure_ascii=False)
    return len(sellers)


def folded(text):
    """Lower case, no accents, single spaces: how the app reads the screen."""
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return " ".join(re.sub(r"[^a-z0-9]+", " ", plain).split())


def supply(regime):
    regime = regime.lower()
    if regime.startswith("medicinali non soggetti"):
        return "otc"
    return "rx" if "soggetti a prescrizione" in regime else None


def combined(supplies):
    return next(iter(supplies)) if len(supplies) == 1 else "mixed"


def medicines(refresh):
    path = download(AIFA, "aifa-confezioni.csv", refresh)
    brands, ingredients, packs = {}, {}, 0
    for row in csv.DictReader(io.StringIO(open(path, encoding="utf-8").read()), delimiter=";"):
        regime = supply(row["FORNITURA"])
        if row["STATO_AMMINISTRATIVO"] != "Autorizzata" or not regime:
            continue
        packs += 1
        names = [folded(n) for n in row["PA_ASSOCIATI"].split("/") if folded(n)]
        brand = brands.setdefault(folded(row["DENOMINAZIONE"]), {"supply": set(), "names": names})
        brand["supply"].add(regime)
        if len(names) == 1:
            ingredients.setdefault(names[0], set()).add(regime)
            # «Nafazolina nitrato» is also written «nafazolina».
            first = names[0].split()[0]
            if len(first) >= 6 and first != names[0]:
                ingredients.setdefault(first, set()).add(regime)
    return packs, {
        "brands": {name: [combined(b["supply"]), " + ".join(b["names"][:2]) or "farmaco dell'elenco AIFA"]
                   for name, b in sorted(brands.items()) if len(name) >= 4},
        "ingredients": {name: combined(s) for name, s in sorted(ingredients.items())},
    }


def addresses(text):
    found = {m.group(1) for m in ADDRESS.finditer(text.lower())}
    return {a for a in found if not a.endswith(INSTITUTIONS)}


def compact(text):
    """Letters and digits only: how the app compares a page or account name with the list."""
    return folded(text).replace(" ", "")


def stem(host):
    """The part before the ending, as an account is often named: farmaciarossi for farmaciarossi.it."""
    parts = host.split(".")
    return parts[-2] if len(parts) >= 2 else host


def entries(path):
    """A saved list: JSON entries with host, name and company, or any text holding addresses."""
    text = open(path, encoding="utf-8", errors="ignore").read()
    try:
        value = json.loads(text)
    except json.JSONDecodeError:
        return [{"host": host} for host in addresses(text)]
    return value["sellers"] if isinstance(value, dict) else value


def sellers(refresh):
    hosts, names, sources = set(), set(), []
    for name in sorted(os.listdir(RAW)):
        if not name.startswith(("ministero-", "demo-")):
            continue
        found = [e for e in entries(os.path.join(RAW, name)) if addresses(e.get("host") or "")]
        for entry in found:
            host = next(iter(addresses(entry["host"])))
            hosts.add(host)
            names.update(compact(n) for n in (stem(host), entry.get("name") or "", entry.get("company") or ""))
        label = "Ministero della Salute" if name.startswith("ministero-") else "Demo"
        sources.append(f"{label}: {len(found)}")
    regional = set()
    for row in csv.DictReader(open(download(PUGLIA, "puglia-farmacie-online.csv", refresh), encoding="utf-8")):
        regional |= addresses(row.get("INDIRIZZO WEB") or "")
    hosts |= regional
    names.update(compact(stem(host)) for host in regional)
    sources.append(f"Regione Puglia: {len(regional)}")
    return sources, {"hosts": sorted(hosts), "names": sorted(n for n in names if len(n) >= MIN_NAME)}


def write(name, value):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as file:
        json.dump(value, file, ensure_ascii=False, separators=(",", ":"))


def main():
    refresh = "--refresh" in sys.argv
    if "--ministero" in sys.argv:
        print(f"Ministero della Salute: {ministero():,} sellers downloaded")
    packs, medicine_list = medicines(refresh)
    sources, seller_list = sellers(refresh)
    write("medicines.json", medicine_list)
    write("sellers.json", seller_list)
    print(f"AIFA: {packs:,} packs, {len(medicine_list['brands']):,} medicines, "
          f"{len(medicine_list['ingredients']):,} active ingredients")
    print(f"Authorised sellers: {len(seller_list['hosts']):,} addresses, {len(seller_list['names']):,} names "
          f"({', '.join(sources)})")


if __name__ == "__main__":
    main()
