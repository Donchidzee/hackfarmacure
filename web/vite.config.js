import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

const here = path.dirname(fileURLToPath(import.meta.url));

// The registries don't answer a browser's requests from another site, so the dev server forwards them,
// without the browser's origin, referrer or cookies: only the illness's English name goes out, as in the app.
const withoutBrowserHeaders = (proxy) =>
  proxy.on('proxyReq', (request) => {
    request.removeHeader('origin');
    request.removeHeader('referer');
    request.removeHeader('cookie');
  });

/** The made-up shops and ads in ios/demo, at /demo/, so the phone can open them as on the iPhone. */
function demoSites() {
  const root = path.resolve(here, '../ios/demo');
  const types = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.svg': 'image/svg+xml' };
  return {
    name: 'demo-sites',
    configureServer(server) {
      server.middlewares.use('/demo', (request, response, next) => {
        let file = path.join(root, decodeURIComponent(request.url.split('?')[0]));
        if (!file.startsWith(root)) return next();
        if (fs.existsSync(file) && fs.statSync(file).isDirectory()) file = path.join(file, 'index.html');
        if (!fs.existsSync(file)) return next();
        response.setHeader('Content-Type', types[path.extname(file)] ?? 'application/octet-stream');
        fs.createReadStream(file).pipe(response);
      });
    },
  };
}

/** The public build carries the made-up sites too, so Browse Safely and the story work on GitHub Pages. */
function copyDemoSites() {
  let outDir;
  return {
    name: 'copy-demo-sites',
    apply: 'build',
    configResolved(config) { outDir = path.resolve(config.root, config.build.outDir); },
    closeBundle() { fs.cpSync(path.resolve(here, '../ios/demo'), path.join(outDir, 'demo'), { recursive: true }); },
  };
}

export default defineConfig({
  // «/» locally; the Pages workflow sets BASE_PATH=/beautiful-hack/.
  base: process.env.BASE_PATH ?? '/',
  plugins: [react(), demoSites(), copyDemoSites()],
  // The same open data the iPhone app bundles, served from where the app keeps it.
  publicDir: '../ios/FarmacoSicuro/Content/Data',
  build: {
    rollupOptions: {
      input: { app: path.resolve(here, 'index.html'), story: path.resolve(here, 'story/index.html') },
    },
  },
  server: {
    port: 5173,
    proxy: {
      '/api/ctgov': {
        target: 'https://clinicaltrials.gov',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/ctgov/, '/api/v2'),
        configure: withoutBrowserHeaders,
      },
      '/api/ctis': {
        target: 'https://euclinicaltrials.eu',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/ctis/, '/ctis-public-api'),
        configure: withoutBrowserHeaders,
      },
    },
  },
});
