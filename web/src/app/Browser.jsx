import { ArrowClockwise, CaretLeft, LockSimple, PaperPlaneTilt, Prohibit, Warning, X } from '@phosphor-icons/react';
import { careAdvice, base } from '../logic/content.js';

// The browser as Lorenzo built it on the iPhone: nothing shows while the person browses, until a seller isn't on the
// Ministry of Health's list. The pages are the made-up sites in ios/demo.

const verdicts = {
  authorised: { title: 'Venditore autorizzato', explanation: "Questo venditore è nell'elenco del Ministero della Salute." },
  unlistedSeller: { title: 'Venditore illegale', explanation: "Questo venditore non è nell'elenco del Ministero della Salute, quindi non può vendere farmaci in Italia." },
  illegalSale: { title: 'Vendita illegale in Italia', explanation: 'Questo farmaco richiede la ricetta, quindi nessuno può venderlo online in Italia.' },
};

/** What each made-up page is, as the protection judges it: the address it shows, and its verdict. */
export const demoPages = {
  '/demo/index.html': { address: 'prove.example' },
  '/demo/farmacia.html': { address: 'farmaciaesempio.example', seller: 'farmaciaesempio.example', kind: 'authorised' },
  '/demo/annuncio.html': { address: 'feed.example', seller: 'benessere.express', kind: 'unlistedSeller' },
  '/demo/negozio.html': { address: 'pillole-veloci.example', seller: 'pillole-veloci.example', kind: 'illegalSale' },
  '/demo/shop/index.html': { address: 'farmaexpress24.example', seller: 'farmaexpress24.example', kind: 'illegalSale', blocked: true },
};

/** The demo page for a path, wherever the site is published («/beautiful-hack/demo/…» on GitHub Pages). */
export const pageFor = (fullPath) => {
  const path = fullPath.startsWith(base) ? `/${fullPath.slice(base.length)}` : fullPath;
  return demoPages[path.endsWith('/') ? `${path}index.html` : path] ?? { address: 'prove.example' };
};

export function verdictFor(page) {
  if (!page.kind) return null;
  return { kind: page.kind, seller: page.seller, ...verdicts[page.kind], isIllegal: page.kind !== 'authorised' };
}

/** Safari's address bar at the bottom, in glass, like iOS 26. */
export function SafariBar({ address, onClose, onBack, onReload }) {
  return (
    <div className="safari-bar">
      {onClose && (
        <button className="glass glass-button circle" onClick={onClose} aria-label="Chiudi">
          <X size={20} weight="bold" />
        </button>
      )}
      <button className="glass glass-button circle" onClick={onBack} aria-label="Indietro">
        <CaretLeft size={20} weight="bold" />
      </button>
      <div className="glass safari-address">
        <LockSimple size={14} weight="fill" className="secondary" /> {address}
      </div>
      <button className="glass glass-button circle" onClick={onReload} aria-label="Ricarica">
        <ArrowClockwise size={20} weight="bold" />
      </button>
    </div>
  );
}

/**
 * The warning, over the whole screen in frosted glass: the page shows through, blurred, so it's clear where it came
 * from. Calm, but clear about who sells, what's wrong, and what to do.
 */
export function IllegalAlert({ verdict, onClose, reported }) {
  const Button = onClose ? 'button' : 'span';
  return (
    <div className="illegal-alert" role="alertdialog" aria-modal="true" aria-label={verdict.title}>
      <div className="illegal-alert-body">
        <span className="illegal-alert-icon">
          <Warning size={46} weight="fill" />
        </span>
        <div className="title1">{verdict.title}</div>
        {verdict.seller && <div className="headline secondary">{verdict.seller}</div>}
        <div className="body">{verdict.explanation}</div>
        {reported && (
          <div className="glass illegal-alert-sent">
            <PaperPlaneTilt size={16} weight="fill" /> Segnalato all'AIFA per te
          </div>
        )}
      </div>
      <div className="illegal-alert-actions">
        <Button className="prominent full red" onClick={onClose}>
          Torna indietro
        </Button>
        <div className="footnote secondary">{careAdvice}</div>
      </div>
    </div>
  );
}

/** Safari's page for a site the content filter blocks: the system's words, and the filter's one button. */
export function BlockedPage({ address }) {
  return (
    <div className="blocked-page">
      <Prohibit size={64} weight="light" className="secondary" />
      <div className="title2">Sito con restrizioni</div>
      <div className="secondary" style={{ textAlign: 'center' }}>
        Non puoi visitare questa pagina su “{address}” perché è soggetta a restrizioni.
      </div>
      <a className="bordered" style={{ textAlign: 'center', justifyContent: 'center', padding: '10px 18px', borderRadius: 18 }} href="https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm" target="_blank" rel="noreferrer">
        Non è nell'elenco del Ministero della Salute: verifica
      </a>
    </div>
  );
}
