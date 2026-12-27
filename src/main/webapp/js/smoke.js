/* Kouř na předělu mezi částmi stránky (vzhled „Ulice“): pomalu se valící kouř v barvě fotky v pozadí
   (--accent), dole splyne s barvou stránky (--bg). Pod myší nebo prstem jemně prosvítí („svítilna“).
   Vkládá se přes includes/smoke.jspf: <div class="smoke-edge b|t"><canvas></canvas></div>
   (b = pod obsahem, kouř nahoru do fotky; t = převrácený, nad obsahem).
   Dvě barvy: předěl může mít v --smoke-l / --smoke-r barvu levé a pravé poloviny (stránka písně je dostává od efektu
   u videa, js/clip-fx.js), uprostřed se nepravidelně slijí; bez nich je celý v --accent.
   Kreslí se jen tehdy, když je předěl vidět. Na slabém telefonu (html.low-fx) kreslí pomaleji a jen s omezeným počtem bodů, při omezení pohybu
   a bez WebGL se nespustí – zůstane klidný přechod z CSS (css/effects.css, .smoke-edge). */
(function () {
  var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var phone = matchMedia('(pointer: coarse)').matches;
  function low() { return document.documentElement.classList.contains('low-fx'); }

  // Náhoda pro kouř je předem připravená tabulka (textura 256 × 256), ne obvyklé fract(sin(x) * 43758): to na některých
  // telefonech (Galaxy A17, čip Mali) vyšlo v sousedních políčkách pokaždé jinak a zlatý lem se trhal a skákal.
  // Jeden bod tabulky nese všechny čtyři rohy políčka, takže se čte jen jednou – je to i rychlejší.
  var N = 256, noise = null;
  function noiseData() {
    if (noise) return noise;
    var v = new Uint8Array(N * N), s = 20261227;
    for (var i = 0; i < v.length; i++) { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; v[i] = s >>> 24; }
    noise = new Uint8Array(N * N * 4);
    for (var y = 0; y < N; y++) for (var x = 0; x < N; x++) {
      var o = (y * N + x) * 4, x1 = (x + 1) % N, y1 = (y + 1) % N;
      noise[o] = v[y * N + x]; noise[o + 1] = v[y * N + x1]; noise[o + 2] = v[y1 * N + x]; noise[o + 3] = v[y1 * N + x1];
    }
    return noise;
  }

  var VS = 'attribute vec2 p; void main(){ gl_Position = vec4(p, 0., 1.); }';
  var FS = [
    'precision highp float;',
    'uniform vec2 res, mp; uniform float t, seed, base, ms; uniform vec3 acc, acc2, bg;',
    'uniform sampler2D tab;',
    'float n(vec2 p){ vec2 i = floor(p), f = p - i; f = f*f*(3.-2.*f);',
    '  vec4 c = texture2D(tab, (i + .5 + floor(seed * 17.)) / 256.); return mix(mix(c.r, c.g, f.x), mix(c.b, c.a, f.x), f.y); }',
    'float fbm(vec2 p){ float v = 0., a = .5; for (int i = 0; i < 5; i++) { v += a * n(p); p = p * 2.03 + 7.1; a *= .5; } return v; }',
    'void main(){',
    '  vec2 fc = gl_FragCoord.xy; vec2 uv = vec2(fc.x / res.x, fc.y / base); float x = fc.x / base;',
    '  float body = 0., wisp = 0., rim = 0., sm = .5;',
    '  if (uv.y < 1.15) {',                                    // nad pásem kouře se nic nepočítá
    '    vec2 q = vec2(fbm(vec2(x * .9 + t * .02, uv.y * 1.6 - t * .05)), fbm(vec2(x * .9 - t * .015 + 3.1, uv.y * 1.6)));',
    '    sm = fbm(vec2(x * 1.4, uv.y * 2.4 - t * .09) + q * 1.8);',                   // valící se kouř
    '    float edge = .42 + (fbm(vec2(x * .7 + t * .01, t * .03)) - .5) * .35;',             // hranice tmy
    '    float y = uv.y + (sm - .5) * .32;',
    '    body = smoothstep(edge + .06, edge - .14, y);',                                     // tmavá stránka dole
    '    wisp = smoothstep(.42, .85, sm) * smoothstep(edge + .55, edge - .02, y) * (1. - body);',
    '    rim = exp(-abs(y - edge) * 26.) * (1. - body * .6);',                               // žhavý lem
    '  }',
    '  vec2 md = (fc - mp) / base; float L = exp(-dot(md, md) * 5.) * ms;',                 // svítilna pod kurzorem
    '  wisp *= 1. + L * 1.3; rim *= 1. + L * 1.2;',
    '  vec3 ac = mix(acc, acc2, smoothstep(.32, .68, fc.x / res.x + (sm - .5) * .3));',   // levá a pravá barva, nepravidelně slité
    '  vec3 col = mix(ac * (wisp * .9 + rim * 1.3), bg, body) + vec3(1.) * pow(rim, 3.) * .25 + ac * L * .2 * wisp;',
    '  float A = clamp(max(body, wisp * .75 + rim * .8), 0., 1.);',
    '  float top = smoothstep(res.y * .98, res.y * .45, fc.y); A *= top * top;',            // horní část se ztrácí
    '  gl_FragColor = vec4(col, A);',
    '}'].join('\n');
  var TALL = 1.6;   // plátno je o 60 % vyšší než pás kouře, aby se kouř neusekl

  function rgb(v) {
    v = (v || '').trim();
    if (v.charAt(0) === '#') { var x = v.length === 4 ? v.replace(/#(.)(.)(.)/, '#$1$1$2$2$3$3') : v; return [1, 3, 5].map(function (i) { return parseInt(x.substr(i, 2), 16) / 255; }); }
    var m = v.match(/[0-9.]+/g) || [230, 183, 48];
    return m.slice(0, 3).map(function (n) { return n / 255; });
  }

  // myš nebo prst (jedna poloha pro všechny předěly)
  var px = -1e5, py = -1e5, pAt = 0;
  addEventListener('pointermove', function (e) { px = e.clientX; py = e.clientY; pAt = performance.now(); }, { passive: true });
  addEventListener('touchmove', function (e) { var t = e.touches[0]; if (t) { px = t.clientX; py = t.clientY; pAt = performance.now(); } }, { passive: true });

  function start(cv, seed) {
    var gl = cv.getContext('webgl', { premultipliedAlpha: false, alpha: true, antialias: false });
    if (!gl) return false;
    function sh(type, src) { var o = gl.createShader(type); gl.shaderSource(o, src); gl.compileShader(o); return o; }
    var pr = gl.createProgram();
    gl.attachShader(pr, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(pr);
    if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) return false;
    gl.useProgram(pr);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    var loc = gl.getAttribLocation(pr, 'p'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, N, N, 0, gl.RGBA, gl.UNSIGNED_BYTE, noiseData());
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
    var U = {}; ['res', 'mp', 't', 'seed', 'base', 'ms', 'acc', 'acc2', 'bg'].forEach(function (k) { U[k] = gl.getUniformLocation(pr, k); });
    var flip = cv.parentNode.classList.contains('t'), t0 = performance.now(), seen = false, raf = 0, ms = 0, drawn = 0, fr = 0, cs = null;
    new IntersectionObserver(function (en) {
      seen = en[0].isIntersecting;
      if (seen && !raf) raf = requestAnimationFrame(loop);
    }).observe(cv);
    function loop(now) {
      raf = 0;
      if (!cv.isConnected) return;                          // stránka se změnila (PJAX)
      if (!seen || document.hidden) return;                 // mimo obrazovku se nekreslí; IntersectionObserver ho znovu spustí
      // kouř se valí pomalu: telefon 24 snímků za sekundu, lehký režim 12 (podle času, displej může mít 60 i 90 Hz), první hned
      if (fr && (low() || phone) && now - drawn < (low() ? 78 : 38)) { raf = requestAnimationFrame(loop); return; }
      drawn = now;
      // lehký režim: telefon kreslí 1 bod na 1 CSS pixel (při polovině měl zlatý lem viditelné schody), velké plochy na PC
      // se zmenší tak, aby se počítalo nejvýš asi 200 000 bodů, nejméně ale polovina
      var dpr = low() ? Math.max(.5, Math.min(1, Math.sqrt(2e5 / (cv.clientWidth * cv.clientHeight || 1)))) : Math.min(phone ? 1.25 : 1.5, devicePixelRatio || 1), W = Math.round(cv.clientWidth * dpr), H = Math.round(cv.clientHeight * dpr);
      if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H; gl.viewport(0, 0, W, H); }
      var r = cv.getBoundingClientRect(), k = W / (r.width || 1);
      ms = now - pAt < 120 ? 1 : ms * .95;
      // barvu stránky stačí zjistit jednou za 10 snímků (čtení stylu v každém snímku na telefonu sekalo)
      if (!(fr++ % 10) || !cs) {
        var st = getComputedStyle(document.body), es = getComputedStyle(cv.parentNode), acc = st.getPropertyValue('--accent');
        var l = es.getPropertyValue('--smoke-l').trim(), rr = es.getPropertyValue('--smoke-r').trim();
        cs = { acc: rgb(l || acc), acc2: rgb(rr || l || acc), bg: rgb(st.getPropertyValue('--bg')) };
      }
      gl.uniform2f(U.res, W, H); gl.uniform1f(U.base, H / TALL); gl.uniform1f(U.t, (now - t0) / 1000); gl.uniform1f(U.seed, seed);
      gl.uniform2f(U.mp, (px - r.left) * k, (flip ? py - r.top : r.bottom - py) * k); gl.uniform1f(U.ms, ms);
      gl.uniform3fv(U.acc, cs.acc); gl.uniform3fv(U.acc2, cs.acc2); gl.uniform3fv(U.bg, cs.bg);
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
      raf = requestAnimationFrame(loop);
    }
    return true;
  }

  var n = 0;
  function init() {
    if (reduced) return;   // v lehkém režimu méně bodů a 12 snímků za sekundu
    document.querySelectorAll('.smoke-edge canvas:not([data-on])').forEach(function (cv) {
      cv.setAttribute('data-on', '');
      if (start(cv, ++n * 3.7)) cv.parentNode.classList.add('live');
    });
  }
  init();
  document.addEventListener('pjax:done', init);
})();
