# FarmaCure
Follows the medicine you're waiting for, finds clinical trials for your illness, and warns you before you buy medicine from an illegal seller, in any app on your iPhone.

<br>

## The Idea
- **Problem**: in Italy the health service usually starts paying for a new medicine about 393 days after Europe approves it. Meanwhile, 69% of Italians have bought medicine online, but only 43% of illegal ads are recognized as illegal
- **Solution**: FarmaCure shows where the medicine you're waiting for is, where your illness is studied, and answers your questions from official sources. Meanwhile it reads your screen on your iPhone, checks every shop and ad against Italy's official lists, warns you before you buy, and blocks illegal sites in any browser

<br>

## The Three Tabs
| Tab | What it does |
|-----|--------------|
| **Your Treatment** | An assistant above the medicine you're waiting for. The card shows the days since Europe approved it, where it is now and Italy's usual wait; Details shows its eight official stops, what to do meanwhile, and what the open data say about your illness |
| **Clinical Trials** | A map of where your illness is studied, after the EMA's trial map: the open studies in CTIS and ClinicalTrials.gov, Italy first, with a message for your doctor with each study's code |
| **Protection** | Checks shops and ads in any app against the official lists, blocks illegal sites and reports them to AIFA |

The treatment, the assistant and the trial map come from Claudia's Tappa. The medicine on the card is sample data: a made-up active ingredient, «esempiomab», with test dates.

<br>

## The Challenge
Beautiful Hack 2026, December 1: **Farmaci Online Sicuri – il clic giusto**.
| The challenge asks | FarmaCure |
|--------------------|---------------|
| **«far riconoscere in modo semplice se una farmacia online è autorizzata»** | Checks every shop on screen against the list of authorized sellers |
| **«aiutare a valutare offerte, annunci e messaggi sui social prima di comprare»** | Reads ads in any app, including Instagram, TikTok, and WhatsApp, and says why one is illegal |
| **«sensibilizzare giovani e famiglie sui rischi dei canali non autorizzati»** | Explains in plain words how to spot an illegal pharmacy and how the protection works |

<br>

## How It Works
- **It sees what you see.** A broadcast extension reads the screen of any app, about every second and a half
- **AI reads, the lists decide.** Apple Intelligence, on your iPhone, spots shops and ads that sell medicine, and who sells. The official lists decide: a seller on the list is OK, any other is illegal
- **Illegal sites are blocked live.** A content filter reads each page from a site that isn't on the Ministry's list as it loads, and blocks it before it shows if it sells prescription drugs. Sites the AI flags later are blocked on every visit. Mark as Safe unblocks a site
- **Quiet until it matters.** While you browse, only a small shield sits in the Dynamic Island. On a seller that isn't on the Ministry's list, it expands at the top with a warning, in any browser or app
- **Reported to AIFA for you.** Each illegal site is filled into AIFA's official form, with a screenshot, and sent on its own, to raise the 43% of illegal ads recognized. In this concept the sending is simulated
- **Safety comes first in the assistant.** An emergency gets 112; doses, diagnoses, whether a study suits you and buying online get your doctor, your pharmacist or AIFA. Otherwise it answers from a knowledge base built on the challenge's resources, with the source. The on-device model only rephrases that answer, and its text is checked: no advice, no number that isn't in the source
- **Nothing about you leaves your iPhone.** There's no account, no server, and no tracking. The trial search sends only the illness's English name to the public registries, and your location, if you share it to find a pharmacy, stays on your iPhone
- **You stay in control.** If a site is flagged by mistake, you can mark it as safe
- **A person has the last word.** Every warning ends with “Not sure? Ask your pharmacist or doctor. In an emergency, call 112.”

<br>

## The Verdicts
| Verdict | When |
|---------|------|
| **Illegal Sale in Italy** | A prescription medicine is for sale online, on any site |
| **Fake Pharmacy** | The address hides an authorized one inside a longer one |
| **Fake Pharmacy Address** | The address is one or two letters, or the ending, away from an authorized one |
| **Illegal Seller** | A site, page or account sells medicine but isn't on the list, or doesn't say who sells |
| **Authorized Seller** | The site, page or account is on the list |
Medicines are named by their active ingredient, never by their brand.

<br>

## Try It
1. **Open** `FarmacoSicuro.xcodeproj` in Xcode 27
2. **Run** on an iPhone with iOS 26 or later. The screen reader doesn't run in Simulator
3. **Browse**: tap Browse Safely and open a shop. The page is read on screen, the on-device model understands it, and the Ministry's list judges the seller
4. **Follow a treatment**: on Your Treatment, tap Details, then Edit to add an illness such as «sclerosi multipla» and a region. Its studies appear on the Clinical Trials map. On stage, the Demo menu in Details moves the sample medicine to its next step
```sh
swift test                                # test the rules engine, without Xcode
sh scripts/check.sh                       # check both targets in Swift 6, data races included
python3 scripts/build_official_lists.py   # rebuild the official lists, --ministero to download the Ministry's
```

<br>

## The Official Lists
- **AIFA**: 160,079 authorized packs, 10,513 medicines, and 3,184 active ingredients, each with whether it needs a prescription. CC BY 4.0
- **Authorized online sellers**: 1,493 sellers from the Ministry of Health's [database](https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm), with Regione Puglia's open data: 1,501 addresses and 3,536 page and account names. `--ministero` downloads the Ministry's list again, region by region

<br>

## The Treatment's Open Data
Built with Claudia's Tappa tools, in `FarmacoSicuro/Content/Data/`. No medicine, company, hospital or pharmacy is ever named.
- **Clinical trials**: [CTIS](https://euclinicaltrials.eu/), the EMA's register of every trial authorised in the EU, and [ClinicalTrials.gov](https://clinicaltrials.gov/), asked live with the illness's English name only
- **Pharmacies**: the Ministry of Health's register of pharmacies, 20,684 addresses in 7,220 towns, with no names. IODL 2.0
- **Where care is**: the Ministry of Health's hospital beds by ward, 2023, as how many hospitals have each ward, by region and town. IODL 2.0
- **Authorised treatments**: the EMA's authorised medicines and AIFA's class A and H lists, as counts per illness. CC BY 4.0
- **Illness names**: the assistant's dictionary and [Orphanet](https://www.orphadata.com/)'s nomenclature of rare diseases, for the suggestions while typing. CC BY 4.0
- **The wait**: [EFPIA Patients W.A.I.T. Indicator 2025](https://www.efpia.eu/media/mnfdwzax/efpia-patients-wait-indicator-2025.pdf), Italy's median of 393 days

<br>

## Project Layout
| Folder | Contents |
|--------|----------|
| `FarmacoSicuro/` | The app: your treatment, the assistant, the trial map, the protection, the threat history, and the articles |
| `ScreenReader/` | The broadcast upload extension that reads the screen |
| `SiteFilter/` | The content filter that blocks illegal sites in any browser |
| `SiteRules/` | The words and link on the page a blocked site shows |
| `Rules/` | The rules engine and the official lists |
| `Shared/` | The protection's state, shared by the app and the screen reader |
| `RulesTests/` | The rules engine's tests |
| `demo/` | Made-up sites to test the protection on an iPhone: serve the folder and open it in Safari |
| `scripts/` | The official lists' build and the Swift 6 check |

<br>

## The Challenge Rules
| Rule | How FarmaCure follows it |
|------|------------------------------|
| **Non commerciali** | No business model, ads, sales, or marketing data |
| **Senza marchi** | Names the active ingredient, never a brand |
| **Open source** | The code is on GitHub |
| **Nel rispetto delle regole** | Never helps get a prescription medicine |
| **Nessuna vetrina** | Checks channels only: no products, prices, or places to buy |
| **Fonti ufficiali, nessuna accusa** | Checks sellers only against official lists. Warnings stay on your iPhone |
| **Non diagnostiche** | Checks shops and ads, never people or symptoms. Never says whether a study suits a person: the doctor decides |
| **Accanto al medico e al farmacista** | Sends every doubt to a pharmacist, a doctor, or 112 |
| **Nessun intervento sui farmaci** | Never suggests, compares, or doses a medicine |
| **Dati aperti o sintetici** | Uses official open data only, and no real health data |

<br>

## Resources
From the challenge's «Risorse utili»:
- **EFPIA Patients W.A.I.T. Indicator 2025**: [the study](https://www.efpia.eu/media/mnfdwzax/efpia-patients-wait-indicator-2025.pdf) and [the press release](https://www.efpia.eu/news-events/the-efpia-view/statements-press-releases/patients-in-europe-waiting-longer-for-new-medicines-as-inequality-grows-between-member-states/)
- **AIFA**: [Contrasto al crimine farmaceutico](https://www.aifa.gov.it/it/web/guest/contrasto-al-crimine-farmaceutico)
- **AIFA**: [Farmaci contraffatti: sei annunci online illeciti su dieci non vengono riconosciuti](https://www.aifa.gov.it/-/farmaci-contraffatti-sei-annunci-online-illeciti-su-dieci-non-vengono-riconosciuti)
- **Ministero della Salute**: [Autorizzazione alla vendita online di medicinali senza obbligo di prescrizione (SOP)](https://www.salute.gov.it/new/it/tema/farmacie/autorizzazione-alla-vendita-line/)
- **Gazzetta Ufficiale**: [D.Lgs. 19 febbraio 2014, n. 17](https://www.gazzettaufficiale.it/eli/id/2014/03/07/14G00027/sg), against falsified medicines in the legal supply chain
- **ClinicalTrials.gov**: [clinical studies worldwide](https://www.clinicaltrials.gov/)
- **Accademia dei Pazienti**: [La ricerca siamo noi](https://laricercasiamonoi.accademiadeipazienti.org/)
- **Fortune Italia**: [Farmaci innovativi, in Italia oltre un anno di attesa dopo l'ok Ue](https://www.fortuneita.com/2026/05/20/farmaci-innovativi-italia-tempi-attesa-ue/)
- **Il Sole 24 Ore**: [Innovative drugs: almost 400 days to get them in Italia](https://en.ilsole24ore.com/art/innovative-drugs-almost-400-days-to-have-them-in-italia-and-now-the-trump-effect-is-feared-AIhr1s9C)
