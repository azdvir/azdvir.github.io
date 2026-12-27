// Loaded in <head> without defer: applies the saved theme before paint to avoid a flash.
// A separate file, not inline, so the Content-Security-Policy can block all inline scripts.
(function () {
  try {
    var t = localStorage.getItem('theme');
    if (t === 'light' || t === 'dark') document.documentElement.setAttribute('data-theme', t);
  } catch (e) {}
})();
