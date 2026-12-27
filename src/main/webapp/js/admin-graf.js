// Grafy v adminu: když najedeš myší (nebo ťukneš prstem) na místo v grafu, ukáže se bublina se skutečnými čísly.
// Sloupečky a políčka: text je v title (bublina prohlížeče se ukazovala až po chvíli a na telefonu vůbec), tady se z něj
// udělá data-tip. Křivky (service/StatsCharts.peopleLine, DashboardStats.spark): data-tips = texty bodů oddělené |,
// data-xs = vodorovná poloha bodů 0–1; vybere se nejbližší den a ukáže se svislá čára.
// Načítá se z includes/admin-nav.jspf, posluchače jsou jedny pro celý web (platí i po PJAX).
(function () {
  if (window.__adminGraf) return;
  window.__adminGraf = true;
  var CELLS = '.hours .hour, .play-days .play-day, .st-heat > i, .st-stack > span';
  var tip, line, active = null;

  function make() {
    if (tip && tip.isConnected) return;
    tip = document.createElement('div'); tip.className = 'graf-tip'; tip.setAttribute('aria-hidden', 'true');
    line = document.createElement('div'); line.className = 'graf-line'; line.setAttribute('aria-hidden', 'true');
    document.body.appendChild(line); document.body.appendChild(tip);
  }
  function hide() {
    if (active) active.classList.remove('graf-on');
    active = null;
    if (tip) { tip.classList.remove('on'); line.classList.remove('on'); }
  }
  function show(text, x, top, bottom) {
    make();
    tip.textContent = text; tip.classList.add('on');
    var w = tip.offsetWidth, h = tip.offsetHeight, y = top - h - 10;
    if (y < 70) y = bottom + 10;                                   // nahoře by ji zakryla hlavička
    tip.style.left = Math.max(8, Math.min(innerWidth - w - 8, x - w / 2)) + 'px';
    tip.style.top = Math.min(innerHeight - h - 8, y) + 'px';
  }
  function at(e) {
    var t = e.target.closest ? e.target : null, el = t && t.closest(CELLS);
    if (el) {
      if (el.title) { el.dataset.tip = el.title; el.removeAttribute('title'); }
      if (!el.dataset.tip) { hide(); return; }
      if (active !== el) { hide(); active = el; el.classList.add('graf-on'); }
      var r = el.getBoundingClientRect();
      show(el.dataset.tip, r.left + r.width / 2, r.top, r.bottom);
      return;
    }
    var svg = t && t.closest('svg[data-tips]');
    if (!svg) { hide(); return; }
    var b = svg.getBoundingClientRect(), xs = svg.dataset.xs.split(' ').map(Number), k = (e.clientX - b.left) / b.width, best = 0;
    xs.forEach(function (x, i) { if (Math.abs(x - k) < Math.abs(xs[best] - k)) best = i; });
    if (active !== svg) { hide(); active = svg; }
    var px = b.left + xs[best] * b.width;
    show(svg.dataset.tips.split('|')[best], px, b.top, b.bottom);
    line.style.left = px + 'px'; line.style.top = b.top + 'px'; line.style.height = b.height + 'px';
    line.classList.add('on');
  }
  document.addEventListener('pointermove', at, { passive: true });
  document.addEventListener('pointerdown', at, { passive: true });   // telefon: ťuknutí
  addEventListener('scroll', hide, { passive: true, capture: true });
  document.documentElement.addEventListener('mouseleave', hide);
  document.addEventListener('pjax:done', hide);
})();
