import { distanceKm, italianCities } from './geo.js';
import { list, loadJSON, normalize , registries } from './content.js';

// The trial map's search, as in the app: CTIS (every trial authorised in the EU) and ClinicalTrials.gov (worldwide),
// asked with the illness's English name only. Never a title, a sponsor, a product or a hospital.

let placesFile;
export { distanceKm };

export async function places() {
  placesFile ??= loadJSON('luoghi').then((file) => {
    const point = ([name, latitude, longitude]) => ({ name, latitude, longitude });
    return {
      towns: new Map(Object.entries(file.comuni).map(([key, value]) => [key, point(value)])),
      countries: new Map(Object.entries(file.paesi).map(([key, value]) => [key, point(value)])),
    };
  });
  return placesFile;
}

/** «Milano (MI)», «ROMA», «San Giovanni Rotondo FG» → the town in the register. */
function italianTown(city, known) {
  const words = normalize(city).split(' ');
  const withoutProvince = words.length > 1 && words.at(-1).length === 2 ? words.slice(0, -1) : words;
  for (const candidate of [words, withoutProvince]) {
    for (let length = candidate.length; length >= 1; length--) {
      const name = candidate.slice(0, length).join(' ');
      if (name.length >= 4 && known.towns.has(name)) return known.towns.get(name);
    }
  }
  return null;
}

const statuses = {
  ctis2: 'Autorizzato, non ancora iniziato', ctis3: 'Iniziato, non cerca ancora pazienti', ctis4: 'Cerca pazienti', ctis5: 'Non cerca più pazienti',
  RECRUITING: 'Cerca pazienti', NOT_YET_RECRUITING: 'Non cerca ancora pazienti', ACTIVE_NOT_RECRUITING: 'Non cerca più pazienti',
  ENROLLING_BY_INVITATION: 'Su invito dei medici dello studio',
};

const phases = {
  1: 'Fase 1: primi test sulle persone, per la sicurezza',
  2: 'Fase 2: se funziona, in un gruppo più ampio',
  3: 'Fase 3: il confronto con le cure di oggi, su molte persone',
  4: "Fase 4: dopo l'approvazione, per seguirla nel tempo",
  '1-2': 'Fasi 1 e 2: primi test e primi risultati',
  '2-3': 'Fasi 2 e 3: se funziona, e come si confronta',
  other: 'Nessuna fase, come uno studio osservazionale',
};

function phaseKey(text) {
  const upper = text.toUpperCase();
  const has = (pattern) => new RegExp(pattern).test(upper);
  if (has(String.raw`PHASE ?I AND PHASE ?II\b(?! AND)|PHASE1.*PHASE2|PHASE ?I/II\b`)) return '1-2';
  if (has(String.raw`PHASE ?II AND PHASE ?III|PHASE2.*PHASE3|PHASE ?II/III`)) return '2-3';
  if (has(String.raw`PHASE ?IV\b|PHASE4`)) return '4';
  if (has(String.raw`PHASE ?III\b|PHASE3`)) return '3';
  if (has(String.raw`PHASE ?II\b|PHASE2`)) return '2';
  if (has(String.raw`PHASE ?I\b|PHASE1`)) return '1';
  return 'other';
}

const specificWords = (term, generic) =>
  term.toLowerCase().split(/[^\p{L}\p{N}]+/u).filter((word) => word.length >= 5 && !generic.includes(word));

function isRelevant(term, conditions, generic) {
  const words = specificWords(term, generic);
  if (!words.length) return true;
  const text = conditions.join(' ').toLowerCase();
  return words.some((word) => text.includes(word));
}

const shortened = (text, length = 120) => {
  const trimmed = text.replace(/\s+/g, ' ').trim();
  return trimmed.length > length ? `${trimmed.slice(0, length - 1)}…` : trimmed;
};

async function json(url, body) {
  const response = await fetch(url, body ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) } : undefined);
  if (!response.ok) throw new Error(`${url}: ${response.status}`);
  return response.json();
}

function addStudy(byKey, key, make, study) {
  const place = byKey.get(key) ?? make();
  if (!place.studies.some((known) => known.id === study.id)) place.studies.push(study);
  byKey.set(key, place);
}

async function ctis(term, onlyRecruiting, generic, known) {
  if (!registries.ctis) throw new Error('CTIS answers only servers: on the public site the map uses ClinicalTrials.gov');
  const search = (words) =>
    json(`${registries.ctis}/search`, {
      pagination: { page: 1, size: 100 },
      sort: { property: 'decisionDate', direction: 'DESC' },
      searchCriteria: { medicalCondition: words, status: onlyRecruiting ? [4] : [2, 3, 4, 5] },
    }).then((answer) => answer.data ?? []);
  let found = await search(term);
  if (!found.length) {
    const seen = new Set();
    for (const word of specificWords(term, generic)) {
      for (const trial of await search(word).catch(() => [])) {
        if (!seen.has(trial.ctNumber)) {
          seen.add(trial.ctNumber);
          found.push(trial);
        }
      }
    }
  }
  const byKey = new Map();
  let sites = 0;
  const inItaly = [];
  for (const trial of found) {
    if (!trial.ctNumber) continue;
    const study = {
      id: `CTIS${trial.ctNumber}`,
      code: trial.ctNumber,
      registry: 'CTIS',
      status: statuses[`ctis${trial.ctStatus}`] ?? '',
      isRecruiting: trial.ctStatus === 4,
      phase: phases[phaseKey(trial.trialPhase ?? '')],
      condition: shortened(trial.conditions ?? ''),
      ages: italianAges(trial.ageGroup ?? ''),
      start: trial.startDateEU ?? '',
    };
    for (const entry of trial.trialCountries ?? []) {
      const [country, count] = entry.split(':');
      if (country === 'Italy') {
        inItaly.push(study);
        continue;
      }
      const point = known.countries.get(country);
      if (!point) continue;
      sites += Number(count) || 1;
      const key = `country|${country}`;
      addStudy(byKey, key, () => ({ id: key, name: point.name, country, countryName: point.name, latitude: point.latitude, longitude: point.longitude, isWholeCountry: true, studies: [] }), study);
    }
  }
  // Italy: the towns of each trial's Italian sites, at most 25 trials, in parallel.
  const italy = known.countries.get('Italy') ?? { latitude: 41.9, longitude: 12.5 };
  const towns = await Promise.all(
    inItaly.slice(0, 25).map(async (study) => {
      try {
        const details = await json(`${registries.ctis}/retrieve/${study.code}`);
        const parts = details.authorizedApplication?.authorizedPartsII ?? [];
        const cities = parts
          .filter((part) => part.mscInfo?.countryName === 'Italy')
          .flatMap((part) => part.trialSites ?? [])
          .map((site) => site.organisationAddressInfo?.address?.city)
          .filter(Boolean);
        return [study, cities];
      } catch {
        return [study, []];
      }
    }),
  );
  for (const [study, cities] of towns) {
    const points = cities.length ? cities.map((city) => italianTown(city, known)) : [null];
    for (const point of points) {
      sites += 1;
      const key = point ? `Italy|${normalize(point.name)}` : 'country|Italy';
      const shown = point ?? italy;
      addStudy(byKey, key, () => ({ id: key, name: point?.name ?? 'Italia', country: 'Italy', countryName: 'Italia', latitude: shown.latitude, longitude: shown.longitude, isWholeCountry: !point, studies: [] }), study);
    }
  }
  return { places: [...byKey.values()], sites };
}

/** The registries write ages in English: «18 Years», «6 Months», «18-64 years». */
const italianAges = (text) => text.replace(/\byears?\b/gi, 'anni').replace(/\bmonths?\b/gi, 'mesi').replace(/\bweeks?\b/gi, 'settimane').replace(/\bdays?\b/gi, 'giorni');

function ageRange(minimum, maximum) {
  const min = minimum && italianAges(minimum.replace(' Years', ''));
  const max = maximum && italianAges(maximum.replace(' Years', ''));
  if (min && max) return `Da ${min} a ${max} anni`.replace(/(mesi|settimane|giorni) anni$/, '$1');
  if (min) return `Da ${min} anni in su`.replace(/(mesi|settimane|giorni) anni in su$/, '$1 in su');
  if (max) return `Fino a ${max} anni`.replace(/(mesi|settimane|giorni) anni$/, '$1');
  return '';
}

async function clinicalTrials(term, onlyRecruiting, generic, known) {
  const query = new URLSearchParams({
    'query.cond': term,
    'filter.overallStatus': onlyRecruiting ? 'RECRUITING|NOT_YET_RECRUITING' : 'RECRUITING|NOT_YET_RECRUITING|ACTIVE_NOT_RECRUITING|ENROLLING_BY_INVITATION',
    pageSize: '200',
    fields: 'NCTId,OverallStatus,Phase,Condition,Keyword,MinimumAge,MaximumAge,StartDate,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint',
  });
  const answer = await json(`${registries.ctgov}/studies?${query}`);
  const byKey = new Map();
  let sites = 0;
  for (const entry of answer.studies ?? []) {
    const section = entry.protocolSection ?? {};
    const code = section.identificationModule?.nctId;
    if (!code) continue;
    const conditions = section.conditionsModule?.conditions ?? [];
    if (!isRelevant(term, [...conditions, ...(section.conditionsModule?.keywords ?? [])], generic)) continue;
    const phase = phases[phaseKey((section.designModule?.phases ?? []).join(','))];
    const ages = ageRange(section.eligibilityModule?.minimumAge, section.eligibilityModule?.maximumAge);
    const start = section.statusModule?.startDateStruct?.date ?? '';
    for (const location of section.contactsLocationsModule?.locations ?? []) {
      const status = location.status ?? '';
      if (onlyRecruiting && status !== 'RECRUITING' && status !== 'NOT_YET_RECRUITING') continue;
      if (!location.geoPoint) continue;
      const country = location.country ?? '';
      let name = location.city ?? '';
      let { lat: latitude, lon: longitude } = location.geoPoint;
      const town = country === 'Italy' ? italianTown(italianCities[name] ?? name, known) : null;
      if (town) ({ name, latitude, longitude } = town);
      const key = `${country}|${normalize(name)}`;
      sites += 1;
      const study = {
        id: `ClinicalTrials.gov${code}`,
        code,
        registry: 'ClinicalTrials.gov',
        status: statuses[status] ?? status,
        isRecruiting: status === 'RECRUITING',
        phase,
        condition: shortened(conditions.join(', ')),
        ages,
        start,
      };
      addStudy(byKey, key, () => ({ id: key, name, country, countryName: known.countries.get(country)?.name ?? country, latitude, longitude, isWholeCountry: false, studies: [] }), study);
    }
  }
  return { places: [...byKey.values()], sites };
}

/** Both registries, each on its own: when one doesn't answer, the other is still shown. */
export async function searchTrials(term, onlyRecruiting, generic) {
  const known = await places();
  const parts = await Promise.allSettled([ctis(term, onlyRecruiting, generic, known), clinicalTrials(term, onlyRecruiting, generic, known)]);
  const byKey = new Map();
  const result = { places: [], studies: 0, sites: 0, failures: 0 };
  const codes = new Set();
  for (const part of parts) {
    if (part.status !== 'fulfilled') {
      result.failures += 1;
      continue;
    }
    result.sites += part.value.sites;
    for (const place of part.value.places) {
      place.studies.forEach((study) => codes.add(study.id));
      const known = byKey.get(place.id);
      if (known) known.studies.push(...place.studies.filter((study) => !known.studies.some((other) => other.id === study.id)));
      else byKey.set(place.id, place);
    }
  }
  result.places = [...byKey.values()].map((place) => ({ ...place, isRecruiting: place.studies.some((study) => study.isRecruiting) }));
  result.studies = codes.size;
  result.studiesInItaly = new Set(result.places.filter((place) => place.country === 'Italy').flatMap((place) => place.studies.map((study) => study.id))).size;
  return result;
}

/** How close the studies are, from the map's own result, so the map and the treatment's details always agree. */
export const levels = ['Nessuno studio aperto', 'Si studia nel mondo', 'Si studia in Europa', 'Si studia in Italia', 'Si studia vicino a te'];

export function whereStudied(result, illness, region, limitKm, europe) {
  const italy = result.places.filter((place) => place.country === 'Italy');
  const towns = italy.filter((place) => !place.isWholeCountry);
  let level = 0;
  let detail = `Oggi i registri ufficiali non hanno studi aperti su «${illness}».`;
  if (italy.length) {
    level = 3;
    const busiest = [...towns].sort((a, b) => b.studies.length - a.studies.length).slice(0, 3).map((place) => place.name);
    detail = `Ci sono studi aperti in Italia: ${busiest.length ? list(busiest) : 'Italia'}.`;
    if (region && limitKm) {
      const nearest = towns
        .map((place) => [place, distanceKm(region.latitude, region.longitude, place.latitude, place.longitude)])
        .sort((a, b) => a[1] - b[1])[0];
      if (nearest && nearest[1] <= limitKm) {
        level = 4;
        detail = nearest[1] < 10 ? `C'è uno studio aperto nella tua zona, a ${nearest[0].name}.` : `C'è uno studio aperto vicino a te: ${nearest[0].name}, a circa ${nearest[1]} km.`;
      }
    }
  } else if (result.places.length) {
    const byCountry = new Map();
    const names = new Map(result.places.map((place) => [place.country, place.countryName ?? place.country]));
    for (const place of result.places) byCountry.set(place.country, (byCountry.get(place.country) ?? 0) + place.studies.length);
    const countries = [...byCountry].sort((a, b) => b[1] - a[1]).map(([country]) => country);
    const inEurope = countries.filter((country) => europe.includes(country));
    level = inEurope.length ? 2 : 1;
    const shown = list((inEurope.length ? inEurope : countries).slice(0, 4).map((country) => names.get(country)));
    detail = inEurope.length ? `Ci sono studi aperti in Europa: ${shown}. Per ora nessuno in Italia.` : `Ci sono studi aperti fuori dall'Europa: ${shown}. Per ora nessuno in Europa.`;
  }
  const number = new Intl.NumberFormat('it');
  return { level, title: levels[level], detail, count: `Nei registri ufficiali: ${number.format(result.studies)} studi aperti, ${number.format(result.sites)} centri.` };
}

// MARK: Suggestions while typing

let suggestionFile;
export async function suggestions(written, content, limit = 6) {
  const query = normalize(written);
  if (query.length < 2) return [];
  suggestionFile ??= loadJSON('suggerimenti').then((file) =>
    file.voci.map(([name, english, synonyms]) => ({
      name,
      english,
      names: [name, ...(synonyms ?? [])].map((text) => ({ text, normalized: normalize(text), words: normalize(text).split(' ') })),
    })),
  );
  const entries = await suggestionFile;
  const dictionaryCount = Object.keys(content.dizionario).length;
  const pieces = query.split(' ');
  const found = [];
  entries.forEach((entry, position) => {
    const name = entry.names.find((candidate) => pieces.every((piece) => candidate.words.some((word) => word.startsWith(piece))));
    if (name) {
      found.push({
        suggestion: { name: entry.name, english: entry.english, synonym: name.text === entry.name ? null : name.text },
        rank: [name.normalized.startsWith(query) ? 0 : 1, position < dictionaryCount ? 0 : 1, name.normalized.length],
      });
    }
  });
  found.sort((a, b) => a.rank[0] - b.rank[0] || a.rank[1] - b.rank[1] || a.rank[2] - b.rank[2]);
  return found.slice(0, limit).map((entry) => entry.suggestion);
}
