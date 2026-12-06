'use strict';

// Offline support for the installed web app (PWA).
// Network first, so every online launch runs the newest build; the copy kept
// in the cache is only used when the network fails. Only this site's own GET
// requests are handled: Firebase, Google and payment calls go straight out.

const CACHE = 'rocis-shell-v1';

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      for (const key of await caches.keys()) {
        if (key !== CACHE) await caches.delete(key);
      }
      await self.clients.claim();
    })(),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  event.respondWith(
    (async () => {
      const cache = await caches.open(CACHE);
      try {
        const response = await fetch(request);
        if (response.ok && response.type === 'basic') {
          // The app uses hash routes, so every page is index.html.
          const key = request.mode === 'navigate' ? '/' : request;
          event.waitUntil(cache.put(key, response.clone()));
        }
        return response;
      } catch (error) {
        const cached = await cache.match(
          request.mode === 'navigate' ? '/' : request,
          { ignoreSearch: request.mode !== 'navigate' },
        );
        if (cached) return cached;
        throw error;
      }
    })(),
  );
});
