import { PaperPlaneTilt, Phone, Stethoscope } from '@phosphor-icons/react';
import { useState } from 'react';
import { careAdvice } from '../logic/content.js';
import { Row, Section, Sheet } from './ui.jsx';

// The doctor has the last word: a floating button on the treatment, the assistant and the clinical trials prepares a
// message for them, in Italian, from what the person is looking at. It asks to talk, never for a diagnosis or a medicine.

const italianStages = [
  'è ancora negli studi clinici',
  'è in valutazione in Europa',
  "l'Europa l'ha approvata e ora è in valutazione AIFA",
  'è disponibile in Italia',
];

export function treatmentMessage(facts, stage, lastQuestion) {
  return [
    'Buongiorno dottore,',
    `sto seguendo una cura nuova, ${facts.medicine}: ${italianStages[stage]}.`,
    ...(lastQuestion ? [`Ho chiesto anche: «${lastQuestion}».`] : []),
    'Vorrei parlarne alla prossima visita:',
    ...facts.questions.map((question) => `• ${question}`),
    'Grazie.',
  ].join('\n');
}

export function trialsMessage(illness, result) {
  if (!illness) return 'Buongiorno dottore,\nvorrei sapere se ci sono studi clinici aperti per la mia malattia. Possiamo parlarne alla prossima visita?\nGrazie.';
  if (!result?.studies) return `Buongiorno dottore,\nvorrei sapere se ci sono studi clinici aperti su «${illness}». Possiamo parlarne alla prossima visita?\nGrazie.`;
  return [
    'Buongiorno dottore,',
    `nei registri pubblici degli studi clinici (CTIS e ClinicalTrials.gov) ho trovato ${result.studies} studi aperti su «${illness}», ${result.studiesInItaly} in Italia.`,
    'Possiamo parlarne alla prossima visita? So che se uno studio fa per me lo decide lei.',
    'Grazie.',
  ].join('\n');
}

/** Floats over the screens where a doctor has the last word. */
export function DoctorButton({ message, onContact, style }) {
  return (
    <button className="glass glass-button large doctor-button" style={style} onClick={() => onContact(message)} aria-label="Contatta il medico">
      <Stethoscope size={20} weight="bold" /> Contatta il medico
    </button>
  );
}

/** A ready message for the doctor, sent through the app the person picks, and 112 for an emergency. */
export function ContactDoctorSheet({ message, onClose }) {
  const [sent, setSent] = useState(false);
  const send = async () => {
    if (navigator.share) await navigator.share({ text: message }).catch(() => {});
    else await navigator.clipboard?.writeText(message);
    setSent(true);
  };
  return (
    <Sheet open={!!message} onClose={() => (setSent(false), onClose())} title="Contatta il medico" size="medium">
      <div className="list">
        <Section>
          <Row>
            <Stethoscope size={24} className="tint" style={{ flex: 'none' }} />
            <span>Il tuo medico conosce la tua storia e decide cosa è giusto per te. Mandagli quello che hai trovato, pronto da leggere.</span>
          </Row>
        </Section>
        <Section header="Il tuo messaggio" footer="Per il tuo medico. Non parte nulla finché non scegli dove inviarlo.">
          <Row>
            <span className="subheadline" style={{ whiteSpace: 'pre-line', userSelect: 'text' }}>
              {message}
            </span>
          </Row>
          <Row className="link" onClick={send}>
            <PaperPlaneTilt size={22} weight="fill" /> {sent ? 'Messaggio pronto' : 'Invia al medico'}
          </Row>
        </Section>
        <Section footer={careAdvice}>
          <a className="row" href="tel:112" style={{ color: 'var(--red)' }}>
            <Phone size={22} weight="fill" /> Emergenza: chiama il 112
          </a>
        </Section>
      </div>
    </Sheet>
  );
}
