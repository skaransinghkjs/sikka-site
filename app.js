/* Sikka site script. No inline handlers, no HTML string injection, no network. */
(function () {
  'use strict';

  // Frame-buster (the CSP has no frame-ancestors via meta, so do it here).
  if (window.self !== window.top) {
    try { window.top.location = window.self.location; } catch (e) { /* ignore */ }
  }

  var root = document.documentElement;
  // Only hide the no-JS early-access section when the pop-up can really work.
  var hasDialog = typeof HTMLDialogElement === 'function' && typeof HTMLDialogElement.prototype.showModal === 'function' && !!document.getElementById('ea-dialog');
  if (hasDialog) { root.classList.add('js'); }

  var dlg = document.getElementById('ea-dialog');
  var closeBtn = document.getElementById('ea-close');
  var opener = null;
  var scrollY = 0;

  function lock() {
    scrollY = window.pageYOffset || 0;
    document.body.style.top = '-' + scrollY + 'px';
    document.body.classList.add('locked');
  }
  function unlock() {
    document.body.classList.remove('locked');
    document.body.style.top = '';
    window.scrollTo({ top: scrollY, behavior: 'instant' });
  }

  function openDlg(trigger) {
    if (!dlg || typeof dlg.showModal !== 'function') { return false; }
    if (dlg.open) { return true; }
    opener = trigger || null;
    lock();
    dlg.showModal();
    dlg.scrollTop = 0;
    if (closeBtn) { closeBtn.focus(); }
    return true;
  }
  function closeDlg() {
    if (dlg && dlg.open) { dlg.close(); }
  }

  if (dlg) {
    dlg.addEventListener('close', function () {
      unlock();
      if (opener && typeof opener.focus === 'function') { opener.focus({ preventScroll: true }); }
      opener = null;
    });
    // Click on the backdrop targets the <dialog> element itself.
    dlg.addEventListener('click', function (e) {
      if (e.target === dlg) { closeDlg(); }
    });
    if (closeBtn) { closeBtn.addEventListener('click', closeDlg); }
  }

  var triggers = document.querySelectorAll('[data-ea]');
  Array.prototype.forEach.call(triggers, function (el) {
    if (hasDialog) { el.setAttribute('aria-haspopup', 'dialog'); }
    el.addEventListener('click', function (e) {
      if (openDlg(el)) { e.preventDefault(); }
    });
  });

  // Optional: exact match only, nothing from the hash is ever used otherwise.
  if (hasDialog && window.location.hash === '#early-access') { openDlg(null); }
  window.addEventListener('hashchange', function () {
    if (hasDialog && window.location.hash === '#early-access') { openDlg(null); }
  });
})();
