# FarmaCure on the Web
Two pages on one iPhone 18 Pro, in the app's style:
- **The app**, at http://localhost:5173: the three tabs in the browser, to try design changes before bringing them to SwiftUI
- **The story**, at http://localhost:5173/story/: a video-style walkthrough on Lorenzo's player, with the real scene on our phone and what FarmaCure does beside it. First the app (the medicine's wait, the assistant, the trial map, buying online), then the protection (an authorized pharmacy, a social ad, an illegal shop, AIFA). `?step=18&lang=en` opens one step, paused, for stills

```sh
cd web
npm install
npm run dev
```

| Folder | Contents |
|--------|----------|
| `src/app/` | The app inside the phone: `Dock.jsx` (the medicine's card and the tabs), `Assistant.jsx`, `Trials.jsx`, `Journey.jsx` (Details), `Protection.jsx`, `Sheets.jsx` (welcome and illness form), `theme.css` (iOS colours, type and glass) |
| `src/logic/` | The app's rules in JavaScript: the assistant's routing and answers, the trial search, the sample medicine's road |
| `src/story/` | The story's phone: each step becomes what the person sees, the app with real answers and registries, then Safari, the Dynamic Island and the blocked page |
| `story/` | The player, its chapters and what FarmaCure does at each step, in Italian and English |
| `src/sim/` | The iPhone 18 Pro around the app. Apple's frame image goes in `src/sim/frame/`, which stays out of git; without it a drawn bezel is used |

Always light. The sample medicine's step is in Details → ⋯, the illness in Details → Edit, and Browse Safely on the Protection tab, as in the iPhone app.

- **Same data as the app**: the dev server serves `ios/FarmacoSicuro/Content/Data/`, so both read one copy
- **Same registries**: CTIS and ClinicalTrials.gov through the dev server's proxy, with the illness's English name only
- **Made-up sites**: the dev server serves `ios/demo`, so Browse Safely and the story open the same pages as the iPhone
- **Simulated**: the protection can't read a screen on the web, so Turn On plays its states and Browse Safely judges the made-up sites; the assistant shows the knowledge base's notes as written, as on an iPhone without the on-device model
