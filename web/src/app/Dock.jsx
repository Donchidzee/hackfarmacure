import { CaretUp, MapTrifold, Pill } from '@phosphor-icons/react';
import { stages, stopNamed } from '../logic/journey.js';
import { HalfShield } from './ui.jsx';

export const tabs = [
  { id: 'treatment', title: 'Assistente', icon: <Pill size={26} weight="fill" /> },
  { id: 'trials', title: 'Studi clinici', icon: <MapTrifold size={26} weight="fill" /> },
  { id: 'protection', title: 'Protezione', icon: <HalfShield size={25} /> },
];

/** The tabs as one glass capsule of symbols, like the switcher at the bottom of a fitness summary. */
export function TabBar({ tab, onSelect }) {
  const index = tabs.findIndex((candidate) => candidate.id === tab);
  return (
    <div className="tabbar glass" role="tablist">
      <span className="tabbar-pill" style={{ width: 'calc((100% - 10px) / 3)', left: `calc(5px + ${index} * (100% - 10px) / 3)` }} />
      {tabs.map((candidate) => (
        <button key={candidate.id} role="tab" aria-selected={candidate.id === tab} aria-label={candidate.title} onClick={() => onSelect(candidate.id)}>
          {candidate.icon}
        </button>
      ))}
    </div>
  );
}

/** The medicine the person is waiting for, like a fitness summary: one big number, what it counts, and three facts. */
export function JourneySummary({ facts, stage, onDetails }) {
  const current = stopNamed(stages[stage].current);
  const approval = facts.isApproved ? facts.approval.toLocaleDateString('it-IT', { day: 'numeric', month: 'short' }) : 'Non ancora';
  return (
    <div className="summary">
      <div className="summary-top">
        <div>
          <div className="hero">{facts.days ?? stages[stage].short}</div>
          <div className="headline" style={{ marginTop: 4 }}>
            {facts.days == null ? facts.medicine : `Giorni di attesa • ${facts.medicine}`}
          </div>
        </div>
        <button className="glass glass-button large" onClick={onDetails}>
          <CaretUp size={18} weight="bold" /> Dettagli
        </button>
      </div>
      <div className="facts">
        <Fact value={current.short} label="Tappa attuale" />
        <Fact value={facts.usualWait} unit="giorni" label="Attesa tipica" />
        <Fact value={approval} label="Ok europeo" />
      </div>
    </div>
  );
}

function Fact({ value, unit, label }) {
  return (
    <div>
      <div>
        <span className="fact-value">{value}</span>
        {unit && <span className="fact-unit">{unit}</span>}
      </div>
      <div className="subheadline secondary">{label}</div>
    </div>
  );
}

/** On the treatment tab, the medicine sits above the tabs on one card; elsewhere only the tabs stay, in glass. */
export function Dock({ dockRef, tab, onSelect, facts, stage, onDetails }) {
  const showsSummary = tab === 'treatment';
  return (
    <div className="dock" ref={dockRef}>
      <div className="dock-card" style={{ opacity: showsSummary ? 1 : 0 }} />
      <div className="dock-summary" style={{ maxHeight: showsSummary ? 260 : 0, opacity: showsSummary ? 1 : 0 }} aria-hidden={!showsSummary}>
        <JourneySummary facts={facts} stage={stage} onDetails={onDetails} />
      </div>
      <TabBar tab={tab} onSelect={onSelect} />
    </div>
  );
}
