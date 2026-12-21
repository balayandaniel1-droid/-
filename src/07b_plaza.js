/* =====================================================================
   21b. ЛОББИ-ПЛОЩАДЬ: штаб в каньоне, три лифта в режимы, доска заданий, ларёк
   Координаты проекта (X, Z) → мир: x = X, z = 30 − Z.
   ===================================================================== */
const PLAZA_PADS = [
  { X: -11.5, Z: 31.2, title: 'ПОХОД', sub: 'Карты и сложность', color: 0x3fd27a, map: 'canyon', diff: null },
  { X: 0, Z: 37.3, title: 'БЕСКОНЕЧНЫЙ', sub: 'Волны без конца', color: 0xb26bff, map: 'canyon', diff: 'endless' },
  { X: 11.5, Z: 31.2, title: 'СОБЫТИЕ', sub: 'Ночь боссов · Кошмар', color: 0xff9a2e, map: 'canyon', diff: 'nightmare' }
];
function plW(X, Z) { return [X, 30 - Z]; }

function plazaSignTex(title, sub, color) {
  const t = canvasTex(640, 260, (g, w, h) => {
    const rr = (x, y, ww, hh, r) => { g.beginPath(); g.moveTo(x + r, y); g.lineTo(x + ww - r, y); g.quadraticCurveTo(x + ww, y, x + ww, y + r); g.lineTo(x + ww, y + hh - r); g.quadraticCurveTo(x + ww, y + hh, x + ww - r, y + hh); g.lineTo(x + r, y + hh); g.quadraticCurveTo(x, y + hh, x, y + hh - r); g.lineTo(x, y + r); g.quadraticCurveTo(x, y, x + r, y); g.closePath(); };
    g.clearRect(0, 0, w, h);
    rr(6, 6, w - 12, h - 12, 26); g.fillStyle = '#ffffff'; g.fill();
    g.save(); rr(6, 6, w - 12, h - 12, 26); g.clip(); g.fillStyle = hexCss(color); g.fillRect(0, 0, w, h * 0.56); g.restore();
    g.lineWidth = 10; g.strokeStyle = '#161922'; rr(6, 6, w - 12, h - 12, 26); g.stroke();
    g.beginPath(); g.moveTo(6, h * 0.56); g.lineTo(w - 6, h * 0.56); g.stroke();
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round';
    g.font = '900 ' + Math.round(h * 0.3) + 'px GameFont, Arial'; g.lineWidth = h * 0.07; g.strokeStyle = '#161922';
    g.strokeText(title, w / 2, h * 0.3); g.fillStyle = '#ffffff'; g.fillText(title, w / 2, h * 0.3);
    g.font = '800 ' + Math.round(h * 0.2) + 'px GameFont, Arial'; g.fillStyle = '#2b3040'; g.fillText(sub, w / 2, h * 0.78);
  }, {});
  t.userData.owned = true;
  return t;
}
function plazaBoardTex() {
  const r = seeded(4);
  return canvasTex(512, 320, (g, w, h) => {
    g.fillStyle = '#8b5a33'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 9; i++) { g.fillStyle = i % 2 ? '#94613a' : '#83532e'; g.fillRect(0, i * 36, w, 34); }
    for (const n of [[30, 30, 120, 140, '#fff6dc'], [170, 40, 130, 120, '#ffe9a8'], [320, 26, 150, 150, '#fff6dc'], [60, 190, 170, 100, '#ffe9a8'], [260, 185, 200, 110, '#fff6dc']]) {
      g.save(); g.translate(n[0] + n[2] / 2, n[1] + n[3] / 2); g.rotate((r() - 0.5) * 0.12);
      g.fillStyle = 'rgba(0,0,0,0.25)'; g.fillRect(-n[2] / 2 + 5, -n[3] / 2 + 6, n[2], n[3]);
      g.fillStyle = n[4]; g.fillRect(-n[2] / 2, -n[3] / 2, n[2], n[3]);
      g.fillStyle = '#c9a36a'; for (let k = 0; k < 4; k++) g.fillRect(-n[2] / 2 + 14, -n[3] / 2 + 22 + k * 22, n[2] - 28 - (k % 2) * 30, 7);
      g.fillStyle = '#d6453b'; g.beginPath(); g.arc(0, -n[3] / 2 + 8, 7, 0, 6.3); g.fill(); g.restore();
    }
  }, {});
}
function plazaEmblemTex() {
  return canvasTex(512, 512, (g, w) => {
    g.clearRect(0, 0, w, w);
    g.fillStyle = 'rgba(47,127,216,0.85)'; g.beginPath(); g.arc(256, 256, 250, 0, 6.3); g.fill();
    g.lineWidth = 26; g.strokeStyle = 'rgba(230,240,255,0.9)'; g.beginPath(); g.arc(256, 256, 200, 0, 6.3); g.stroke();
    g.fillStyle = 'rgba(230,240,255,0.9)'; g.fillRect(150, 190, 212, 140); g.fillRect(140, 170, 232, 24);
    g.fillStyle = 'rgba(47,127,216,0.95)'; g.beginPath(); g.arc(256, 260, 52, 0, 6.3); g.fill();
    g.fillStyle = 'rgba(230,240,255,0.9)'; g.beginPath(); g.arc(256, 260, 24, 0, 6.3); g.fill();
  }, {});
}

function buildPlaza() {
  const P = PRESETS.canyon;
  const sc = new THREE.Scene();
  L.env = makeEnvMap(P);
  sc.environment = L.env;
  sc.fog = new THREE.FogExp2(P.fog, P.fogD * 0.9);
  L.sky = makeSky(P);
  sc.add(L.sky);
  makeLights(sc, P, 80);
  L.scene = sc;
  L.obstacles = [];
  L.gates = [];
  L.terminals = [];
  L.npcs = [];
  L.display = [];
  L.displayGroup = null;
  L.cell = null;
  const R = seeded(31);
  const mb = new MB();
  // песок вокруг и бетонная площадь
  const sand = sandTex(5);
  sand.repeat.set(30, 30);
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), new THREE.MeshStandardMaterial({ map: sand, roughness: 0.95 }));
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  sc.add(ground);
  const ct = canvasTex(512, 512, (g, w, h) => {
    const r = seeded(8);
    g.fillStyle = '#b8b0a3'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 40; i++) blot(g, r() * w, r() * h, 20 + r() * 60, r() < 0.5 ? 'rgba(150,140,125,A)' : 'rgba(210,202,190,A)', 0.25);
    speckle(g, 0, 0, w, h, 1800, ['#a79f92', '#c6beb2', '#9d9588'], 1, 2.2, r);
    g.strokeStyle = 'rgba(90,82,72,0.55)'; g.lineWidth = 3;
    for (let i = 0; i <= 4; i++) { g.beginPath(); g.moveTo(i * w / 4, 0); g.lineTo(i * w / 4, h); g.stroke(); g.beginPath(); g.moveTo(0, i * h / 4); g.lineTo(w, i * h / 4); g.stroke(); }
  }, { repeat: true });
  ct.repeat.set(6, 5);
  const plaza = new THREE.Mesh(rbox(52, 0.3, 46, 0.12, 2), new THREE.MeshStandardMaterial({ map: ct, roughness: 0.9 }));
  const pc = plW(0, 31);
  plaza.position.set(pc[0], -0.15, pc[1]);
  plaza.receiveShadow = true;
  sc.add(plaza);
  const emb = new THREE.Mesh(new THREE.PlaneGeometry(10, 10), new THREE.MeshStandardMaterial({ map: plazaEmblemTex(), transparent: true, roughness: 0.8, depthWrite: false }));
  emb.rotation.x = -Math.PI / 2;
  const ep = plW(0, 22);
  emb.position.set(ep[0], 0.02, ep[1]);
  sc.add(emb);
  // стены каньона вокруг площади
  const slab = (w, h, d) => jitterGeo(new THREE.BoxGeometry(w, h, d, 2, 1, 2), 0.4, R);
  for (let x = -62; x < 64; x += 8.5) {
    let y = 0;
    for (let li = 0; y < 15; li++) { const h = 2.2 + R() * 1.6; mb.add('rock', slab(9.5 + R() * 1.5, h, 8 + R() * 2), CANYON_STRATA[(li + Math.abs(Math.round(x / 8.5))) % 6], x, y + h / 2, -82 - li * 0.4 + (R() - 0.5), 0, 0, 0); y += h - 0.05; }
  }
  for (const sx of [-1, 1]) for (let z = 26; z > -82; z -= 8.5) {
    let y = 0;
    for (let li = 0; y < 15; li++) { const h = 2.2 + R() * 1.6; mb.add('rock', slab(8 + R() * 2, h, 9.5 + R() * 1.5), CANYON_STRATA[(li + Math.abs(Math.round(z / 8.5))) % 6], sx * (52 + li * 0.4) + (R() - 0.5), y + h / 2, z, 0, 0, 0); y += h - 0.05; }
  }
  // ангар штаба
  {
    const hp = plW(0, 66);
    mb.push().tr(hp[0], 0, hp[1]);
    mb.rb('concrete', 0x8b9198, 30, 9, 12, 0.5, 0, 4.5, 0, 0, 0, 0, 2);
    mb.rb('plastic', 0x3a414c, 31, 1.0, 13, 0.3, 0, 9.3, 0);
    mb.box('plastic', 0x2f7fd8, 31.05, 0.5, 13.05, 0, 8.4, 0);
    mb.rb('matte', 0x2f3540, 11, 6.5, 0.4, 0.1, 0, 3.25, 6.05);
    for (let i = 0; i < 8; i++) mb.box('metal', 0x454d5a, 10.8, 0.08, 0.06, 0, 0.6 + i * 0.75, 6.28);
    for (let i = 0; i < 10; i++) mb.box('plastic', i % 2 ? 0x1d1f24 : 0xf2c12e, 1.1, 0.35, 0.08, -4.95 + i * 1.1, 6.75, 6.3);
    for (const x of [-11, -7.5, 7.5, 11]) mb.rb('glass', 0x8fc7ff, 2.4, 1.6, 0.2, 0.1, x, 5.2, 6.05);
    mb.cyl('metal', 0x9aa6b8, 0.3, 7, -10, 13, -2, 0, 0, 0, 10);
    mb.add('plastic', new THREE.SphereGeometry(1, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2.6), 0xe8edf3, -10, 16.6, -2, -0.9, 0.4, 0, 3.2, 3.2, 3.2);
    mb.pop();
    L.obstacles.push({ x: hp[0] - 9, z: hp[1], r: 7 }, { x: hp[0], z: hp[1], r: 7 }, { x: hp[0] + 9, z: hp[1], r: 7 });
    const banner = new THREE.Mesh(new THREE.PlaneGeometry(4.2, 4.2), new THREE.MeshStandardMaterial({ map: plazaEmblemTex(), transparent: true, roughness: 0.7 }));
    banner.position.set(hp[0], 7.6, hp[1] + 6.3);
    sc.add(banner);
  }
  // прожекторные вышки
  for (const [X, Z] of [[-22, 50], [22, 50]]) {
    const p = plW(X, Z);
    for (const sx of [-0.8, 0.8]) for (const sz of [-0.8, 0.8]) mb.box('metal', 0x5b6270, 0.18, 12, 0.18, p[0] + sx, 6, p[1] + sz);
    mb.rb('metal', 0x3d434e, 2.6, 1.2, 0.8, 0.1, p[0], 12.4, p[1] + 0.3);
    for (const x of [-0.7, 0, 0.7]) mb.sph('glow', 0xfff3c4, 0.28, p[0] + x, 12.4, p[1] + 0.75, 1, 1, 0.4);
    L.obstacles.push({ x: p[0], z: p[1], r: 1.4 });
  }
  // лифты
  for (const pd of PLAZA_PADS) {
    const [x, z] = plW(pd.X, pd.Z), col = new THREE.Color(pd.color);
    mb.cyl('metal', 0x4b5260, 3.3, 0.35, x, 0.17, z, 0, 0, 0, 48);
    mb.cyl('plastic', 0xc9d1dc, 3.0, 0.1, x, 0.38, z, 0, 0, 0, 48);
    for (const sd of [-1, 1]) { mb.rb('metal', 0xd7dde6, 0.6, 5.2, 0.6, 0.12, x + sd * 3.35, 2.6, z); mb.box('glow', col, 0.3, 4.2, 0.05, x + sd * 3.35, 2.6, z + 0.31); }
    mb.rb('metal', 0xd7dde6, 7.6, 0.7, 0.7, 0.2, x, 5.4, z);
    mb.box('glow', col, 6.6, 0.18, 0.05, x, 5.4, z + 0.36);
    const ringMat = new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.9, toneMapped: false });
    const ring = new THREE.Mesh(new THREE.RingGeometry(2.1, 2.7, 64), ringMat);
    ring.rotation.x = -Math.PI / 2;
    ring.position.set(x, 0.45, z);
    sc.add(ring);
    const core = new THREE.Mesh(new THREE.CircleGeometry(2.1, 64), new THREE.MeshBasicMaterial({ color: col.clone().lerp(new THREE.Color(0xffffff), 0.35), transparent: true, opacity: 0.55, toneMapped: false }));
    core.rotation.x = -Math.PI / 2;
    core.position.set(x, 0.44, z);
    sc.add(core);
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(2.4, 2.7, 5, 40, 1, true), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.16, depthWrite: false, side: THREE.DoubleSide, toneMapped: false }));
    beam.position.set(x, 2.9, z);
    sc.add(beam);
    const sign = new THREE.Mesh(new THREE.PlaneGeometry(6.4, 2.6), new THREE.MeshBasicMaterial({ map: plazaSignTex(pd.title, pd.sub, pd.color), transparent: true, toneMapped: false }));
    sign.position.set(x, 7.6, z);
    sign.rotation.x = -0.32;
    sc.add(sign);
    for (const sd of [-1, 1]) mb.cyl('metal', 0x8e99ab, 0.06, 1.2, x + sd * 1.8, 6.1, z, 0, 0, 0, 6);
    L.obstacles.push({ x: x - 3.35, z, r: 0.6 }, { x: x + 3.35, z, r: 0.6 });
    L.gates.push({ map: pd.map, diff: pd.diff, title: pd.title, sub: pd.sub, pmat: { uniforms: { time: { value: 0 } } }, ring, fx: x, fz: z, color: pd.color });
  }
  // доска заданий
  {
    const g = new THREE.Group();
    const m2 = new MB();
    for (const sx of [-2.2, 2.2]) m2.box('wood', 0x6b4426, 0.3, 4.4, 0.3, sx, 2.2, 0);
    m2.box('wood', 0x7a4d2a, 5.2, 3.3, 0.25, 0, 2.75, 0);
    m2.add('wood', new THREE.ConeGeometry(3.6, 1.0, 4, 1), 0xa8432f, 0, 4.85, 0, 0, Math.PI / 4, 0, 1, 1, 0.35);
    m2.sph('glow', 0xffcd2e, 0.55, 0, 6.0, 0.1, 1, 1, 0.3);
    g.add(m2.build({ receive: true }));
    const notes = new THREE.Mesh(new THREE.PlaneGeometry(4.8, 3.0), new THREE.MeshStandardMaterial({ map: plazaBoardTex(), roughness: 0.9 }));
    notes.position.set(0, 2.75, 0.14);
    g.add(notes);
    const p = plW(-15.5, 27.5);
    g.position.set(p[0], 0, p[1]);
    g.rotation.y = 0.55;
    sc.add(g);
    L.obstacles.push({ x: p[0], z: p[1], r: 2.6 });
    L.terminals.push({ kind: 'quests', x: p[0] + 1.5, z: p[1] + 2.5, text: 'Доска заданий', sub: 'Задания и награды' });
  }
  // ларёк-магазин
  {
    const p = plW(15.5, 27);
    mb.push().tr(p[0], 0, p[1]).ry(-0.6);
    mb.rb('metal', 0x3f7f4f, 6.0, 2.9, 2.6, 0.08, 0, 1.45, 0, 0, 0, 0, 2);
    mb.box('matte', 0x2a2420, 4.0, 1.4, 0.1, 0, 1.7, 1.33);
    mb.rb('wood', 0x9a6a3c, 4.4, 0.18, 1.2, 0.05, 0, 0.95, 1.8);
    for (let i = 0; i < 7; i++) mb.box('cloth', i % 2 ? 0xf1f1ee : 0xd23b3b, 0.86, 0.06, 1.6, -2.58 + i * 0.86, 3.25, 1.95, 0.35, 0, 0);
    mb.rb('wood', 0xc98a4a, 0.9, 0.7, 0.7, 0.05, -1.2, 1.4, 1.75);
    mb.rb('metal', 0x5b3f9c, 0.8, 0.6, 0.6, 0.05, 0.2, 1.35, 1.75);
    mb.rb('wood', 0xc98a4a, 0.7, 0.55, 0.6, 0.05, 1.4, 1.3, 1.75);
    mb.pop();
    L.obstacles.push({ x: p[0], z: p[1], r: 3.2 });
    L.terminals.push({ kind: 'shop', x: p[0] - 1.6, z: p[1] + 2.6, text: 'Магазин', sub: 'Ящики с юнитами' });
    L.terminals.push({ kind: 'squad', x: p[0] - 4.5, z: p[1] + 5, text: 'Отряд', sub: 'Юниты и прокачка' });
  }
  // мешки, бочки, кактусы, фонари
  for (const [x0, z0, x1, z1] of [[-25, 41, -18, 48], [25, 41, 18, 48], [-24, 14, -24, 20], [24, 14, 24, 20]]) {
    const a = plW(x0, z0), b = plW(x1, z1), n = Math.floor(Math.hypot(b[0] - a[0], b[1] - a[1]) / 0.92), ang = Math.atan2(b[1] - a[1], b[0] - a[0]);
    for (let row = 0; row < 3; row++) for (let i = 0; i < n; i++) {
      const t = (i + (row % 2) * 0.5) / n;
      if (t > 1) continue;
      mb.rb('cloth', R() < 0.5 ? 0xb39a6c : 0x9f8659, 0.95, 0.38, 0.5, 0.16, a[0] + (b[0] - a[0]) * t, 0.34 + row * 0.36, a[1] + (b[1] - a[1]) * t, 0, -ang, 0);
    }
  }
  for (const [X, Z, ry] of [[17.5, 27, 0.3], [18.5, 28.2, 1.2], [-18.5, 30, 2.1]]) { const p = plW(X, Z); cyBarrel(mb, p[0], p[1], ry, false); L.obstacles.push({ x: p[0], z: p[1], r: 0.7 }); }
  for (const [X, Z] of [[-30, 44], [31, 40], [-40, 10], [40, 6]]) { const p = plW(X, Z); cyCactus(mb, p[0], p[1], 0.9, R() * 6, R); L.obstacles.push({ x: p[0], z: p[1], r: 1.1 }); }
  for (const [X, Z] of [[-20, 16], [20, 16]]) {
    const p = plW(X, Z);
    mb.cyl('metal', 0x4a5263, 0.1, 5, p[0], 2.5, p[1], 0, 0, 0, 8);
    mb.rb('metal', 0x3d434e, 0.9, 0.3, 0.5, 0.08, p[0], 5.0, p[1]);
    mb.box('glow', 0xfff3c4, 0.7, 0.05, 0.35, p[0], 4.84, p[1]);
    L.obstacles.push({ x: p[0], z: p[1], r: 0.4 });
  }
  sc.add(mb.build({ receive: true }));
  // другие игроки (для живости)
  for (const [X, Z, o, ry] of [[-12.8, 31.7, { shirt: 0xd8435a, pants: 0x2b2f3a, hair: 0xe8c25a, cap: 0x2f7fd8 }, 0.2], [-10.3, 30.8, { shirt: 0x3a9d5a, pants: 0x2b4ea8, hair: 0x2d1f16 }, -0.2], [-10.5, 27, { shirt: 0x7a55c9, pants: 0x30343f, hair: 0x1d1d1d }, -0.6]]) {
    const a = buildAvatar(o), p = plW(X, Z);
    a.root.position.set(p[0], Z > 30 ? 0.45 : 0, p[1]);
    a.root.rotation.y = ry;
    sc.add(a.root);
  }
  // игрок
  const rig = buildAvatar(Save.data.avatar);
  const sp = plW(0.3, 17.5);
  rig.root.position.set(sp[0], 0, sp[1]);
  sc.add(rig.root);
  const blob = blobShadow(1.6);
  sc.add(blob);
  L.player = { rig, blob, pos: new V3(sp[0], 0, sp[1]), vel: new V3(), yaw: Math.PI, vy: 0, y: 0, walk: 0, moving: 0 };
  L.cam.yaw = L.cam.tyaw = 0;
  L.cam.pitch = L.cam.tpitch = 0.42;
  L.cam.dist = L.cam.tdist = 14;
}
