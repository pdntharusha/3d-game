/*!
 * coi-serviceworker.js — MIT licensed, based on gzuidhof/coi-serviceworker.
 *
 * Godot 4.2 web builds use threads, which require the page to be
 * "cross-origin isolated". Static hosts like GitHub Pages cannot send the
 * COOP/COEP headers, so this service worker adds them on the fly.
 */
const COEP = "require-corp";
const COOP = "same-origin";

if (typeof window === "undefined") {
  // ---- service worker context -------------------------------------------
  self.addEventListener("install", () => self.skipWaiting());
  self.addEventListener("activate", (event) => event.waitUntil(self.clients.claim()));

  self.addEventListener("fetch", (event) => {
    const request = event.request;

    // Ignore the cache-only requests that would otherwise throw.
    if (request.cache === "only-if-cached" && request.mode !== "same-origin") {
      return;
    }

    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response.status === 0) {
            return response;
          }
          const headers = new Headers(response.headers);
          headers.set("Cross-Origin-Embedder-Policy", COEP);
          headers.set("Cross-Origin-Opener-Policy", COOP);
          return new Response(response.body, {
            status: response.status,
            statusText: response.statusText,
            headers,
          });
        })
        .catch((error) => console.error("[coi] fetch failed", error))
    );
  });
} else {
  // ---- page context ------------------------------------------------------
  (() => {
    const RELOAD_KEY = "coi-reloaded";

    if (window.crossOriginIsolated) {
      return; // already isolated, nothing to do
    }
    if (!window.isSecureContext || !navigator.serviceWorker) {
      console.warn("[coi] service workers unavailable; Godot threads may not start.");
      return;
    }
    if (sessionStorage.getItem(RELOAD_KEY) === "1") {
      console.warn("[coi] still not cross-origin isolated after reload.");
      return;
    }

    sessionStorage.setItem(RELOAD_KEY, "1");
    navigator.serviceWorker
      .register("coi-serviceworker.js")
      .then(() => navigator.serviceWorker.ready)
      .then(() => window.location.reload())
      .catch((error) => console.error("[coi] registration failed", error));
  })();
}
