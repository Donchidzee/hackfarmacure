import {
  CalendarBlank, Camera, ChatCircle, Clock, CloudSun, Compass, EnvelopeSimple, Gear, Heart, House, Image, MagnifyingGlass,
  CheckCircle, Funnel, Hourglass, LockSimple, MapTrifold, MusicNote, NotePencil, PaperPlaneTilt, Phone, PlusSquare, Rectangle, User,
} from '@phosphor-icons/react';
import { useEffect, useRef, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { AssistantView } from '../app/Assistant.jsx';
import { BlockedPage, IllegalAlert, SafariBar, pageFor, verdictFor } from '../app/Browser.jsx';
import { Dock, TabBar } from '../app/Dock.jsx';
import { ProtectionView } from '../app/Protection.jsx';
import { useHeight } from '../app/state.js';
import '../app/theme.css';
import { TrialsView } from '../app/Trials.jsx';
import { answer, message } from '../logic/assistant.js';
import { loadJSON, site } from '../logic/content.js';
import { journeyFacts } from '../logic/journey.js';
import { searchTrials } from '../logic/trials.js';
import { HalfShield, Mascot, Orb } from '../app/ui.jsx';
import { Device, deviceSize } from '../sim/Device.jsx';

// The real scene of the story, on our iPhone: the player sends each step's state here, and the phone shows what the
// person sees, in FarmaCure's style. First the app itself, with real answers and real registries; then Lorenzo's
// protection, on the made-up sites. The medicine is sample data, and every site, account and report is made up.

const profile = { illness: 'sclerosi multipla', english: 'multiple sclerosis', region: 'Campania', distance: 'within300km' };
const questions = {
  wait: 'Perché ci vuole così tanto?',
  trials: "C'è una cura per la sclerosi multipla? Vivo in Campania.",
};

/** What the first act needs, loaded once when the story opens: the content, the answers and the trial map's search. */
async function loadAct(set) {
  const content = await loadJSON('contenuti');
  set((data) => ({ ...data, content, wait: answer(questions.wait, content) }));
  Promise.resolve(answer(questions.trials, content)).then((reply) => set((data) => ({ ...data, registry: reply })));
  searchTrials(profile.english, true, content.mappa.paroleGeneriche).then((result) => set((data) => ({ ...data, trials: result })));
}

const asked = Object.fromEntries(Object.entries(questions).map(([key, text]) => [key, message({ fromPerson: true, text })]));

/** The app as Maria uses it: the assistant above her medicine's card, then the trial map. */
function StoryApp({ step, data }) {
  const [dockRef, dockHeight] = useHeight();
  const tab = step === 'map' || step === 'pharmacies' ? 'trials' : 'treatment';
  const conversation = {
    treatment: [],
    chatWait: [asked.wait, data.wait],
    chatTrials: [asked.wait, data.wait, asked.trials, data.registry],
    map: [asked.wait, data.wait, asked.trials, data.registry],
    pharmacies: [asked.wait, data.wait, asked.trials, data.registry],
  }[step];
  const messages = conversation.filter(Boolean);
  const assistant = { messages, thinking: messages.length < conversation.length, ask() {}, answerWithLocation() {}, startOver() {} };
  const trials = {
    result: data.trials ?? null,
    illness: profile.illness,
    english: profile.english,
    searching: !data.trials,
    message: null,
    onlyRecruiting: true,
    search() {},
    setOnlyRecruiting() {},
    shows: () => true,
  };
  return (
    <div className="screen" data-theme="light" style={{ '--dock-height': `calc(${dockHeight}px + var(--safe-bottom))` }}>
      <div className={`tab ${tab === 'treatment' ? '' : 'hidden'}`}>
        <AssistantView assistant={assistant} profile={profile} facts={journeyFacts(data.content, 2)} stage={2} onContact={() => {}} isSelected={tab === 'treatment'} showMap={() => {}} showProtection={() => {}} />
      </div>
      <div className={`tab ${tab === 'trials' ? '' : 'hidden'}`}>
        <TrialsView trials={trials} profile={profile} isSelected={tab === 'trials'} content={data.content} onContact={() => {}} initialKind={step === 'pharmacies' ? 'pharmacies' : 'trials'} />
      </div>
      <Dock dockRef={dockRef} tab={tab} onSelect={() => {}} facts={journeyFacts(data.content, 2)} stage={2} onDetails={() => {}} />
    </div>
  );
}

const pages = {
  pharmacy: site('/demo/farmacia.html'),
  social: site('/demo/annuncio.html'),
  shop: site('/demo/shop/index.html'),
};

/** The Live Activity for a step: a quiet shield, a spinner while the Ministry's list is checked, the verdict. */
function activityFor(state) {
  // Before the protection is on, no Live Activity: it starts when the last permission is given.
  if (state?.app?.startsWith('onboard') || (state?.app?.startsWith('perm') && state.app !== 'permDone')) return null;
  if (!state?.screen) return { status: 'watching' };
  if (state.listed === 'checking') return { status: 'checking' };
  if (state.listed === true) return { status: 'authorised' };
  // The warning itself is the full-screen alert: the island stays compact beside it.
  if (state.listed === false) return { status: 'illegal' };
  return { status: 'watching' };
}

/** A made-up news site: the protection understands it, and stays quiet. */
function NewsPage() {
  const stories = [
    ['Meteo', 'Sole su quasi tutta Italia nel fine settimana, piogge al Nord da lunedì.'],
    ['Sport', 'Coppa: tre partite decise ai rigori, sorprese nei quarti di finale.'],
    ['Economia', 'Borse europee in rialzo, spread stabile dopo i dati sull’inflazione.'],
  ];
  return (
    <div className="news">
      <div className="news-masthead">Il Quotidiano Esempio</div>
      <div className="news-hero" />
      <h2>Ponte dell’Immacolata: il traffico atteso sulle autostrade</h2>
      <p className="secondary">Le partenze si concentrano venerdì pomeriggio. I consigli per chi viaggia.</p>
      {stories.map(([section, text]) => (
        <div key={section} className="news-story">
          <span className="tint bold footnote">{section.toUpperCase()}</span>
          <div>{text}</div>
        </div>
      ))}
    </div>
  );
}

/** A social app around the sponsored post. */
function SocialApp() {
  return (
    <div className="social">
      <div className="social-top">
        <span className="social-logo">Feed</span>
        <span style={{ display: 'flex', gap: 18 }}>
          <Heart size={24} />
          <PaperPlaneTilt size={24} />
        </span>
      </div>
      <iframe className="demo-frame" src={pages.social} title="Feed" />
      <div className="social-tabs">
        <House size={26} weight="fill" />
        <MagnifyingGlass size={26} />
        <PlusSquare size={26} />
        <User size={26} />
      </div>
    </div>
  );
}

/** The keyboard while an address is typed, like iOS's: three rows of letters, space and Go. */
function Keyboard() {
  const rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  return (
    <div className="keyboard">
      {rows.map((row) => (
        <div key={row} className="keyboard-row">
          {[...row].map((key) => (
            <span key={key} className="key">
              {key}
            </span>
          ))}
        </div>
      ))}
      <div className="keyboard-row">
        <span className="key wide">123</span>
        <span className="key space">spazio</span>
        <span className="key wide go">vai</span>
      </div>
    </div>
  );
}

/** A site as the person reaches it: the address typed in the bar, the page loading, then the page. */
function Safari({ screen, blocked, delay = 0 }) {
  const path = pages[screen];
  const address = screen === 'news' ? 'quotidiano.example' : pageFor(path).address;
  const [typed, setTyped] = useState(0);
  const [phase, setPhase] = useState('typing');
  useEffect(() => {
    const timers = [...address].map((_, index) => setTimeout(() => setTyped(index + 1), delay + 250 + index * 42));
    const typedAt = delay + 250 + address.length * 42;
    timers.push(setTimeout(() => setPhase('loading'), typedAt + 250));
    timers.push(setTimeout(() => setPhase('loaded'), typedAt + 850));
    return () => timers.forEach(clearTimeout);
  }, [address, delay]);
  return (
    <div className="browser" style={{ zIndex: 1 }}>
      <div className="browser-page">
        {phase === 'loaded' && (screen === 'news' ? <NewsPage /> : <iframe className="demo-frame" src={path} title={address} />)}
        {phase === 'loaded' && blocked && <BlockedPage address={address} />}
      </div>
      {phase === 'typing' ? (
        <>
          <div className="typing-bar">
            <div className="safari-address typing">
              <span>{address.slice(0, typed)}</span>
              <span className="caret" />
            </div>
          </div>
          <Keyboard />
        </>
      ) : (
        <>
          {phase === 'loading' && <div className="page-progress" />}
          <SafariBar address={address} />
        </>
      )}
    </div>
  );
}

/** The Home Screen, with the apps Maria moves between: FarmaCure, the browser in the dock, and the feed. */
const homeApps = [
  { id: 'farmaco', name: 'FarmaCure', icon: <Mascot size={64} tile still />, colors: ['#ffffff', '#d5e9ee'] },
  { id: 'feed', name: 'Feed', icon: <Heart size={34} weight="fill" />, colors: ['#ff8a5c', '#e1306c'] },
  { id: 'messages', name: 'Messaggi', icon: <ChatCircle size={34} weight="fill" />, colors: ['#5de26a', '#25b83a'] },
  { id: 'calendar', name: 'Calendario', icon: <CalendarBlank size={34} weight="fill" />, colors: ['#ffffff', '#f2f2f7'], ink: '#ff383c' },
  { id: 'photos', name: 'Foto', icon: <Image size={34} weight="fill" />, colors: ['#ffd36b', '#ff7aa8'] },
  { id: 'camera', name: 'Fotocamera', icon: <Camera size={34} weight="fill" />, colors: ['#8e8e93', '#48484a'] },
  { id: 'maps', name: 'Mappe', icon: <MapTrifold size={34} weight="fill" />, colors: ['#7bd88f', '#2fa4ff'] },
  { id: 'weather', name: 'Meteo', icon: <CloudSun size={34} weight="fill" />, colors: ['#5ac8fa', '#007aff'] },
  { id: 'notes', name: 'Note', icon: <NotePencil size={34} weight="fill" />, colors: ['#fff7c2', '#ffd60a'], ink: '#8a6d00' },
  { id: 'clock', name: 'Orologio', icon: <Clock size={34} weight="fill" />, colors: ['#3a3a3c', '#000000'] },
  { id: 'settings', name: 'Impostazioni', icon: <Gear size={34} weight="fill" />, colors: ['#aeaeb2', '#636366'] },
];
const dockApps = [
  { id: 'phone', name: 'Telefono', icon: <Phone size={34} weight="fill" />, colors: ['#5de26a', '#25b83a'] },
  { id: 'browser', name: 'Browser', icon: <Compass size={34} weight="fill" />, colors: ['#5ac8fa', '#0071e3'] },
  { id: 'mail', name: 'Mail', icon: <EnvelopeSimple size={34} weight="fill" />, colors: ['#5ac8fa', '#007aff'] },
  { id: 'music', name: 'Musica', icon: <MusicNote size={34} weight="fill" />, colors: ['#ff6482', '#ff2d55'] },
];

// Where each icon's centre is on the 402 × 874 point screen, so a window can shrink into it and grow out of it.
const columns = [70, 157, 245, 332];
const iconCenter = (id) => {
  const dock = dockApps.findIndex((app) => app.id === id);
  if (dock >= 0) return [columns[dock], 790];
  const index = Math.max(0, homeApps.findIndex((app) => app.id === id));
  return [columns[index % 4], 105 + Math.floor(index / 4) * 104];
};
const originOf = (id) => {
  const [x, y] = iconCenter(id);
  return { transformOrigin: `${x}px ${y}px` };
};

function AppIcon({ app, pressed, labelled = true }) {
  const [x, y] = iconCenter(app.id);
  return (
    <div className="home-app" style={{ left: x - 32, top: y - 32 }}>
      <span className={`home-icon ${pressed ? 'pressed' : ''}`} style={{ background: `linear-gradient(180deg, ${app.colors[0]}, ${app.colors[1]})`, color: app.ink ?? '#fff' }}>
        {app.icon}
      </span>
      {pressed && <span className="touch" />}
      {labelled && <span className="home-label">{app.name}</span>}
    </div>
  );
}

function HomeScreen({ target, tapping }) {
  return (
    <div className="home-screen">
      <div className="home-dock glass" />
      {[...homeApps, ...dockApps].map((app) => (
        <AppIcon key={app.id} app={app} pressed={tapping && app.id === target} labelled={!dockApps.includes(app)} />
      ))}
    </div>
  );
}

/**
 * The first time Maria opens the app: one question in a chat, which treatment she's waiting for. Nothing about her:
 * no illness, region or name. The assistant finds the active ingredient on the official lists and shows where it is.
 */
const onboardingSteps = ['onboardWelcome', 'onboardMedicine', 'onboardDone'];
const written = "Sto aspettando l'esempiomab";

function Onboarding({ step }) {
  const index = onboardingSteps.indexOf(step);
  const chat = useRef(null);
  const [typed, setTyped] = useState(0);

  useEffect(() => {
    chat.current?.scrollTo({ top: chat.current.scrollHeight, behavior: 'smooth' });
  }, [index]);

  useEffect(() => {
    if (index !== 0) return;
    setTyped(0);
    const timers = [...written].map((_, at) => setTimeout(() => setTyped(at + 1), 1600 + at * 55));
    return () => timers.forEach(clearTimeout);
  }, [index]);

  const bot = (text, key) => (
    <div key={key} className="answer onboarding-line">
      <Orb size={26} still />
      <div className="answer-body">
        <div className="answer-text">{text}</div>
      </div>
    </div>
  );
  const lines = [
    bot('Ciao! Sono l’assistente di FarmaCure.', 'hello'),
    bot('Ti chiedo solo una cosa: quale cura stai aspettando? Scrivi il principio attivo che ti ha indicato il medico.', 'question'),
  ];
  if (index >= 1) {
    lines.push(
      <div key="written" className="bubble onboarding-line">
        {written}
      </div>,
      bot('Trovato negli elenchi ufficiali: ecco a che punto è.', 'found'),
      <div key="medicine" className="profile-card onboarding-line">
        <div className="footnote secondary">esempiomab · Dati di esempio</div>
        <div className="headline">In valutazione in Italia</div>
        <div className="medicine-steps">
          {['Studi', 'Europa', 'Italia', 'Disponibile'].map((label, at) => (
            <span key={label}>
              <i className={at <= 2 ? 'done' : ''} />
              <b className={at === 2 ? 'now' : ''}>{label}</b>
            </span>
          ))}
        </div>
      </div>,
      bot('Non mi servono la tua malattia, dove vivi o il tuo nome: per seguirla basta la cura.', 'nothing'),
      <div key="kept" className="glass kept onboarding-line">
        <LockSimple size={15} weight="fill" /> Salvato su questo iPhone: solo «esempiomab»
      </div>,
    );
  }
  if (index >= 2) {
    lines.push(bot('Fatto. La trovi sempre in basso, nella schermata principale.', 'done'));
  }

  return (
    <div className="onboarding">
      <div className="onboarding-top">
        <span className="onboarding-progress">
          {onboardingSteps.slice(1).map((_, at) => (
            <i key={at} className={at < index ? 'done' : at === index ? 'now' : ''} />
          ))}
        </span>
        <span className="tint bold">Salta</span>
      </div>
      <div className="onboarding-chat" ref={chat}>
        {lines}
      </div>
      <div className="onboarding-bottom">
        {index === 0 && (
          <div className="glass composer" style={{ margin: 0 }}>
            <div className="onboarding-typed">
              {written.slice(0, typed) || <span style={{ color: 'var(--label3)' }}>Per esempio: il principio attivo</span>}
              {typed > 0 && <span className="caret" />}
            </div>
          </div>
        )}
        {index === 2 && <span className="prominent full">Inizia</span>}
      </div>
    </div>
  );
}

/**
 * The permissions, asked at the start, one at a time, as the protection turns on: Screen Time, the content filter
 * and the Live Activity. The system's own prompts, with what each is for. Location isn't among them:
 * it's asked only when Maria looks for a pharmacy.
 */
const permissionSteps = ['permIntro', 'permScreenTime', 'permFilter', 'permDone'];
const permissions = [
  { id: 'screenTime', icon: <Hourglass size={22} weight="fill" />, title: 'Tempo di utilizzo', detail: 'Blocca i siti illegali, in ogni browser', grantedAt: 2 },
  { id: 'filter', icon: <Funnel size={22} weight="fill" />, title: 'Filtro contenuti', detail: 'Controlla le pagine mentre si aprono', grantedAt: 3 },
  { id: 'live', icon: <Rectangle size={22} weight="fill" />, title: 'Attività Live', detail: 'Uno scudo discreto nella Dynamic Island', grantedAt: 3 },
];

/** The system's alert, as iOS draws it, with the button Maria taps pressed after a beat. */
function SystemAlert({ title, message, buttons, tapped, vertical }) {
  return (
    <div className="system-backdrop">
      <div className="system-alert">
        <div className="system-alert-text">
          <b>{title}</b>
          <span>{message}</span>
        </div>
        <div className={`system-alert-buttons ${vertical ? 'vertical' : ''}`}>
          {buttons.map((button) => (
            <span key={button} className={`system-button ${button === tapped ? 'tapped' : ''}`}>
              {button}
            </span>
          ))}
        </div>
      </div>
    </div>
  );
}

function Permissions({ step }) {
  const index = permissionSteps.indexOf(step);
  const done = index === permissionSteps.length - 1;
  return (
    <div className="permissions">
      <div className="permissions-head">
        <span className="permissions-shield">
          <HalfShield size={44} />
        </span>
        <div className="title1">{done ? 'Protezione attiva' : 'Attiva la protezione'}</div>
        <div className="secondary" style={{ textAlign: 'center' }}>
          {done ? 'FarmaCure controlla negozi e annunci in ogni app, e ti avvisa solo per un venditore illegale.' : 'FarmaCure ha bisogno di tre permessi. Tutto resta su questo iPhone.'}
        </div>
      </div>
      <div className="rows" style={{ margin: '0 16px' }}>
        {permissions.map((permission) => {
          const granted = index >= permission.grantedAt;
          return (
            <div key={permission.id} className="row">
              <span className="tint" style={{ display: 'flex' }}>{permission.icon}</span>
              <div style={{ flex: 1 }}>
                <div className="headline">{permission.title}</div>
                <div className="subheadline secondary">{permission.detail}</div>
              </div>
              {granted ? <CheckCircle size={24} weight="fill" style={{ color: 'var(--green)' }} className="granted" /> : <span className="footnote secondary">Richiesto</span>}
            </div>
          );
        })}
      </div>
      <div className="secondary footnote" style={{ margin: '12px 32px 0', textAlign: 'center' }}>
        La posizione è chiesta solo quando cerchi una farmacia. Nessuna notifica: l’avviso è nella Dynamic Island.
      </div>
      <div className="onboarding-bottom" style={{ marginTop: 'auto' }}>
        <span className="prominent full">{done ? 'Fine' : 'Continua'}</span>
      </div>
      {step === 'permScreenTime' && (
        <SystemAlert
          title="“FarmaCure” vorrebbe accedere a Tempo di utilizzo"
          message="Consentire a “FarmaCure” l’accesso a Tempo di utilizzo potrebbe permettergli di vedere i dati sulle tue attività, limitare i contenuti e l’utilizzo di app e siti web."
          buttons={['Continua', 'Non consentire']}
          tapped="Continua"
          vertical
        />
      )}
      {step === 'permFilter' && (
        <SystemAlert
          title="“FarmaCure” vorrebbe filtrare i contenuti di rete"
          message="Tutta l’attività di rete su questo iPhone potrebbe essere filtrata o monitorata."
          buttons={['Non consentire', 'Consenti']}
          tapped="Consenti"
        />
      )}
    </div>
  );
}

/** Which app a step happens in. */
const kindOf = (state) => (state?.app || !state?.screen ? 'farmaco' : state.screen === 'social' ? 'feed' : 'browser');

/** What one app shows for a step. */
function Scene({ state, data, delay }) {
  if (state?.app?.startsWith('onboard')) return <Onboarding step={state.app} />;
  if (state?.app?.startsWith('perm')) return <Permissions step={state.app} />;
  if (state?.app) return data.content ? <StoryApp step={state.app} data={data} /> : null;
  const screen = state?.screen;
  if (!screen) return <Ending />;
  if (screen === 'social') return <SocialApp />;
  return <Safari key={screen} screen={screen} blocked={state.outcome.includes('blocked')} delay={delay} />;
}

/** The ending: FarmaCure's own screen, with what it did. */
function Ending() {
  const threats = [
    { id: 1, date: new Date(), shortTitle: 'Vendita illegale', title: 'Vendita illegale in Italia', seller: 'farmaexpress24.example', detail: '' },
    { id: 2, date: new Date(), shortTitle: 'Venditore illegale', title: 'Venditore illegale', seller: 'benessere.express', detail: '' },
  ];
  const protection = { isActive: true, threats, flagged: 2, reportsSent: 2, setActive: () => {}, check: () => {} };
  return (
    <>
      <ProtectionView protection={protection} />
      <div className="dock">
        <TabBar tab="protection" onSelect={() => {}} />
      </div>
    </>
  );
}

/**
 * The ending: FarmaCure on every device, all three live from the same code. The website on a computer, the web
 * app on an Android phone, and the iPhone app.
 */
const canvas = { width: 960, height: 680 };
function Everywhere({ box }) {
  const scale = Math.max(0.3, Math.min(1, (box.width - 32) / canvas.width, (box.height - 32) / canvas.height));
  return (
    <div style={{ width: canvas.width * scale, height: canvas.height * scale }}>
      <div className="everywhere" style={{ width: canvas.width, height: canvas.height, transform: `scale(${scale})` }}>
        <figure className="laptop">
          <div className="laptop-screen">
            <iframe src={site('/?embed')} title="Sito web" tabIndex={-1} style={{ width: 1280, height: 800 }} />
          </div>
          <div className="laptop-base" />
          <figcaption>Sito web · computer</figcaption>
        </figure>
        <figure className="android">
          <div className="android-frame">
            <iframe src={site('/?app&embed')} title="Web app su Android" tabIndex={-1} style={{ width: 390, height: 844 }} />
            <span className="android-camera" />
          </div>
          <figcaption>Android · web app</figcaption>
        </figure>
        <figure className="iphone">
          <Device scale={0.47} activity={{ status: 'watching' }}>
            <div className="screen" data-theme="light" style={{ '--dock-height': '108px' }}>
              <Ending />
            </div>
          </Device>
          <figcaption>iPhone · app</figcaption>
        </figure>
      </div>
    </div>
  );
}

function StoryPhone({ container }) {
  const [state, setState] = useState(window.FarmacoScenePending ?? null);
  const [scale, setScale] = useState(0.7);
  const [box, setBox] = useState({ width: 700, height: 800 });
  const [data, setData] = useState({});
  /** Moving between apps, as on the iPhone: the app closes into its icon, a tap, the next one opens. */
  const [move, setMove] = useState(null);
  const previous = useRef(null);

  useEffect(() => {
    loadAct(setData);
  }, []);

  useEffect(() => {
    window.FarmacoScene = { show: setState };
    const fit = () => {
      const { width, height } = container.getBoundingClientRect();
      setBox({ width, height });
      setScale(Math.max(0.3, Math.min(1, (height - 40) / deviceSize.height, (width - 48) / deviceSize.width)));
    };
    const observer = new ResizeObserver(fit);
    observer.observe(container);
    fit();
    return () => observer.disconnect();
  }, [container]);

  useEffect(() => {
    const before = previous.current;
    previous.current = state;
    if (!before || kindOf(before) === kindOf(state)) {
      setMove(null);
      return;
    }
    setMove({ from: before, to: kindOf(state), stage: 'closing' });
    const timers = [
      setTimeout(() => setMove((current) => current && { ...current, stage: 'home' }), 600),
      setTimeout(() => setMove((current) => current && { ...current, stage: 'tap' }), 1300),
      setTimeout(() => setMove((current) => current && { ...current, stage: 'opening' }), 1700),
      setTimeout(() => setMove(null), 2300),
    ];
    return () => timers.forEach(clearTimeout);
  }, [state]);

  const screen = state?.screen;
  const kind = kindOf(state);
  const reported = !!screen && !move && state.outcome.includes('reported');
  // An illegal seller: the frosted alert over the whole screen, until the report to AIFA has gone.
  const alert = !!screen && !move && state.listed === false && !reported && { ...verdictFor(pageFor(pages[screen])), seller: state.seller };
  const windowClass = !move ? '' : move.stage === 'opening' ? 'opening' : 'waiting';
  if (state?.everywhere) return <Everywhere box={box} />;
  return (
    <div>
      <Device scale={scale} activity={move ? activityFor(state) && { status: 'watching' } : activityFor(state)}>
        <div className="screen" data-theme="light" style={{ '--dock-height': '108px' }}>
          {move && <HomeScreen target={move.to} tapping={move.stage === 'tap' || move.stage === 'opening'} />}
          {move?.stage === 'closing' && (
            <div className="app-window closing" style={originOf(kindOf(move.from))}>
              <Scene state={move.from} data={data} />
            </div>
          )}
          <div className={`app-window ${windowClass}`} style={originOf(kind)}>
            <Scene state={state} data={data} delay={move ? 2300 : 0} />
          </div>
          {alert && <IllegalAlert key={`alert-${screen}`} verdict={alert} />}
          {reported && (
            <div key={screen} className="glass toast" style={{ zIndex: 70 }}>
              <PaperPlaneTilt size={18} weight="fill" style={{ color: '#5856d6' }} /> Segnalato ad AIFA · {state.seller}
            </div>
          )}
        </div>
      </Device>
    </div>
  );
}

const scene = document.getElementById('scene');
createRoot(scene).render(<StoryPhone container={scene} />);
