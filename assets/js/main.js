(function () {
  var root = document.documentElement;

  // Dark mode toggle: remembers the choice when storage is available
  var themeBtn = document.querySelector('.theme-toggle');
  if (themeBtn) {
    var systemDark = window.matchMedia('(prefers-color-scheme: dark)');
    var theme = function () { return root.getAttribute('data-theme') || (systemDark.matches ? 'dark' : 'light'); };
    var announce = function () { themeBtn.setAttribute('aria-pressed', theme() === 'dark' ? 'true' : 'false'); };
    announce();
    systemDark.addEventListener('change', announce);
    themeBtn.addEventListener('click', function () {
      var next = theme() === 'dark' ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      announce();
      try { localStorage.setItem('theme', next); } catch (e) {}
    });
  }

  // Mobile menu
  var navBtn = document.querySelector('.nav-toggle');
  var nav = document.getElementById('site-nav');
  if (navBtn && nav) {
    // The name stays "Menu"; aria-expanded tells screen readers whether it is open
    var setMenu = function (open) {
      nav.classList.toggle('is-open', open);
      navBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    };
    navBtn.addEventListener('click', function () { setMenu(!nav.classList.contains('is-open')); });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && nav.classList.contains('is-open')) { setMenu(false); navBtn.focus(); }
    });
  }
})();
