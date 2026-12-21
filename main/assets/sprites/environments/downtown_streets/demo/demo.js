// Downtown Streets browser demo: draws the example maps straight from the kit files (catalog.json, atlases, maps/*.json).
(() => {
  const ROOT = '../';
  // data.js (written by the packer) embeds catalog + maps so the demo also opens from file:// without a server
  const getJSON = async (p) => (window.KIT_DATA && window.KIT_DATA[p]) || (await fetch(ROOT + p)).json();
  const T = 16;
  const cv = document.getElementById('c'), cx = cv.getContext('2d');
  const $ = (id) => document.getElementById(id);
  const status = (s) => { $('status').textContent = s; };
  let C = null, M = null, ground = null, shadowCv = null, objs = [], solids = [], doors = [], anims = {};
  let zoom = 3, cam = { x: 0, y: 0 }, follow = true, showSh = true, showCol = false, showGrid = false;
  const dot = { x: 0, y: 0, r: 4 };
  const keys = {};
  const imgs = {};
  const img = (rel) => imgs[rel] || (imgs[rel] = new Promise((ok, no) => {
    const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = ROOT + rel;
  }));

  const h32 = (...a) => { let v = 2166136261; for (const x of a) v = Math.imul((v ^ (x >>> 0)) >>> 0, 16777619) >>> 0; return v; };
  const reduce = (m) => { for (const [d, a, b] of [[2, 1, 4], [8, 16, 4], [32, 16, 64], [128, 1, 64]]) if ((m & d) && !((m & a) && (m & b))) m &= ~d; return m; };
  const OFFS = [[0, -1], [1, -1], [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1]];

  async function loadMap(path) {
    status('Loading ' + path + ' …');
    M = await getJSON(path);
    const W = M.width, H = M.height;
    const g = M.rows.map((r) => [...r].map((c) => M.legend[c]));
    ground = document.createElement('canvas'); ground.width = W * T; ground.height = H * T;
    const gx = ground.getContext('2d');
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const t = g[y][x]; let m = 0;
      OFFS.forEach(([dx, dy], b) => {
        const xx = Math.min(Math.max(x + dx, 0), W - 1), yy = Math.min(Math.max(y + dy, 0), H - 1);
        if (g[yy][xx] === t) m |= 1 << b;
      });
      m = reduce(m);
      const te = C.terrains[t];
      let idx = te.masks.indexOf(m);
      if (m === 255) { const hv = h32(x, y, 11) % 10; if (hv >= 6) idx = 47 + (hv < 8 ? 0 : hv < 9 ? 1 : 2); }
      const im = await img(te.image);
      gx.drawImage(im, (idx % te.cols) * T, Math.floor(idx / te.cols) * T, T, T, x * T, y * T, T, T);
    }
    const D = C.decals, dim = await img(D.image);
    for (const [name, x, y] of M.decals) {
      const i = D.ids.indexOf(name);
      gx.drawImage(dim, (i % D.cols) * T, Math.floor(i / D.cols) * T, T, T, x * T, y * T, T, T);
    }
    shadowCv = document.createElement('canvas'); shadowCv.width = W * T; shadowCv.height = H * T;
    const sx = shadowCv.getContext('2d');
    objs = []; solids = []; doors = []; anims = {};
    const objAnim = {};
    for (const [k, a] of Object.entries(C.anims)) if (a.kind === 'object' && !objAnim[a.object]) objAnim[a.object] = k;
    for (const o of M.objects) {
      const e = C.objects[o.id];
      const footTop = o.y + e.h - e.foot[1] * T;
      const sh = await img(C.atlases['shadows_' + e.sheet]);
      sx.drawImage(sh, e.shadow[0], e.shadow[1], e.shadow_size[0], e.shadow_size[1], o.x, footTop, e.shadow_size[0], e.shadow_size[1]);
      const ob = { o, e, im: await img(C.atlases['objects_' + e.sheet]), bottom: o.y + e.h };
      if (objAnim[o.id]) { const a = C.anims[objAnim[o.id]]; ob.anim = a; ob.aim = await img(a.image); }
      if (e.door) {
        const a = C.anims[e.door];
        ob.door = { a, im: await img(a.image), p: 0, want: 0, x: o.x + a.offset[0], y: o.y + a.offset[1] };
        doors.push(ob.door);
      }
      if (e.solid) solids.push({ x: o.x + e.solid[0], y: footTop + e.solid[1], w: e.solid[2], h: e.solid[3], ob });
      objs.push(ob);
    }
    // dot starts on the first free sidewalk/plaza cell near the middle
    const free = (px, py) => !solids.some((s) => px + dot.r > s.x && px - dot.r < s.x + s.w && py > s.y - 1 && py - dot.r * 2 < s.y + s.h);
    let best = null;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      if (!['sidewalk', 'plaza'].includes(g[y][x]) && !g[y][x].includes('plaza')) continue;
      const px = x * T + 8, py = y * T + 12;
      if (!free(px, py)) continue;
      const d = Math.abs(x - W / 2) + Math.abs(y - H / 2);
      if (!best || d < best[0]) best = [d, px, py];
    }
    if (best) { dot.x = best[1]; dot.y = best[2]; } else { dot.x = W * 8; dot.y = H * 8; }
    status(`${M.title}: ${M.width}×${M.height} tiles, ${M.objects.length} objects, ${doors.length} animated doors`);
    resize();
  }

  function blocked(nx, ny) {
    if (nx < dot.r || ny < dot.r * 2 || nx > M.width * T - dot.r || ny > M.height * T) return true;
    return solids.some((s) => nx + dot.r > s.x && nx - dot.r < s.x + s.w && ny > s.y && ny - 3 < s.y + s.h);
  }

  let last = 0, mouseW = null, drag = null;
  function frame(t) {
    const dt = Math.min(0.05, (t - last) / 1000 || 0); last = t;
    if (M) {
      const sp = 70 * dt;
      let vx = (keys.right ? 1 : 0) - (keys.left ? 1 : 0), vy = (keys.down ? 1 : 0) - (keys.up ? 1 : 0);
      if (vx || vy) {
        follow = true; $('follow').classList.add('on');
        if (!blocked(dot.x + vx * sp, dot.y)) dot.x += vx * sp;
        if (!blocked(dot.x, dot.y + vy * sp)) dot.y += vy * sp;
      }
      for (const d of doors) {
        const cxD = d.x + d.a.w / 2, cyD = d.y + d.a.h;
        const near = Math.hypot(dot.x - cxD, dot.y - cyD) < 22 || (mouseW && Math.hypot(mouseW.x - cxD, mouseW.y - (cyD - 10)) < 22);
        d.want = near ? 1 : 0;
        d.p += Math.sign(d.want - d.p) * Math.min(Math.abs(d.want - d.p), dt * 2.2);
      }
      draw(t / 1000);
    }
    requestAnimationFrame(frame);
  }

  function draw(time) {
    const W = cv.width, H = cv.height;
    if (follow) { cam.x = dot.x - W / zoom / 2; cam.y = dot.y - H / zoom / 2; }
    cam.x = Math.max(-40, Math.min(cam.x, M.width * T - W / zoom + 40));
    cam.y = Math.max(-40, Math.min(cam.y, M.height * T - H / zoom + 40));
    cx.setTransform(1, 0, 0, 1, 0, 0); cx.fillStyle = '#0d0e12'; cx.fillRect(0, 0, W, H);
    cx.imageSmoothingEnabled = false;
    cx.setTransform(zoom, 0, 0, zoom, Math.round(-cam.x * zoom), Math.round(-cam.y * zoom));
    cx.drawImage(ground, 0, 0);
    if (showSh) cx.drawImage(shadowCv, 0, 0);
    const list = objs.map((ob) => ({ y: ob.bottom, x: ob.o.x, ob }));
    list.push({ y: dot.y, x: dot.x, isDot: true });
    list.sort((a, b) => a.y - b.y || a.x - b.x);
    for (const it of list) {
      if (it.isDot) {
        cx.fillStyle = 'rgba(0,0,0,.35)'; cx.fillRect(Math.round(dot.x) - 3, Math.round(dot.y) - 1, 7, 2);
        cx.fillStyle = '#283a09'; cx.fillRect(Math.round(dot.x) - 3, Math.round(dot.y) - 8, 7, 7);
        cx.fillStyle = '#a3cb37'; cx.fillRect(Math.round(dot.x) - 2, Math.round(dot.y) - 7, 5, 5);
        cx.fillStyle = '#d2ef78'; cx.fillRect(Math.round(dot.x) - 2, Math.round(dot.y) - 7, 2, 2);
        continue;
      }
      const { o, e, im } = it.ob;
      if (it.ob.anim) {
        const a = it.ob.anim, f = Math.floor(time * a.fps) % a.frames;
        cx.drawImage(it.ob.aim, f * a.w, 0, a.w, a.h, o.x, o.y + e.h - a.h, a.w, a.h);
      } else {
        cx.drawImage(im, e.atlas[0], e.atlas[1], e.w, e.h, o.x, o.y, e.w, e.h);
      }
      const d = it.ob.door;
      if (d && d.p > 0.001) {
        const f = Math.round(d.p * (d.a.frames - 1));
        cx.drawImage(d.im, f * d.a.w, 0, d.a.w, d.a.h, d.x, d.y, d.a.w, d.a.h);
      }
    }
    if (showCol) {
      cx.strokeStyle = 'rgba(255,80,80,.9)'; cx.lineWidth = 1 / zoom;
      for (const s of solids) cx.strokeRect(s.x, s.y, s.w, s.h);
    }
    if (showGrid) {
      cx.strokeStyle = 'rgba(255,255,255,.12)'; cx.lineWidth = 1 / zoom;
      for (let x = 0; x <= M.width; x++) { cx.beginPath(); cx.moveTo(x * T, 0); cx.lineTo(x * T, M.height * T); cx.stroke(); }
      for (let y = 0; y <= M.height; y++) { cx.beginPath(); cx.moveTo(0, y * T); cx.lineTo(M.width * T, y * T); cx.stroke(); }
    }
  }

  function resize() {
    const r = cv.getBoundingClientRect();
    cv.width = Math.round(r.width * devicePixelRatio); cv.height = Math.round(r.height * devicePixelRatio);
  }
  const world = (ev) => {
    const r = cv.getBoundingClientRect();
    return { x: cam.x + (ev.clientX - r.left) * devicePixelRatio / zoom, y: cam.y + (ev.clientY - r.top) * devicePixelRatio / zoom };
  };
  const KEYMAP = { ArrowUp: 'up', KeyW: 'up', ArrowDown: 'down', KeyS: 'down', ArrowLeft: 'left', KeyA: 'left', ArrowRight: 'right', KeyD: 'right' };
  addEventListener('keydown', (e) => { if (KEYMAP[e.code]) { keys[KEYMAP[e.code]] = true; e.preventDefault(); } });
  addEventListener('keyup', (e) => { if (KEYMAP[e.code]) keys[KEYMAP[e.code]] = false; });
  addEventListener('resize', resize);
  cv.addEventListener('pointermove', (e) => {
    mouseW = world(e);
    if (drag) { cam.x = drag.cx - (e.clientX - drag.x) * devicePixelRatio / zoom; cam.y = drag.cy - (e.clientY - drag.y) * devicePixelRatio / zoom; }
  });
  cv.addEventListener('pointerleave', () => { mouseW = null; });
  cv.addEventListener('pointerdown', (e) => {
    drag = { x: e.clientX, y: e.clientY, cx: cam.x, cy: cam.y, moved: false };
    follow = false; $('follow').classList.remove('on');
  });
  addEventListener('pointerup', (e) => {
    if (drag && Math.hypot(e.clientX - drag.x, e.clientY - drag.y) < 4 && M) {
      const w = world(e);
      const hit = objs.filter((ob) => w.x >= ob.o.x && w.x < ob.o.x + ob.e.w && w.y >= ob.o.y && w.y < ob.bottom)
        .sort((a, b) => b.bottom - a.bottom)[0];
      if (hit) status(`${hit.e.id}  ·  ${hit.e.foot[0]}×${hit.e.foot[1]} tiles  ·  ${hit.e.group}${hit.e.door ? '  ·  animated door' : ''}`);
    }
    drag = null;
  });
  cv.addEventListener('wheel', (e) => { e.preventDefault(); zoom = Math.max(1, Math.min(8, zoom + (e.deltaY < 0 ? 1 : -1))); }, { passive: false });
  $('zin').onclick = () => { zoom = Math.min(8, zoom + 1); };
  $('zout').onclick = () => { zoom = Math.max(1, zoom - 1); };
  const tog = (id, f) => { $(id).onclick = () => { const v = f(); $(id).classList.toggle('on', v); }; };
  tog('sh', () => (showSh = !showSh)); tog('col', () => (showCol = !showCol)); tog('grid', () => (showGrid = !showGrid));
  tog('follow', () => (follow = !follow));
  if (matchMedia('(pointer: coarse)').matches) $('pad').classList.add('show');
  for (const b of document.querySelectorAll('#pad button')) {
    const k = b.dataset.k;
    b.addEventListener('pointerdown', (e) => { keys[k] = true; e.preventDefault(); });
    for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) b.addEventListener(ev, () => { keys[k] = false; });
  }

  (async () => {
    C = await getJSON('catalog.json');
    const sel = $('map');
    for (const p of C.maps) {
      const id = p.split('/').pop().replace('.json', '');
      const env = C.envs[id];
      const o = document.createElement('option'); o.value = p; o.textContent = env ? env.title : id; sel.appendChild(o);
    }
    sel.onchange = () => loadMap(sel.value);
    const want = new URLSearchParams(location.search).get('map');
    if (want) sel.value = C.maps.find((p) => p.endsWith('/' + want + '.json')) || sel.value;
    await loadMap(sel.value);
    requestAnimationFrame(frame);
  })();
})();
