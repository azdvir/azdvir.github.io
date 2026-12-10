// Fills .linkedin-card with the newest post from the LinkedIn RSS feed.
// Text is set with textContent only, so feed content can never inject HTML.
(function () {
  var cards = document.querySelectorAll('.linkedin-card[data-rss]');
  if (!cards.length || !window.fetch) return;
  var rss = cards[0].getAttribute('data-rss');
  var api = 'https://api.rss2json.com/v1/api.json?rss_url=' + encodeURIComponent(rss);

  function plain(html) {
    var d = document.createElement('div');
    d.innerHTML = html || '';
    return (d.textContent || '').replace(/\s+/g, ' ').trim();
  }

  fetch(api)
    .then(function (r) { return r.json(); })
    .then(function (data) {
      var item = data && data.items && data.items[0];
      if (!item || !/^https:\/\//.test(item.link || '')) return;
      var text = plain(item.description || item.content);
      var title = plain(item.title) || text.slice(0, 90);
      var date = new Date((item.pubDate || '').replace(' ', 'T'));
      cards.forEach(function (card) {
        var a = card.querySelector('.li-link');
        a.textContent = title.length > 110 ? title.slice(0, 107) + '…' : title;
        a.href = item.link;
        if (!isNaN(date)) card.querySelector('.li-date').textContent = date.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
        var t = card.querySelector('.li-text');
        if (text && text !== title) { t.textContent = text.length > 220 ? text.slice(0, 217) + '…' : text; t.hidden = false; }
      });
    })
    .catch(function () { /* keep the fallback link */ });
})();
