/* =====================================================================
   11. МОДЕЛИ АЛЬЯНСА
   ===================================================================== */
const COL = {
  suit: 0x1b1e24,
  pants: 0x17191e,
  shirt: 0xeceff2,
  tie: 0x8e1b1b,
  shoe: 0x0b0c0e,
  glove: 0x15171a,
  camBody: 0x2a2e35,
  camDark: 0x111317,
  lens: 0x0c1828,
  rec: 0xff2a2a,
  spkBody: 0x141519,
  spkCone: 0x2a2c30,
  spkRim: 0x0a0a0b,
  gold: 0xd4a537,
  armor: 0x3a414b,
  armor2: 0x58616d
};
function shadeHex(hex, k) {
  const c = new THREE.Color(hex);
  c.multiplyScalar(k);
  return c;
}
MB.prototype.seg = function (mat, color, a, b, r, segs) {
  const dir = _v1.set(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
  const len = dir.length();
  dir.divideScalar(len || 1);
  const q = new THREE.Quaternion().setFromUnitVectors(new V3(0, 1, 0), dir);
  const e = new THREE.Euler().setFromQuaternion(q);
  return this.add(mat, G.cyl(segs || 8), color, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, e.x, e.y, e.z, r * 2, len, r * 2);
};

// ---------- Головы ----------
function headCamera(mb, t, big) {
  const k = big ? 1.5 : 1.22;
  mb.push().sc(k);
  mb.rb('plastic', COL.camBody, 0.34, 0.3, 0.4, 0.05, 0, 0.17, -0.02, 0, 0, 0, 3);
  mb.rb('plastic', COL.camDark, 0.36, 0.06, 0.42, 0.02, 0, 0.035, -0.02);
  mb.cyl('plastic', COL.camDark, 0.112, 0.16, 0, 0.18, 0.245, Math.PI / 2, 0, 0, 24);
  mb.cyl('metal', 0xa1a8b0, 0.126, 0.03, 0, 0.18, 0.315, Math.PI / 2, 0, 0, 24);
  mb.cyl('glass', COL.lens, 0.098, 0.02, 0, 0.18, 0.328, Math.PI / 2, 0, 0, 24);
  mb.sph('glass', 0x2c5c9e, 0.05, 0, 0.18, 0.334, 1, 1, 0.25);
  mb.box('plastic', COL.camDark, 0.05, 0.05, 0.3, 0, 0.36, -0.02);
  mb.box('plastic', COL.camDark, 0.04, 0.05, 0.04, 0, 0.335, 0.1);
  mb.box('plastic', COL.camDark, 0.04, 0.05, 0.04, 0, 0.335, -0.14);
  mb.sph('glow', COL.rec, 0.018, 0.12, 0.3, 0.17, 1, 1, 1, 10);
  mb.box('metal', 0x5c636c, 0.02, 0.16, 0.22, 0.176, 0.17, -0.04);
  mb.rb('plastic', COL.camDark, 0.1, 0.08, 0.12, 0.02, -0.17, 0.27, -0.14);
  if (t >= 3) mb.box('metal', COL.gold, 0.352, 0.02, 0.41, 0, 0.3, -0.02);
  if (big) {
    mb.cyl('plastic', COL.camDark, 0.04, 0.1, 0.2, 0.22, 0.05, 0, 0, Math.PI / 2, 10);
    mb.sph('glow', 0xfff2c4, 0.03, 0.26, 0.22, 0.05);
  }
  mb.pop();
}
function headSpeaker(mb, t, big) {
  const k = big ? 1.4 : 1.15;
  mb.push().sc(k);
  mb.rb('plastic', COL.spkBody, 0.38, 0.48, 0.3, 0.04, 0, 0.25, -0.01, 0, 0, 0, 3);
  mb.add('matte', G.torus(0.13, 0.022, 28), COL.spkRim, 0, 0.18, 0.143);
  mb.add('matte', G.cylT(0.125, 0.045, 24), COL.spkCone, 0, 0.18, 0.12, Math.PI / 2, 0, 0, 1, 0.06, 1);
  mb.sph('plastic', 0x3b3d42, 0.042, 0, 0.18, 0.14, 1, 1, 0.55);
  mb.add('matte', G.torus(0.062, 0.013, 20), COL.spkRim, 0, 0.39, 0.143);
  mb.add('matte', G.cylT(0.058, 0.02, 16), COL.spkCone, 0, 0.39, 0.13, Math.PI / 2, 0, 0, 1, 0.04, 1);
  mb.sph('metal', 0x9aa1a8, 0.022, 0, 0.39, 0.14, 1, 1, 0.6);
  for (const sx of [-1, 1]) for (const sy of [0.04, 0.46]) mb.sph('metal', 0x8a9097, 0.01, sx * 0.16, sy, 0.15, 1, 1, 0.5, 8);
  mb.box('plastic', 0x24262b, 0.3, 0.02, 0.02, 0, 0.29, 0.152);
  if (t >= 3) mb.box('metal', COL.gold, 0.39, 0.02, 0.31, 0, 0.5, -0.01);
  mb.pop();
}
function headTv(mb, t, big) {
  const k = big ? 1.45 : 1.12;
  mb.push().sc(k);
  mb.rb('plastic', 0x3e3a34, 0.5, 0.38, 0.38, 0.05, 0, 0.21, 0, 0, 0, 0, 3);
  mb.rb('plastic', 0x34312c, 0.34, 0.26, 0.22, 0.05, 0, 0.21, -0.23);
  mb.rb('plastic', 0x161616, 0.38, 0.29, 0.03, 0.03, -0.045, 0.22, 0.19);
  mb.cyl('metal', 0x9aa1a8, 0.024, 0.03, 0.19, 0.29, 0.195, Math.PI / 2, 0, 0, 12);
  mb.cyl('metal', 0x9aa1a8, 0.024, 0.03, 0.19, 0.2, 0.195, Math.PI / 2, 0, 0, 12);
  mb.box('plastic', 0x1f1d1a, 0.06, 0.08, 0.02, 0.19, 0.11, 0.195);
  mb.seg('metal', 0xb8bec5, [0.02, 0.4, -0.04], [0.2, 0.72, -0.1], 0.008, 6);
  mb.seg('metal', 0xb8bec5, [-0.02, 0.4, -0.04], [-0.2, 0.72, -0.1], 0.008, 6);
  mb.sph('metal', 0xb8bec5, 0.02, 0.2, 0.72, -0.1);
  mb.sph('metal', 0xb8bec5, 0.02, -0.2, 0.72, -0.1);
  mb.rb('plastic', 0x2c2a26, 0.14, 0.04, 0.1, 0.015, 0, 0.415, -0.04);
  if (t >= 3) mb.box('metal', COL.gold, 0.51, 0.02, 0.39, 0, 0.405, 0);
  mb.pop();
}
function headClock(mb, t) {
  mb.cyl('metal', COL.gold, 0.25, 0.13, 0, 0.27, 0, Math.PI / 2, 0, 0, 40);
  mb.add('metal', G.torus(0.235, 0.022, 40), 0xe0b84a, 0, 0.27, 0.066);
  mb.cyl('plastic', 0xf3eee0, 0.218, 0.02, 0, 0.27, 0.062, Math.PI / 2, 0, 0, 40);
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    const L = i % 3 === 0 ? 0.04 : 0.022;
    mb.box('plastic', 0x1d1d1d, 0.012, L, 0.01, Math.sin(a) * 0.185, 0.27 + Math.cos(a) * 0.185, 0.075, 0, 0, -a);
  }
  mb.sph('metal', COL.gold, 0.035, 0, 0.545, 0);
  mb.add('metal', G.torus(0.03, 0.008, 14), COL.gold, 0, 0.59, 0);
  mb.sph('metal', COL.gold, 0.045, 0.21, 0.49, 0);
  mb.sph('metal', COL.gold, 0.045, -0.21, 0.49, 0);
  if (t >= 2) mb.add('glow', G.torus(0.25, 0.008, 40), 0x8fd3ff, 0, 0.27, 0.07);
}

// ---------- Оружие (в системе координат кисти: вперёд = -Y, верх = +Z) ----------
function addWeapon(mb, kind, t) {
  const gm = 0x1c1e22, gm2 = 0x2c3036;
  if (kind === 'pistol') {
    mb.rb('plastic', gm2, 0.05, 0.22, 0.09, 0.015, 0, -0.08, 0.07);
    mb.rb('plastic', gm, 0.045, 0.1, 0.12, 0.015, 0, 0.0, 0.0, -0.25);
    mb.cyl('metal', 0x50565e, 0.017, 0.07, 0, -0.22, 0.085, 0, 0, 0, 10);
    return [0, -0.27, 0.085];
  }
  if (kind === 'rifle') {
    mb.rb('plastic', gm2, 0.06, 0.55, 0.1, 0.015, 0, -0.14, 0.06);
    mb.rb('plastic', gm, 0.05, 0.26, 0.09, 0.015, 0, 0.24, 0.04);
    mb.rb('plastic', gm, 0.04, 0.08, 0.16, 0.01, 0, -0.1, -0.05, 0.25);
    mb.cyl('metal', 0x50565e, 0.019, 0.26, 0, -0.52, 0.075, 0, 0, 0, 10);
    mb.rb('plastic', gm, 0.035, 0.1, 0.05, 0.01, 0, -0.12, 0.13);
    if (t >= 2) mb.cyl('glass', 0x183a5a, 0.022, 0.1, 0, -0.12, 0.16, 0, 0, 0, 10);
    return [0, -0.66, 0.075];
  }
  if (kind === 'sniper') {
    mb.rb('plastic', 0x2a3022, 0.06, 0.7, 0.1, 0.015, 0, -0.16, 0.06);
    mb.rb('plastic', 0x2a3022, 0.05, 0.3, 0.11, 0.02, 0, 0.3, 0.04);
    mb.cyl('metal', 0x3e444b, 0.018, 0.6, 0, -0.8, 0.075, 0, 0, 0, 10);
    mb.cyl('metal', 0x111214, 0.035, 0.32, 0, -0.16, 0.16, 0, 0, 0, 14);
    mb.cyl('glass', 0x2a5a90, 0.03, 0.01, 0, -0.325, 0.16, 0, 0, 0, 14);
    mb.cyl('metal', 0x2a2c2f, 0.03, 0.12, 0, -1.08, 0.075, 0, 0, 0, 10);
    return [0, -1.16, 0.075];
  }
  if (kind === 'launcher') {
    mb.cyl('plastic', 0x3d4a2c, 0.09, 0.95, 0, -0.18, 0.13, 0, 0, 0, 18);
    mb.cyl('plastic', 0x2c3520, 0.1, 0.08, 0, -0.64, 0.13, 0, 0, 0, 18);
    mb.cyl('plastic', 0x2c3520, 0.1, 0.08, 0, 0.28, 0.13, 0, 0, 0, 18);
    mb.rb('plastic', gm, 0.04, 0.12, 0.14, 0.01, 0, 0.02, 0.02);
    mb.rb('plastic', gm, 0.05, 0.1, 0.08, 0.01, 0, -0.18, 0.25);
    return [0, -0.7, 0.13];
  }
  if (kind === 'tablet') {
    mb.rb('plastic', 0x1b1d21, 0.24, 0.02, 0.32, 0.015, 0, -0.06, 0.05, 0.3);
    mb.box('glow', 0x5fd4ff, 0.2, 0.005, 0.27, 0, -0.05, 0.06, 0.3);
    return [0, -0.1, 0.1];
  }
  return [0, -0.1, 0];
}

// ---------- Агент (камерамен / спикермен / ТВ-мен / часовщик) ----------
function buildAgent(cfg) {
  const t = cfg.tier || 0;
  const suit = cfg.suit !== undefined ? cfg.suit : COL.suit;
  const root = new THREE.Group();
  const body = new THREE.Group();
  root.add(body);

  const leg = (side) => {
    const p = new THREE.Group();
    p.position.set(side * 0.12, 0.92, 0);
    const mb = new MB();
    mb.rb('cloth', COL.pants, 0.2, 0.86, 0.23, 0.06, 0, -0.43, 0);
    mb.rb('plastic', COL.shoe, 0.19, 0.11, 0.31, 0.045, 0, -0.865, 0.05);
    if (t >= 2) mb.rb('metal', COL.armor, 0.2, 0.14, 0.08, 0.03, 0, -0.42, 0.1);
    p.add(mb.build());
    body.add(p);
    return p;
  };
  const legL = leg(-1);
  const legR = leg(1);

  const torso = new THREE.Group();
  torso.position.set(0, 0.92, 0);
  body.add(torso);
  const tb = new MB();
  tb.rb('cloth', COL.pants, 0.42, 0.18, 0.24, 0.06, 0, 0.04, 0);
  tb.rb('cloth', suit, 0.54, 0.62, 0.3, 0.09, 0, 0.4, 0, 0, 0, 0, 3);
  tb.box('cloth', COL.shirt, 0.15, 0.34, 0.02, 0, 0.53, 0.142);
  tb.box('cloth', cfg.tie || COL.tie, 0.055, 0.3, 0.02, 0, 0.47, 0.152);
  tb.box('cloth', cfg.tie || COL.tie, 0.075, 0.05, 0.025, 0, 0.635, 0.152);
  const lap = shadeHex(suit, 0.75);
  tb.box('cloth', lap, 0.065, 0.3, 0.02, 0.087, 0.55, 0.147, 0, 0, 0.32);
  tb.box('cloth', lap, 0.065, 0.3, 0.02, -0.087, 0.55, 0.147, 0, 0, -0.32);
  tb.rb('cloth', COL.shirt, 0.24, 0.07, 0.22, 0.03, 0, 0.72, 0);
  tb.sph('plastic', 0x0a0a0a, 0.012, 0, 0.3, 0.145, 1, 1, 0.6, 8);
  tb.sph('plastic', 0x0a0a0a, 0.012, 0, 0.21, 0.145, 1, 1, 0.6, 8);
  tb.box('cloth', 0x0d0e10, 0.5, 0.05, 0.285, 0, 0.12, 0);
  if (t >= 1) {
    tb.rb('plastic', 0x24272c, 0.09, 0.07, 0.05, 0.015, 0.16, 0.12, 0.15);
    tb.rb('plastic', 0x24272c, 0.09, 0.07, 0.05, 0.015, -0.16, 0.12, 0.15);
  }
  if (t >= 2) {
    tb.rb('metal', COL.armor, 0.2, 0.09, 0.27, 0.03, 0.27, 0.69, 0, 0, 0, -0.25);
    tb.rb('metal', COL.armor, 0.2, 0.09, 0.27, 0.03, -0.27, 0.69, 0, 0, 0, 0.25);
  }
  if (t >= 3) {
    tb.rb('metal', 0x2c323a, 0.44, 0.34, 0.07, 0.03, 0, 0.42, 0.155);
    tb.box('metal', COL.gold, 0.44, 0.018, 0.075, 0, 0.6, 0.158);
  }
  if (t >= 4) tb.box('glow', cfg.accent || 0x45c7ff, 0.3, 0.018, 0.01, 0, 0.36, 0.195);
  if (cfg.gear === 'backpack') {
    tb.rb('plastic', 0x2b3036, 0.36, 0.42, 0.18, 0.04, 0, 0.42, -0.22);
    tb.cyl('metal', 0x8a9098, 0.012, 0.5, 0.12, 0.85, -0.24, 0, 0, 0, 6);
    tb.sph('glow', 0x45ff9a, 0.02, 0.12, 1.1, -0.24);
    tb.box('glow', 0x45ff9a, 0.2, 0.02, 0.01, 0, 0.52, -0.313);
  }
  torso.add(tb.build());

  const head = new THREE.Group();
  head.position.set(0, 0.74, 0);
  torso.add(head);
  const hb = new MB();
  hb.cyl('skin', 0xd9a882, 0.06, 0.07, 0, 0.0, 0, 0, 0, 0, 10);
  let screen = null, hands = null;
  if (cfg.head === 'speaker') headSpeaker(hb, t);
  else if (cfg.head === 'tv') headTv(hb, t);
  else if (cfg.head === 'clock') headClock(hb, t);
  else headCamera(hb, t, cfg.head === 'camera_big');
  head.add(hb.build());
  if (cfg.head === 'tv') {
    const sm = new THREE.MeshBasicMaterial({ color: 0x9fd8ff, toneMapped: false });
    sm.userData.owned = true;
    screen = new THREE.Mesh(rbox(0.33, 0.25, 0.02, 0.03), sm);
    screen.position.set(-0.045, 0.22, 0.207);
    head.add(screen);
  }
  if (cfg.head === 'clock') {
    hands = { h: new THREE.Group(), m: new THREE.Group() };
    const hm = new MB();
    hm.box('plastic', 0x151515, 0.018, 0.11, 0.008, 0, 0.05, 0);
    const mm = new MB();
    mm.box('plastic', 0x151515, 0.012, 0.16, 0.008, 0, 0.075, 0);
    hands.h.add(hm.build({ cast: false }));
    hands.m.add(mm.build({ cast: false }));
    hands.h.position.set(0, 0.27, 0.078);
    hands.m.position.set(0, 0.27, 0.084);
    head.add(hands.h, hands.m);
  }

  const arm = (side) => {
    const p = new THREE.Group();
    p.position.set(side * 0.335, 0.64, 0);
    torso.add(p);
    const mb = new MB();
    mb.rb('cloth', suit, 0.15, 0.6, 0.17, 0.05, 0, -0.28, 0);
    mb.box('cloth', COL.shirt, 0.12, 0.04, 0.14, 0, -0.585, 0);
    mb.rb('plastic', COL.glove, 0.11, 0.13, 0.12, 0.04, 0, -0.66, 0);
    if (t >= 2) mb.rb('metal', COL.armor, 0.16, 0.18, 0.18, 0.03, 0, -0.43, 0);
    p.add(mb.build());
    return p;
  };
  const armL = arm(-1);
  const armR = arm(1);
  const weapon = new THREE.Group();
  weapon.position.set(0, -0.66, 0);
  armR.add(weapon);
  const wm = new MB();
  const mz = addWeapon(wm, cfg.weapon || 'none', t);
  if (!wm.empty()) weapon.add(wm.build());
  const muzzle = new THREE.Object3D();
  muzzle.position.set(mz[0], mz[1], mz[2]);
  weapon.add(muzzle);

  const rig = { kind: 'agent', root, body, legL, legR, torso, head, armL, armR, weapon, muzzle, screen, hands, cfg, recoil: 0, walk: 0, pose: cfg.pose || 'aim', headH: 1.95 };
  setAgentPose(rig, rig.pose);
  return rig;
}

function setAgentPose(rig, pose) {
  rig.pose = pose;
  const w = rig.cfg.weapon;
  if (pose === 'aim' && (w === 'pistol')) {
    rig.armR.rotation.set(-1.5, 0, 0);
    rig.armL.rotation.set(-1.42, 0, -0.42);
  } else if (pose === 'aim' && (w === 'rifle' || w === 'sniper' || w === 'launcher')) {
    rig.armR.rotation.set(-1.5, 0, 0.05);
    rig.armL.rotation.set(-1.3, 0, -0.55);
  } else if (pose === 'aim' && w === 'tablet') {
    rig.armR.rotation.set(-0.9, 0, 0.2);
    rig.armL.rotation.set(-0.9, 0, -0.35);
  } else if (pose === 'cast') {
    rig.armR.rotation.set(-0.35, 0, 0.35);
    rig.armL.rotation.set(-0.35, 0, -0.35);
  } else {
    rig.armR.rotation.set(0.05, 0, 0.08);
    rig.armL.rotation.set(0.05, 0, -0.08);
  }
}

// ---------- Титаны ----------
function buildTitan(cfg) {
  const t = cfg.tier || 0;
  const accent = cfg.accent || 0x45c7ff;
  const A = COL.armor, A2 = COL.armor2;
  const root = new THREE.Group();
  const body = new THREE.Group();
  root.add(body);
  const leg = (side) => {
    const p = new THREE.Group();
    p.position.set(side * 0.24, 1.18, 0);
    const mb = new MB();
    mb.rb('metal', A, 0.3, 0.62, 0.34, 0.07, 0, -0.3, 0, 0, 0, 0, 3);
    mb.rb('metal', A2, 0.24, 0.16, 0.2, 0.05, 0, -0.62, 0.12);
    mb.rb('metal', A, 0.28, 0.5, 0.3, 0.07, 0, -0.86, 0);
    mb.rb('metal', 0x23272d, 0.34, 0.16, 0.5, 0.05, 0, -1.1, 0.06);
    mb.box('glow', accent, 0.02, 0.3, 0.02, side * 0.15, -0.86, 0.1);
    p.add(mb.build());
    body.add(p);
    return p;
  };
  const legL = leg(-1), legR = leg(1);
  const torso = new THREE.Group();
  torso.position.set(0, 1.18, 0);
  body.add(torso);
  const tb = new MB();
  tb.rb('metal', 0x23272d, 0.62, 0.3, 0.42, 0.08, 0, 0.08, 0);
  tb.rb('metal', A, 0.56, 0.36, 0.4, 0.08, 0, 0.36, 0);
  tb.rb('metal', A, 0.96, 0.62, 0.56, 0.12, 0, 0.82, 0, 0, 0, 0, 3);
  tb.rb('metal', A2, 0.7, 0.4, 0.1, 0.05, 0, 0.86, 0.27);
  tb.cyl('metal', 0x1a1d22, 0.15, 0.08, 0, 0.86, 0.31, Math.PI / 2, 0, 0, 24);
  tb.cyl('glow', accent, 0.11, 0.06, 0, 0.86, 0.34, Math.PI / 2, 0, 0, 24);
  for (const sx of [-1, 1]) {
    tb.rb('metal', A2, 0.42, 0.26, 0.6, 0.1, sx * 0.62, 1.1, 0, 0, 0, sx * -0.18);
    tb.box('glow', accent, 0.3, 0.02, 0.02, sx * 0.62, 1.0, 0.3);
    tb.cyl('metal', 0x2a2e34, 0.1, 0.35, sx * 0.25, 0.95, -0.36, 0.35, 0, 0, 14);
  }
  if (t >= 2) tb.rb('metal', A2, 0.5, 0.1, 0.3, 0.03, 0, 1.15, 0.18);
  if (t >= 3) {
    tb.box('metal', COL.gold, 0.98, 0.03, 0.57, 0, 1.12, 0);
    tb.box('metal', COL.gold, 0.71, 0.03, 0.11, 0, 1.06, 0.27);
  }
  if (cfg.head === 'speaker') {
    for (const sx of [-1, 1]) {
      tb.push().tr(sx * 0.62, 1.3, 0.05).sc(0.9);
      tb.rb('plastic', COL.spkBody, 0.36, 0.36, 0.3, 0.04, 0, 0, 0);
      tb.add('matte', G.torus(0.12, 0.02, 24), COL.spkRim, 0, 0, 0.15);
      tb.add('matte', G.cylT(0.115, 0.04, 20), COL.spkCone, 0, 0, 0.13, Math.PI / 2, 0, 0, 1, 0.06, 1);
      tb.pop();
    }
  }
  if (cfg.head === 'tv') {
    for (const sx of [-1, 1]) {
      tb.box('metal', A2, 0.05, 1.0, 0.5, sx * 0.4, 1.3, -0.45, 0.25, 0, sx * 0.55);
      tb.box('glow', accent, 0.02, 0.9, 0.02, sx * 0.62, 1.55, -0.52, 0.25, 0, sx * 0.55);
    }
  }
  torso.add(tb.build());
  const head = new THREE.Group();
  head.position.set(0, 1.16, 0.02);
  torso.add(head);
  const hb = new MB();
  hb.rb('metal', 0x23272d, 0.3, 0.14, 0.3, 0.05, 0, 0.0, 0);
  hb.push().tr(0, 0.02, 0).sc(1.75);
  let screen = null;
  if (cfg.head === 'speaker') headSpeaker(hb, t);
  else if (cfg.head === 'tv') headTv(hb, t);
  else headCamera(hb, t);
  hb.pop();
  if (cfg.head === 'camera') {
    hb.sph('glow', accent, 0.05, 0.36, 0.4, 0.2);
    hb.sph('glow', accent, 0.05, -0.36, 0.4, 0.2);
  }
  head.add(hb.build());
  if (cfg.head === 'tv') {
    const sm = new THREE.MeshBasicMaterial({ color: 0xc9a0ff, toneMapped: false });
    sm.userData.owned = true;
    screen = new THREE.Mesh(rbox(0.58, 0.44, 0.02, 0.05), sm);
    screen.position.set(-0.08, 0.405, 0.365);
    head.add(screen);
  }
  const arm = (side) => {
    const p = new THREE.Group();
    p.position.set(side * 0.66, 0.98, 0);
    torso.add(p);
    const mb = new MB();
    mb.rb('metal', A, 0.24, 0.5, 0.26, 0.07, 0, -0.25, 0);
    mb.rb('metal', A2, 0.3, 0.52, 0.32, 0.08, 0, -0.72, 0, 0, 0, 0, 3);
    mb.rb('metal', 0x23272d, 0.24, 0.2, 0.24, 0.06, 0, -1.06, 0.02);
    mb.box('glow', accent, 0.02, 0.36, 0.02, side * 0.155, -0.72, 0.12);
    p.add(mb.build());
    return p;
  };
  const armL = arm(-1), armR = arm(1);
  const muzzle = new THREE.Object3D();
  muzzle.position.set(0, 0.86, 0.36);
  torso.add(muzzle);
  const rig = { kind: 'titan', root, body, legL, legR, torso, head, armL, armR, weapon: null, muzzle, screen, hands: null, cfg, recoil: 0, walk: 0, pose: 'idle', headH: 2.95 };
  armL.rotation.set(-0.2, 0, -0.18);
  armR.rotation.set(-0.2, 0, 0.18);
  return rig;
}

// ---------- Фермы ----------
function buildDepot(t) {
  const mb = new MB();
  mb.rb('concrete', 0x8f8d88, 2.9, 0.16, 2.9, 0.05, 0, 0.08, 0);
  mb.box('plastic', 0xe0b33a, 2.9, 0.012, 0.12, 0, 0.165, 1.39);
  mb.box('plastic', 0xe0b33a, 2.9, 0.012, 0.12, 0, 0.165, -1.39);
  propPallet(mb, -0.7, -0.55, 0, 3);
  propPallet(mb, 0.65, -0.6, 0.1, 2);
  mb.rb('metal', 0x3d4a2c, 0.9, 0.7, 0.6, 0.05, 0.75, 0.52, 0.55);
  mb.box('glow', 0x6dff9a, 0.12, 0.06, 0.01, 0.6, 0.72, 0.851);
  mb.cyl('metal', 0x23262a, 0.05, 0.4, 1.05, 1.0, 0.45, 0, 0, 0, 8);
  if (t >= 1) propPallet(mb, -0.7, 0.55, 0.05, 4);
  if (t >= 2) {
    mb.rb('metal', 0x2e5d7a, 1.2, 1.1, 0.9, 0.04, 0.0, 0.71, 0.0);
    mb.box('metal', 0xe0b33a, 1.22, 0.1, 0.92, 0, 1.15, 0);
  }
  if (t >= 3) {
    mb.cyl('metal', 0x6b7178, 0.04, 2.6, -1.25, 1.46, -1.25, 0, 0, 0, 8);
    mb.box('metal', 0x6b7178, 0.5, 0.04, 0.04, -1.25, 2.4, -1.25);
    mb.sph('glow', 0xff3b3b, 0.05, -1.25, 2.8, -1.25);
  }
  if (t >= 4) {
    mb.rb('metal', 0xd4a537, 0.7, 0.35, 0.5, 0.04, -0.7, 1.32, -0.55);
    mb.box('glow', 0xffd36b, 0.6, 0.02, 0.01, -0.7, 1.35, -0.29);
  }
  const g = mb.build({ receive: true });
  return { kind: 'farm', root: g, body: g, headH: 1.6 };
}
function buildBank(t) {
  const mb = new MB();
  mb.rb('concrete', 0x9b978f, 3.6, 0.2, 3.6, 0.05, 0, 0.1, 0);
  mb.rb('concrete', 0xd9d3c7, 3.0, 2.0, 2.4, 0.06, 0, 1.2, -0.3, 0, 0, 0, 3);
  mb.box('concrete', 0xc9c2b4, 3.2, 0.3, 2.6, 0, 2.35, -0.3);
  for (let i = -1; i <= 1; i += 2) for (let k = 0; k < 2; k++) mb.cyl('concrete', 0xeee8dc, 0.12, 1.9, i * (0.6 + k * 0.6), 1.15, 1.05, 0, 0, 0, 14);
  mb.box('concrete', 0xc9c2b4, 3.2, 0.2, 0.5, 0, 2.15, 1.05);
  mb.rb('metal', 0x5b6470, 1.0, 1.3, 0.1, 0.04, 0, 0.85, 0.92);
  mb.cyl('metal', 0xc9ccd1, 0.34, 0.08, 0, 0.9, 0.98, Math.PI / 2, 0, 0, 24);
  mb.box('glow', 0xffd36b, 1.4, 0.18, 0.02, 0, 2.15, 1.31);
  if (t >= 1) for (let i = 0; i < 3; i++) mb.rb('metal', 0xd4a537, 0.42, 0.18, 0.24, 0.03, -1.3 + i * 0.05, 0.3 + i * 0.18, 1.3);
  if (t >= 2) {
    mb.cyl('metal', 0x8a9098, 0.05, 1.0, 1.1, 2.9, -0.8, 0, 0, 0, 8);
    mb.add('metal', G.hemi(20), 0xc9ccd1, 1.1, 3.3, -0.8, 0.9, 0, 0, 1.2, 0.5, 1.2);
  }
  if (t >= 3) mb.box('glow', 0x6dff9a, 3.22, 0.04, 2.62, 0, 2.52, -0.3);
  const g = mb.build({ receive: true });
  return { kind: 'farm', root: g, body: g, headH: 3.0 };
}

/* =====================================================================
   12. СКИБИДИ ТУАЛЕТЫ — геометрия по «костям» для инстансинга
   ===================================================================== */
const TSTYLE = {
  basic: { porc: 0xf3f4f6, hair: 0x3b2618, skin: 0xe2b08a },
  fast: { porc: 0xdde7f2, hair: 0x15110e, skin: 0xd6a07a },
  armored: { porc: 0xe7e8ea, hair: 0x2b1e14, skin: 0xd8a582, armor: 0x4b525b, helmet: true },
  spider: { porc: 0xf0f0f0, hair: 0x5a3a22, skin: 0xe6b791, spider: true },
  scientist: { porc: 0xf6f6f8, hair: 0xd4d4d4, skin: 0xe8bf9a, glasses: true, flask: true },
  big: { porc: 0xe6dfd0, hair: 0x1c1410, skin: 0xc99069, beard: true, armor: 0x6a5634 },
  heli: { porc: 0xe9eef5, hair: 0x2b1e14, skin: 0xd9a582, heli: true },
  boss1: { porc: 0x26282d, hair: null, skin: 0xb5876a, glowEyes: 0xff3a2a, spikes: true },
  boss2: { porc: 0xd8b04c, porcMat: 'metal', hair: 0x1a1a1a, skin: 0xdcae8c, crown: true, glowEyes: 0xffd34a, sideHeads: true }
};
const LATHE = {};
const HEAD_K = 1.3; // голова крупнее, как в сериале
const JAW_PIVOT = [0, 0.6 * HEAD_K, 0.02 * HEAD_K];
function toiletLathes() {
  if (LATHE.bowl) return;
  const P = (a) => a.map((p) => new THREE.Vector2(p[0], p[1]));
  LATHE.pedestal = new THREE.LatheGeometry(P([[0, 0], [0.25, 0], [0.265, 0.025], [0.22, 0.09], [0.18, 0.22], [0.19, 0.31], [0, 0.31]]), 28);
  LATHE.bowl = new THREE.LatheGeometry(P([[0.17, 0.29], [0.28, 0.35], [0.36, 0.45], [0.405, 0.57], [0.42, 0.66], [0.405, 0.705], [0.345, 0.69], [0.3, 0.6], [0.2, 0.5], [0.08, 0.455], [0, 0.45]]), 32);
}

function addFace(mb, S, opt) {
  // голова с шеей; начало координат — основание шеи
  const skin = S.skin;
  const dark = shadeHex(skin, 0.82);
  if (opt.neck !== false) mb.cyl('skin', skin, 0.085, 0.46, 0, 0.21, 0, 0, 0, 0, 12);
  mb.sph('skin', skin, 0.19, 0, 0.66, 0, 0.95, 1.1, 1.0, 22);
  mb.sph('skin', dark, 0.045, 0.178, 0.665, 0, 0.45, 1.0, 0.8, 10);
  mb.sph('skin', dark, 0.045, -0.178, 0.665, 0, 0.45, 1.0, 0.8, 10);
  mb.rb('skin', dark, 0.05, 0.085, 0.06, 0.02, 0, 0.655, 0.19);
  const eye = S.glowEyes ? 'glow' : 'skin';
  for (const sx of [-1, 1]) {
    mb.sph('skin', 0xf4f1ea, 0.037, sx * 0.072, 0.715, 0.163, 1, 0.85, 0.6, 12);
    mb.sph(eye, S.glowEyes || 0x2a1a10, 0.019, sx * 0.072, 0.715, 0.184, 1, 1, 0.5, 10);
    mb.box('skin', S.hair ? shadeHex(S.hair, 0.9) : shadeHex(skin, 0.55), 0.085, 0.017, 0.025, sx * 0.072, 0.768, 0.178, 0, 0, sx * 0.24);
  }
  if (S.hair) {
    mb.add('skin', G.hemi(20), S.hair, 0, 0.735, -0.01, -0.12, 0, 0, 0.392, 0.29, 0.405);
    mb.rb('skin', S.hair, 0.3, 0.06, 0.1, 0.03, 0, 0.8, 0.12, 0.35);
  }
  mb.rb('skin', 0x2a0c0c, 0.13, 0.05, 0.05, 0.02, 0, 0.565, 0.162);
  mb.box('skin', 0xf2efe8, 0.1, 0.022, 0.02, 0, 0.58, 0.181);
  if (S.glasses) {
    for (const sx of [-1, 1]) {
      mb.add('metal', G.torus(0.04, 0.007, 16), 0x111111, sx * 0.072, 0.715, 0.2);
      mb.cyl('glass', 0x9fc9e8, 0.036, 0.004, sx * 0.072, 0.715, 0.2, Math.PI / 2, 0, 0, 14);
    }
    mb.box('metal', 0x111111, 0.06, 0.008, 0.008, 0, 0.72, 0.205);
  }
  if (S.helmet) {
    mb.add('metal', G.hemi(20), S.armor, 0, 0.73, 0, 0, 0, 0, 0.43, 0.34, 0.45);
    mb.rb('metal', S.armor, 0.44, 0.04, 0.46, 0.015, 0, 0.73, 0);
    mb.box('glass', 0x1b2a3a, 0.3, 0.04, 0.03, 0, 0.765, 0.215);
  }
  if (S.crown) {
    mb.add('metal', G.cylT(0.17, 0.16, 20), COL.gold, 0, 0.84, 0, 0, 0, 0, 1, 0.08, 1);
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2;
      mb.add('metal', G.cone(6), COL.gold, Math.sin(a) * 0.15, 0.92, Math.cos(a) * 0.15, 0, 0, 0, 0.06, 0.12, 0.06);
      mb.sph('glow', i % 2 ? 0xff3b6b : 0x45c7ff, 0.013, Math.sin(a) * 0.165, 0.85, Math.cos(a) * 0.165);
    }
  }
}
function addJaw(mb, S) {
  mb.sph('skin', S.skin, 0.12, 0, -0.07, 0.07, 1.15, 0.55, 1.0, 16);
  mb.box('skin', 0xf2efe8, 0.09, 0.02, 0.02, 0, -0.035, 0.155);
  mb.box('skin', 0xb5475a, 0.07, 0.02, 0.05, 0, -0.045, 0.12);
  if (S.beard) mb.sph('skin', S.hair, 0.125, 0, -0.1, 0.06, 1.15, 0.6, 1.0, 14);
}

function toiletParts(type) {
  toiletLathes();
  const S = TSTYLE[type];
  const pm = S.porcMat || 'porcelain';
  const body = new MB(), lid = new MB(), head = new MB(), jaw = new MB();
  const lift = S.spider ? 0.42 : 0;
  body.push().tr(0, lift, 0);
  if (S.heli) {
    body.add(pm, LATHE.pedestal, S.porc, 0, 0.12, 0, 0, 0, 0, 0.85, 0.6, 0.85);
    for (const sx of [-1, 1]) {
      body.cyl('metal', 0x2c3036, 0.035, 1.3, sx * 0.34, 0.02, 0.02, Math.PI / 2, 0, 0, 8);
      body.seg('metal', 0x2c3036, [sx * 0.34, 0.02, -0.3], [sx * 0.2, 0.3, -0.2], 0.025, 6);
      body.seg('metal', 0x2c3036, [sx * 0.34, 0.02, 0.35], [sx * 0.2, 0.3, 0.25], 0.025, 6);
    }
    body.cyl('metal', 0x3a3f46, 0.05, 0.4, 0, 1.48, -0.42, 0, 0, 0, 10);
    body.box('glow', 0xff3b3b, 0.05, 0.05, 0.05, 0.33, 1.0, -0.42);
  } else if (!S.spider) body.add(pm, LATHE.pedestal, S.porc);
  else body.add(pm, LATHE.pedestal, S.porc, 0, 0.16, 0, 0, 0, 0, 0.9, 0.5, 0.9);
  body.add(pm, LATHE.bowl, S.porc, 0, 0, 0.06, 0, 0, 0, 1, 1, 1.2);
  body.add(pm, G.torus(0.34, 0.042, 32), shadeHex(S.porc, 0.97), 0, 0.715, 0.06, Math.PI / 2, 0, 0, 1, 1.2, 1);
  body.add(pm, G.cyl(28), 0x6d8a9c, 0, 0.58, 0.06, 0, 0, 0, 0.54, 0.01, 0.64);
  body.rb(pm, S.porc, 0.62, 0.5, 0.22, 0.04, 0, 0.98, -0.42);
  body.rb(pm, S.porc, 0.66, 0.06, 0.26, 0.025, 0, 1.255, -0.42);
  body.rb(pm, S.porc, 0.24, 0.24, 0.24, 0.05, 0, 0.7, -0.33);
  body.rb('metal', 0xc8cdd3, 0.1, 0.03, 0.03, 0.01, 0.25, 1.15, -0.3);
  body.cyl('metal', 0xc8cdd3, 0.018, 0.05, 0.3, 1.15, -0.305, Math.PI / 2, 0, 0, 8);
  for (const sx of [-1, 1]) body.cyl(pm, S.porc, 0.022, 0.06, sx * 0.13, 0.74, -0.25, 0, 0, Math.PI / 2, 10);
  if (S.armor && !S.helmet) {
    body.add('metal', G.torus(0.415, 0.035, 32), S.armor, 0, 0.6, 0.06, Math.PI / 2, 0, 0, 1, 1.2, 1);
    body.rb('metal', S.armor, 0.66, 0.2, 0.05, 0.02, 0, 1.0, -0.3);
  }
  if (S.helmet) {
    body.add('metal', G.torus(0.42, 0.04, 32), S.armor, 0, 0.55, 0.06, Math.PI / 2, 0, 0, 1, 1.2, 1);
    body.add('metal', G.torus(0.4, 0.035, 32), S.armor, 0, 0.42, 0.06, Math.PI / 2, 0, 0, 1, 1.2, 1);
    body.rb('metal', S.armor, 0.66, 0.46, 0.05, 0.02, 0, 0.98, -0.3);
    for (const sx of [-1, 1]) body.sph('metal', 0x9aa1a8, 0.02, sx * 0.25, 1.12, -0.27);
  }
  if (S.flask) {
    body.cyl('glass', 0xd7eef7, 0.05, 0.16, 0.18, 1.37, -0.42, 0, 0, 0, 12);
    body.cyl('glow', 0x5dff7a, 0.042, 0.09, 0.18, 1.33, -0.42, 0, 0, 0, 12);
    body.cyl('glass', 0xd7eef7, 0.02, 0.08, 0.18, 1.48, -0.42, 0, 0, 0, 8);
  }
  if (S.spikes) {
    for (let i = -2; i <= 2; i++) body.add('metal', G.cone(8), 0x8a1a1a, i * 0.12, 1.36, -0.42, 0, 0, 0, 0.06, 0.18, 0.06);
    body.add('metal', G.torus(0.42, 0.03, 32), COL.gold, 0, 0.68, 0.06, Math.PI / 2, 0, 0, 1, 1.2, 1);
  }
  body.pop();
  // крышка (ось на петлях)
  lid.add(pm, G.cyl(28), S.porc, 0, 0, 0.36, 0, 0, 0, 0.7, 0.035, 0.84);
  lid.add(pm, G.torus(0.34, 0.02, 28), shadeHex(S.porc, 0.94), 0, -0.012, 0.36, Math.PI / 2, 0, 0, 1, 1.2, 1);
  // голова
  head.push().sc(HEAD_K);
  addFace(head, S, {});
  if (S.sideHeads) {
    for (const sx of [-1, 1]) {
      head.push().tr(sx * 0.3, -0.05, -0.08).rz(-sx * 0.35).sc(0.72);
      addFace(head, S, {});
      head.sph('skin', S.skin, 0.12, 0, 0.5, 0.1, 1.15, 0.55, 1.0, 12);
      head.pop();
    }
  }
  head.pop();
  jaw.push().sc(HEAD_K);
  addJaw(jaw, S);
  jaw.pop();
  const out = {
    body: body.geometries(),
    lid: lid.geometries(),
    head: head.geometries(),
    jaw: jaw.geometries(),
    lift
  };
  if (S.heli) {
    const rot = new MB();
    rot.cyl('metal', 0x2a2d33, 0.07, 0.1, 0, 0, 0, 0, 0, 0, 12);
    rot.box('metal', 0x24272c, 2.4, 0.025, 0.16, 0, 0.04, 0);
    rot.box('metal', 0x24272c, 0.16, 0.025, 2.4, 0, 0.04, 0);
    out.rotor = rot.geometries();
  }
  if (S.spider) {
    const la = new MB(), lb = new MB();
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2 + Math.PI / 8;
      const ca = Math.cos(a), sa = Math.sin(a);
      const m = i % 2 ? la : lb;
      const p0 = [ca * 0.22, 0, sa * 0.26];
      const p1 = [ca * 0.62, 0.32, sa * 0.66];
      const p2 = [ca * 0.95, -0.42, sa * 0.98];
      m.seg('metal', 0x2c3036, p0, p1, 0.035, 8);
      m.seg('metal', 0x2c3036, p1, p2, 0.03, 8);
      m.sph('metal', 0x6b7178, 0.045, p1[0], p1[1], p1[2]);
      m.sph('glow', 0xff4a3a, 0.02, p2[0], p2[1] + 0.03, p2[2]);
    }
    out.legsA = la.geometries();
    out.legsB = lb.geometries();
  }
  return out;
}

// Обычная (не инстансная) модель туалета — для лобби и витрин
function buildToiletGroup(type) {
  const parts = toiletParts(type);
  const mk = (geos) => {
    const g = new THREE.Group();
    for (const k in geos) {
      const m = new THREE.Mesh(geos[k], MAT[k]);
      m.castShadow = k !== 'glow';
      g.add(m);
    }
    return g;
  };
  const root = new THREE.Group();
  const body = mk(parts.body);
  root.add(body);
  const lid = mk(parts.lid);
  lid.position.set(0, 0.75 + parts.lift, -0.27);
  lid.rotation.x = -1.72;
  body.add(lid);
  const head = mk(parts.head);
  head.position.set(0, 0.56 + parts.lift, 0.06);
  body.add(head);
  const jaw = mk(parts.jaw);
  jaw.position.set(JAW_PIVOT[0], JAW_PIVOT[1], JAW_PIVOT[2]);
  head.add(jaw);
  if (parts.legsA) {
    const a = mk(parts.legsA), b = mk(parts.legsB);
    a.position.y = b.position.y = parts.lift;
    body.add(a, b);
  }
  return { root, body, lid, head, jaw };
}

/* ---------- Аватар игрока (как в Roblox: блоки с мягкими краями) ---------- */
function buildAvatar(o) {
  o = o || {};
  const shirt = o.shirt != null ? o.shirt : 0xff8433, pants = o.pants != null ? o.pants : 0x3657c4, skin = o.skin != null ? o.skin : 0xf2c49c;
  const hair = o.hair != null ? o.hair : 0x5a3a24, shoes = o.shoes != null ? o.shoes : 0xf4f4f6;
  const root = new THREE.Group(), body = new THREE.Group();
  root.add(body);
  const grp = (parent, x, y, z, fill) => { const p = new THREE.Group(); p.position.set(x, y, z); const mb = new MB(); fill(mb); p.add(mb.build()); parent.add(p); return p; };
  const leg = (sx) => grp(body, sx * 0.26, 1.0, 0, (mb) => {
    mb.rb('cloth', pants, 0.5, 1.0, 0.5, 0.08, 0, -0.5, 0);
    mb.rb('plastic', shoes, 0.52, 0.2, 0.62, 0.07, 0, -0.9, 0.04);
  });
  const legL = leg(-1), legR = leg(1);
  const torso = grp(body, 0, 1.0, 0, (mb) => {
    mb.rb('cloth', shirt, 1.04, 1.04, 0.52, 0.1, 0, 0.52, 0);
    if (o.hood !== false) mb.rb('cloth', new THREE.Color(shirt).multiplyScalar(0.86), 0.72, 0.38, 0.26, 0.12, 0, 0.86, -0.24, 0.25, 0, 0);
    if (o.logo != null) mb.cyl('plastic', o.logo, 0.16, 0.04, 0, 0.62, 0.27, Math.PI / 2, 0, 0, 16);
  });
  const head = grp(torso, 0, 1.06, 0, (mb) => {
    mb.rb('skin', skin, 0.72, 0.72, 0.72, 0.2, 0, 0.36, 0);
    mb.rb('cloth', hair, 0.78, 0.5, 0.78, 0.2, 0, 0.56, -0.02);
    mb.rb('cloth', hair, 0.78, 0.6, 0.3, 0.12, 0, 0.34, -0.26);
    if (o.cap != null) { mb.rb('plastic', o.cap, 0.8, 0.26, 0.8, 0.12, 0, 0.78, 0); mb.rb('plastic', o.cap, 0.6, 0.06, 0.4, 0.03, 0, 0.67, 0.48); }
    mb.sph('plastic', 0x1f2233, 0.055, -0.14, 0.4, 0.36, 1, 1.3, 0.5);
    mb.sph('plastic', 0x1f2233, 0.055, 0.14, 0.4, 0.36, 1, 1.3, 0.5);
    mb.add('plastic', new THREE.TorusGeometry(0.12, 0.025, 6, 16, Math.PI), 0x1f2233, 0, 0.25, 0.365, 0, 0, Math.PI);
  });
  const arm = (sx) => grp(torso, sx * 0.78, 0.98, 0, (mb) => {
    mb.rb('cloth', shirt, 0.48, 1.02, 0.5, 0.1, 0, -0.48, 0);
    mb.rb('skin', skin, 0.42, 0.22, 0.44, 0.1, 0, -1.06, 0);
  });
  const armL = arm(-1), armR = arm(1);
  root.traverse((m) => { if (m.isMesh) m.castShadow = true; });
  return { root, body, legL, legR, torso, head, armL, armR, kind: 'avatar' };
}
function animateAvatar(rig, walk, moving, air) {
  const sw = Math.sin(walk) * 0.75 * moving;
  rig.legL.rotation.x = sw;
  rig.legR.rotation.x = -sw;
  rig.armL.rotation.x = -sw * 0.9 - (air || 0) * 2.4;
  rig.armR.rotation.x = sw * 0.9 - (air || 0) * 2.4;
  rig.body.position.y = Math.abs(Math.cos(walk)) * 0.06 * moving;
}

/* =====================================================================
   13. ПОРТРЕТЫ (3D-рендер юнитов в картинки для интерфейса)
   ===================================================================== */
const PORTRAITS = {};
function buildCrateModel(kind) {
  const mb = new MB();
  if (kind === 'titan') {
    mb.rb('metal', 0x262b33, 1.6, 0.9, 1.0, 0.1, 0, 0.45, 0, 0, 0, 0, 3);
    mb.rb('metal', 0x3a414b, 1.64, 0.14, 1.04, 0.05, 0, 0.92, 0);
    mb.box('glow', 0xff4d7d, 1.62, 0.03, 0.02, 0, 0.62, 0.505);
    mb.box('glow', 0xff4d7d, 0.02, 0.6, 0.02, 0.6, 0.45, 0.505);
    mb.box('glow', 0xff4d7d, 0.02, 0.6, 0.02, -0.6, 0.45, 0.505);
    mb.rb('metal', COL.gold, 0.3, 0.2, 0.06, 0.02, 0, 0.75, 0.52);
  } else {
    mb.rb('wood', 0x6b7a3e, 1.5, 0.85, 0.95, 0.06, 0, 0.425, 0, 0, 0, 0, 3);
    mb.rb('wood', 0x5a6834, 1.54, 0.12, 0.99, 0.04, 0, 0.88, 0);
    for (const sx of [-0.55, 0.55]) mb.box('metal', 0x2b2f34, 0.08, 0.87, 0.97, sx, 0.43, 0);
    mb.box('plastic', 0xe0b33a, 0.8, 0.12, 0.01, 0, 0.5, 0.48);
    mb.box('plastic', 0x1b1d20, 0.4, 0.05, 0.012, 0, 0.5, 0.482);
  }
  return mb.build();
}

function framePortrait(cam, obj, dirX, dirY) {
  const box = new THREE.Box3().setFromObject(obj);
  const c = box.getCenter(new V3());
  const s = box.getSize(new V3());
  const r = Math.max(s.x, s.y * 1.05, s.z) * 0.62;
  const dist = r / Math.tan((cam.fov * Math.PI) / 360) * 1.05;
  const dir = new V3(dirX, dirY, 1).normalize();
  cam.position.copy(c).addScaledVector(dir, dist);
  cam.lookAt(c);
}

async function makePortraits(onProgress) {
  const size = 256;
  let tr;
  try {
    tr = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
  } catch (e) {
    return;
  }
  tr.setPixelRatio(1);
  tr.setSize(size, size);
  tr.outputEncoding = THREE.sRGBEncoding;
  tr.toneMapping = THREE.ACESFilmicToneMapping;
  tr.toneMappingExposure = 1.15;
  tr.setClearColor(0x000000, 0);
  const sc = new THREE.Scene();
  const pm = new THREE.PMREMGenerator(tr);
  const envScene = new THREE.Scene();
  const envMat = new THREE.ShaderMaterial({ uniforms: skyUniforms(PRESETS.day, 0.25), vertexShader: SKY_VERT, fragmentShader: ENV_FRAG, side: THREE.BackSide });
  envScene.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 16), envMat));
  sc.environment = pm.fromScene(envScene, 0.03).texture;
  sc.add(new THREE.HemisphereLight(0xdfe8ff, 0x3a3530, 0.6));
  const key = new THREE.DirectionalLight(0xfff0dd, 2.2);
  key.position.set(3, 5, 6);
  sc.add(key);
  const rim = new THREE.DirectionalLight(0x9fc4ff, 1.4);
  rim.position.set(-5, 3, -4);
  sc.add(rim);
  const cam = new THREE.PerspectiveCamera(28, 1, 0.05, 100);
  const ids = Object.keys(UNIT_DEFS);
  for (let i = 0; i < ids.length; i++) {
    const id = ids[i];
    const rig = buildUnitRig(id, 1);
    const o = rig.root;
    o.rotation.y = -0.35;
    sc.add(o);
    framePortrait(cam, o, 0.35, rig.kind === 'farm' ? 0.65 : 0.12);
    tr.render(sc, cam);
    PORTRAITS[id] = tr.domElement.toDataURL('image/png');
    sc.remove(o);
    disposeTree(o);
    if (onProgress) onProgress((i + 1) / (ids.length + 3));
    if (i % 3 === 2) await nextFrame();
  }
  for (const kind of ['supply', 'titan']) {
    const o = buildCrateModel(kind);
    o.rotation.y = -0.5;
    sc.add(o);
    framePortrait(cam, o, 0.5, 0.55);
    tr.render(sc, cam);
    PORTRAITS['crate_' + kind] = tr.domElement.toDataURL('image/png');
    sc.remove(o);
    disposeTree(o);
  }
  for (const t of ['basic', 'fast', 'armored', 'spider', 'scientist', 'big', 'heli', 'boss1', 'boss2']) {
    if (!ENEMY_DEFS[t]) continue;
    const g = buildToiletGroup(t);
    g.lid.rotation.x = -1.72;
    g.jaw.rotation.x = 0.3;
    g.root.rotation.y = -0.5;
    sc.add(g.root);
    framePortrait(cam, g.root, 0.4, 0.2);
    tr.render(sc, cam);
    PORTRAITS['enemy_' + t] = tr.domElement.toDataURL('image/png');
    sc.remove(g.root);
    disposeTree(g.root);
  }
  const tg = buildToiletGroup('basic');
  tg.lid.rotation.x = -1.72;
  tg.jaw.rotation.x = 0.3;
  tg.root.rotation.y = -0.5;
  sc.add(tg.root);
  framePortrait(cam, tg.root, 0.4, 0.2);
  tr.render(sc, cam);
  PORTRAITS.toilet = tr.domElement.toDataURL('image/png');
  sc.remove(tg.root);
  if (onProgress) onProgress(1);
  pm.dispose();
  envMat.dispose();
  tr.dispose();
  if (tr.forceContextLoss) tr.forceContextLoss();
}
