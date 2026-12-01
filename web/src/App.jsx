import { useEffect, useState } from 'react';
import FarmacoApp from './app/FarmacoApp.jsx';
import { Device } from './sim/Device.jsx';
import SitoDesktop from './site/SitoDesktop.jsx';

const emptyProfile = { illness: null, english: null, region: null, distance: 'within300km' };

const stored = (key, fallback) => {
  try {
    return JSON.parse(localStorage.getItem(key)) ?? fallback;
  } catch {
    return fallback;
  }
};
const store = (key, value) => {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // Private windows: the app still works, it just forgets.
  }
};

/** Always light, whatever the Mac is set to. The app's dark colours stay in theme.css for later. */
const theme = 'light';

/** Use My Location: the browser's own location, which stays in the browser. */
const locate = () =>
  new Promise((resolve) => {
    if (!navigator.geolocation) return resolve(null);
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => resolve({ latitude: coords.latitude, longitude: coords.longitude }),
      () => resolve(null),
      { timeout: 10000 },
    );
  });

/** FarmaCure on an iPhone 18 Pro. Everything else is set inside the app, as on the iPhone. */
/** A computer-sized window: the website. Follows the window as it's resized. */
function useIsComputer() {
  const query = '(min-width: 1024px)';
  const [matches, setMatches] = useState(() => window.matchMedia(query).matches);
  useEffect(() => {
    const list = window.matchMedia(query);
    const change = () => setMatches(list.matches);
    list.addEventListener('change', change);
    return () => list.removeEventListener('change', change);
  }, []);
  return matches;
}

export default function App() {
  const isComputer = useIsComputer();
  const [stage, setStage] = useState(2);
  const [profile, setProfileState] = useState(() => stored('farmacosicuro.profile', emptyProfile));
  // «?embed»: shown inside the story's ending, so no welcome sheet over it.
  const [isWelcomeShown, setWelcomeShownState] = useState(() => !stored('farmacosicuro.welcomeSeen', false) && !new URLSearchParams(window.location.search).has('embed'));
  /** The protection's Live Activity in the Dynamic Island, set by the app. */
  const [activity, setActivity] = useState(null);

  const sim = {
    theme,
    stage,
    setStage,
    profile,
    setProfile: (value) => {
      setProfileState(value);
      store('farmacosicuro.profile', value);
    },
    locate,
    isWelcomeShown,
    setWelcomeShown: (shown) => {
      setWelcomeShownState(shown);
      if (!shown) store('farmacosicuro.welcomeSeen', true);
    },
    onActivity: setActivity,
  };

  // Computers get the website (top bar, pages, footer, the app's views as panels); phones get the web app, full screen.
  // «?frame» shows the iPhone 18 Pro, for demos; «?app» forces the phone web app on a computer.
  const query = new URLSearchParams(window.location.search);
  if (!query.has('frame') && !query.has('app') && isComputer) return <SitoDesktop sim={sim} />;
  if (!query.has('frame')) {
    return (
      <div className="public" style={{ '--safe-top': 'max(12px, env(safe-area-inset-top))', '--safe-bottom': 'max(10px, env(safe-area-inset-bottom))' }}>
        <div className="public-screen">
          <FarmacoApp sim={sim} />
        </div>
      </div>
    );
  }
  return (
    <div className="shell">
      <Device theme={theme} activity={activity}>
        <FarmacoApp sim={sim} />
      </Device>
    </div>
  );
}
