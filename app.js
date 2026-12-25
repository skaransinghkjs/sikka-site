/* Sikka site script. No inline handlers, no HTML string injection, no network. */
(function () {
  'use strict';

  // Frame-buster (the CSP has no frame-ancestors via meta, so do it here).
  if (window.self !== window.top) {
    try { window.top.location = window.self.location; } catch (e) { /* ignore */ }
  }
})();
