/* Always asks for the newest version first, and falls back to the saved copy with no signal. */
const CACHE = 'golf-v1';
const FILES = ['./', 'config.js', 'menu.mp3', 'end.mp3', 'crowd.mp3', 'manifest.webmanifest', 'icons/icon-192.png'];
self.addEventListener('install', e => {
  self.skipWaiting();
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin) return;
  const page = e.request.mode === 'navigate', key = page ? './' : e.request;
  e.respondWith(fetch(e.request.url, { cache: 'no-cache' }).then(r => {
    if (r.status === 200) { const copy = r.clone(); e.waitUntil(caches.open(CACHE).then(c => c.put(key, copy))); }
    return r;
  }).catch(() => caches.match(key).then(r => r || Response.error())));
});
