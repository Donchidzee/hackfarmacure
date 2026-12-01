import { ArrowRight, ChatCircleText, MapTrifold, Pill, ShieldCheck, Stethoscope } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { AssistantView } from '../app/Assistant.jsx';
import { JourneySheet } from '../app/Journey.jsx';
import { ContactDoctorSheet } from '../app/Doctor.jsx';
import { ProtectionView } from '../app/Protection.jsx';
import { ProfileSheet, WelcomeSheet } from '../app/Sheets.jsx';
import { useAssistant, useProtection, useTrials } from '../app/state.js';
import { TrialsView } from '../app/Trials.jsx';
import { Mascot } from '../app/ui.jsx';
import '../app/theme.css';
import { careAdvice, loadJSON, normalize } from '../logic/content.js';
import { journeyFacts, stages, stopStatus, stopNamed, stops } from '../logic/journey.js';
import './sito.css';

const pages = [
  { id: 'home', title: 'La tua cura' },
  { id: 'trials', title: 'Studi clinici' },
  { id: 'ask', title: 'Chiedi' },
  { id: 'protection', title: 'Compra sicuro' },
];

/** One of the app's views, as a panel of the website: same code, same answers, in a framed area. */
function Panel({ children, height }) {
  return (
    <div className="screen sito-panel" data-theme="light" style={{ height, '--safe-top': '18px', '--safe-bottom': '18px', '--dock-height': '18px' }}>
      <div className="tab">{children}</div>
    </div>
  );
}

/**
 * FarmaCure as a website for computers: a top bar, real pages and a footer. The assistant, the trial map and the
 * protection are the app's own views, embedded as panels. Phones get the app layout instead (App.jsx).
 */
export default function SitoDesktop({ sim }) {
  const [content, setContent] = useState(null);
  useEffect(() => {
    loadJSON('contenuti').then(setContent);
  }, []);
  if (!content) return <div className="sito" />;
  return <Sito content={content} sim={sim} />;
}

function Sito({ content, sim }) {
  const [page, setPage] = useState(() => (pages.some((p) => p.id === window.location.hash.slice(1)) ? window.location.hash.slice(1) : 'home'));
  const [isJourneyShown, setJourneyShown] = useState(false);
  const [isProfileShown, setProfileShown] = useState(false);
  const [doctorMessage, setDoctorMessage] = useState(null);
  const trials = useTrials(content);
  const assistant = useAssistant(content, sim.locate);
  const protection = useProtection(sim.onActivity);
  const facts = journeyFacts(content, sim.stage);
  const { profile } = sim;

  const go = (id) => {
    setPage(id);
    window.history.replaceState(null, '', `#${id}`);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };
  const showMap = (illness) => {
    const isTheirs = normalize(illness) === normalize(profile.illness ?? '');
    if (!trials.shows(illness)) trials.search(illness, isTheirs ? profile.english : null);
    go('trials');
  };

  return (
    <div className="sito">
      <header className="sito-bar">
        <button className="sito-logo" onClick={() => go('home')}>
          <Mascot size={30} still /> FarmaCure
        </button>
        <nav aria-label="Sezioni">
          {pages.map((p) => (
            <button key={p.id} className={page === p.id ? 'on' : ''} aria-current={page === p.id ? 'page' : undefined} onClick={() => go(p.id)}>
              {p.title}
            </button>
          ))}
        </nav>
        <button className="sito-illness" onClick={() => setProfileShown(true)}>
          {profile.illness ? <>Malattia: <b>{profile.illness}</b></> : 'Aggiungi la tua malattia'}
        </button>
      </header>

      <main className="sito-main">
        {page === 'home' && <Home content={content} facts={facts} stage={sim.stage} profile={profile} go={go} openDetails={() => setJourneyShown(true)} assistant={assistant} showMap={showMap} onContact={setDoctorMessage} />}
        {page === 'trials' && (
          <section className="sito-page">
            <PageHead icon={<MapTrifold size={28} weight="fill" />} title="Studi clinici" text="Dove si studia la tua malattia, da ClinicalTrials.gov, il registro pubblico: prima l'Italia, con un messaggio per il tuo medico con il codice di ogni studio. Se uno studio fa per te lo decide il tuo medico." />
            <Panel height="calc(100vh - 250px)">
              <TrialsView trials={trials} profile={profile} isSelected content={content} onContact={setDoctorMessage} />
            </Panel>
          </section>
        )}
        {page === 'ask' && (
          <section className="sito-page">
            <PageHead icon={<ChatCircleText size={28} weight="fill" />} title="Chiedi" text="Domande su cure nuove, studi clinici, tempi di attesa, acquisti online o la farmacia più vicina. Le risposte vengono da fonti ufficiali; l'ultima parola è sempre del tuo medico." />
            <Panel height="calc(100vh - 250px)">
              <AssistantView assistant={assistant} profile={profile} facts={facts} stage={sim.stage} onContact={setDoctorMessage} isSelected showMap={showMap} showProtection={() => go('protection')} />
            </Panel>
          </section>
        )}
        {page === 'protection' && (
          <section className="sito-page">
            <PageHead icon={<ShieldCheck size={28} weight="fill" />} title="Comprare farmaci online in sicurezza" text="In Italia i farmaci con ricetta non si vendono mai online. Prima di comprare, controlla ogni negozio o annuncio sull'elenco dei venditori autorizzati del Ministero della Salute, e segnala quelli illegali ad AIFA." />
            <Panel height="calc(100vh - 250px)">
              <ProtectionView protection={protection} />
            </Panel>
          </section>
        )}
      </main>

      <footer className="sito-footer">
        <div>
          <b>FarmaCure</b> · Beautiful Hack 2026, MAXXI Roma · Licenza non commerciale
        </div>
        <div>Fonti: EMA, AIFA, dati aperti del Ministero della Salute, ClinicalTrials.gov, CTIS. Nulla di ciò che scrivi lascia il tuo dispositivo, tranne il nome inglese di una malattia inviato ai registri pubblici.</div>
        <div className="sito-care">{careAdvice} <a href="tel:112">Chiama il 112</a></div>
      </footer>

      <div className="screen sito-overlay" data-theme="light" style={{ '--safe-top': '24px', '--safe-bottom': '24px' }}>
        <JourneySheet
          open={isJourneyShown}
          onClose={() => setJourneyShown(false)}
          facts={facts}
          stage={sim.stage}
          setStage={sim.setStage}
          profile={profile}
          trials={trials}
          content={content}
          showMap={() => {
            setJourneyShown(false);
            go('trials');
          }}
          editProfile={() => setProfileShown(true)}
          onContact={setDoctorMessage}
        />
        <ProfileSheet open={isProfileShown} onClose={() => setProfileShown(false)} profile={profile} onSave={sim.setProfile} content={content} />
        <WelcomeSheet open={sim.isWelcomeShown} onClose={() => sim.setWelcomeShown(false)} />
        <ContactDoctorSheet message={doctorMessage} onClose={() => setDoctorMessage(null)} />
      </div>
    </div>
  );
}

function PageHead({ icon, title, text }) {
  return (
    <div className="sito-pagehead">
      <span className="sito-icon">{icon}</span>
      <div>
        <h1>{title}</h1>
        <p>{text}</p>
      </div>
    </div>
  );
}

function Home({ content, facts, stage, profile, go, openDetails, assistant, showMap, onContact }) {
  const current = stopNamed(stages[stage].current);
  const approval = facts.isApproved ? facts.approval.toLocaleDateString('it-IT', { day: 'numeric', month: 'long', year: 'numeric' }) : 'Non ancora';
  return (
    <>
      <section className="sito-hero">
        <div className="sito-hero-text">
          <p className="sito-kicker">Per pazienti e famiglie in Italia</p>
          <h1>A che punto è la cura che aspetti?</h1>
          <p className="sito-lead">
            Segui una cura nuova dagli studi fino al tuo medico, scopri dove si studia la tua malattia e compra farmaci online solo da venditori autorizzati. In parole semplici, da fonti ufficiali.
          </p>
          <div className="sito-cta">
            <button className="sito-primary" onClick={() => go('trials')}>
              Trova gli studi clinici <ArrowRight size={18} weight="bold" />
            </button>
            <button className="sito-secondary" onClick={() => go('ask')}>Fai una domanda</button>
          </div>
        </div>
        <div className="sito-status">
          <div className="sito-status-top">
            <span className="sito-tag"><Pill size={16} weight="fill" /> {facts.medicine} · dati di esempio</span>
          </div>
          <div className="sito-days">{facts.days ?? '—'}</div>
          <div className="sito-days-label">{facts.days == null ? stages[stage].title : 'giorni dall’approvazione europea'}</div>
          <h2>{stages[stage].title}</h2>
          <p>{stages[stage].detail}</p>
          <div className="sito-facts">
            <div><b>{current.short}</b><span>Tappa attuale</span></div>
            <div><b>{facts.usualWait} giorni</b><span>Attesa tipica in Italia</span></div>
            <div><b>{approval}</b><span>Ok europeo</span></div>
          </div>
          <button className="sito-secondary wide" onClick={openDetails}>Vedi tutte le tappe e cosa fare nel frattempo</button>
        </div>
      </section>

      <section className="sito-section">
        <h2>La strada di una cura nuova</h2>
        <p className="sito-sub">Otto tappe ufficiali, dai primi studi al tuo medico. {facts.timeSentence}</p>
        <ol className="sito-timeline">
          {stops.map((stop) => {
            const status = stopStatus(stop, stage);
            return (
              <li key={stop.id} className={status} aria-current={status === 'current' ? 'step' : undefined}>
                <span className="dot" />
                <b>{stop.title}</b>
                <span>{stop.detail}</span>
              </li>
            );
          })}
        </ol>
      </section>

      <section className="sito-cards">
        <article>
          <Stethoscope size={30} weight="fill" />
          <h3>Nel frattempo, con il tuo medico</h3>
          <ul>{facts.questions.map((q) => <li key={q}>{q}</li>)}</ul>
          <button className="sito-link" onClick={() => navigator.clipboard?.writeText(facts.questions.join('\n'))}>Copia le domande</button>
        </article>
        <article>
          <MapTrifold size={30} weight="fill" />
          <h3>Studi clinici vicino a te</h3>
          <p>{profile.illness ? `Studi aperti su ${profile.illness}, prima in Italia, dal registro pubblico.` : 'Indica la malattia e scopri dove si studia, prima in Italia.'}</p>
          <button className="sito-link" onClick={() => (profile.illness ? showMap(profile.illness) : go('trials'))}>Apri la mappa <ArrowRight size={16} /></button>
        </article>
        <article>
          <ShieldCheck size={30} weight="fill" />
          <h3>Compri online?</h3>
          <p>In Italia i farmaci con ricetta non si vendono mai online. Prima controlla il negozio o l’annuncio sull’elenco ufficiale.</p>
          <button className="sito-link" onClick={() => go('protection')}>Controlla un sito <ArrowRight size={16} /></button>
        </article>
      </section>

      <section className="sito-section">
        <h2>Chiedi a FarmaCure</h2>
        <p className="sito-sub">Risposte brevi da fonti ufficiali, sempre con la fonte. Non fa diagnosi e non ti dice mai di prendere o sospendere un farmaco.</p>
        <Panel height="620px">
          <AssistantView assistant={assistant} profile={profile} facts={facts} stage={stage} onContact={onContact} isSelected showMap={showMap} showProtection={() => go('protection')} />
        </Panel>
      </section>
    </>
  );
}
