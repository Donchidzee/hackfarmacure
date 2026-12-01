import { useCallback, useEffect, useRef, useState } from 'react';
import { answer, message, pharmacyAnswer } from '../logic/assistant.js';
import { fromDictionary, illnessName, normalize } from '../logic/content.js';
import { searchTrials } from '../logic/trials.js';

export const distances = [
  { id: 'within100km', title: 'Vicino a casa, entro 100 km', limitKm: 100 },
  { id: 'within300km', title: 'Fino a 300 km', limitKm: 300 },
  { id: 'anywhereInItaly', title: 'Ovunque in Italia', limitKm: null },
  { id: 'abroadToo', title: 'Anche all\'estero', limitKm: null },
];
export const distanceNamed = (id) => distances.find((distance) => distance.id === id) ?? distances[1];

/** The trial map's search, shared by the map, the treatment's details and the assistant's See on the Map. */
export function useTrials(content) {
  const [state, setState] = useState({ onlyRecruiting: true, result: null, illness: null, english: null, searching: false, message: null });
  const running = useRef(false);

  const search = useCallback(
    async (illness, known, onlyRecruiting) => {
      illness = illness?.trim();
      if (!illness || !content || running.current) return;
      running.current = true;
      setState((current) => ({ ...current, searching: true, message: null }));
      const english = known || fromDictionary(illness, content)?.english || illnessName(illness);
      const recruiting = onlyRecruiting ?? state.onlyRecruiting;
      try {
        const result = await searchTrials(english, recruiting, content.mappa.paroleGeneriche);
        const note =
          result.failures === 2
            ? 'Non riesco a raggiungere i registri. Controlla la connessione e riprova.'
            : result.places.length === 0
              ? `Nessuno studio aperto trovato per «${illness}». Prova un nome più generico, o chiedi al tuo medico.`
              : null;
        setState((current) => ({ ...current, result, illness, english, searching: false, message: note, onlyRecruiting: recruiting }));
      } finally {
        running.current = false;
      }
    },
    [content, state.onlyRecruiting],
  );

  const setOnlyRecruiting = (onlyRecruiting) => {
    setState((current) => ({ ...current, onlyRecruiting }));
    if (state.illness) search(state.illness, state.english, onlyRecruiting);
  };

  const shows = (illness) => !!illness && normalize(illness) === normalize(state.illness ?? '');

  return { ...state, search, setOnlyRecruiting, shows };
}

/** The conversation: answers arrive after a short pause, like the app's «Thinking…». */
export function useAssistant(content, location) {
  const [messages, setMessages] = useState([]);
  const [thinking, setThinking] = useState(false);
  const conversation = useRef(0);

  const reply = async (pending) => {
    const id = conversation.current;
    setThinking(true);
    const [result] = await Promise.all([pending, new Promise((resolve) => setTimeout(resolve, 700))]);
    if (id !== conversation.current) return;
    setThinking(false);
    setMessages((current) => [...current, result]);
  };

  const ask = (text) => {
    const question = text.trim();
    if (!question || thinking || !content) return;
    setMessages((current) => [...current, message({ fromPerson: true, text: question })]);
    reply(Promise.resolve(answer(question, content, null)));
  };

  const answerWithLocation = (request) => {
    if (thinking || !content) return;
    setMessages((current) => [...current, message({ fromPerson: true, text: content.farmacie.usaPosizione })]);
    reply(
      location().then((point) =>
        point
          ? pharmacyAnswer('', content, point, { ...(request ?? {}), town: null, isOnFoot: request?.isOnFoot ?? false })
          : message({ text: content.farmacie.posizioneNegata, source: content.farmacie.fonte }),
      ),
    );
  };

  const startOver = () => {
    conversation.current += 1;
    setThinking(false);
    setMessages([]);
  };

  return { messages, thinking, ask, answerWithLocation, startOver };
}

/**
 * The protection, after Lorenzo's live blocking. The web can't read the screen, so Turn On starts the Live Activity's
 * quiet shield, and each illegal site opened in Browse Safely is flagged, reported to AIFA once, and expands the island.
 */
export function useProtection(onActivity = () => {}) {
  const [isActive, setActiveState] = useState(false);
  const [threats, setThreats] = useState([]);
  const [flagged, setFlagged] = useState(0);
  const [reportsSent, setReportsSent] = useState(0);
  const reported = useRef(new Set());
  const timers = useRef([]);

  const quiet = (active) => onActivity(active ? { status: 'watching' } : null);
  const setActive = (active) => {
    setActiveState(active);
    timers.current.forEach(clearTimeout);
    quiet(active);
  };

  /**
   * A page's verdict: an illegal seller is saved and reported, once per seller. In other apps the island expands with
   * the warning; in Browse Safely the page shows the warning itself, so the island stays compact.
   */
  const check = (verdict, { inBrowser = false } = {}) => {
    if (!verdict) return;
    timers.current.forEach(clearTimeout);
    if (!verdict.isIllegal) {
      onActivity({ status: 'authorised' });
      timers.current = [setTimeout(() => quiet(isActive), 2500)];
      return;
    }
    onActivity(inBrowser ? { status: 'illegal' } : { status: 'illegal', expanded: true, title: verdict.title, seller: verdict.seller, detail: verdict.explanation });
    timers.current = [setTimeout(() => onActivity({ status: 'illegal' }), 4500), setTimeout(() => quiet(isActive), 9000)];
    if (reported.current.has(verdict.seller)) return;
    reported.current.add(verdict.seller);
    setThreats((current) => [{ id: Date.now(), date: new Date(), title: verdict.title, shortTitle: /sale|vendita/i.test(verdict.title) ? 'Vendita illegale' : 'Venditore illegale', detail: verdict.explanation, seller: verdict.seller }, ...current]);
    setFlagged((count) => count + 1);
    setReportsSent((count) => count + 1);
  };

  return { isActive, setActive, threats, flagged, reportsSent, check };
}

/** Measures an element's height, to inset the tabs above the dock like SwiftUI's safe area. */
export function useHeight() {
  const ref = useRef(null);
  const [height, setHeight] = useState(0);
  useEffect(() => {
    if (!ref.current) return;
    // The layout's own size: the phone may be scaled down on screen, and the insets are in the phone's points.
    const observer = new ResizeObserver(([entry]) => setHeight(entry.target.offsetHeight));
    observer.observe(ref.current);
    return () => observer.disconnect();
  }, []);
  return [ref, height];
}
