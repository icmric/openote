/* Search for the guides. Looks through /guides/search.json, which is made from
   docs/website/guides.json. This site only; without it every page still has
   the menu and the contents page. */
(function () {
  var box = document.getElementById('gs');
  var list = document.getElementById('gr');
  if (!box || !list) return;
  var rows = null;
  var on = -1;

  function load(cb) {
    if (rows) return cb();
    fetch('/guides/search.json').then(function (r) { return r.json(); }).then(function (j) {
      rows = j;
      cb();
    });
  }

  function words(s) {
    return s.toLowerCase().split(/[^a-z0-9]+/).filter(Boolean);
  }

  function score(row, ws) {
    var t = row.t.toLowerCase();
    var rest = (row.s + ' ' + row.k).toLowerCase();
    var total = 0;
    for (var i = 0; i < ws.length; i++) {
      var w = ws[i];
      if (t.indexOf(w) >= 0) total += 3;
      else if (rest.indexOf(w) >= 0) total += 1;
      else return 0;
    }
    return total;
  }

  function show(items, q) {
    list.innerHTML = '';
    on = -1;
    if (!items.length) {
      var n = document.createElement('li');
      n.className = 'none';
      n.textContent = 'No guide for “' + q + '” yet.';
      list.appendChild(n);
    }
    items.forEach(function (row) {
      var li = document.createElement('li');
      var a = document.createElement('a');
      a.href = row.u;
      a.textContent = row.t;
      var s = document.createElement('small');
      s.textContent = row.s;
      a.appendChild(s);
      li.appendChild(a);
      list.appendChild(li);
    });
    list.hidden = false;
  }

  function run() {
    var q = box.value.trim();
    if (!q) { list.hidden = true; return; }
    load(function () {
      var ws = words(q);
      var hits = rows
        .map(function (r) { return { r: r, s: score(r, ws) }; })
        .filter(function (x) { return x.s > 0; })
        .sort(function (a, b) { return b.s - a.s; })
        .slice(0, 7)
        .map(function (x) { return x.r; });
      show(hits, q);
    });
  }

  function move(d) {
    var as = list.querySelectorAll('a');
    if (!as.length) return;
    if (on >= 0) as[on].classList.remove('on');
    on = (on + d + as.length) % as.length;
    as[on].classList.add('on');
  }

  box.addEventListener('input', run);
  box.addEventListener('focus', run);
  box.addEventListener('keydown', function (e) {
    if (e.key === 'ArrowDown') { e.preventDefault(); move(1); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); move(-1); }
    else if (e.key === 'Escape') { list.hidden = true; }
    else if (e.key === 'Enter') {
      var a = list.querySelector('a.on') || list.querySelector('a');
      if (a) location.href = a.href;
    }
  });
  document.addEventListener('click', function (e) {
    if (!e.target.closest('.find')) list.hidden = true;
  });
})();
