/* =====================================================================
   21. ЛОББИ: штаб Альянса, по которому можно ходить
   ===================================================================== */
const LOBBY_SIZE = 120;
const PORTAL_VERT = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }';
const PORTAL_FRAG = [
  'uniform float time; uniform vec3 color; varying vec2 vUv;',
  'void main(){',
  '  vec2 p = vUv * 2.0 - 1.0;',
  '  float r = length(p * vec2(1.0, 0.85));',
  '  float a = atan(p.y, p.x);',
  '  float sw = sin(a * 5.0 + time * 1.6 - r * 9.0) * 0.5 + 0.5;',
  '  float sw2 = sin(a * 3.0 - time * 1.1 + r * 6.0) * 0.5 + 0.5;',
  '  float core = smoothstep(1.15, 0.0, r);',
  '  vec3 col = color * (0.25 + 0.95 * sw * core + 0.45 * sw2 * core) + vec3(1.0) * pow(core, 5.0) * 0.45;',
  '  float edge = smoothstep(1.0, 0.86, max(abs(p.x), abs(p.y)));',
  '  gl_FragColor = vec4(col, (0.5 + 0.4 * core) * edge);',
  '}'
].join('\n');

const L = {
  active: false,
  scene: null,
  camera: new THREE.PerspectiveCamera(55, window.innerWidth / window.innerHeight, 0.1, 1400),
  sky: null,
  env: null,
  player: null,
  cam: { yaw: 0, pitch: 0.32, dist: 9, tyaw: 0, tpitch: 0.32, tdist: 9 },
  npcs: [],
  gates: [],
  terminals: [],
  obstacles: [],
  display: [],
  displayGroup: null,
  cell: null,
  time: 0,
  near: null,
  input: { keys: {}, drag: false, lx: 0, ly: 0, joy: { id: null, x: 0, y: 0, ax: 0, ay: 0 }, touchLook: null }
};

function paintLobbyGround(px) {
  const S = LOBBY_SIZE, k = px / S;
  const R = seeded(77);
  const c = makeCanvas(px, px);
  const g = c.getContext('2d');
  const X = (x) => (x + S / 2) * k, Z = (z) => (z + S / 2) * k;
  g.fillStyle = g.createPattern(noiseCanvas('#b4aea3', ['#aaa499', '#bdb7ac', '#a19b90'], 0.2, 41, 256), 'repeat');
  g.fillRect(0, 0, px, px);
  g.fillStyle = 'rgba(70,62,55,0.13)';
  for (let t = -S / 2; t <= S / 2; t += 3) {
    g.fillRect(X(t), 0, Math.max(1, 0.07 * k), px);
    g.fillRect(0, Z(t), px, Math.max(1, 0.07 * k));
  }
  // центральная площадь
  g.fillStyle = g.createPattern(noiseCanvas('#8f8a82', ['#86817a', '#99948c', '#7e7972'], 0.2, 43, 256), 'repeat');
  g.beginPath();
  g.arc(X(0), Z(-4), 15 * k, 0, Math.PI * 2);
  g.fill();
  g.strokeStyle = 'rgba(230,180,60,0.7)';
  g.lineWidth = 0.3 * k;
  for (const r of [11, 15]) {
    g.beginPath();
    g.arc(X(0), Z(-4), r * k, 0, Math.PI * 2);
    g.stroke();
  }
  // дорожка к воротам
  g.fillStyle = 'rgba(60,58,55,0.35)';
  g.fillRect(X(-3), Z(-30), 6 * k, 46 * k);
  // вертолётная площадка
  g.fillStyle = '#3b3d41';
  g.beginPath();
  g.arc(X(30), Z(28), 8 * k, 0, Math.PI * 2);
  g.fill();
  g.strokeStyle = '#e0b33a';
  g.lineWidth = 0.4 * k;
  g.beginPath();
  g.arc(X(30), Z(28), 7 * k, 0, Math.PI * 2);
  g.stroke();
  g.fillStyle = '#eeeeea';
  g.font = '700 ' + Math.round(8 * k) + 'px Arial';
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.fillText('H', X(30), Z(28));
  // зелёные клумбы по краям
  const grass = g.createPattern(noiseCanvas('#4b6a34', ['#42602d', '#557a3b', '#3c5a2a'], 0.35, 5, 256), 'repeat');
  for (const r of [[-56, -46, 10, 92], [46, -46, 10, 92]]) {
    g.fillStyle = '#c9c4ba';
    g.fillRect(X(r[0]) - 0.4 * k, Z(r[1]) - 0.4 * k, r[2] * k + 0.8 * k, r[3] * k + 0.8 * k);
    g.fillStyle = grass;
    g.fillRect(X(r[0]), Z(r[1]), r[2] * k, r[3] * k);
  }
  // жёлтые линии у ворот
  g.strokeStyle = 'rgba(230,180,60,0.85)';
  g.lineWidth = 0.25 * k;
  g.setLineDash([1.2 * k, 0.8 * k]);
  g.beginPath();
  g.arc(X(0), Z(4), 28 * k, Math.PI * 1.2, Math.PI * 1.8);
  g.stroke();
  g.setLineDash([]);
  for (let i = 0; i < 30; i++) {
    g.globalAlpha = 0.1;
    blot(g, R() * px, R() * px, (1 + R() * 3) * k, 'rgba(20,18,15,A)', 1);
  }
  g.globalAlpha = 1;
  const t = new THREE.CanvasTexture(c);
  t.encoding = THREE.sRGBEncoding;
  t.anisotropy = Math.min(16, MAX_ANISO);
  return t;
}

function makeGate(mapId, x, z) {
  const map = MAPS[mapId];
  const color = { avenue: 0x45b8ff, port: 0xffa45a, plant: 0xb26bff }[mapId];
  const group = new THREE.Group();
  const ry = Math.atan2(0 - x, 6 - z);
  group.position.set(x, 0, z);
  group.rotation.y = ry;
  const mb = new MB();
  for (const sx of [-1, 1]) {
    mb.rb('metal', 0x2c323a, 1.2, 8.4, 1.4, 0.12, sx * 4.6, 4.2, 0);
    mb.rb('metal', 0x3d454f, 1.5, 0.6, 1.7, 0.1, sx * 4.6, 0.3, 0);
    mb.box('glow', color, 0.08, 7.0, 0.04, sx * 4.0, 4.3, 0.72);
  }
  mb.rb('metal', 0x2c323a, 10.6, 1.2, 1.6, 0.12, 0, 8.6, 0);
  mb.box('glow', color, 9.0, 0.08, 0.04, 0, 8.2, 0.82);
  mb.rb('concrete', 0x77736d, 11, 0.25, 4.5, 0.06, 0, 0.12, 0.6);
  group.add(mb.build({ receive: true }));
  const pmat = new THREE.ShaderMaterial({ uniforms: { time: { value: 0 }, color: { value: new THREE.Color(color) } }, vertexShader: PORTAL_VERT, fragmentShader: PORTAL_FRAG, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending });
  const portal = new THREE.Mesh(new THREE.PlaneGeometry(8, 7.6), pmat);
  portal.position.set(0, 4.2, 0);
  group.add(portal);
  const sign = makeTextTex([
    { text: map.name.toUpperCase(), font: '900 66px GameFont, Arial', color: '#ffffff', y: 0.42, stroke: '#16203a' },
    { text: ({ day: 'ДЕНЬ', sunset: 'ЗАКАТ', night: 'НОЧЬ' }[map.preset]), font: '900 34px GameFont, Arial', color: '#ffd23f', y: 0.8, stroke: '#16203a' }
  ], { w: 512, h: 160, bg: '#' + new THREE.Color(color).getHexString(), border: '#16203a' });
  const smat = new THREE.MeshBasicMaterial({ map: sign, toneMapped: false, transparent: true });
  const signMesh = new THREE.Mesh(new THREE.PlaneGeometry(7.2, 2.25), smat);
  signMesh.position.set(0, 10.6, 0.2);
  group.add(signMesh);
  const ringMat = new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.55, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false });
  const ring = new THREE.Mesh(RING_GEO, ringMat);
  ring.scale.set(3.2, 1, 3.2);
  ring.position.set(0, 0.28, 3.6);
  group.add(ring);
  const fx = x + Math.sin(ry) * 4.6, fz = z + Math.cos(ry) * 4.6;
  L.obstacles.push({ x: x + Math.cos(ry) * 4.6, z: z - Math.sin(ry) * 4.6, r: 1.1 }, { x: x - Math.cos(ry) * 4.6, z: z + Math.sin(ry) * 4.6, r: 1.1 });
  for (let k = -3; k <= 3; k += 1.5) L.obstacles.push({ x: x + Math.cos(ry) * k - Math.sin(ry) * 0.6, z: z - Math.sin(ry) * k - Math.cos(ry) * 0.6, r: 0.9 });
  L.gates.push({ map: mapId, group, portal, pmat, ring, fx, fz, color });
  return group;
}

function makeConsole(x, z, ry, color) {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  g.rotation.y = ry;
  const mb = new MB();
  mb.rb('metal', 0x2a2f36, 2.4, 1.0, 1.0, 0.08, 0, 0.5, 0);
  mb.rb('metal', 0x353c45, 2.6, 0.12, 1.2, 0.04, 0, 1.06, 0.05, -0.2);
  mb.rb('metal', 0x23272d, 2.2, 1.2, 0.12, 0.05, 0, 1.75, -0.35, -0.3);
  mb.box('glow', color, 2.0, 1.0, 0.02, 0, 1.77, -0.28, -0.3);
  mb.box('glow', 0xffffff, 0.3, 0.06, 0.02, -0.6, 1.1, 0.4, -0.2);
  mb.box('glow', 0xff5a5a, 0.08, 0.08, 0.02, 0.6, 1.1, 0.4, -0.2);
  g.add(mb.build({ receive: true }));
  L.obstacles.push({ x, z, r: 1.4 });
  return g;
}

function buildLobby() {
  const P = PRESETS.day;
  const sc = new THREE.Scene();
  L.env = makeEnvMap(P);
  sc.environment = L.env;
  sc.fog = new THREE.FogExp2(P.fog, P.fogD * 0.9);
  L.sky = makeSky(P);
  sc.add(L.sky);
  makeLights(sc, P, 70);
  L.scene = sc;
  L.obstacles = [];
  L.gates = [];
  L.terminals = [];
  // земля
  const gt = paintLobbyGround(Q.groundPx);
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(LOBBY_SIZE, LOBBY_SIZE), new THREE.MeshStandardMaterial({ map: gt, roughness: 0.9 }));
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  sc.add(ground);
  const ot = new THREE.CanvasTexture(noiseCanvas('#9f9a90', ['#96918a', '#a8a399'], 0.18, 45, 256));
  ot.encoding = THREE.sRGBEncoding;
  ot.wrapS = ot.wrapT = THREE.RepeatWrapping;
  ot.repeat.set(60, 60);
  const outer = new THREE.Mesh(new THREE.PlaneGeometry(900, 900), new THREE.MeshStandardMaterial({ map: ot, roughness: 0.95 }));
  outer.rotation.x = -Math.PI / 2;
  outer.position.y = -0.03;
  outer.receiveShadow = true;
  sc.add(outer);
  // здания вокруг
  const city = new CityBuilder(91);
  city.building(0, -60, 46, 18, 26, 'glass', 0xe6ecf1);
  city.building(-30, -62, 14, 14, 18, 'office', 0xf1ece3);
  city.building(30, -62, 14, 14, 18, 'office', 0xf1ece3);
  city.building(-62, -10, 16, 40, 14, 'office', 0xdedede);
  city.building(-62, 30, 16, 26, 20, 'brick', 0xffffff);
  city.building(62, -14, 16, 34, 16, 'office', 0xe8dfd3);
  city.building(62, 26, 16, 30, 22, 'brick', 0xffffff);
  city.building(-24, 64, 30, 14, 15, 'office', 0xd8e0e6);
  city.building(24, 64, 30, 14, 18, 'glass', 0xffffff);
  const R = seeded(5);
  for (let i = 0; i < 30; i++) {
    const a = (i / 30) * Math.PI * 2;
    const r = 110 + R() * 60;
    city.building(Math.cos(a) * r, Math.sin(a) * r, 14 + R() * 12, 14 + R() * 12, 30 + R() * 60, R() < 0.6 ? 'glass' : 'office', 0xffffff);
  }
  sc.add(city.build(P));
  const hq = makeTextTex([{ text: 'ШТАБ АЛЬЯНСА', font: '900 96px GameFont, Arial', color: '#ffffff', y: 0.55, stroke: '#16203a' }], { w: 1024, h: 160 });
  const hqm = new THREE.Mesh(new THREE.PlaneGeometry(30, 4.7), new THREE.MeshBasicMaterial({ map: hq, transparent: true, toneMapped: false }));
  hqm.position.set(0, 29.5, -50.8);
  sc.add(hqm);
  // ограждение и реквизит
  const mb = new MB();
  for (const s of [-1, 1]) {
    propFence(mb, s * 50, -44, s * 50, 46, 2.4);
    for (let z = -40; z <= 40; z += 16) {
      propFloodlight(mb, s * 51, z, s > 0 ? -Math.PI / 2 : Math.PI / 2, false);
    }
  }
  propFence(mb, -50, 46, 50, 46, 2.4);
  for (let x = -40; x <= 40; x += 10) {
    if (Math.abs(x) < 8) continue;
    mb.rb('concrete', 0x9a958c, 2.4, 0.7, 2.4, 0.08, x, 0.35, 40);
    propTree(mb, x, 40, 0.8, R);
    L.obstacles.push({ x, z: 40, r: 1.6 });
  }
  for (const p of [[-12, 12], [12, 12], [-12, -16], [12, -16]]) {
    mb.rb('concrete', 0x9a958c, 2.6, 0.7, 2.6, 0.08, p[0], 0.35, p[1]);
    propTree(mb, p[0], p[1], 0.75, R);
    L.obstacles.push({ x: p[0], z: p[1], r: 1.7 });
  }
  propCar(mb, 40, -30, 0.2, 0x3a4532);
  propCar(mb, 36, -36, 0.25, 0x2d3729);
  L.obstacles.push({ x: 40, z: -30, r: 2.4 }, { x: 36, z: -36, r: 2.4 });
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2;
    mb.box('glow', 0x8fd3ff, 0.3, 0.06, 0.3, 30 + Math.cos(a) * 8.4, 0.05, 28 + Math.sin(a) * 8.4);
  }
  // пункт снабжения
  propContainer(mb, 34, 0, 4, Math.PI / 2, 0x2f5f8a);
  propContainer(mb, 34, 2.62, 4, Math.PI / 2, 0x3f7a4a);
  propPallet(mb, 30, -2, 0.2, 4);
  propPallet(mb, 30.5, 10, -0.1, 3);
  L.obstacles.push({ x: 34, z: 4, r: 3.4 }, { x: 34, z: 0, r: 2 }, { x: 34, z: 8, r: 2 }, { x: 30, z: -2, r: 1 }, { x: 30.5, z: 10, r: 1 });
  // камера содержания с туалетом
  mb.rb('metal', 0x2c323a, 5.4, 0.4, 5.4, 0.08, -28, 0.2, 26);
  mb.rb('metal', 0x2c323a, 5.4, 0.3, 5.4, 0.08, -28, 4.3, 26);
  for (const c of [[-30.5, 23.5], [-25.5, 23.5], [-30.5, 28.5], [-25.5, 28.5]]) mb.box('metal', 0x2c323a, 0.3, 4.1, 0.3, c[0], 2.25, c[1]);
  mb.box('glow', 0xff4d4d, 5.0, 0.06, 0.06, -28, 4.1, 23.5);
  L.obstacles.push({ x: -28, z: 26, r: 3.5 });
  // постамент статуи титана
  mb.rb('concrete', 0x8d8a84, 7, 2.4, 7, 0.15, 0, 1.2, -4);
  mb.rb('concrete', 0x9d9a94, 8.4, 0.4, 8.4, 0.1, 0, 0.2, -4);
  L.obstacles.push({ x: 0, z: -4, r: 4.8 });
  // витрина отряда
  for (let i = 0; i < 5; i++) {
    const z = -8 + i * 5;
    mb.cyl('concrete', 0x5a5f66, 1.4, 0.5, -36, 0.25, z, 0, 0, 0, 28);
    mb.add('glow', G.torus(1.35, 0.04, 40), 0x45b8ff, -36, 0.52, z, Math.PI / 2);
    L.obstacles.push({ x: -36, z, r: 1.6 });
  }
  sc.add(mb.build({ receive: true }));
  const glassMat = new THREE.MeshStandardMaterial({ color: 0x9fc9e8, transparent: true, opacity: 0.22, roughness: 0.05, metalness: 0.1, depthWrite: false });
  const glassBox = new THREE.Mesh(new THREE.BoxGeometry(5, 3.9, 5), glassMat);
  glassBox.position.set(-28, 2.35, 26);
  sc.add(glassBox);
  const t = buildToiletGroup('basic');
  t.root.position.set(-28, 0.4, 26);
  t.root.scale.setScalar(1.25);
  t.root.rotation.y = 0.6;
  sc.add(t.root);
  L.cell = t;
  // статуя титана
  const sm = statueMaterial();
  const st = makeStatue(buildUnitRig('titanCam', 3), sm);
  st.scale.setScalar(2.1);
  st.position.set(0, 2.4, -4);
  st.rotation.y = 0;
  sc.add(st);
  // ворота
  sc.add(makeGate('avenue', -21, -23));
  sc.add(makeGate('port', 0, -29));
  sc.add(makeGate('plant', 21, -23));
  // терминалы
  sc.add(makeConsole(-29, 4, Math.PI / 2, 0x45b8ff));
  sc.add(makeConsole(26, 4, -Math.PI / 2, 0x6ef07a));
  L.terminals.push({ kind: 'squad', x: -27, z: 4, text: 'Отряд', sub: 'Юниты и прокачка' });
  L.terminals.push({ kind: 'shop', x: 24, z: 4, text: 'Магазин', sub: 'Ящики и юниты' });
  const supSign = makeTextTex([{ text: 'МАГАЗИН', font: '900 78px GameFont, Arial', color: '#ffffff', y: 0.55, stroke: '#16203a' }], { w: 512, h: 128, bg: '#22b24a', border: '#16203a' });
  const ss = new THREE.Mesh(new THREE.PlaneGeometry(6, 1.5), new THREE.MeshBasicMaterial({ map: supSign, toneMapped: false, transparent: true }));
  ss.position.set(32.6, 6.9, 4);
  ss.rotation.y = -Math.PI / 2;
  sc.add(ss);
  const sqSign = makeTextTex([{ text: 'ОТРЯД', font: '900 78px GameFont, Arial', color: '#ffffff', y: 0.55, stroke: '#16203a' }], { w: 512, h: 128, bg: '#2f8cff', border: '#16203a' });
  const qs = new THREE.Mesh(new THREE.PlaneGeometry(6, 1.5), new THREE.MeshBasicMaterial({ map: sqSign, toneMapped: false, transparent: true }));
  qs.position.set(-38.5, 5.4, 2);
  qs.rotation.y = Math.PI / 2;
  sc.add(qs);
  // витрина: модели из текущего отряда
  L.displayGroup = new THREE.Group();
  sc.add(L.displayGroup);
  refreshLobbyDisplay();
  // игрок
  const rig = buildAgent({ head: 'camera', weapon: 'none', tier: 1, tie: 0xb3261e, pose: 'idle' });
  rig.root.position.set(0, 0, 14);
  sc.add(rig.root);
  const blob = blobShadow(1.6);
  sc.add(blob);
  L.player = { rig, blob, pos: new V3(0, 0, 14), vel: new V3(), yaw: Math.PI, vy: 0, y: 0, walk: 0, moving: 0 };
  L.cam.yaw = L.cam.tyaw = 0;
  // NPC: охрана и патрули
  L.npcs = [];
  const guards = [[-17, -20, 'camera', 'rifle'], [-25, -20, 'speaker', 'none'], [4, -25, 'tv', 'none'], [-4, -25, 'camera', 'pistol'], [17, -20, 'camera', 'sniper'], [25, -20, 'camera', 'rifle']];
  guards.forEach((gd, i) => {
    const r = buildAgent({ head: gd[2], weapon: gd[3], tier: i % 3, pose: gd[3] === 'none' ? 'idle' : 'idle' });
    r.root.position.set(gd[0], 0, gd[1]);
    r.root.rotation.y = Math.atan2(0 - gd[0], 8 - gd[1]);
    sc.add(r.root);
    L.npcs.push({ rig: r, pos: new V3(gd[0], 0, gd[1]), yaw: r.root.rotation.y, path: null, seq: i });
    L.obstacles.push({ x: gd[0], z: gd[1], r: 0.7 });
  });
  const patrols = [
    { head: 'speaker', path: [[-20, 20], [20, 20], [20, -10], [-20, -10]] },
    { head: 'tv', path: [[30, 18], [-8, 30], [-40, 18], [-8, 30]] },
    { head: 'clock', path: [[40, -20], [40, 30], [10, 34], [40, -20]] }
  ];
  patrols.forEach((p, i) => {
    const r = buildAgent({ head: p.head, weapon: 'none', tier: 1, pose: 'idle' });
    r.root.position.set(p.path[0][0], 0, p.path[0][1]);
    sc.add(r.root);
    L.npcs.push({ rig: r, pos: new V3(p.path[0][0], 0, p.path[0][1]), yaw: 0, path: p.path, wp: 1, wait: rand(0, 2), walk: 0, seq: 10 + i });
  });
}

function refreshLobbyDisplay() {
  const grp = L.displayGroup;
  if (!grp) return;
  while (grp.children.length) {
    const c = grp.children[0];
    grp.remove(c);
    disposeTree(c);
  }
  L.display = [];
  Save.data.loadout.forEach((id, i) => {
    if (!id) return;
    const rig = buildUnitRig(id, Math.min(2, UNIT_DEFS[id].tiers.length - 1));
    const s = UNIT_DEFS[id].model.type === 'titan' ? 0.9 : 1.15;
    rig.root.scale.setScalar(rig.scale * s);
    rig.root.position.set(-36, 0.5, -8 + i * 5);
    rig.root.rotation.y = Math.PI / 2;
    grp.add(rig.root);
    L.display.push({ rig, base: Math.PI / 2, seq: i });
  });
}

function animateWalker(rig, walk, moving, dt) {
  if (rig.kind === 'avatar') { animateAvatar(rig, walk, moving); return; }
  const sw = Math.sin(walk) * 0.6 * moving;
  rig.legL.rotation.x = sw;
  rig.legR.rotation.x = -sw;
  if (rig.pose !== 'aim') {
    rig.armL.rotation.x = -sw * 0.8 + 0.05;
    rig.armR.rotation.x = sw * 0.8 + 0.05;
  }
  rig.torso.position.y = 0.92 + Math.abs(Math.cos(walk)) * 0.04 * moving;
}

function lobbyCollide(pos, r) {
  for (const o of L.obstacles) {
    const dx = pos.x - o.x, dz = pos.z - o.z;
    const d = Math.hypot(dx, dz);
    const m = o.r + r;
    if (d < m && d > 1e-4) {
      pos.x = o.x + (dx / d) * m;
      pos.z = o.z + (dz / d) * m;
    }
  }
  pos.x = clamp(pos.x, -48, 48);
  pos.z = clamp(pos.z, -44, 44);
}

function lobbyUpdate(dt) {
  if (!L.active) return;
  L.time += dt;
  const P = L.player, k = L.input.keys, c = L.cam;
  const modal = UI.modalOpen() || !!L.cinematic;
  let ix = 0, iz = 0;
  if (!modal) {
    if (k.KeyW || k.ArrowUp) iz -= 1;
    if (k.KeyS || k.ArrowDown) iz += 1;
    if (k.KeyA || k.ArrowLeft) ix -= 1;
    if (k.KeyD || k.ArrowRight) ix += 1;
    const j = L.input.joy;
    if (j.id !== null) {
      ix += j.ax;
      iz += j.ay;
    }
  }
  const il = Math.hypot(ix, iz);
  if (il > 1) {
    ix /= il;
    iz /= il;
  }
  const sin = Math.sin(c.yaw), cos = Math.cos(c.yaw);
  const wx = ix * cos + iz * sin;
  const wz = -ix * sin + iz * cos;
  const speed = k.ShiftLeft || k.ShiftRight || il > 0.95 && L.input.joy.id !== null ? 9 : 6;
  P.vel.x = damp(P.vel.x, wx * speed, 12, dt);
  P.vel.z = damp(P.vel.z, wz * speed, 12, dt);
  P.pos.x += P.vel.x * dt;
  P.pos.z += P.vel.z * dt;
  lobbyCollide(P.pos, 0.45);
  const sp = Math.hypot(P.vel.x, P.vel.z);
  P.moving = damp(P.moving, sp > 0.3 ? 1 : 0, 10, dt);
  if (sp > 0.3) P.yaw = angDamp(P.yaw, Math.atan2(P.vel.x, P.vel.z), 12, dt);
  P.walk += dt * sp * 1.7;
  if (sp > 1 && Math.sin(P.walk) * Math.sin(P.walk - dt * sp * 1.7) <= 0) Sound.step();
  if (k.Space && P.y <= 0.001 && !modal) {
    P.vy = 7.5;
    Sound.jump();
  }
  P.vy -= 22 * dt;
  P.y = Math.max(0, P.y + P.vy * dt);
  if (P.y <= 0) P.vy = 0;
  P.rig.root.position.set(P.pos.x, P.y, P.pos.z);
  P.rig.root.rotation.y = P.yaw;
  animateWalker(P.rig, P.walk, P.y > 0.01 ? 0.3 : P.moving, dt);
  P.blob.position.set(P.pos.x, 0.05, P.pos.z);
  // камера
  c.tdist = clamp(c.tdist, 4, 18);
  c.tpitch = clamp(c.tpitch, 0.05, 1.2);
  c.yaw = angDamp(c.yaw, c.tyaw, 12, dt);
  c.pitch = damp(c.pitch, c.tpitch, 12, dt);
  c.dist = damp(c.dist, c.tdist, 10, dt);
  const tx = P.pos.x, ty = P.y + 1.7, tz = P.pos.z;
  if (L.cinematic) {
    const a = L.time * 0.06 + 0.4;
    L.camera.position.set(Math.sin(a) * 34, 12 + Math.sin(L.time * 0.2) * 2, Math.cos(a) * 34 - 4);
    L.camera.lookAt(0, 5, -8);
  } else {
    L.camera.position.set(tx + Math.sin(c.yaw) * Math.cos(c.pitch) * c.dist, ty + Math.sin(c.pitch) * c.dist, tz + Math.cos(c.yaw) * Math.cos(c.pitch) * c.dist);
    if (L.camera.position.y < 0.4) L.camera.position.y = 0.4;
    L.camera.lookAt(tx, ty, tz);
  }
  L.sky.position.copy(L.camera.position);
  L.sky.material.uniforms.time.value += dt;
  // ворота и витрина
  for (const g of L.gates) {
    g.pmat.uniforms.time.value = L.time;
    g.ring.material.opacity = 0.35 + Math.sin(L.time * 3) * 0.2;
  }
  for (const d of L.display) {
    d.rig.root.rotation.y = d.base + Math.sin(L.time * 0.6 + d.seq) * 0.5;
    if (d.rig.kind === 'agent') d.rig.torso.position.y = 0.92 + Math.sin(L.time * 2 + d.seq) * 0.01;
    if (d.rig.hands) d.rig.hands.m.rotation.z -= dt * 1.5;
  }
  // NPC
  for (const n of L.npcs) {
    const r = n.rig;
    if (!n.path) {
      r.torso.position.y = 0.92 + Math.sin(L.time * 2 + n.seq) * 0.008;
      r.head.rotation.y = Math.sin(L.time * 0.4 + n.seq * 2) * 0.5;
      continue;
    }
    if (n.wait > 0) {
      n.wait -= dt;
      animateWalker(r, n.walk, 0, dt);
      continue;
    }
    const tgt = n.path[n.wp];
    const dx = tgt[0] - n.pos.x, dz = tgt[1] - n.pos.z;
    const d = Math.hypot(dx, dz);
    if (d < 0.4) {
      n.wp = (n.wp + 1) % n.path.length;
      n.wait = rand(1, 3.5);
      continue;
    }
    const s = 2.2;
    n.pos.x += (dx / d) * s * dt;
    n.pos.z += (dz / d) * s * dt;
    lobbyCollide(n.pos, 0.4);
    n.yaw = angDamp(n.yaw, Math.atan2(dx, dz), 8, dt);
    n.walk += dt * s * 1.7;
    r.root.position.copy(n.pos);
    r.root.rotation.y = n.yaw;
    if (r.hands) r.hands.m.rotation.z -= dt * 1.5;
    animateWalker(r, n.walk, 1, dt);
  }
  // туалет в камере
  if (L.cell) {
    const t = L.time * 6;
    L.cell.head.rotation.z = Math.sin(t * 0.5) * 0.3;
    L.cell.jaw.rotation.x = (Math.sin(t * 1.4) * 0.5 + 0.5) * 0.4;
    L.cell.body.position.y = Math.abs(Math.sin(t)) * 0.05;
    L.cell.root.rotation.y = 0.6 + Math.sin(L.time * 0.3) * 0.4;
  }
  // взаимодействие
  let near = null, nd = Infinity;
  for (const g of L.gates) {
    const d = Math.hypot(P.pos.x - g.fx, P.pos.z - g.fz);
    if (d < 4.2 && d < nd) { nd = d; near = { kind: 'gate', map: g.map, diff: g.diff, text: g.title || MAPS[g.map].name, sub: 'Войти в лифт' }; }
  }
  for (const t of L.terminals) {
    const d = Math.hypot(P.pos.x - t.x, P.pos.z - t.z);
    if (d < 3.4 && d < nd) { nd = d; near = { kind: t.kind, text: t.text, sub: t.sub }; }
  }
  L.near = near;
  const pr = $('prompt');
  if (near && !modal) {
    pr.classList.remove('hidden');
    $('promptText').textContent = near.text;
    $('promptSub').textContent = near.sub || '';
    $('promptKey').textContent = isTouch ? 'Тап' : 'E';
  } else pr.classList.add('hidden');
}

function lobbyInteract() {
  const n = L.near;
  if (!n || UI.modalOpen()) return;
  Sound.click();
  if (n.kind === 'gate') {
    Sound.portal();
    if (n.diff) UI.modeSel.diff = n.diff;
    UI.openMode(n.map);
  } else if (n.kind === 'squad') UI.openSquad();
  else if (n.kind === 'shop') UI.openShop();
  else if (n.kind === 'quests') { if (UI.openQuests) UI.openQuests(); else toast('Задания скоро появятся'); }
}

/* ---------- Ввод в лобби ---------- */
function lobbyPointerDown(e) {
  if (e.pointerType === 'touch') {
    L.input.touchLook = { id: e.pointerId, x: e.clientX, y: e.clientY };
    return;
  }
  L.input.drag = true;
  L.input.lx = e.clientX;
  L.input.ly = e.clientY;
}
function lobbyPointerMove(e) {
  const I = L.input;
  if (e.pointerType === 'touch') {
    if (I.touchLook && I.touchLook.id === e.pointerId) {
      L.cam.tyaw -= (e.clientX - I.touchLook.x) * 0.008;
      L.cam.tpitch += (e.clientY - I.touchLook.y) * 0.005;
      I.touchLook.x = e.clientX;
      I.touchLook.y = e.clientY;
    }
    return;
  }
  if (!I.drag) return;
  L.cam.tyaw -= (e.clientX - I.lx) * 0.006;
  L.cam.tpitch += (e.clientY - I.ly) * 0.004;
  I.lx = e.clientX;
  I.ly = e.clientY;
}
function lobbyPointerUp(e) {
  if (e.pointerType === 'touch') {
    if (L.input.touchLook && L.input.touchLook.id === e.pointerId) L.input.touchLook = null;
    return;
  }
  L.input.drag = false;
}
function lobbyWheel(e) {
  L.cam.tdist = clamp(L.cam.tdist * Math.exp(e.deltaY * 0.0012), 4, 18);
}
function setupJoystick() {
  const joy = $('joy'), knob = $('joyKnob');
  const J = L.input.joy;
  const upd = (e) => {
    const r = joy.getBoundingClientRect();
    const cx = r.left + r.width / 2, cy = r.top + r.height / 2;
    let dx = e.clientX - cx, dy = e.clientY - cy;
    const max = r.width / 2 - 10;
    const d = Math.hypot(dx, dy);
    if (d > max) { dx = (dx / d) * max; dy = (dy / d) * max; }
    knob.style.transform = 'translate(' + dx + 'px,' + dy + 'px)';
    J.ax = dx / max;
    J.ay = dy / max;
  };
  joy.addEventListener('pointerdown', (e) => {
    e.preventDefault();
    J.id = e.pointerId;
    joy.setPointerCapture(e.pointerId);
    upd(e);
  });
  joy.addEventListener('pointermove', (e) => { if (J.id === e.pointerId) upd(e); });
  const end = (e) => {
    if (J.id !== e.pointerId) return;
    J.id = null;
    J.ax = J.ay = 0;
    knob.style.transform = '';
  };
  joy.addEventListener('pointerup', end);
  joy.addEventListener('pointercancel', end);
  $('jumpBtn').addEventListener('pointerdown', (e) => {
    e.preventDefault();
    L.input.keys.Space = true;
    setTimeout(() => { L.input.keys.Space = false; }, 120);
  });
  $('prompt').addEventListener('click', () => lobbyInteract());
}
