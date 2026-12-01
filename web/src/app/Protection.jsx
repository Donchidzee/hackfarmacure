import { AppWindow, Bank, CheckCircle, DeviceMobile, Globe, Hourglass, MagnifyingGlass, PaperPlaneTilt, SealCheck, ShieldCheck, Warning, WarningCircle, XCircle } from '@phosphor-icons/react';
import { useRef, useState } from 'react';
import { BlockedPage, IllegalAlert, SafariBar, pageFor, verdictFor } from './Browser.jsx';
import { careAdvice, site } from '../logic/content.js';
import { Row, Section, Sheet } from './ui.jsx';

// The protection as on the iPhone, after Lorenzo's live blocking. The web can't read the screen: Turn On plays its
// states, and Browse Safely opens the made-up sites in ios/demo.

const states = {
  off: { title: 'Non protetto', detail: 'Attiva la protezione per controllare negozi e annunci in ogni app, prima di comprare.', tint: 'var(--label2)' },
  on: { title: 'Protezione attiva', detail: "Controllo negozi e annunci mentre navighi. Ti avviso solo se un venditore non è nell'elenco del Ministero della Salute.", tint: 'var(--blue)' },
};

/** The threats flagged so far, in an arc that fills as the protection gets ready, like Health's Readiness. */
function Gauge({ threats, progress, tint, isActive }) {
  const size = 260;
  const lineWidth = 30;
  const radius = size / 2 - lineWidth / 2;
  const sweep = 240;
  const start = 90 + (360 - sweep) / 2;
  const point = (fraction) => {
    const angle = ((start + sweep * fraction) * Math.PI) / 180;
    return [size / 2 + radius * Math.cos(angle), size / 2 + radius * Math.sin(angle)];
  };
  const arc = (to) => {
    const [x1, y1] = point(0);
    const [x2, y2] = point(to);
    return `M ${x1} ${y1} A ${radius} ${radius} 0 ${sweep * to > 180 ? 1 : 0} 1 ${x2} ${y2}`;
  };
  const [dotX, dotY] = point(progress);
  return (
    <div style={{ position: 'relative', width: size, height: size, marginBottom: -size * 0.18 }}>
      <svg width={size} height={size} aria-hidden="true">
        <path d={arc(1)} fill="none" stroke="var(--fill3)" strokeWidth={lineWidth} strokeLinecap="round" />
        {progress > 0 && (
          <>
            <path d={arc(progress)} fill="none" stroke={tint} strokeOpacity="0.25" strokeWidth={lineWidth} strokeLinecap="round" style={{ transition: 'all 1.2s' }} />
            {isActive && <circle cx={dotX} cy={dotY} r={lineWidth * 0.8} fill={tint} opacity="0.15" />}
            <circle cx={dotX} cy={dotY} r={lineWidth * 0.4} fill={tint} />
          </>
        )}
      </svg>
      <div style={{ position: 'absolute', inset: 0, display: 'grid', placeContent: 'center', textAlign: 'center' }}>
        <div style={{ font: '600 64px/1 var(--rounded)', color: tint }}>{threats}</div>
        <div className="subheadline secondary">Minacce segnalate</div>
      </div>
    </div>
  );
}

function Requirements({ met }) {
  const items = [
    ['Lettura dello schermo', <DeviceMobile size={20} />],
    ['Attività Live', <AppWindow size={20} weight="fill" />],
    ['Tempo di utilizzo', <Hourglass size={20} />],
  ];
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 16 }}>
      {items.map(([title, icon], index) => (
        <div key={title} style={{ display: 'flex', alignItems: 'center', gap: 16 }} aria-label={`${title}: ${met ? 'attivo' : 'non attivo'}`}>
          {index > 0 && <span style={{ width: 1, height: 20, background: 'var(--separator)' }} />}
          <span style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            <span className="secondary">{icon}</span>
            {met ? <CheckCircle size={20} weight="fill" className="tint" /> : <WarningCircle size={20} weight="fill" style={{ color: 'var(--orange)' }} />}
          </span>
        </div>
      ))}
    </div>
  );
}

const articles = [
  {
    title: 'Come riconoscere una farmacia online illegale',
    summary: 'I controlli che chiunque può fare prima di comprare un farmaco online.',
    icon: <MagnifyingGlass size={72} weight="bold" />,
    colors: ['#00c8b3', '#34c759'],
    sections: [
      ['', "Comprare un farmaco online è facile, ma comprarlo in sicurezza richiede un'occhiata in più. In Italia il 69% delle persone intervistate ha comprato un farmaco online, ma solo il 43% degli annunci illegali viene riconosciuto."],
      ['Cerca il logo europeo', "Ogni farmacia autorizzata a vendere online in Italia mostra il logo comune europeo con la bandiera italiana. Toccalo: deve aprire la pagina del Ministero della Salute con il nome di quel venditore. Se apre altro, o niente, non comprare."],
      ['Niente farmaci con ricetta online', "In Italia i siti possono vendere solo farmaci senza obbligo di ricetta. Se un sito offre un farmaco con ricetta è illegale, per quanto sembri professionale."],
      ['Chiedi a una persona', "Se qualcosa non ti convince, chiedi al farmacista o al medico: sapranno dirti come avere ciò che ti serve, in sicurezza. In emergenza chiama il 112."],
    ],
  },
  {
    title: 'Come FarmaCure legge lo schermo',
    summary: "Cosa guarda, quando, e perché niente lascia il tuo iPhone.",
    icon: <DeviceMobile size={72} weight="bold" />,
    colors: ['#00c0e8', '#0088ff'],
    sections: [
      ['', "Con la protezione attiva, FarmaCure guarda lo schermo come lo guardi tu, così riconosce un'offerta di farmaci in ogni app: un browser, un social, una chat."],
      ['Cosa guarda', "Circa ogni secondo e mezzo FarmaCure legge le parole sullo schermo. Non tiene l'immagine: ognuna sparisce appena letta."],
      ['Come disattivarla', "Tocca Disattiva la protezione, oppure l'indicatore rosso in alto e interrompi la trasmissione. FarmaCure smette subito di leggere."],
    ],
  },
  {
    title: 'Da dove vengono gli elenchi ufficiali',
    summary: 'I dati pubblici dietro ogni verdetto, e quanto sono aggiornati.',
    icon: <Bank size={72} weight="bold" />,
    colors: ['#ffcc00', '#ff8d28'],
    sections: [
      ['', "FarmaCure non tira a indovinare. Ogni verdetto viene dagli elenchi pubblicati dalle autorità italiane, e l'app li porta con sé, così i controlli funzionano anche senza connessione."],
      ["I farmaci dall'AIFA", "L'AIFA, l'Agenzia Italiana del Farmaco, pubblica ogni confezione autorizzata e se serve la ricetta. FarmaCure contiene 10.513 farmaci e 3.184 principi attivi."],
      ['I venditori dal Ministero della Salute', "Il Ministero della Salute tiene l'elenco delle farmacie e degli esercizi autorizzati a vendere farmaci online."],
    ],
  },
  {
    title: 'Come nasce un verdetto',
    summary: 'Le regole semplici che distinguono un venditore legale da uno illegale.',
    icon: <ShieldCheck size={72} weight="bold" />,
    colors: ['#cb30e0', '#ff2d55'],
    sections: [
      ['Serve la ricetta?', 'Se una pagina vende un farmaco che richiede la ricetta, il verdetto è Vendita illegale in Italia, su qualsiasi sito.'],
      ["Il venditore è nell'elenco?", "Se il sito, la pagina o l'account è nell'elenco del Ministero della Salute, il verdetto è Venditore autorizzato. Altrimenti è un Venditore illegale."],
      ["L'ultima parola è di una persona", 'FarmaCure ti dice cosa dicono gli elenchi ufficiali, e non dà mai consigli medici. Se hai dubbi, chiedi al farmacista o al medico. In emergenza chiama il 112.'],
    ],
  },
];

const time = (date) => date.toLocaleTimeString('it-IT', { hour: '2-digit', minute: '2-digit' });

export function ProtectionView({ protection }) {
  const [article, setArticle] = useState(null);
  const [threat, setThreat] = useState(null);
  const [isBrowsing, setBrowsing] = useState(false);
  const state = states[protection.isActive ? 'on' : 'off'];
  const today = protection.threats.filter((item) => item.date.toDateString() === new Date().toDateString()).length;
  return (
    <>
      <div className="chips-bar">
        <div className="chips">
          <SummaryChip icon={<Warning size={26} weight="fill" style={{ color: 'var(--orange)' }} />} title="Minacce oggi" value={today} />
          <SummaryChip icon={<SealCheck size={26} weight="fill" className="tint" />} title="Elenchi ufficiali" value="AIFA e Ministero" onClick={() => setArticle(articles[2])} />
          <SummaryChip icon={<PaperPlaneTilt size={26} weight="fill" style={{ color: '#5856d6' }} />} title="Inviate all'AIFA" value={protection.reportsSent} />
          <SummaryChip icon={<Globe size={26} weight="fill" style={{ color: 'var(--green)' }} />} title="Naviga sicuro" value="Apri" onClick={() => setBrowsing(true)} />
        </div>
      </div>
      <div className="protection">
        <div className="list">
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 20, paddingTop: 8 }}>
            <Gauge threats={protection.flagged} progress={protection.isActive ? 1 : 0} tint={state.tint} isActive={protection.isActive} />
            <Requirements met={protection.isActive} />
          </div>
          <div style={{ padding: '28px 4px 24px' }}>
            <div className="title1">{state.title}</div>
            <div className="secondary" style={{ marginTop: 6 }}>
              {state.detail}
            </div>
          </div>
          <button className="prominent full" onClick={() => protection.setActive(!protection.isActive)}>
            {protection.isActive ? 'Disattiva la protezione' : 'Attiva la protezione'}
          </button>


          <Section header="Minacce recenti">
            {protection.threats.length === 0 ? (
              <Row>
                <ShieldCheck size={24} weight="fill" style={{ color: 'var(--green)' }} /> Ancora nessuna minaccia segnalata
              </Row>
            ) : (
              protection.threats.slice(0, 3).map((item) => (
                <Row key={item.id} onClick={() => setThreat(item)}>
                  <span style={{ width: 34, height: 34, borderRadius: 9, display: 'grid', placeItems: 'center', background: 'linear-gradient(var(--red), #e0262b)', color: '#fff', flex: 'none' }}>
                    <XCircle size={20} weight="fill" />
                  </span>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div className="headline">{item.shortTitle}</div>
                    <div className="subheadline secondary" style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                      {item.seller ?? 'Annuncio sullo schermo'}
                    </div>
                  </div>
                  <span className="subheadline secondary">{time(item.date)}</span>
                </Row>
              ))
            )}
          </Section>

          <Section header="Articoli" plain>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              {articles.map((item) => (
                <button key={item.title} onClick={() => setArticle(item)} style={{ borderRadius: 24, overflow: 'hidden', background: 'var(--grouped2)', textAlign: 'left' }}>
                  <div className="article-art" style={{ background: `linear-gradient(135deg, ${item.colors[0]}, ${item.colors[1]})` }}>
                    {item.icon}
                  </div>
                  <div style={{ padding: 16 }}>
                    <div className="title3 bold">{item.title}</div>
                    <div className="secondary">{item.summary}</div>
                  </div>
                </button>
              ))}
            </div>
          </Section>
        </div>
      </div>

      <Sheet open={!!article} onClose={() => setArticle(null)} title={article?.title}>
        {article && (
          <div>
            <div className="article-art" style={{ height: 220, background: `linear-gradient(135deg, ${article.colors[0]}, ${article.colors[1]})` }}>
              {article.icon}
            </div>
            <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 20 }}>
              <div className="large-title">{article.title}</div>
              {article.sections.map(([heading, text]) => (
                <div key={heading + text}>
                  {heading && <div className="title2" style={{ marginBottom: 8 }}>{heading}</div>}
                  <div>{text}</div>
                </div>
              ))}
            </div>
          </div>
        )}
      </Sheet>

      {isBrowsing && <Browser protection={protection} onClose={() => setBrowsing(false)} />}

      <Sheet open={!!threat} onClose={() => setThreat(null)} size="medium">
        {threat && (
          <div className="list">
            <div style={{ padding: '0 4px' }}>
              <div className="headline" style={{ color: 'var(--red)', display: 'flex', gap: 6, alignItems: 'center' }}>
                <XCircle size={20} weight="fill" /> Illegale
              </div>
              <div className="large-title">{threat.title}</div>
              <div className="title3 secondary">{threat.detail}</div>
            </div>
            <Section footer={careAdvice}>
              <Row>
                Venditore <span className="value">{threat.seller ?? 'Non indicato'}</span>
              </Row>
              <Row>
                Quando <span className="value">{time(threat.date)}</span>
              </Row>
            </Section>
          </div>
        )}
      </Sheet>
    </>
  );
}

function SummaryChip({ icon, title, value, onClick }) {
  return (
    <button className="summary-chip" onClick={onClick} disabled={!onClick} style={{ cursor: onClick ? 'pointer' : 'default' }}>
      {icon}
      <div className="subheadline">
        <div className="secondary">{title}</div>
        <div className="bold">{value}</div>
      </div>
    </button>
  );
}

/** Browse Safely: Lorenzo's browser with FarmaCure built in, on the made-up sites. */
function Browser({ protection, onClose }) {
  const frame = useRef(null);
  const [page, setPage] = useState(pageFor('/demo/index.html'));
  const [warning, setWarning] = useState(null);
  const loaded = () => {
    const next = pageFor(frame.current?.contentWindow?.location.pathname ?? '');
    setPage(next);
    const verdict = verdictFor(next);
    setWarning(verdict?.isIllegal ? verdict : null);
    protection.check(verdict, { inBrowser: true });
  };
  return (
    <div className="browser">
      <div className="browser-page">
        <iframe ref={frame} className="demo-frame" src={site('/demo/index.html')} title="Naviga sicuro" onLoad={loaded} />
        {page.blocked && <BlockedPage address={page.address} />}
      </div>
      {warning && !page.blocked && <IllegalAlert verdict={warning} onClose={() => setWarning(null)} reported />}
      <SafariBar
        address={page.address}
        onClose={onClose}
        onBack={() => frame.current?.contentWindow?.history.back()}
        onReload={() => frame.current?.contentWindow?.location.reload()}
      />
    </div>
  );
}
