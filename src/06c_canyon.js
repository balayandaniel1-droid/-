/* =====================================================================
   18b. КАРТА «РЖАВЫЙ КАНЬОН»: стены из песчаника, туннель, гравий у дороги
   Координаты проекта (X, Z) переводятся в мир функцией cyW: x = X·S, z = (54 − Z)·S.
   ===================================================================== */
const CANYON_S = 1.35;
function cyW(X, Z) { return [X * CANYON_S, (54 - Z) * CANYON_S]; }
const CANYON_STRATA = [0xb14d2d, 0xc75d37, 0x9a3f24, 0xd36f42, 0xb85532, 0x86351f];
const LOOK_A = { rock: [0xa9583a, 0xbd6a45] };

function sandTex(seed) {
  const r = seeded(seed);
  const t = canvasTex(512, 512, (g, w, h) => {
    g.fillStyle = '#c99256'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 70; i++) {
      const x = r() * w, y = r() * h, rr = 30 + r() * 90, c = r() < 0.5 ? 'rgba(232,190,130,A)' : 'rgba(150,100,55,A)';
      blot(g, x, y, rr, c, 0.18); blot(g, x - w, y, rr, c, 0.18); blot(g, x, y - h, rr, c, 0.18);
    }
    speckle(g, 0, 0, w, h, 2600, ['#b9814a', '#d8a368', '#ab7240', '#e2b078'], 1, 2.6, r);
    g.strokeStyle = 'rgba(120,75,40,0.35)'; g.lineWidth = 1.6; g.lineCap = 'round';
    for (let i = 0; i < 14; i++) {
      let x = r() * w, y = r() * h, a = r() * 6.28;
      g.beginPath(); g.moveTo(x, y);
      for (let j = 0; j < 5; j++) { a += (r() - 0.5) * 1.4; x += Math.cos(a) * 14; y += Math.sin(a) * 14; g.lineTo(x, y); }
      g.stroke();
    }
  }, { repeat: true });
  t.userData.owned = true;
  return t;
}
function clayTex(seed) {
  const r = seeded(seed);
  const t = canvasTex(256, 512, (g, w, h) => {
    g.fillStyle = '#7e3b22'; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 40; i++) blot(g, r() * w, r() * h, 20 + r() * 50, r() < 0.5 ? 'rgba(170,92,56,A)' : 'rgba(95,40,22,A)', 0.22);
    speckle(g, 0, 0, w, h, 1500, ['#6e3119', '#93492b', '#a05634', '#5f2a16'], 1, 2.4, r);
    g.fillStyle = 'rgba(190,110,70,0.16)'; g.fillRect(w * 0.3, 0, w * 0.4, h);
  }, { repeat: true });
  t.userData.owned = true;
  return t;
}
function ribbonGeo(pts, hw, y, uvLen) {
  const pos = [], uv = [], idx = [];
  let acc = 0;
  for (let i = 0; i < pts.length; i++) {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)];
    let dx = b[0] - a[0], dz = b[1] - a[1];
    const L = Math.hypot(dx, dz) || 1;
    dx /= L; dz /= L;
    const nx = -dz, nz = dx;
    if (i > 0) acc += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]);
    pos.push(pts[i][0] + nx * hw, y, pts[i][1] + nz * hw, pts[i][0] - nx * hw, y, pts[i][1] - nz * hw);
    uv.push(0, acc / uvLen, 1, acc / uvLen);
    if (i > 0) { const k = i * 2; idx.push(k - 2, k, k - 1, k - 1, k, k + 1); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}
function jitterGeo(geo, amt, r) {
  const p = geo.attributes.position, seen = new Map();
  for (let i = 0; i < p.count; i++) {
    const k = p.getX(i).toFixed(3) + '|' + p.getY(i).toFixed(3) + '|' + p.getZ(i).toFixed(3);
    let d = seen.get(k);
    if (!d) { d = [(r() - 0.5) * amt, (r() - 0.5) * amt, (r() - 0.5) * amt]; seen.set(k, d); }
    p.setXYZ(i, p.getX(i) + d[0], p.getY(i) + d[1], p.getZ(i) + d[2]);
  }
  geo.computeVertexNormals();
  return geo;
}
function rockGeo(rad, seed, flat) {
  const g = new THREE.DodecahedronGeometry(1, 1);
  jitterGeo(g, 0.35, seeded(seed));
  g.scale(rad, rad * (flat || 0.7), rad);
  return g;
}

/* ---------- детали ---------- */
function cyCactus(mb, x, z, s, ry, R) {
  mb.push().tr(x, 0, z).ry(ry).sc(s);
  const cap = (rad, len) => cached('cap' + rad + '|' + len, () => new THREE.CapsuleGeometry(rad, len, 6, 12));
  mb.add('plastic', cap(0.42, 3.2), 0x3f8a3f, 0, 2.0, 0);
  const arm = (side, y, h) => {
    mb.add('plastic', cap(0.28, 0.6), 0x336f35, side * 0.62, y, 0, 0, 0, Math.PI / 2);
    mb.add('plastic', cap(0.28, h), 0x336f35, side * 0.95, y + h / 2 + 0.1, 0);
  };
  arm(-1, 1.7 + R() * 0.4, 0.9 + R() * 0.5);
  arm(1, 2.3 + R() * 0.4, 0.7 + R() * 0.4);
  mb.pop();
}
function cyHoodoo(mb, x, z, h, R) {
  let y = 0;
  for (let i = 0; y < h; i++) {
    const t = 1.0 + R() * 0.8, rad = 1.6 - i * 0.06 + (R() - 0.5) * 0.3;
    const g = jitterGeo(new THREE.CylinderGeometry(rad, rad * 1.04, t, 7, 1), 0.14, R);
    mb.add('rock', g, CANYON_STRATA[i % CANYON_STRATA.length], x, y + t / 2, z, 0, R() * 3, 0);
    y += t;
  }
}
function cyBarrel(mb, x, z, ry, burnt) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.cyl('matte', burnt ? 0x5a2a18 : 0xa9482a, 0.42, 1.1, 0, 0.55, 0, 0, 0, 0, 18);
  mb.cyl('metal', 0x5e2412, 0.44, 0.08, 0, 0.25, 0, 0, 0, 0, 18);
  mb.cyl('metal', 0x5e2412, 0.44, 0.08, 0, 0.85, 0, 0, 0, 0, 18);
  mb.pop();
}
function cyBush(mb, x, z, R) {
  for (let i = 0; i < 9; i++) mb.add('wood', G.cylT(0.02, 0.04, 4), 0x9c7744, x + (R() - 0.5) * 0.4, 0.45, z + (R() - 0.5) * 0.4, (R() - 0.5) * 1.2, 0, (R() - 0.5) * 1.2, 1, 1.1, 1);
}
function cyBunker(mb, x, z, ry) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.rb('concrete', 0x858c94, 7.2, 3.2, 5.4, 0.3, 0, 1.6, 0, 0, 0, 0, 2);
  mb.rb('plastic', 0x3a414c, 7.6, 0.55, 5.8, 0.2, 0, 3.3, 0);
  mb.box('plastic', 0x2f7fd8, 7.62, 0.16, 5.82, 0, 3.05, 0);
  mb.rb('matte', 0x323a4a, 3.0, 2.3, 0.2, 0.05, 0, 1.15, 2.72);
  for (let i = 0; i < 5; i++) mb.box('metal', 0x4a5568, 2.9, 0.06, 0.05, 0, 0.35 + i * 0.42, 2.83);
  for (let i = 0; i < 6; i++) mb.box('plastic', i % 2 ? 0x1d1f24 : 0xf2c12e, 0.5, 0.22, 0.06, -1.25 + i * 0.5, 2.42, 2.76);
  mb.rb('plastic', 0x2f7fd8, 0.6, 0.6, 0.12, 0.1, -2.6, 2.3, 2.75);
  mb.rb('plastic', 0x2f7fd8, 0.6, 0.6, 0.12, 0.1, 2.6, 2.3, 2.75);
  mb.cyl('metal', 0x9aa6b8, 0.12, 2.0, -1.8, 4.4, -0.8, 0, 0, 0, 10);
  mb.add('plastic', new THREE.SphereGeometry(1, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2.6), 0xeef3f8, -1.8, 5.3, -0.8, -0.9, 0.5, 0, 1.3, 1.3, 1.3);
  mb.sph('glow', 0xff4040, 0.12, -1.8, 5.35, -0.8);
  mb.cyl('metal', 0x9aa6b8, 0.06, 3.6, 2.8, 5.0, -1.8, 0, 0, 0, 8);
  mb.rb('metal', 0x4c5563, 1.6, 1.0, 1.2, 0.08, 2.4, 0.5, -3.4);
  mb.pop();
}

function buildCanyonWorld(map) {
  const R = seeded(map.seed);
  const root = new THREE.Group();
  const mb = new MB();
  const obstacles = [];
  const obst = (x, z, r) => obstacles.push({ x, z, r });
  // земля
  const sand = sandTex(5);
  sand.repeat.set(30, 30);
  const gmat = new THREE.MeshStandardMaterial({ map: sand, roughness: 0.95 });
  gmat.userData.owned = true;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(420, 420), gmat);
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  root.add(ground);
  // дорога
  const path = map.path;
  const bmat = new THREE.MeshStandardMaterial({ color: 0x5a2512, roughness: 0.95 });
  bmat.userData.owned = true;
  const border = new THREE.Mesh(ribbonGeo(path, map.roadW / 2 + 0.55, 0.02, 10), bmat);
  border.receiveShadow = true;
  root.add(border);
  const clay = clayTex(9);
  const pmat = new THREE.MeshStandardMaterial({ map: clay, roughness: 0.92 });
  pmat.userData.owned = true;
  const road = new THREE.Mesh(ribbonGeo(path, map.roadW / 2, 0.04, 7), pmat);
  road.receiveShadow = true;
  root.add(road);
  // гравий по краям дороги
  const stoneGeo = jitterGeo(new THREE.DodecahedronGeometry(0.3, 0), 0.08, seeded(3));
  stoneGeo.scale(1, 0.55, 1.2);
  const smat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.85, flatShading: true });
  smat.userData.owned = true;
  const stones = new THREE.InstancedMesh(stoneGeo, smat, 900);
  const mm = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), col = new THREE.Color(), sv = new V3(), pv = new V3();
  let si = 0;
  for (let i = 0; i < path.length - 1 && si < 896; i++) {
    const a = path[i], b = path[i + 1];
    const seg = Math.hypot(b[0] - a[0], b[1] - a[1]);
    const dx = (b[0] - a[0]) / (seg || 1), dz = (b[1] - a[1]) / (seg || 1);
    const n = Math.max(1, Math.round(seg / 1.25));
    for (let k = 0; k < n; k++) {
      const t = k / n, px = a[0] + (b[0] - a[0]) * t, pz = a[1] + (b[1] - a[1]) * t;
      for (const sd of [-1, 1]) {
        const off = (map.roadW / 2 + 0.45 + (R() - 0.5) * 0.2) * sd;
        e.set(0, R() * 6.28, 0); q.setFromEuler(e);
        const s = 0.75 + R() * 0.4;
        mm.compose(pv.set(px - dz * off, 0.08, pz + dx * off), q, sv.set(s, s, s));
        stones.setMatrixAt(si, mm);
        col.set(R() < 0.5 ? 0x9a8b7a : 0x857664);
        stones.setColorAt(si, col);
        si++;
      }
    }
  }
  stones.count = si;
  stones.castShadow = true;
  stones.receiveShadow = true;
  root.add(stones);
  // стены каньона: слоистый песчаник
  const slab = (w, h, d) => jitterGeo(new THREE.BoxGeometry(w, h, d, 2, 1, 2), 0.45, R);
  const wallSide = (x0, side, z0, z1) => {
    for (let z = z0; z > z1; z -= 9) {
      let y = 0;
      for (let li = 0; y < 17; li++) {
        const h = 2.4 + R() * 1.8, d = 9 + R() * 3, w = 11 + R() * 2;
        mb.add('rock', slab(d, h, w), CANYON_STRATA[(li + Math.abs(Math.round(z / 9))) % CANYON_STRATA.length], x0 + side * (d / 2 + li * 0.45 + (R() - 0.5) * 1.1), y + h / 2, z + (R() - 0.5) * 1.4);
        y += h - 0.05;
      }
    }
  };
  wallSide(-41, -1, 92, -78);
  wallSide(41, 1, 92, -78);
  const wallBack = (z0, side, holeX0, holeX1) => {
    for (let x = -50; x < 52; x += 9) {
      let y = 0;
      for (let li = 0; y < (side < 0 ? 9 : 14); li++) {
        const h = 2.2 + R() * 1.4, w = 10 + R() * 1.6;
        if (holeX0 != null && x > holeX0 && x < holeX1 && y < 6.5) { y += h; continue; }
        mb.add('rock', slab(w, h, 8 + R() * 2), CANYON_STRATA[(li + 3) % CANYON_STRATA.length], x + (R() - 0.5) * 1.0, y + h / 2, z0 + side * (4 + li * 0.4) + (R() - 0.5) * 1.5);
        y += h - 0.05;
      }
    }
  };
  const tunnel = cyW(7.7, 97.5);
  wallBack(tunnel[1] - 2.5, -1, tunnel[0] - 9, tunnel[0] + 9);
  wallBack(86, 1, null, null);
  // туннель шахты
  {
    const tx = tunnel[0], tz = tunnel[1] - 2.4;
    mb.box('wood', 0x6a3f20, 0.8, 7.2, 0.8, tx - 6.4, 3.6, tz);
    mb.box('wood', 0x6a3f20, 0.8, 7.2, 0.8, tx + 6.4, 3.6, tz);
    mb.box('wood', 0x6a3f20, 14, 1.0, 1.0, tx, 7.3, tz);
    mb.box('matte', 0x120c0b, 12.2, 6.8, 0.6, tx, 3.4, tz - 2.2);
    for (const sx of [-6.4, 6.4]) mb.sph('glow', 0xff3020, 0.36, tx + sx, 8.1, tz + 0.2);
    const gm = new THREE.MeshBasicMaterial({ color: 0xff3b2f, transparent: true, opacity: 0.38, toneMapped: false, depthWrite: false });
    gm.userData.owned = true;
    const glow = new THREE.Mesh(new THREE.PlaneGeometry(11.6, 4.2), gm);
    glow.position.set(tx, 2.1, tz - 1.85);
    root.add(glow);
    const pl = new THREE.PointLight(0xff3b2f, 4, 32);
    pl.position.set(tx, 3, tz + 3);
    root.add(pl);
  }
  // декор: столбы-останцы, кактусы, камни, бочки, кусты
  for (const [X, Z, h] of [[-24, 84, 8], [23, 80, 10], [27, 58, 6], [-27, 44, 7]]) { const p = cyW(X, Z); cyHoodoo(mb, p[0], p[1], h, R); obst(p[0], p[1], 2.4); }
  for (const [X, Z, s] of [[-13, 88, 1], [22, 64, 1], [-25, 58, 1], [-15, 27, 0.85], [25, 50, 0.95], [5, 72, 0.9], [-4, 40, 0.8], [18, 30, 0.85]]) { const p = cyW(X, Z); cyCactus(mb, p[0], p[1], s, R() * 6, R); obst(p[0], p[1], 1.2 * s); }
  for (const [X, Z, s, c] of [[-8, 62, 1.6, 0], [27, 46, 2.3, 1], [6.5, 31.5, 0.9, 0], [-14.5, 22, 1.2, 1], [-27, 36, 1.9, 0], [18, 90, 1.7, 1], [-3, 92, 1.3, 0], [12, 52, 1.1, 1], [-20, 70, 1.4, 1]]) {
    const p = cyW(X, Z);
    mb.add('rock', rockGeo(s, (X * 7 + Z) | 0), LOOK_A.rock[c], p[0], s * 0.3, p[1], 0, R() * 6, 0);
    obst(p[0], p[1], s * 0.95);
  }
  for (let Z = 4; Z < 96; Z += 3.4) for (const sd of [-1, 1]) {
    const s = 0.7 + R() * 1.3, p = cyW(sd * (29.4 - R() * 1.6), Z + R());
    mb.add('rock', rockGeo(s, (Z * 13 + sd * 7) | 0), LOOK_A.rock[sd < 0 ? 0 : 1], p[0], s * 0.25, p[1], 0, R() * 6, 0);
  }
  for (const [X, Z, ry, burnt] of [[-11, 72, 0.3, 1], [-10, 73.5, 1.2, 0], [-12.2, 73.3, 2.0, 0], [21, 36, 0.4, 0], [22.3, 36.8, 1.4, 0]]) { const p = cyW(X, Z); cyBarrel(mb, p[0], p[1], ry, burnt); obst(p[0], p[1], 0.8); }
  for (const [X, Z] of [[16.5, 52], [-6, 20], [10.5, 17.5], [-22, 40], [3, 46], [-18, 64], [12, 76], [-9, 49], [20, 22]]) { const p = cyW(X, Z); cyBush(mb, p[0], p[1], R); }
  // ржавая труба вдоль левой стены
  {
    const pts = [];
    for (let Z = 96; Z >= 26; Z -= 10) pts.push(cyW(-27.8 + (Z < 45 ? (45 - Z) * 0.2 : 0), Z));
    for (let i = 1; i < pts.length; i++) {
      const a = new V3(pts[i - 1][0], 1.05, pts[i - 1][1]), b = new V3(pts[i][0], 1.05, pts[i][1]);
      const len = a.distanceTo(b), mid = a.clone().add(b).multiplyScalar(0.5);
      const qq = new THREE.Quaternion().setFromUnitVectors(new V3(0, 1, 0), b.clone().sub(a).normalize());
      const ee = new THREE.Euler().setFromQuaternion(qq);
      mb.add('metal', G.cyl(20), 0xa4492a, mid.x, mid.y, mid.z, ee.x, ee.y, ee.z, 1.6, len + 0.05, 1.6);
      mb.add('metal', G.cyl(20), 0x6e2a14, a.x, a.y, a.z, ee.x, ee.y, ee.z, 1.9, 0.24, 1.9);
      mb.box('metal', 0x6e2a14, 0.3, 1.0, 0.3, a.x, 0.5, a.z);
      for (let t = 0; t <= 1; t += 0.25) obst(a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t, 1.3);
    }
    const v = pts[3];
    mb.cyl('metal', 0x2a2d35, 0.1, 1.0, v[0], 2.2, v[1], 0, 0, 0, 8);
    mb.add('metal', G.torus(0.5, 0.08, 20), 0xffcd2e, v[0], 2.75, v[1], Math.PI / 2, 0, 0);
  }
  // колючая проволока слева у штаба
  {
    const fence = [cyW(-21, 18), cyW(-23.5, 24), cyW(-25, 30)];
    for (let i = 0; i < fence.length; i++) {
      const [fx, fz] = fence[i];
      for (const sd of [-1, 1]) mb.box('wood', 0x5a4632, 0.12, 1.5, 0.12, fx + sd * 0.35, 0.65, fz, 0, 0, sd * 0.5);
      if (i > 0) {
        const [ax, az] = fence[i - 1];
        for (const hy of [0.55, 0.95]) {
          const A = new V3(ax, hy, az), Bv = new V3(fx, hy, fz);
          const qq = new THREE.Quaternion().setFromUnitVectors(new V3(0, 1, 0), Bv.clone().sub(A).normalize());
          const ee = new THREE.Euler().setFromQuaternion(qq);
          const m = A.clone().add(Bv).multiplyScalar(0.5);
          mb.add('metal', G.cyl(4), 0x3a3a3a, m.x, m.y, m.z, ee.x, ee.y, ee.z, 0.05, A.distanceTo(Bv), 0.05);
        }
      }
      obst(fx, fz, 0.8);
    }
  }
  // штаб в конце дороги
  const end = path[path.length - 1], pre = path[path.length - 4];
  const ux = end[0] - pre[0], uz = end[1] - pre[1], ul = Math.hypot(ux, uz) || 1;
  const bx = end[0] + (ux / ul) * 3.6, bz = end[1] + (uz / ul) * 3.6;
  const bry = Math.atan2(-ux / ul, -uz / ul);
  cyBunker(mb, bx, bz, bry);
  obst(bx, bz, 4.6);
  // мешки с песком у штаба
  const bagGeo = rbox(0.95, 0.38, 0.5, 0.16, 2);
  const bagMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.95 });
  bagMat.userData.owned = true;
  const bags = new THREE.InstancedMesh(bagGeo, bagMat, 220);
  let bi = 0;
  const bagArc = (cx, cz, rad, a0, a1, rows) => {
    for (let row = 0; row < rows; row++) for (let a = a0; a <= a1; a += 0.95 / rad) {
      const aa = a + (row % 2 ? 0.47 / rad : 0);
      if (aa > a1 || bi >= 220) continue;
      q.setFromEuler(e.set(0, -aa + Math.PI / 2 + (R() - 0.5) * 0.15, 0));
      mm.compose(pv.set(cx + Math.cos(aa) * rad, 0.19 + row * 0.36, cz + Math.sin(aa) * rad), q, sv.set(1, 1, 1));
      bags.setMatrixAt(bi, mm);
      col.set(R() < 0.5 ? 0xb39a6c : 0x9f8659);
      bags.setColorAt(bi, col);
      bi++;
    }
  };
  bagArc(bx, bz, 7.4, bry + Math.PI * 0.62, bry + Math.PI * 1.0, 3);
  bagArc(bx, bz, 7.4, bry + Math.PI * 1.0 + 0.55, bry + Math.PI * 1.38, 3);
  { const p = cyW(-18, 47); bagArc(p[0], p[1], 3.2, Math.PI * 1.1, Math.PI * 1.9, 2); obst(p[0], p[1] - 2.6, 1.4); }
  { const p = cyW(16, 70); bagArc(p[0], p[1], 3.0, Math.PI * 0.1, Math.PI * 0.9, 2); }
  bags.count = bi;
  bags.castShadow = true;
  bags.receiveShadow = true;
  root.add(bags);
  // воронки и горящая бочка
  const scorch = canvasTex(128, 128, (g) => { blot(g, 64, 64, 62, 'rgba(40,22,14,A)', 0.75); blot(g, 64, 64, 30, 'rgba(20,10,6,A)', 0.55); }, {});
  scorch.userData.owned = true;
  const scm = new THREE.MeshBasicMaterial({ map: scorch, transparent: true, depthWrite: false, opacity: 0.85 });
  scm.userData.owned = true;
  for (const [X, Z, s] of [[-4.5, 30, 5.2], [9, 41, 4.2], [-15, 52, 4.6], [14, 63, 4.0], [-6, 77, 3.8], [3, 19.5, 3.4]]) {
    const p = cyW(X, Z);
    const d = new THREE.Mesh(new THREE.PlaneGeometry(s, s), scm);
    d.rotation.x = -Math.PI / 2;
    d.position.set(p[0], 0.06, p[1]);
    root.add(d);
  }
  {
    const p = cyW(-11, 72);
    mb.add('glow', G.cone(10), 0xffa13a, p[0], 1.5, p[1], 0, 0, 0, 0.7, 0.9, 0.7);
    const pl = new THREE.PointLight(0xff8a3a, 2.5, 12);
    pl.position.set(p[0], 2.3, p[1]);
    root.add(pl);
  }
  root.add(mb.build({ receive: true }));
  // флаг Альянса над штабом
  const flagTex = makeTextTex([{ text: 'АЛЬЯНС', font: '900 50px GameFont, Arial', color: '#ffffff', y: 0.52, stroke: '#16203a' }], { w: 256, h: 128, bg: '#2f8cff' });
  flagTex.userData.owned = true;
  const fmat = new THREE.MeshStandardMaterial({ map: flagTex, side: THREE.DoubleSide, roughness: 0.8 });
  fmat.userData.owned = true;
  const flag = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 1.2, 12, 4), fmat);
  const fl = new V3(2.8 + 1.2, 6.2, -1.8).applyAxisAngle(new V3(0, 1, 0), bry);
  flag.position.set(bx + fl.x, fl.y, bz + fl.z);
  flag.rotation.y = bry;
  root.add(flag);
  return { root, obstacles, base: { x: bx, z: bz, ry: bry }, flag, water: null };
}
