import { SealCheck, Warning } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { careAdvice } from '../logic/content.js';
import { HalfShield } from '../app/ui.jsx';
import './device.css';

// Apple's iPhone 18 Pro frame, when it's on this Mac (it stays out of the public repo): 1350 × 2760 px at 3×, with the
// screen's 1206 × 2622 px, which is 402 × 874 points, starting 72 px from the left and 69 px from the top.
const frames = import.meta.glob('./frame/*.png', { eager: true, query: '?url', import: 'default' });
const frame = Object.values(frames)[0];

export const deviceSize = { width: 450, height: 920 };
const screen = { left: 24, top: 23, width: 402, height: 874, radius: 62 };

/** The largest size that fits the window, never bigger than the real one. */
function useWindowFit() {
  const fit = () => Math.min(1, (window.innerHeight - 48) / deviceSize.height, (window.innerWidth - 32) / deviceSize.width);
  const [scale, setScale] = useState(fit);
  useEffect(() => {
    const resize = () => setScale(fit());
    window.addEventListener('resize', resize);
    return () => window.removeEventListener('resize', resize);
  }, []);
  return scale;
}

/**
 * The protection's Live Activity in the Dynamic Island, as Lorenzo built it: a quiet shield while it checks,
 * expanding over the page with a warning when a seller isn't on the Ministry of Health's list.
 */
function Island({ activity }) {
  if (!activity) return null;
  const { status, expanded } = activity;
  const style = expanded
    ? { top: 33, left: 33, width: 384, height: 'auto', borderRadius: 44, padding: '16px 22px 18px' }
    : { top: 37, left: status === 'illegal' ? 122 : 132, width: status === 'illegal' ? 206 : 186, height: 36, borderRadius: 18, padding: '0 14px' };
  const symbol =
    status === 'checking' ? (
      <span className="island-spinner" aria-label="Verifico l'elenco del Ministero della Salute" />
    ) : status === 'illegal' ? (
      <Warning size={expanded ? 30 : 19} weight="fill" color="#ff453a" />
    ) : status === 'authorised' ? (
      <SealCheck size={19} weight="fill" color="#30d158" />
    ) : (
      <span style={{ color: '#30d158', display: 'flex' }}>
        <HalfShield size={19} />
      </span>
    );
  return (
    <div className={`island-activity ${expanded ? 'expanded' : ''}`} style={style} aria-live="polite">
      {expanded ? (
        <>
          <div className="island-head">
            {symbol}
            <span>{activity.title}</span>
          </div>
          {activity.seller && <div className="island-seller">{activity.seller}</div>}
          <div className="island-detail">{activity.detail}</div>
          <div className="island-advice">{careAdvice}</div>
        </>
      ) : (
        <span className="island-compact">
          {symbol}
          {status === 'illegal' && <b style={{ marginLeft: 'auto', color: '#ff453a', fontSize: 12 }}>Illegale</b>}
        </span>
      )}
    </div>
  );
}

/** An iPhone 18 Pro around the app: its screen and safe areas, the status bar, the Dynamic Island and the home bar. */
export function Device({ theme = 'light', scale: fixedScale, activity, children }) {
  const windowScale = useWindowFit();
  const scale = fixedScale ?? windowScale;
  const ink = theme === 'dark' ? '#fff' : '#000';
  return (
    <div style={{ width: deviceSize.width * scale, height: deviceSize.height * scale }}>
      <div className="device" style={{ width: deviceSize.width, height: deviceSize.height, transform: `scale(${scale})` }}>
        <div
          className="device-screen"
          style={{ left: screen.left, top: screen.top, width: screen.width, height: screen.height, borderRadius: screen.radius, '--safe-top': '62px', '--safe-bottom': '34px' }}
        >
          {children}
          <div className="status-bar" style={{ color: ink }}>
            <span>9:41</span>
            <span className="status-icons">
              <svg width="18" height="12" viewBox="0 0 18 12" fill={ink} aria-hidden="true">
                <rect x="0" y="8" width="3" height="4" rx="1" />
                <rect x="5" y="5.5" width="3" height="6.5" rx="1" />
                <rect x="10" y="3" width="3" height="9" rx="1" />
                <rect x="15" y="0" width="3" height="12" rx="1" />
              </svg>
              <svg width="16" height="12" viewBox="0 0 16 12" fill={ink} aria-hidden="true">
                <path d="M8 2.6c2.3 0 4.4.9 6 2.4l1.2-1.3A10.4 10.4 0 0 0 8 .8C5.2.8 2.7 1.9.8 3.7L2 5c1.6-1.5 3.7-2.4 6-2.4Zm0 3.5c1.3 0 2.5.5 3.4 1.3l1.2-1.3A6.8 6.8 0 0 0 8 4.3c-1.8 0-3.4.7-4.6 1.8l1.2 1.3c.9-.8 2.1-1.3 3.4-1.3Zm0 3.5c.4 0 .8.2 1.1.4L8 11.2 6.9 10c.3-.2.7-.4 1.1-.4Z" />
              </svg>
              <svg width="27" height="13" viewBox="0 0 27 13" aria-hidden="true">
                <rect x="0.5" y="0.5" width="23" height="12" rx="3.8" fill="none" stroke={ink} strokeOpacity="0.4" />
                <rect x="2" y="2" width="20" height="9" rx="2.5" fill={ink} />
                <path d="M25 4.5v4c.8-.3 1.4-1.1 1.4-2s-.6-1.7-1.4-2Z" fill={ink} fillOpacity="0.45" />
              </svg>
            </span>
          </div>
          <div className="home-indicator" style={{ background: ink }} />
          {!frame && <div className="island" />}
        </div>
        {frame ? <img className="device-frame" src={frame} alt="" draggable="false" /> : <div className="device-frame drawn" />}
        <Island activity={activity} />
      </div>
    </div>
  );
}
