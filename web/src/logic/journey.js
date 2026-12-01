import { list, loadJSON, normalize } from './content.js';
import { distanceKm, regions } from './geo.js';

// The medicine the person waits for, as in the app: sample data, a made-up active ingredient with test dates.

export const stages = [
  { id: 'studies', short: 'Studi', title: 'Negli studi clinici', detail: 'La cura è ancora in studio: dei volontari la provano, con regole rigorose.', current: 'studies' },
  { id: 'europe', short: 'Europa', title: 'In valutazione in Europa', detail: 'Gli esperti europei stanno verificando i risultati degli studi.', current: 'ema' },
  { id: 'italy', short: 'Italia', title: 'In valutazione in Italia', detail: "L'Europa l'ha approvata. Ora l'Italia decide se la paga il Servizio sanitario.", current: 'aifa' },
  { id: 'available', short: 'Disponibile', title: 'Disponibile in Italia', detail: "L'Italia ha detto sì. Ora arriva negli ospedali: chiedi al medico se fa per te.", current: 'region' },
];

export const stops = [
  { id: 'studies', short: 'Studi', title: 'Studi clinici', detail: 'La cura viene provata sulle persone, in tre fasi e con regole rigorose.' },
  { id: 'ema', short: 'EMA', title: 'Valutazione europea', detail: "L'Agenzia europea per i medicinali verifica i risultati degli studi." },
  { id: 'euApproval', short: 'UE', title: 'Approvazione europea', detail: 'La Commissione europea autorizza il farmaco. Il conto dei giorni parte da qui.' },
  { id: 'aifa', short: 'AIFA', title: 'Valutazione AIFA', detail: "L'AIFA decide se e come lo paga il Servizio sanitario nazionale." },
  { id: 'gazzetta', short: 'Gazzetta', title: 'Gazzetta Ufficiale', detail: "La decisione dell'AIFA viene pubblicata e il farmaco entra nell'elenco di quelli rimborsati." },
  { id: 'region', short: 'Regione', title: 'La tua Regione', detail: 'La Regione e i suoi ospedali organizzano dove e come viene dato.' },
  { id: 'centre', short: 'Centro', title: 'Centro autorizzato', detail: 'Alcune cure possono prescriverle solo certi centri.' },
  { id: 'doctor', short: 'Medico', title: 'Il tuo medico', detail: 'Ne parli con il tuo medico, che ti dice se fa per te.' },
];

export const stopNamed = (id) => stops.find((stop) => stop.id === id);

export function stopStatus(stop, stage) {
  const current = stops.findIndex((candidate) => candidate.id === stages[stage].current);
  const index = stops.indexOf(stop);
  return index < current ? 'done' : index === current ? 'current' : 'upcoming';
}

/** The sample's facts for a step: days since Europe approved it, once it has. */
export function journeyFacts(content, stage) {
  const sample = content.esempio;
  const approval = new Date(`${sample.okEuropeo}T00:00:00`);
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const isApproved = stage >= 2;
  const days = isApproved ? Math.max(0, Math.round((today - approval) / 86_400_000)) : null;
  const months = days == null ? 0 : Math.round(days / 30.44);
  const ago = months < 1 ? 'meno di un mese fa' : months === 1 ? 'un mese fa' : `${months} mesi fa`;
  return {
    medicine: sample.principioAttivo,
    approval,
    isApproved,
    days,
    usualWait: content.riferimento.giorni,
    timeSentence: days == null ? null : `L'Europa l'ha approvata ${ago}. In Italia di solito ci vuole poco più di un anno.`,
    questions: content.intanto.domande,
    firstStage: sample.passo,
  };
}

// MARK: Authorised treatments and where care is

let treatmentsFile;
export async function treatmentLines(english, illness) {
  if (!english) return ['Per contare le cure autorizzate, FarmaCure ha bisogno del nome medico della malattia: chiedilo al tuo medico.'];
  treatmentsFile ??= loadJSON('trattamenti');
  const file = await treatmentsFile;
  const key = ` ${english.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()} `;
  if (key.length <= 4) return [];
  const found = file.medicinali.filter((row) => typeof row[0] === 'string' && row[0].includes(key));
  if (!found.length) {
    return [`In Europa nessun farmaco autorizzato ha «${illness}» tra le sue indicazioni. Con il tuo medico puoi valutare le altre strade previste dalla legge: studi clinici, uso compassionevole e legge 648.`];
  }
  const italy = found.filter((row) => row[2] === 1).length;
  const paid = found.filter((row) => row[3] === 1).length;
  return [
    `In Europa ${found.length === 1 ? '1 farmaco autorizzato ha' : `${found.length} farmaci autorizzati hanno`} «${illness}» tra le indicazioni.`,
    `In Italia ${italy === 1 ? 'ne è in commercio 1' : `ne sono in commercio ${italy}`}, e il Servizio sanitario ne paga ${paid} (classe A o H).`,
  ];
}

let wardsFile;
const hospitals = (count) => (count === 1 ? '1 ospedale' : `${count} ospedali`);

export async function wardLines(illness, region, rules) {
  wardsFile ??= loadJSON('reparti');
  const { discipline } = await wardsFile;
  const name = normalize(illness);
  const codes = (rules.find((rule) => rule.parole.some((word) => name.includes(word)))?.codici ?? []).slice(0, 3).filter((code) => discipline[code]);
  if (!codes.length) return ['Non è ancora chiaro quale reparto se ne occupa: chiedi al tuo medico.'];
  const lines = [`Di solito se ne occupano i reparti di ${list(codes.map((code) => discipline[code].nome))}.`];
  for (const code of codes) {
    const specialty = discipline[code];
    const title = specialty.nome.charAt(0).toUpperCase() + specialty.nome.slice(1);
    const total = Object.values(specialty.regioni).reduce((sum, inRegion) => sum + inRegion.ospedali, 0);
    if (!region) {
      lines.push(`${title}: ${hospitals(total)} in Italia.`);
      continue;
    }
    const here = specialty.regioni[region.name];
    if (here?.ospedali > 0) {
      const towns = Object.entries(here.comuni).sort((a, b) => b[1] - a[1]).slice(0, 3).map(([town]) => town);
      lines.push(`${title}: ${hospitals(here.ospedali)} in ${region.name}, a ${list(towns)}. ${hospitals(total)} in Italia.`);
    } else {
      const nearest = regions
        .filter((candidate) => (specialty.regioni[candidate.name]?.ospedali ?? 0) > 0)
        .sort((a, b) => distanceKm(region.latitude, region.longitude, a.latitude, a.longitude) - distanceKm(region.latitude, region.longitude, b.latitude, b.longitude))
        .slice(0, 2)
        .map((candidate) => `${candidate.name} (${specialty.regioni[candidate.name].ospedali})`);
      lines.push(`${title}: nessuno in ${region.name}. I più vicini: ${list(nearest)}.`);
    }
  }
  if (!region) lines.push('Aggiungi la tua regione per vedere i più vicini.');
  return lines;
}
