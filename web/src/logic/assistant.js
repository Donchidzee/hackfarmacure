import { fromDictionary, illnessName, loadJSON, normalize, registries } from './content.js';
import { distanceKm, italianCities, regionIn } from './geo.js';

// The assistant, as in the app: the safety guards answer first, then nearby pharmacies, then the public trial
// registry, then the knowledge base entry with the most keywords. The web has no on-device model: notes are shown
// as written, which is what the app does on an iPhone without it.

export function route(question, content) {
  const normalized = normalize(question);
  for (const guard of content.guardie) {
    if (new RegExp(guard.schema).test(normalized)) return { category: guard.id, guard };
  }
  if (new RegExp(content.farmacie.schema).test(normalized)) return { category: 'farmacie' };
  if (new RegExp(content.ricerca.schema).test(normalized)) return { category: 'ricerca' };
  let entry = null;
  let best = 0;
  for (const candidate of content.conoscenza) {
    const score = candidate.parole.filter((word) => normalized.includes(normalize(word))).length;
    if (score > best) {
      entry = candidate;
      best = score;
    }
  }
  return entry ? { category: entry.id, entry } : { category: 'nonSo' };
}

const actions = { chiama112: 'call112', usaPosizione: 'useLocation', segnalaAifa: 'reportToAIFA', domandaMedico: 'askYourDoctor' };

let nextID = 1;
export const message = (fields) => ({ id: nextID++, sites: [], otherSources: [], pharmacies: [], ...fields });

/** The answer to a question, or a promise of one when it needs data or the network. */
export function answer(question, content, location) {
  const routed = route(question, content);
  if (routed.guard) {
    const guard = routed.guard;
    return message({ text: guard.risposta, source: guard.fonte, action: actions[guard.azione], otherSources: guard.altreFonti ?? [] });
  }
  if (routed.category === 'farmacie') return pharmacyAnswer(question, content, location);
  if (routed.category === 'ricerca') return registryAnswer(question, content);
  if (routed.entry) {
    const entry = routed.entry;
    return message({ text: entry.risposta, source: entry.fonte, otherSources: entry.altreFonti ?? [] });
  }
  return message({ text: content.nonSo });
}

// MARK: Pharmacies

let pharmacyList;

async function pharmacies() {
  if (!pharmacyList) {
    pharmacyList = loadJSON('farmacie').then((file) => {
      const index = new Map(file.comuni.map((town, position) => [normalize(town), position]));
      return { towns: file.comuni, rows: file.farmacie, index };
    });
  }
  return pharmacyList;
}

function townIn(question, list, texts) {
  const words = normalize(question).split(' ');
  for (let start = 0; start < words.length; start++) {
    if (!texts.preposizioni.includes(words[start])) continue;
    for (let length = Math.min(5, words.length - start - 1); length >= 1; length--) {
      const name = words.slice(start + 1, start + 1 + length).join(' ');
      if (list.index.has(name) && !texts.nonComuni.includes(name)) return list.towns[list.index.get(name)];
    }
  }
  return null;
}

const found = (list, [address, town, latitude, longitude], location) => ({
  id: `${address}|${town}`,
  address,
  town: list.towns[town],
  latitude,
  longitude,
  kilometres: location && latitude ? distanceKm(location.latitude, location.longitude, latitude, longitude, false) : null,
});

export const mapURL = (pharmacy) =>
  pharmacy.latitude
    ? `https://maps.apple.com/?ll=${pharmacy.latitude},${pharmacy.longitude}&q=Farmacia`
    : `https://maps.apple.com/?q=${encodeURIComponent(`Farmacia, ${pharmacy.address}, ${pharmacy.town}`)}`;

/** «350 metri», «1,4 km», «12 km». */
function italianDistance(kilometres) {
  if (kilometres < 1) return `${Math.max(50, Math.round((kilometres * 1000) / 50) * 50)} metri`;
  if (kilometres < 10) return `${kilometres.toFixed(1).replace('.', ',')} km`;
  return `${Math.round(kilometres)} km`;
}

export const walkMinutes = (kilometres) => Math.max(1, Math.round(((kilometres * 1.25) / 4.5) * 60));

export async function pharmacyAnswer(question, content, location, request) {
  const texts = content.farmacie;
  const list = await pharmacies();
  const fill = (template, values) => Object.entries(values).reduce((text, [key, value]) => text.replaceAll(`{${key}}`, value), template);
  const walk = (km) => (km <= texts.aPiediKm ? texts.tempo.replace('{minuti}', walkMinutes(km)) : '');
  request ??= {
    town: townIn(question, list, texts),
    isOnFoot: new RegExp(texts.aPiediSchema).test(normalize(question)),
  };
  let text;
  let shown = [];
  let action;
  if (request.town) {
    const position = list.towns.indexOf(request.town);
    let all = list.rows.filter((row) => row[1] === position).map((row) => found(list, row, location));
    if (location) all.sort((a, b) => (a.kilometres ?? Infinity) - (b.kilometres ?? Infinity));
    shown = all.slice(0, texts.quante);
    if (location && all[0]?.kilometres != null) {
      const nearest = all[0].kilometres;
      text = fill(texts.comuneVicine, { comune: request.town, totale: all.length, n: shown.length, distanza: italianDistance(nearest), tempo: walk(nearest) });
    } else {
      text = fill(texts.comune, { comune: request.town, totale: all.length, n: shown.length });
      action = 'useLocation';
    }
  } else if (location) {
    const all = list.rows
      .filter((row) => row[2])
      .map((row) => found(list, row, location))
      .filter((pharmacy) => pharmacy.kilometres <= texts.raggioKm)
      .sort((a, b) => a.kilometres - b.kilometres);
    if (all.length) {
      const nearest = all[0].kilometres;
      const walkable = all.filter((pharmacy) => pharmacy.kilometres <= texts.aPiediKm);
      if (request.isOnFoot && walkable.length) {
        shown = walkable.slice(0, texts.quante);
        text = fill(texts.vicineAPiedi, { totale: walkable.length, distanza: italianDistance(nearest), tempo: walk(nearest) });
      } else if (request.isOnFoot) {
        shown = all.slice(0, texts.quante);
        text = fill(texts.lontaneAPiedi, { distanza: italianDistance(nearest), n: shown.length });
      } else {
        shown = all.slice(0, texts.quante);
        text = fill(texts.vicine, { distanza: italianDistance(nearest), tempo: walk(nearest), n: shown.length });
      }
    } else {
      text = texts.nessunaVicina;
    }
  } else {
    text = texts.chiediLuogo;
    action = 'useLocation';
  }
  return message({
    text: `${text}\n\n${texts.chiusura}`,
    source: texts.fonte,
    action,
    pharmacies: shown,
    pharmacyRequest: request,
    note: location ? texts.privacy : undefined,
  });
}

// MARK: «C'è una cura per…?»

const italianCountries = {
  Italy: 'Italia', 'United States': 'Stati Uniti', Switzerland: 'Svizzera', France: 'Francia', Germany: 'Germania',
  Spain: 'Spagna', 'United Kingdom': 'Regno Unito', Belgium: 'Belgio', Netherlands: 'Paesi Bassi', Austria: 'Austria',
  China: 'Cina', Canada: 'Canada', 'Turkey (Türkiye)': 'Turchia', Egypt: 'Egitto', Denmark: 'Danimarca', Sweden: 'Svezia',
  Poland: 'Polonia', Portugal: 'Portogallo', Greece: 'Grecia', Czechia: 'Cechia', Israel: 'Israele', Japan: 'Giappone',
  Australia: 'Australia', Brazil: 'Brasile', Norway: 'Norvegia', Finland: 'Finlandia', Ireland: 'Irlanda', Hungary: 'Ungheria',
};

/** «C'è una cura per CFTR? Vivo in Puglia» → «CFTR». */
export function writtenName(question) {
  const match = question.match(/\b(per|contro|sulla|sullo|sul|su)\s+(.+)$/i);
  if (!match) return null;
  let rest = match[0].replace(/^(per|contro|sulla|sullo|sul|su)\s+/i, '');
  const end = rest.search(/[?.!,;]|\b(vivo|abito|sono)\b/i);
  if (end >= 0) rest = rest.slice(0, end);
  const name = illnessName(rest).trim();
  return name.length >= 2 ? name : null;
}

async function registry(term, field, origin) {
  const query = new URLSearchParams({
    [field]: term,
    'filter.overallStatus': 'RECRUITING|NOT_YET_RECRUITING',
    pageSize: '1000',
    countTotal: 'true',
    fields: 'NCTId,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint',
  });
  const response = await fetch(`${registries.ctgov}/studies?${query}`);
  if (!response.ok) throw new Error(`ClinicalTrials.gov: ${response.status}`);
  const json = await response.json();
  const studies = json.studies ?? [];
  let sites = [];
  const byCountry = new Map();
  for (const study of studies) {
    const section = study.protocolSection ?? {};
    const code = section.identificationModule?.nctId ?? '';
    for (const location of section.contactsLocationsModule?.locations ?? []) {
      if (location.status && location.status !== 'RECRUITING' && location.status !== 'NOT_YET_RECRUITING') continue;
      const country = location.country ?? '';
      if (!byCountry.has(country)) byCountry.set(country, new Set());
      byCountry.get(country).add(code);
      const city = location.city ?? '';
      const point = location.geoPoint;
      const kilometres = origin && point ? distanceKm(origin.latitude, origin.longitude, point.lat, point.lon) : null;
      sites.push({ code, city: italianCities[city] ?? city, country: italianCountries[country] ?? country, isInItaly: country === 'Italy', kilometres });
    }
  }
  sites.sort((a, b) => (a.isInItaly !== b.isInItaly ? (a.isInItaly ? -1 : 1) : (a.kilometres ?? Infinity) - (b.kilometres ?? Infinity)));
  const seen = new Set();
  sites = sites.filter((site) => !seen.has(site.code) && seen.add(site.code));
  const countries = [...byCountry].map(([name, codes]) => ({ name: italianCountries[name] ?? name, studies: codes.size })).sort((a, b) => b.studies - a.studies);
  return { total: json.totalCount ?? studies.length, studiesInItaly: byCountry.get('Italy')?.size ?? 0, sites, countries };
}

async function registryAnswer(question, content) {
  const texts = content.ricerca;
  const known = fromDictionary(question, content);
  const written = writtenName(question);
  const understood = known ?? (written ? { name: written, english: written } : null);
  if (!understood) return message({ text: texts.nonCapito });
  const origin = regionIn(normalize(question));
  try {
    let result = await registry(understood.english, 'query.cond', origin);
    if (result.total === 0) result = await registry(understood.english, 'query.term', origin);
    const lines = [];
    if (result.total === 0) lines.push(texts.nessuno.replace('{condizione}', understood.name));
    else if (result.studiesInItaly > 0) lines.push(texts.italia.replace('{n}', result.studiesInItaly).replace('{condizione}', understood.name));
    else lines.push(texts.estero.replace('{condizione}', understood.name).replace('{paesi}', result.countries.slice(0, 4).map((c) => `${c.name} (${c.studies})`).join(', ')));
    const nearest = result.sites[0];
    if (nearest?.kilometres != null && nearest.kilometres < 10) lines.push(texts.vicinoZona.replace('{luogo}', `${nearest.city}, ${nearest.country}`));
    else if (nearest?.kilometres != null) lines.push(texts.vicino.replace('{luogo}', `${nearest.city}, ${nearest.country}`).replace('{km}', nearest.kilometres));
    else if (!origin && result.total > 0) lines.push(texts.chiediRegione);
    lines.push(texts.chiusura);
    return message({ text: lines.join('\n\n'), source: texts.fonte, sites: result.sites.slice(0, 3), searchedIllness: understood.name, note: texts.privacy });
  } catch {
    return message({ text: texts.errore });
  }
}
