import { useEffect, useState } from 'react';
import { loadJSON, normalize } from '../logic/content.js';
import { journeyFacts } from '../logic/journey.js';
import { AssistantView } from './Assistant.jsx';
import { ContactDoctorSheet } from './Doctor.jsx';
import { Dock } from './Dock.jsx';
import { JourneySheet } from './Journey.jsx';
import { ProtectionView } from './Protection.jsx';
import { ProfileSheet, WelcomeSheet } from './Sheets.jsx';
import { useAssistant, useHeight, useProtection, useTrials } from './state.js';
import { TrialsView } from './Trials.jsx';
import './theme.css';

/**
 * FarmaCure's three tabs over one bottom dock, as in the iPhone app: the assistant above the medicine the person
 * is waiting for, the clinical trial map, and the protection. The simulator around it sets the theme, the sample's
 * step, the profile, the location, and receives the Dynamic Island's Live Activity.
 */
export default function FarmacoApp({ sim }) {
  const [content, setContent] = useState(null);
  const [error, setError] = useState(null);
  useEffect(() => {
    loadJSON('contenuti').then(setContent, setError);
  }, []);
  if (error) return <div className="screen" style={{ padding: 80 }}>I dati dell'app non si sono caricati: {String(error.message)}</div>;
  if (!content) return <div className="screen" data-theme={sim.theme} />;
  return <App content={content} sim={sim} />;
}

function App({ content, sim }) {
  const [tab, setTab] = useState(sim.initialTab ?? 'treatment');
  const [isJourneyShown, setJourneyShown] = useState(false);
  const [isProfileShown, setProfileShown] = useState(false);
  /** The message for the doctor, while its sheet shows. */
  const [doctorMessage, setDoctorMessage] = useState(null);
  const [dockRef, dockHeight] = useHeight();

  const trials = useTrials(content);
  const assistant = useAssistant(content, sim.locate);
  const protection = useProtection(sim.onActivity);
  const facts = journeyFacts(content, sim.stage);
  const { profile } = sim;

  const showMap = (illness) => {
    const isTheirs = normalize(illness) === normalize(profile.illness ?? '');
    if (!trials.shows(illness)) trials.search(illness, isTheirs ? profile.english : null);
    setTab('trials');
  };

  return (
    <div className="screen" data-theme={sim.theme} style={{ '--dock-height': `calc(${dockHeight}px + var(--safe-bottom))` }}>
      <div className={`tab ${tab === 'treatment' ? '' : 'hidden'}`}>
        <AssistantView assistant={assistant} profile={profile} facts={facts} stage={sim.stage} onContact={setDoctorMessage} isSelected={tab === 'treatment'} showMap={showMap} showProtection={() => setTab('protection')} />
      </div>
      <div className={`tab ${tab === 'trials' ? '' : 'hidden'}`}>
        <TrialsView trials={trials} profile={profile} isSelected={tab === 'trials'} content={content} onContact={setDoctorMessage} />
      </div>
      <div className={`tab ${tab === 'protection' ? '' : 'hidden'}`}>
        <ProtectionView protection={protection} />
      </div>

      <Dock dockRef={dockRef} tab={tab} onSelect={setTab} facts={facts} stage={sim.stage} onDetails={() => setJourneyShown(true)} />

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
          setTab('trials');
        }}
        editProfile={() => setProfileShown(true)}
        onContact={setDoctorMessage}
      />
      <ProfileSheet open={isProfileShown} onClose={() => setProfileShown(false)} profile={profile} onSave={sim.setProfile} content={content} />
      <WelcomeSheet open={sim.isWelcomeShown} onClose={() => sim.setWelcomeShown(false)} />
      <ContactDoctorSheet message={doctorMessage} onClose={() => setDoctorMessage(null)} />

    </div>
  );
}
