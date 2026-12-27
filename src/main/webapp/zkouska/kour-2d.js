/* DOČASNÉ (zkouška pruhu na Galaxy A17): stejný zlatý lem kreslený obyčejným 2D plátnem, bez WebGL. */
(function () {
  var cv = document.querySelector('canvas'), g = cv.getContext('2d'), V = [];
  for (var i = 0; i < 512; i++) V.push(Math.random());
  function n(x) { var i = Math.floor(x), f = x - i; f = f * f * (3 - 2 * f); return V[i & 511] * (1 - f) + V[(i + 1) & 511] * f; }
  function fbm(x) { return n(x) * .5 + n(x * 2.03 + 37) * .25 + n(x * 4.1 + 91) * .13 + n(x * 8.3 + 53) * .07 + n(x * 16.7 + 11) * .05; }
  function draw(now) {
    requestAnimationFrame(draw);
    if (draw.at && now - draw.at < 50) return;
    draw.at = now;
    var d = Math.min(2, devicePixelRatio || 1), w = cv.clientWidth, h = cv.clientHeight, t = now / 1000;
    if (cv.width !== Math.round(w * d)) { cv.width = Math.round(w * d); cv.height = Math.round(h * d); }
    g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, w, h);
    var line = new Path2D(), body = new Path2D(); body.moveTo(0, h);
    for (var x = 0; x <= w + 2; x += 2) {
      var y = h * .66 + (fbm(x / 110 + t * .02) - .5) * 60 + (fbm(x / 34 - t * .05 + 200) - .5) * 14;
      if (x) line.lineTo(x, y); else line.moveTo(x, y);
      body.lineTo(x, y);
    }
    body.lineTo(w + 2, h); body.closePath();
    g.lineJoin = 'round'; g.strokeStyle = '#e6b730';
    [[26, .05], [16, .08], [9, .14], [4.5, .3], [1.6, .95]].forEach(function (s) { g.lineWidth = s[0]; g.globalAlpha = s[1]; g.stroke(line); });
    g.globalAlpha = 1; g.fillStyle = '#09090b'; g.fill(body);
    g.lineWidth = 1.2; g.stroke(line);
  }
  requestAnimationFrame(draw);
})();
