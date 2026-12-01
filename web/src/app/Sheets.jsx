import { ChatsCircle, CheckCircle, MapTrifold, Pill, ShieldCheck } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { route } from '../logic/assistant.js';
import { fromDictionary, illnessName } from '../logic/content.js';
import { regions } from '../logic/geo.js';
import { suggestions as illnessSuggestions } from '../logic/trials.js';
import { distances } from './state.js';
import { Mascot, Row, Section, Sheet } from './ui.jsx';

/** What FarmaCure does, on first launch. */
export function WelcomeSheet({ open, onClose }) {
  const rows = [
    [<Pill size={30} />, 'Segue la tua cura', 'Mostra a che punto è un nuovo farmaco nel suo percorso verso di te, dagli studi al tuo medico.'],
    [<MapTrifold size={30} />, 'Trova gli studi clinici', 'Mostra dove si studia la tua malattia, dai registri ufficiali europei e statunitensi.'],
    [<ChatsCircle size={30} />, 'Risponde da fonti ufficiali', "Chiedi quello che vuoi su una nuova cura. L'ultima parola spetta sempre al tuo medico."],
    [<ShieldCheck size={30} />, 'Ferma i siti illegali', 'Controlla negozi e annunci in qualsiasi app sugli elenchi ufficiali, e ti avvisa prima che compri.'],
  ];
  return (
    <Sheet open={open} onClose={onClose} leading={<span />}>
      <div style={{ padding: '8px 32px 120px', display: 'flex', flexDirection: 'column', gap: 32 }}>
        <div style={{ textAlign: 'center', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 12 }}>
          <Mascot size={84} />
          <div className="large-title">FarmaCure</div>
          <div className="title3 secondary">Segue il farmaco che aspetti e ti avvisa prima che compri da un venditore illegale.</div>
        </div>
        {rows.map(([icon, title, detail]) => (
          <div key={title} style={{ display: 'flex', gap: 16 }}>
            <span className="tint" style={{ width: 40, flex: 'none', display: 'grid', justifyItems: 'center' }}>
              {icon}
            </span>
            <div>
              <div className="headline">{title}</div>
              <div className="secondary">{detail}</div>
            </div>
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 32, right: 32, bottom: 'calc(var(--safe-bottom) + 16px)' }}>
        <button className="prominent full" onClick={onClose}>
          Continua
        </button>
      </div>
    </Sheet>
  );
}

/** The illness, the region and how far the person could travel, like a Health form. Never symptoms or a name. */
export function ProfileSheet({ open, onClose, profile, onSave, content }) {
  const [draft, setDraft] = useState(profile);
  const [text, setText] = useState(profile.illness ?? '');
  const [chosen, setChosen] = useState(null);
  const [found, setFound] = useState([]);
  const [warning, setWarning] = useState(null);

  useEffect(() => {
    if (open) {
      setDraft(profile);
      setText(profile.illness ?? '');
      setChosen(null);
      setWarning(null);
    }
  }, [open]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    let current = true;
    if (chosen?.name === text) setFound([]);
    else illnessSuggestions(text, content).then((names) => current && setFound(names));
    return () => {
      current = false;
    };
  }, [text, chosen, content]);

  const choices = draft.region ? distances : distances.filter((distance) => !distance.limitKm);

  const save = () => {
    const written = text.trim();
    const saved = { ...draft };
    if (!written) {
      saved.illness = null;
      saved.english = null;
    } else {
      const guard = route(written, content).guard;
      if (guard) {
        setWarning(guard.id === 'emergenza' ? 'emergency' : 'notAnIllness');
        return;
      }
      if (chosen?.name === written) {
        saved.illness = chosen.name;
        saved.english = chosen.english;
      } else {
        saved.illness = illnessName(written);
        saved.english = fromDictionary(written, content)?.english ?? null;
      }
    }
    onSave(saved);
    onClose();
  };

  const footer =
    warning === 'emergency'
      ? 'Se è un\'emergenza, chiama subito il 112.'
      : warning === 'notAnIllness'
        ? 'FarmaCure non riconosce una malattia dai sintomi: è compito del tuo medico. Se il medico ti ha detto il nome, scrivilo qui.'
        : 'Scrivila come la chiama il tuo medico. Ai registri pubblici degli studi va solo il suo nome inglese, mai niente su di te.';

  return (
    <Sheet
      open={open}
      onClose={onClose}
      title="La tua malattia"
      trailing={
        <button className="prominent" style={{ minHeight: 44 }} onClick={save}>
          Salva
        </button>
      }
    >
      <div className="list">
        <Section header="La tua malattia" footer={footer}>
          <Row>
            <input className="field" value={text} placeholder="Per esempio, sclerosi multipla" onChange={(event) => (setText(event.target.value), setWarning(null))} />
          </Row>
          {found.map((suggestion) => (
            <Row key={suggestion.name} onClick={() => (setChosen(suggestion), setText(suggestion.name))}>
              <div>
                <div>{suggestion.name}</div>
                {suggestion.synonym && <div className="footnote secondary">Detta anche {suggestion.synonym}</div>}
              </div>
            </Row>
          ))}
        </Section>
        {warning === 'emergency' && (
          <Section>
            <a className="row" href="tel:112" style={{ color: 'var(--red)' }}>
              Chiama il 112
            </a>
          </Section>
        )}
        <Section footer="Per trovare gli studi e i reparti più vicini a te.">
          <Row>
            Regione
            <select
              className="value"
              style={{ border: 0, background: 'none', textAlign: 'right' }}
              value={draft.region ?? ''}
              onChange={(event) => {
                const region = event.target.value || null;
                setDraft((current) => ({ ...current, region, distance: !region && ['within100km', 'within300km'].includes(current.distance) ? 'anywhereInItaly' : current.distance }));
              }}
            >
              <option value="">Preferisco non dirlo</option>
              {regions.map((region) => (
                <option key={region.name}>{region.name}</option>
              ))}
            </select>
          </Row>
        </Section>
        <Section header="Fin dove potresti spostarti?">
          {choices.map((distance) => (
            <Row key={distance.id} onClick={() => setDraft((current) => ({ ...current, distance: distance.id }))}>
              <span style={{ flex: 1 }}>{distance.title}</span>
              {draft.distance === distance.id && <CheckCircle size={22} weight="fill" className="tint" />}
            </Row>
          ))}
        </Section>
      </div>
    </Sheet>
  );
}
