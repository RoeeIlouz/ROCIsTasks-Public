{{flutter_js}}
{{flutter_build_config}}

// Loads the app without Flutter's own service worker (deprecated; the one it
// generates now unregisters itself) and registers ours, which keeps the
// installed app working offline.
_flutter.loader.load();

if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    navigator.serviceWorker
      .register('rocis_sw.js', { scope: '/' })
      .catch((error) => console.warn('Service worker not registered:', error));
  });
}
