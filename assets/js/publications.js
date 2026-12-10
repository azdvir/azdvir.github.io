(function () {
  var root = document.getElementById('pub-years');
  if (!root) return;

  var items = Array.prototype.slice.call(root.querySelectorAll('.pub'));
  var years = Array.prototype.slice.call(root.querySelectorAll('.pub-year'));
  var search = document.getElementById('pub-search');
  var student = document.getElementById('pub-student');
  var shown = document.getElementById('pub-shown');
  var empty = document.getElementById('pub-empty');
  var OTHER = { chapter: 1, patent: 1, talk: 1, thesis: 1, editorial: 1, other: 1 };
  var state = { line: '', kind: '', q: '', student: false };

  // Start from ?line=… or ?kind=… so other pages can link to a filtered list
  var params = new URLSearchParams(window.location.search);
  if (params.get('line')) state.line = params.get('line');
  if (params.get('kind')) state.kind = params.get('kind');

  function apply() {
    var q = state.q.trim().toLowerCase();
    var count = 0;
    items.forEach(function (el) {
      var kind = el.getAttribute('data-kind');
      var ok =
        (!state.line || el.getAttribute('data-line') === state.line) &&
        (!state.kind || (state.kind === 'other' ? OTHER[kind] : kind === state.kind)) &&
        (!state.student || el.getAttribute('data-student') === 'true') &&
        (!q || el.getAttribute('data-search').indexOf(q) !== -1);
      el.hidden = !ok;
      if (ok) count++;
    });
    years.forEach(function (sec) {
      sec.hidden = !sec.querySelector('.pub:not([hidden])');
    });
    shown.textContent = count;
    empty.hidden = count !== 0;

    document.querySelectorAll('.chip[data-filter]').forEach(function (chip) {
      var active = state[chip.getAttribute('data-filter')] === chip.getAttribute('data-value');
      chip.classList.toggle('is-active', active);
      chip.setAttribute('aria-pressed', active ? 'true' : 'false');
    });
  }

  document.querySelectorAll('.chip[data-filter]').forEach(function (chip) {
    chip.addEventListener('click', function () {
      state[chip.getAttribute('data-filter')] = chip.getAttribute('data-value');
      apply();
    });
  });
  search.addEventListener('input', function () { state.q = search.value; apply(); });
  student.addEventListener('change', function () { state.student = student.checked; apply(); });

  apply();
})();
