// The open data the iPhone app bundles (ios/FarmacoSicuro/Content/Data), served by the dev server and copied into the
// public build, loaded once.
const files = new Map();

/** Where the site lives: «/» locally, «/beautiful-hack/» on GitHub Pages. */
export const base = import.meta.env.BASE_URL;
/** A path inside the site («/demo/farmacia.html»), wherever the site is published. */
export const site = (path) => base + path.replace(/^\//, '');

/**
 * The public registries. Locally the dev server forwards both. On the public site the browser asks ClinicalTrials.gov
 * itself (it allows any site); CTIS answers only servers, so the public site uses ClinicalTrials.gov alone.
 */
export const registries = import.meta.env.DEV
  ? { ctgov: '/api/ctgov', ctis: '/api/ctis' }
  : { ctgov: 'https://clinicaltrials.gov/api/v2', ctis: null };

export function loadJSON(name) {
  if (!files.has(name)) {
    files.set(
      name,
      fetch(`${base}${name}.json`).then((response) => {
        if (!response.ok) throw new Error(`${name}.json: ${response.status}`);
        return response.json();
      }),
    );
  }
  return files.get(name);
}

/** The same normalisation as the app, Node and Kotlin: lowercase, no accents, anything outside a-z 0-9 % € is a space. */
export function normalize(text) {
  return text
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9%€]+/g, ' ')
    .trim();
}

const prefixes =
  /^(ciao|salve|allora|io|ho|ha|soffro di|soffre di|mi hanno (detto|diagnosticato)|gli hanno diagnosticato|le hanno diagnosticato|hanno diagnosticato|il medico (mi )?ha detto|vorrei sapere (della|del|di)|cerco (una cura per)?|una cura per|è|e|una|uno|un|la|il|lo|l'|di|della|del|mia|mio|sua|suo)\s+/i;

/** «Ho una sclerosi multipla» → «sclerosi multipla»: only the illness's name, never the whole sentence. */
export function illnessName(phrase) {
  let name = phrase.replace(/^[\s\p{P}]+|[\s\p{P}]+$/gu, '');
  let match;
  while ((match = name.match(prefixes))) name = name.slice(match[0].length);
  if (name.toLowerCase().startsWith("l'")) name = name.slice(2);
  return name || phrase;
}

/** The longest known Italian illness name in the text, with its English term for the registries. */
export function fromDictionary(text, content) {
  const normalized = normalize(text);
  const found = Object.keys(content.dizionario).filter((key) => new RegExp(`\\b${key}\\b`).test(normalized));
  if (!found.length) return null;
  const name = found.reduce((longest, key) => (key.length > longest.length ? key : longest));
  return { name, english: content.dizionario[name] };
}

/** «Sclerosi multipla» with a capital, as a title. */
export const capitalized = (text) => (text ? text.charAt(0).toUpperCase() + text.slice(1) : text);

export const list = (items) => new Intl.ListFormat('it', { type: 'conjunction' }).format(items);

export const careAdvice = 'Per ogni dubbio chiedi al farmacista o al medico. In emergenza chiama il 112.';
