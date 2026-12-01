import { ArrowCounterClockwise, CheckCircle, Circle, DotsThree, Export, MapTrifold, PencilSimple, Plus, Question, SkipForward, TestTube } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { careAdvice, list } from '../logic/content.js';
import { regionNamed } from '../logic/geo.js';
import { stages, stops, stopStatus, treatmentLines, wardLines } from '../logic/journey.js';
import { whereStudied } from '../logic/trials.js';
import { DoctorButton, treatmentMessage } from './Doctor.jsx';
import { distanceNamed } from './state.js';
import { Row, Section, Sheet } from './ui.jsx';

/** The four steps as one bar, like a parcel tracker. */
function Progress({ stage }) {
  return (
    <div>
      <div style={{ display: 'flex', gap: 4 }}>
        {stages.map((step, index) => (
          <span key={step.id} style={{ flex: 1, height: 8, borderRadius: 4, background: index <= stage ? 'var(--blue)' : 'var(--fill3)' }} />
        ))}
      </div>
      <div style={{ display: 'flex', gap: 4, marginTop: 8 }}>
        {stages.map((step, index) => (
          <span key={step.id} className="caption" style={{ flex: 1, textAlign: 'center', fontWeight: index === stage ? 700 : 400, color: index === stage ? 'var(--label)' : 'var(--label2)' }}>
            {step.short}
          </span>
        ))}
      </div>
    </div>
  );
}

function StopRow({ stop, status }) {
  const icon =
    status === 'done' ? (
      <CheckCircle size={24} weight="fill" className="tint" />
    ) : status === 'current' ? (
      <span style={{ width: 22, height: 22, margin: 1, borderRadius: 11, border: '2px solid var(--blue)', display: 'grid', placeItems: 'center' }}>
        <span style={{ width: 12, height: 12, borderRadius: 6, background: 'var(--blue)' }} />
      </span>
    ) : (
      <Circle size={24} className="secondary" />
    );
  return (
    <Row style={{ alignItems: 'flex-start' }}>
      <span style={{ flex: 'none', marginTop: 1 }}>{icon}</span>
      <div>
        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
          <span className="headline">{stop.title}</span>
          {status === 'current' && (
            <span className="caption bold" style={{ color: '#fff', background: 'var(--blue)', borderRadius: 999, padding: '2px 8px' }}>
              Ora
            </span>
          )}
        </div>
        <div className="subheadline secondary">{stop.detail}</div>
      </div>
    </Row>
  );
}

/** What the open data say about the person's illness. No study, medicine or hospital is ever named. */
function IllnessSections({ profile, trials, content, showMap, editProfile }) {
  const [treatments, setTreatments] = useState([]);
  const [wards, setWards] = useState([]);
  const illness = profile.illness;
  const english = profile.english ?? (trials.shows(illness) ? trials.english : null);
  const region = regionNamed(profile.region);

  useEffect(() => {
    if (!illness) return;
    treatmentLines(english, illness).then(setTreatments);
    wardLines(illness, region, content.specialita).then(setWards);
  }, [illness, english, profile.region]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!illness) {
    return (
      <Section header="Per la tua malattia">
        <Row>Aggiungi la tua malattia, come la chiama il tuo medico, per vedere dove si studia e dove ci si cura in Italia.</Row>
        <Row className="link" onClick={editProfile}>
          <Plus size={20} /> Aggiungi la tua malattia
        </Row>
      </Section>
    );
  }
  const summary = trials.shows(illness) && trials.result && whereStudied(trials.result, illness, region, distanceNamed(profile.distance).limitKm, content.doveSiStudia.europa);
  return (
    <>
      <Section header="Dove si studia" footer="Uno studio clinico è la strada legale per provare una nuova cura. Se fa per te lo decide il tuo medico, con il centro dello studio.">
        {trials.searching ? (
          <Row className="secondary">Cerco nei registri ufficiali…</Row>
        ) : summary ? (
          <>
            <Row>
              <div>
                <div className="headline">{summary.title}</div>
                <div style={{ margin: '4px 0' }}>{summary.detail}</div>
                <div className="footnote secondary">{summary.count}</div>
              </div>
            </Row>
            <Row className="link" onClick={showMap}>
              <MapTrifold size={22} /> Vedi sulla mappa
            </Row>
          </>
        ) : (
          <Row className="secondary">{trials.message ?? '…'}</Row>
        )}
      </Section>
      <Section
        header="Cure autorizzate"
        footer={`Conta i farmaci autorizzati in Europa, da ${list(content.trattamenti.fonti.map((source) => source.nome))}. Quale cura è giusta per te lo decide il tuo medico.`}
      >
        {treatments.map((line) => (
          <Row key={line}>{line}</Row>
        ))}
      </Section>
      <Section header="Dove ci si cura in Italia" footer={`Da ${content.dove.fonte.nome}. Quale centro è giusto per te lo decide il tuo medico.`}>
        {wards.map((line) => (
          <Row key={line}>{line}</Row>
        ))}
      </Section>
    </>
  );
}

/** The medicine's whole road, like a Health detail page. */
export function JourneySheet({ open, onClose, facts, stage, setStage, profile, trials, content, showMap, editProfile, onContact }) {
  const [isMenuShown, setMenuShown] = useState(false);
  useEffect(() => {
    if (open && profile.illness && !trials.shows(profile.illness)) trials.search(profile.illness, profile.english);
  }, [open, profile.illness]); // eslint-disable-line react-hooks/exhaustive-deps

  const step = stages[stage];
  return (
    <Sheet
      open={open}
      onClose={onClose}
      title="La tua cura"
      trailing={
        <div style={{ position: 'relative' }}>
          <button className="glass glass-button circle" aria-label="Demo" onClick={() => setMenuShown((shown) => !shown)}>
            <DotsThree size={24} weight="bold" />
          </button>
          {isMenuShown && (
            <>
              <div style={{ position: 'fixed', inset: 0, zIndex: 39 }} onClick={() => setMenuShown(false)} />
              <div className="menu" style={{ top: 52, right: 0 }}>
                <button disabled={stage >= stages.length - 1} onClick={() => (setStage(stage + 1), setMenuShown(false))}>
                  Mostra la tappa successiva <SkipForward size={18} />
                </button>
                <button onClick={() => (setStage(facts.firstStage), setMenuShown(false))}>
                  Ricomincia <ArrowCounterClockwise size={18} />
                </button>
              </div>
            </>
          )}
        </div>
      }
    >
      <DoctorButton message={treatmentMessage(facts, stage)} onContact={onContact} style={{ right: 20, bottom: 'calc(var(--safe-bottom) + 8px)' }} />
      <div className="list" style={{ paddingBottom: 110 }}>
        <div style={{ padding: '4px 4px 0' }}>
          <div className="subheadline bold secondary" style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            <TestTube size={18} /> {facts.medicine} · Dati di esempio
          </div>
          <div className="large-title" style={{ marginTop: 8 }}>
            {step.title}
          </div>
          <div className="title3 secondary" style={{ marginTop: 8 }}>
            {step.detail}
          </div>
          <div style={{ marginTop: 24 }}>
            <Progress stage={stage} />
          </div>
        </div>

        {facts.days != null && (
          <Section
            header="Tempi di attesa"
            footer={`${facts.timeSentence} Ogni farmaco ha i suoi tempi, quindi nessuno può prevedere il giorno per uno solo. L'attesa tipica è la mediana italiana dell'EFPIA Patients W.A.I.T. Indicator 2025.`}
          >
            <Row>
              Approvazione europea <span className="value">{facts.approval.toLocaleDateString('it-IT', { day: 'numeric', month: 'long', year: 'numeric' })}</span>
            </Row>
            <Row>
              Giorni trascorsi <span className="value">{facts.days}</span>
            </Row>
            <Row>
              Attesa tipica in Italia <span className="value">{facts.usualWait} giorni</span>
            </Row>
          </Section>
        )}

        <Section header="Le tappe ufficiali">
          {stops.map((stop) => (
            <StopRow key={stop.id} stop={stop} status={stopStatus(stop, stage)} />
          ))}
        </Section>

        <Section header="Nel frattempo" footer="Le domande sono pronte per il tuo medico.">
          <Row>Parla con il tuo medico. Conosce la tua storia e sa se ci sono studi clinici aperti o altre strade previste dalla legge.</Row>
          {facts.questions.map((question) => (
            <Row key={question}>
              <Question size={22} className="tint" style={{ flex: 'none' }} /> {question}
            </Row>
          ))}
          <Row className="link" onClick={() => navigator.clipboard?.writeText(facts.questions.map((question) => `• ${question}`).join('\n'))}>
            <Export size={22} /> Condividi le domande
          </Row>
        </Section>

        <IllnessSections profile={profile} trials={trials} content={content} showMap={showMap} editProfile={editProfile} />

        <Section header="La tua malattia" footer={`Resta sul tuo iPhone. Ai registri pubblici degli studi va solo il nome inglese della malattia. ${careAdvice}`}>
          <Row>
            Malattia <span className="value">{profile.illness ?? 'Non aggiunta'}</span>
          </Row>
          <Row>
            Regione <span className="value">{profile.region ?? 'Non condivisa'}</span>
          </Row>
          <Row>
            Spostamenti <span className="value">{distanceNamed(profile.distance).title}</span>
          </Row>
          <Row className="link" onClick={editProfile}>
            <PencilSimple size={20} /> Modifica
          </Row>
        </Section>
      </div>
    </Sheet>
  );
}
