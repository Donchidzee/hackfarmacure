import { X } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';

/** SF Symbols' shield.lefthalf.filled, which the icon set doesn't have. */
export function HalfShield({ size = 24 }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <defs>
        <clipPath id="left-half">
          <rect x="0" y="0" width="12" height="24" />
        </clipPath>
      </defs>
      <path d="M12 2.2 4.4 5.1c-.5.2-.8.6-.8 1.1v5.3c0 4.7 3.2 8.9 8 10.4 4.8-1.5 8-5.7 8-10.4V6.2c0-.5-.3-.9-.8-1.1L12 2.2Z" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
      <path d="M12 2.2 4.4 5.1c-.5.2-.8.6-.8 1.1v5.3c0 4.7 3.2 8.9 8 10.4Z" fill="currentColor" clipPath="url(#left-half)" />
    </svg>
  );
}

/** A sheet from the bottom, like iOS: large or medium, with a close button and a title. */
export function Sheet({ open, onClose, title, size = 'large', leading, trailing, children }) {
  const [mounted, setMounted] = useState(open);
  const [shown, setShown] = useState(false);
  useEffect(() => {
    if (open) {
      setMounted(true);
      const frame = requestAnimationFrame(() => requestAnimationFrame(() => setShown(true)));
      return () => cancelAnimationFrame(frame);
    }
    setShown(false);
    const timer = setTimeout(() => setMounted(false), 420);
    return () => clearTimeout(timer);
  }, [open]);
  if (!mounted) return null;
  return (
    <>
      <div className={`sheet-backdrop ${shown ? 'open' : ''}`} onClick={onClose} />
      <div className={`sheet ${size} ${shown ? 'open' : ''}`} role="dialog" aria-label={title}>
        <div className="sheet-bar">
          {leading ?? (
            <button className="glass glass-button circle" onClick={onClose} aria-label="Chiudi">
              <X size={20} weight="bold" />
            </button>
          )}
          {title && <div className="sheet-title">{title}</div>}
          {trailing ?? <span style={{ width: 44 }} />}
        </div>
        <div className="sheet-content">{children}</div>
      </div>
    </>
  );
}

export function Section({ header, footer, children, plain }) {
  return (
    <div className="section">
      {header && <div className="section-header">{header}</div>}
      <div className={plain ? '' : 'rows'}>{children}</div>
      {footer && <div className="section-footer">{footer}</div>}
    </div>
  );
}

export function Row({ children, onClick, className = '', ...rest }) {
  const Element = onClick ? 'button' : 'div';
  return (
    <Element className={`row ${className}`} onClick={onClick} {...rest}>
      {children}
    </Element>
  );
}

export function Toggle({ on, onChange, label }) {
  return <button className={`toggle ${on ? 'on' : ''}`} role="switch" aria-checked={on} aria-label={label} onClick={() => onChange(!on)} />;
}

let mascots = 0;

/**
 * FarmaCure's mascot: two pill eyes, and a comet that circles the face. It blinks now and then; the comet turns
 * slowly, faster while the assistant thinks, and holds still where nothing should move. «tile» draws it as the app
 * icon, on its pale square.
 */
export function Mascot({ size, thinking = false, still = false, tile = false }) {
  const [id] = useState(() => `mascot${++mascots}`);
  const ink = '#2c7a5e';
  const eye = (x) => (
    <g key={x}>
      <rect x={x} y="47" width="10" height="21" rx="5" fill="#ffffff" stroke={ink} strokeWidth="2.6" />
      <path d={`M${x} 57.5 V52 a5 5 0 0 1 10 0 V57.5 Z`} fill={ink} />
    </g>
  );
  return (
    <svg className={`mascot ${thinking ? 'thinking' : ''} ${still ? 'still' : ''}`} width={size} height={size} viewBox="0 0 100 100" aria-hidden="true">
      <defs>
        <radialGradient id={`${id}-face`} cx="50%" cy="46%" r="62%">
          <stop offset="0" stopColor="#ffffff" />
          <stop offset="1" stopColor="#d5e9ee" />
        </radialGradient>
        <linearGradient id={`${id}-trail`} x1="0" y1="0" x2="1" y2="0.6">
          <stop offset="0" stopColor="#5fd3bd" stopOpacity="0" />
          <stop offset="0.65" stopColor="#5fd3bd" stopOpacity="0.75" />
          <stop offset="1" stopColor="#efc15e" />
        </linearGradient>
        <radialGradient id={`${id}-head`}>
          <stop offset="0" stopColor="#ffffff" />
          <stop offset="0.35" stopColor="#9af2dd" />
          <stop offset="1" stopColor="#5fd3bd" stopOpacity="0" />
        </radialGradient>
      </defs>
      {tile ? <rect width="100" height="100" fill={`url(#${id}-face)`} /> : <circle cx="50" cy="50" r="50" fill={`url(#${id}-face)`} />}
      <g className="mascot-comet">
        <path d="M33.5 28.4 A33 33 0 0 1 82.9 54.1" fill="none" stroke={`url(#${id}-trail)`} strokeWidth="2.6" strokeLinecap="round" />
        <circle cx="82.9" cy="54.1" r="7.5" fill={`url(#${id}-head)`} />
      </g>
      <g className="mascot-eyes">{[35, 55].map(eye)}</g>
    </svg>
  );
}

/** The assistant's face is the mascot. */
export function Orb(props) {
  return <Mascot {...props} />;
}
