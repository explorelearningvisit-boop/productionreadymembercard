/* BAD GYM Offline-First Service Worker for Cloud AntiGem Web (:1270)
 * Cuts repeat mobile data usage to near-zero by caching immutable chunks,
 * icons, fonts, and serving the UI shell Stale-While-Revalidate.
 */
const CACHE_IMMUTABLE = 'badgym-agweb-immutable-v5';
const CACHE_SHELL = 'badgym-agweb-shell-v5';

const isImmutableRequest = (url) => {
  const p = url.pathname;
  if (url.searchParams.has('v') && (p.endsWith('.svg') || p.endsWith('.png') || p.endsWith('.woff2'))) return true;
  if (/\/(chunk-|asset-)[^/]+\.(js|css|woff2|ttf|svg|png)$/.test(p)) return true;
  if (p.startsWith('/assets/') || p.startsWith('/web-assets/')) return true;
  return false;
};

const isShellRequest = (url) => {
  const p = url.pathname;
  if (url.searchParams.has('token')) return false;
  return (
    p === '/' ||
    p === '/index.html' ||
    p === '/index.js' ||
    p === '/index.css' ||
    p === '/cloud-perf-ux.js' ||
    p === '/cloud-perf-ux.css'
  );
};

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(
        keys
          .filter((k) => k.startsWith('badgym-agweb-') && k !== CACHE_IMMUTABLE && k !== CACHE_SHELL)
          .map((k) => caches.delete(k))
      )
    ).then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname === '/sw.js' || url.pathname === '/ws' || url.pathname === '/term' || url.pathname.startsWith('/api/')) return;
  if (url.searchParams.has('token')) return;

  if (isImmutableRequest(url)) {
    event.respondWith(
      caches.open(CACHE_IMMUTABLE).then(async (cache) => {
        const cached = await cache.match(req);
        if (cached) return cached;
        const net = await fetch(req);
        if (net && net.status === 200) {
          cache.put(req, net.clone()).catch(() => {});
        }
        return net;
      })
    );
    return;
  }

  if (isShellRequest(url)) {
    event.respondWith(
      caches.open(CACHE_SHELL).then(async (cache) => {
        const cached = await cache.match(req);
        const netPromise = fetch(req)
          .then((net) => {
            if (net && net.status === 200) {
              cache.put(req, net.clone()).catch(() => {});
            }
            return net;
          })
          .catch(() => null);
        if (cached) {
          event.waitUntil(netPromise);
          return cached;
        }
        const net = await netPromise;
        return net || new Response('Offline — open again when Codespace is Awake', { status: 503 });
      })
    );
  }
});
