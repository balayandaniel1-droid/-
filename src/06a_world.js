/* =====================================================================
   16. ВРАГИ: инстансированный рендер (сотни туалетов — десятки draw call)
   ===================================================================== */
const WHITE = new THREE.Color(1, 1, 1);
const _er = {
  root: new THREE.Matrix4(), body: new THREE.Matrix4(), lid: new THREE.Matrix4(), head: new THREE.Matrix4(), jaw: new THREE.Matrix4(),
  la: new THREE.Matrix4(), lb: new THREE.Matrix4(), rotor: new THREE.Matrix4(), t1: new THREE.Matrix4(), t2: new THREE.Matrix4(), t3: new THREE.Matrix4(),
  p: new V3(), q: new THREE.Quaternion(), s: new V3(), c: new THREE.Color()
};
const ER = {
  types: {},
  list: [],
  hpBg: null,
  hpFill: null,
  init() {
    for (const type of Object.keys(ENEMY_DEFS)) {
      const parts = toiletParts(type);
      const cap = ENEMY_CAP[type];
      const meshes = [];
      for (const bone of ['body', 'lid', 'head', 'jaw', 'legsA', 'legsB', 'rotor']) {
        const geos = parts[bone];
        if (!geos) continue;
        for (const k in geos) {
          const m = new THREE.InstancedMesh(geos[k], MAT[k], cap);
          m.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
          for (let i = 0; i < cap; i++) m.setColorAt(i, WHITE);
          m.instanceColor.setUsage(THREE.DynamicDrawUsage);
          m.count = 0;
          m.frustumCulled = false;
          m.castShadow = k !== 'glow';
          m.receiveShadow = false;
          meshes.push({ bone: bone === 'legsA' ? 'la' : bone === 'legsB' ? 'lb' : bone, m });
          this.list.push(m);
        }
      }
      this.types[type] = { meshes, cap, n: 0, slots: [], lift: parts.lift, legs: !!parts.legsA, rotor: !!parts.rotor };
    }
    const bgMat = new THREE.MeshBasicMaterial({ color: 0x0a0c0f, transparent: true, opacity: 0.78, depthWrite: false, toneMapped: false });
    const fMat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, depthWrite: false, toneMapped: false });
    this.hpBg = new THREE.InstancedMesh(PLANE1, bgMat, 700);
    this.hpFill = new THREE.InstancedMesh(PLANE1, fMat, 700);
    for (let i = 0; i < 700; i++) this.hpFill.setColorAt(i, WHITE);
    this.hpFill.instanceColor.setUsage(THREE.DynamicDrawUsage);
    [this.hpBg, this.hpFill].forEach((m, i) => {
      m.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
      m.frustumCulled = false;
      m.count = 0;
      m.renderOrder = 20 + i;
    });
  },
  attach(scene) {
    this.list.forEach((m) => scene.add(m));
    scene.add(this.hpBg, this.hpFill);
  },
  detach(scene) {
    this.list.forEach((m) => scene.remove(m));
    scene.remove(this.hpBg, this.hpFill);
    this.reset();
  },
  reset() {
    for (const t in this.types) {
      const T = this.types[t];
      T.n = 0;
      T.slots.length = 0;
      T.meshes.forEach((x) => { x.m.count = 0; });
    }
    this.hpBg.count = 0;
    this.hpFill.count = 0;
  },
  room(type) {
    const T = this.types[type];
    return T.n < T.cap;
  },
  alloc(e) {
    const T = this.types[e.type];
    if (T.n >= T.cap) return false;
    e.slot = T.n;
    T.slots[T.n++] = e;
    T.meshes.forEach((x) => { x.m.count = T.n; });
    return true;
  },
  free(e) {
    const T = this.types[e.type];
    if (e.slot < 0) return;
    const last = T.n - 1;
    if (e.slot !== last) {
      const o = T.slots[last];
      T.slots[e.slot] = o;
      o.slot = e.slot;
    }
    T.slots[last] = null;
    T.n = last;
    T.meshes.forEach((x) => { x.m.count = T.n; });
    e.slot = -1;
  },
  write(e) {
    if (e.slot < 0) return;
    const T = this.types[e.type];
    const r = _er;
    const s = e.scale * e.pop;
    r.p.copy(e.pos);
    r.q.setFromAxisAngle(UP, e.yaw);
    r.s.set(s, s, s);
    r.root.compose(r.p, r.q, r.s);
    r.body.copy(r.root).multiply(r.t1.makeTranslation(0, e.bob, 0)).multiply(r.t2.makeRotationX(e.lean));
    if (e.tilt) r.body.multiply(r.t1.makeRotationZ(e.tilt));
    const lift = T.lift;
    r.lid.copy(r.body).multiply(r.t1.makeTranslation(0, 0.75 + lift, -0.27)).multiply(r.t2.makeRotationX(e.lidA));
    r.head.copy(r.body).multiply(r.t1.makeTranslation(0, 0.56 + lift, 0.06)).multiply(r.t2.makeRotationZ(e.sway)).multiply(r.t3.makeRotationX(e.nod));
    r.jaw.copy(r.head).multiply(r.t1.makeTranslation(JAW_PIVOT[0], JAW_PIVOT[1], JAW_PIVOT[2])).multiply(r.t2.makeRotationX(e.jawA));
    if (T.legs) {
      r.la.copy(r.body).multiply(r.t1.makeTranslation(0, lift, 0)).multiply(r.t2.makeRotationY(e.legA));
      r.lb.copy(r.body).multiply(r.t1.makeTranslation(0, lift, 0)).multiply(r.t2.makeRotationY(-e.legA));
    }
    if (T.rotor) r.rotor.copy(r.body).multiply(r.t1.makeTranslation(0, 1.71, -0.42)).multiply(r.t2.makeRotationY(e.rotA));
    const c = r.c;
    if (e.flash > 0) c.setRGB(1, 0.34, 0.3);
    else if (e.stunT > 0) c.setRGB(0.6, 0.76, 1);
    else if (e.slowT > 0) c.setRGB(0.8, 0.88, 1);
    else c.setRGB(1, 1, 1);
    if (!e.alive) c.multiplyScalar(0.7);
    for (const x of T.meshes) {
      x.m.setMatrixAt(e.slot, r[x.bone]);
      x.m.setColorAt(e.slot, c);
    }
  },
  flush() {
    for (const t in this.types) {
      const T = this.types[t];
      if (T.n === 0 && !T.dirty) continue;
      T.dirty = T.n > 0;
      for (const x of T.meshes) {
        x.m.instanceMatrix.needsUpdate = true;
        x.m.instanceColor.needsUpdate = true;
      }
    }
  },
  bars(enemies, cam) {
    const r = _er;
    let n = 0;
    const q = cam.quaternion;
    for (const e of enemies) {
      if (!e.alive || e.hp >= e.maxHp || n >= 700) continue;
      const ratio = clamp(e.hp / e.maxHp, 0, 1);
      const w = e.def.boss ? 3.4 : 1.05 * Math.sqrt(e.scale);
      const h = e.def.boss ? 0.24 : 0.13;
      r.p.set(e.pos.x, e.pos.y + e.top, e.pos.z);
      r.t1.compose(r.p, q, r.s.set(w + 0.08, h + 0.07, 1));
      this.hpBg.setMatrixAt(n, r.t1);
      r.t1.compose(r.p, q, r.s.set(1, 1, 1));
      r.t1.multiply(r.t2.makeTranslation(-w / 2 + (w * ratio) / 2, 0, 0.01)).multiply(r.t3.makeScale(Math.max(0.001, w * ratio), h, 1));
      this.hpFill.setMatrixAt(n, r.t1);
      if (ratio > 0.5) r.c.setRGB(0.25, 0.86, 0.5);
      else if (ratio > 0.25) r.c.setRGB(1, 0.7, 0.2);
      else r.c.setRGB(1, 0.32, 0.3);
      this.hpFill.setColorAt(n, r.c);
      n++;
    }
    this.hpBg.count = n;
    this.hpFill.count = n;
    if (n) {
      this.hpBg.instanceMatrix.needsUpdate = true;
      this.hpFill.instanceMatrix.needsUpdate = true;
      this.hpFill.instanceColor.needsUpdate = true;
    }
  }
};

/* =====================================================================
   17. ПУТЬ ВРАГОВ
   ===================================================================== */
function makePath(points) {
  const pts = points.map((p) => new V3(p[0], 0, p[1]));
  const cum = [0];
  for (let i = 0; i < pts.length - 1; i++) cum.push(cum[i] + pts[i].distanceTo(pts[i + 1]));
  return { pts, cum, total: cum[cum.length - 1], raw: points };
}
function pathAt(path, d, out) {
  d = clamp(d, 0, path.total);
  let i = 0;
  while (i < path.cum.length - 2 && path.cum[i + 1] < d) i++;
  const a = path.pts[i], b = path.pts[i + 1];
  const L = path.cum[i + 1] - path.cum[i];
  out.lerpVectors(a, b, L > 0 ? (d - path.cum[i]) / L : 0);
  return out;
}
function segDist(px, pz, ax, az, bx, bz) {
  const dx = bx - ax, dz = bz - az;
  const L2 = dx * dx + dz * dz;
  let t = L2 ? ((px - ax) * dx + (pz - az) * dz) / L2 : 0;
  t = clamp(t, 0, 1);
  const x = ax + dx * t - px, z = az + dz * t - pz;
  return Math.sqrt(x * x + z * z);
}
function distToPath(raw, x, z) {
  let m = Infinity;
  for (let i = 0; i < raw.length - 1; i++) m = Math.min(m, segDist(x, z, raw[i][0], raw[i][1], raw[i + 1][0], raw[i + 1][1]));
  return m;
}
function closestOnPath(raw, x, z) {
  let best = null, bd = Infinity;
  for (let i = 0; i < raw.length - 1; i++) {
    const ax = raw[i][0], az = raw[i][1], bx = raw[i + 1][0], bz = raw[i + 1][1];
    const dx = bx - ax, dz = bz - az;
    const L2 = dx * dx + dz * dz;
    const t = clamp(L2 ? ((x - ax) * dx + (z - az) * dz) / L2 : 0, 0, 1);
    const px = ax + dx * t, pz = az + dz * t;
    const d = Math.hypot(px - x, pz - z);
    if (d < bd) { bd = d; best = [px, pz]; }
  }
  return best;
}
function offsetPath(path, o) {
  const out = [];
  for (let i = 0; i < path.length; i++) {
    const p = path[i], pr = path[i - 1], nx = path[i + 1];
    let n1 = null, n2 = null;
    if (pr) { const dx = p[0] - pr[0], dz = p[1] - pr[1], L = Math.hypot(dx, dz); n1 = [-dz / L, dx / L]; }
    if (nx) { const dx = nx[0] - p[0], dz = nx[1] - p[1], L = Math.hypot(dx, dz); n2 = [-dz / L, dx / L]; }
    let m;
    if (n1 && n2) {
      const d = 1 + n1[0] * n2[0] + n1[1] * n2[1];
      m = [(n1[0] + n2[0]) / d, (n1[1] + n2[1]) / d];
    } else m = n1 || n2;
    out.push([p[0] + m[0] * o, p[1] + m[1] * o]);
  }
  return out;
}

/* =====================================================================
   18. ЗЕМЛЯ: процедурная покраска карты
   ===================================================================== */
const _noiseCache = {};
function noiseCanvas(base, colors, density, seed, size) {
  const key = base + colors.join() + density + seed + (size || 256);
  if (_noiseCache[key]) return _noiseCache[key];
  const S = size || 256;
  const c = makeCanvas(S, S);
  const g = c.getContext('2d');
  const R = seeded(seed);
  g.fillStyle = base;
  g.fillRect(0, 0, S, S);
  speckle(g, 0, 0, S, S, S * S * density, colors, 1, 2.2, R);
  for (let i = 0; i < 6; i++) {
    g.globalAlpha = 0.05;
    blot(g, R() * S, R() * S, 20 + R() * 50, 'rgba(0,0,0,A)', 1);
    g.globalAlpha = 1;
  }
  _noiseCache[key] = c;
  return c;
}
const GROUND_PAL = {
  avenue: { base: '#a8a398', spk: ['#9d988e', '#b3aea3', '#8f8a80'], tile: 2.0, tileCol: 'rgba(60,55,50,0.10)', curb: '#c7c3ba', asphalt: '#3a3c40', aspk: ['#2f3135', '#45474b', '#36383c', '#505257'], line: 'rgba(238,238,232,0.85)', center: 'rgba(238,238,232,0.8)', outer: '#9a958b' },
  port: { base: '#9a968e', spk: ['#8e8a82', '#a8a49b', '#85817a'], tile: 6.0, tileCol: 'rgba(40,38,35,0.16)', curb: '#bdb8ae', asphalt: '#38393c', aspk: ['#2e2f32', '#45464a', '#333437'], line: 'rgba(240,236,226,0.8)', center: 'rgba(240,192,60,0.85)', outer: '#8c887f' },
  plant: { base: '#4b4b4c', spk: ['#424243', '#565657', '#3c3c3d', '#5d5b57'], tile: 0, tileCol: 'rgba(0,0,0,0)', curb: '#7a7873', asphalt: '#2c2d30', aspk: ['#232427', '#36373a', '#2a2b2e'], line: 'rgba(225,225,220,0.7)', center: 'rgba(240,200,70,0.75)', outer: '#3e3e3f' }
};
function paintGround(map, px) {
  const S = GROUND_SIZE, k = px / S;
  const R = seeded(map.seed + 7);
  const pal = GROUND_PAL[map.id];
  const c = makeCanvas(px, px);
  const g = c.getContext('2d');
  const X = (x) => (x + S / 2) * k;
  const Z = (z) => (z + S / 2) * k;
  g.fillStyle = g.createPattern(noiseCanvas(pal.base, pal.spk, 0.18, map.seed, 256), 'repeat');
  g.fillRect(0, 0, px, px);
  if (pal.tile) {
    g.fillStyle = pal.tileCol;
    for (let t = -S / 2; t <= S / 2; t += pal.tile) {
      g.fillRect(X(t), 0, Math.max(1, 0.06 * k), px);
      g.fillRect(0, Z(t), px, Math.max(1, 0.06 * k));
    }
  }
  // зоны
  for (const zn of map.zones) {
    const x0 = X(zn.x - zn.w / 2), z0 = Z(zn.z - zn.d / 2), w = zn.w * k, d = zn.d * k;
    if (zn.kind === 'grass') {
      g.fillStyle = '#c9c4ba';
      g.fillRect(x0 - 0.5 * k, z0 - 0.5 * k, w + k, d + k);
      g.fillStyle = g.createPattern(noiseCanvas('#4b6a34', ['#42602d', '#557a3b', '#3c5a2a', '#5f8040', '#4f7037'], 0.35, 5, 256), 'repeat');
      g.fillRect(x0, z0, w, d);
      for (let i = 0; i < 18; i++) {
        g.globalAlpha = 0.18;
        blot(g, x0 + R() * w, z0 + R() * d, (2 + R() * 5) * k, R() < 0.5 ? 'rgba(30,50,20,A)' : 'rgba(120,140,70,A)', 1);
        g.globalAlpha = 1;
      }
    } else if (zn.kind === 'lot') {
      g.fillStyle = g.createPattern(noiseCanvas('#46484c', ['#3d3f43', '#505257', '#414347'], 0.25, 9, 256), 'repeat');
      g.fillRect(x0, z0, w, d);
      g.fillStyle = 'rgba(235,235,228,0.8)';
      for (let x = zn.x - zn.w / 2 + 1.5; x < zn.x + zn.w / 2 - 1; x += 3.2) {
        g.fillRect(X(x), Z(zn.z - zn.d / 2 + 1), 0.13 * k, 5.2 * k);
        g.fillRect(X(x), Z(zn.z + zn.d / 2 - 6.2), 0.13 * k, 5.2 * k);
      }
    } else if (zn.kind === 'plaza') {
      g.fillStyle = g.createPattern(noiseCanvas('#c2baab', ['#b8b0a1', '#cbc3b5', '#aea697'], 0.2, 13, 256), 'repeat');
      g.fillRect(x0, z0, w, d);
      g.fillStyle = 'rgba(80,70,60,0.14)';
      for (let x = 0; x < zn.w; x += 3) g.fillRect(x0 + x * k, z0, Math.max(1, 0.07 * k), d);
      for (let z = 0; z < zn.d; z += 3) g.fillRect(x0, z0 + z * k, w, Math.max(1, 0.07 * k));
      g.strokeStyle = 'rgba(120,100,80,0.35)';
      g.lineWidth = 0.4 * k;
      for (const rr of [5, 7.5]) {
        g.beginPath();
        g.arc(X(zn.x), Z(zn.z), rr * k, 0, Math.PI * 2);
        g.stroke();
      }
    } else if (zn.kind === 'pad') {
      g.fillStyle = g.createPattern(noiseCanvas(map.id === 'plant' ? '#6f6e6a' : '#aaa69d', map.id === 'plant' ? ['#666561', '#787772', '#5f5e5a'] : ['#a09c93', '#b4b0a7', '#98948b'], 0.2, 17, 256), 'repeat');
      g.fillRect(x0, z0, w, d);
      g.fillStyle = 'rgba(30,30,30,0.22)';
      for (let x = 0; x <= zn.w; x += 6) g.fillRect(x0 + x * k, z0, Math.max(1, 0.08 * k), d);
      for (let z = 0; z <= zn.d; z += 6) g.fillRect(x0, z0 + z * k, w, Math.max(1, 0.08 * k));
      if (map.id === 'plant') {
        g.save();
        g.beginPath();
        g.rect(x0, z0, w, d);
        g.clip();
        g.strokeStyle = 'rgba(230,180,40,0.55)';
        g.lineWidth = 0.35 * k;
        g.strokeRect(x0 + 0.6 * k, z0 + 0.6 * k, w - 1.2 * k, d - 1.2 * k);
        g.restore();
      }
    } else if (zn.kind === 'dirt') {
      g.fillStyle = g.createPattern(noiseCanvas('#544b3e', ['#4a4236', '#60574a', '#3f382e', '#6a6050'], 0.4, 21, 256), 'repeat');
      g.beginPath();
      g.ellipse(X(zn.x), Z(zn.z), w / 2, d / 2, 0, 0, Math.PI * 2);
      g.fill();
    }
  }
  // вода (порт)
  if (map.water) {
    g.fillStyle = '#7a776f';
    g.fillRect(0, Z(map.water - 1.2), px, 1.2 * k);
    g.save();
    g.beginPath();
    g.rect(0, Z(map.water - 2.6), px, 1.2 * k);
    g.clip();
    for (let x = 0; x < px; x += 2.4 * k) {
      g.fillStyle = (x / (1.2 * k)) % 2 < 1 ? '#e0b030' : '#1d1d1d';
      g.beginPath();
      g.moveTo(x, Z(map.water - 2.6));
      g.lineTo(x + 1.2 * k, Z(map.water - 2.6));
      g.lineTo(x + 2.4 * k, Z(map.water - 1.4));
      g.lineTo(x + 1.2 * k, Z(map.water - 1.4));
      g.fill();
    }
    g.restore();
  }
  // дорога
  const pts = map.path;
  const stroke = (width, style, dash, path) => {
    const P = path || pts;
    g.beginPath();
    g.moveTo(X(P[0][0]), Z(P[0][1]));
    for (let i = 1; i < P.length; i++) g.lineTo(X(P[i][0]), Z(P[i][1]));
    g.lineWidth = width;
    g.strokeStyle = style;
    g.setLineDash(dash || []);
    g.stroke();
    g.setLineDash([]);
  };
  g.lineJoin = 'miter';
  g.miterLimit = 6;
  g.lineCap = 'butt';
  stroke((ROAD_W + 1.6) * k, 'rgba(0,0,0,0.18)');
  stroke((ROAD_W + 1.2) * k, pal.curb);
  stroke((ROAD_W + 0.3) * k, '#55565a');
  stroke(ROAD_W * k, g.createPattern(noiseCanvas(pal.asphalt, pal.aspk, 0.45, map.seed + 3, 256), 'repeat'));
  for (let i = 0; i < 40; i++) {
    const s = Math.floor(R() * (pts.length - 1));
    const t = R();
    const x = lerp(pts[s][0], pts[s + 1][0], t), z = lerp(pts[s][1], pts[s + 1][1], t);
    g.globalAlpha = 0.25;
    blot(g, X(x + (R() - 0.5) * 4), Z(z + (R() - 0.5) * 4), (0.6 + R() * 1.6) * k, 'rgba(10,10,12,A)', 1);
    g.globalAlpha = 1;
  }
  stroke(0.14 * k, pal.line, null, offsetPath(pts, ROAD_W / 2 - 0.45));
  stroke(0.14 * k, pal.line, null, offsetPath(pts, -(ROAD_W / 2 - 0.45)));
  stroke(0.15 * k, pal.center, [2.6 * k, 2.4 * k]);
  // пешеходные переходы и люки
  for (let s = 0; s < pts.length - 1; s++) {
    const ax = pts[s][0], az = pts[s][1], bx = pts[s + 1][0], bz = pts[s + 1][1];
    const L = Math.hypot(bx - ax, bz - az);
    const ux = (bx - ax) / L, uz = (bz - az) / L;
    if (L > 28 && map.id !== 'plant') {
      const mx = (ax + bx) / 2, mz = (az + bz) / 2;
      g.fillStyle = 'rgba(238,238,232,0.85)';
      for (let o = -ROAD_W / 2 + 0.7; o < ROAD_W / 2 - 0.4; o += 0.9) {
        const cx = mx - uz * o, cz = mz + ux * o;
        g.save();
        g.translate(X(cx), Z(cz));
        g.rotate(Math.atan2(uz, ux));
        g.fillRect(-1.6 * k, -0.25 * k, 3.2 * k, 0.5 * k);
        g.restore();
      }
    }
    for (let d = 8; d < L - 6; d += 17 + R() * 8) {
      const cx = ax + ux * d - uz * 1.6, cz = az + uz * d + ux * 1.6;
      g.fillStyle = '#26272a';
      g.beginPath();
      g.arc(X(cx), Z(cz), 0.42 * k, 0, Math.PI * 2);
      g.fill();
      g.strokeStyle = '#5a5b5e';
      g.lineWidth = 0.08 * k;
      g.stroke();
    }
  }
  // пятна и трещины по всей карте
  for (let i = 0; i < 60; i++) {
    g.globalAlpha = 0.08 + R() * 0.08;
    blot(g, R() * px, R() * px, (1 + R() * 4) * k, 'rgba(20,18,15,A)', 1);
  }
  g.globalAlpha = 0.35;
  g.strokeStyle = 'rgba(25,25,25,0.6)';
  g.lineWidth = Math.max(1, 0.05 * k);
  for (let i = 0; i < 50; i++) {
    let x = R() * px, y = R() * px;
    g.beginPath();
    g.moveTo(x, y);
    for (let j = 0; j < 5; j++) {
      x += (R() - 0.5) * 3 * k;
      y += (R() - 0.5) * 3 * k;
      g.lineTo(x, y);
    }
    g.stroke();
  }
  g.globalAlpha = 1;
  if (map.id === 'plant') {
    for (let i = 0; i < 14; i++) {
      g.globalAlpha = 0.5;
      blot(g, R() * px, R() * px, (1.5 + R() * 3) * k, 'rgba(18,20,24,A)', 1);
    }
    g.globalAlpha = 1;
  }
  const t = new THREE.CanvasTexture(c);
  t.encoding = THREE.sRGBEncoding;
  t.anisotropy = Math.min(16, MAX_ANISO);
  t.userData.owned = true;
  return t;
}

/* =====================================================================
   19. ОФОРМЛЕНИЕ КАРТ
   ===================================================================== */
function statueMaterial() {
  const m = new THREE.MeshStandardMaterial({ color: 0x8c6a3c, metalness: 0.85, roughness: 0.38 });
  m.userData.owned = true;
  return m;
}
function makeStatue(rig, mat) {
  rig.root.traverse((o) => { if (o.isMesh) { o.material = mat; o.castShadow = true; } });
  return rig.root;
}

function perimeterBuildings(ctx) {
  const { city, R, map } = ctx;
  const kinds = map.preset === 'night' ? ['brick', 'office', 'brick', 'glass'] : map.preset === 'sunset' ? ['office', 'brick', 'glass', 'office'] : ['office', 'glass', 'brick', 'office'];
  const tints = [0xffffff, 0xf1ece3, 0xe6ecf1, 0xf3e6da, 0xdedede, 0xe8dfd3, 0xd8e0e6];
  const ends = [map.path[0], map.path[map.path.length - 1]];
  const sides = ['N', 'S', 'E', 'W'];
  for (const side of sides) {
    if (side === 'S' && map.water) continue;
    let t = -92;
    while (t < 92) {
      const w = 9 + R() * 12;
      const c = t + w / 2;
      let blocked = false;
      for (const e of ends) {
        const onSide = (side === 'N' && e[1] < -60) || (side === 'S' && e[1] > 60) || (side === 'E' && e[0] > 60) || (side === 'W' && e[0] < -60);
        if (!onSide) continue;
        const rc = side === 'N' || side === 'S' ? e[0] : e[1];
        if (Math.abs(c - rc) < w / 2 + ROAD_W / 2 + 2.5) blocked = true;
      }
      if (!blocked) {
        const d = 10 + R() * 9;
        const tall = R() < 0.22;
        const h = tall ? 34 + R() * 30 : 11 + R() * 20;
        const kind = tall ? 'glass' : kinds[Math.floor(R() * kinds.length)];
        const off = 62 + R() * 4 + d / 2;
        let x, z;
        if (side === 'N') { x = c; z = -off; }
        else if (side === 'S') { x = c; z = off; }
        else if (side === 'E') { x = off; z = c; }
        else { x = -off; z = c; }
        const bw = side === 'N' || side === 'S' ? w : d;
        const bd = side === 'N' || side === 'S' ? d : w;
        city.building(x, z, bw, bd, h, kind, tints[Math.floor(R() * tints.length)]);
      }
      t += w + 0.8 + R() * 2.5;
    }
  }
  // дальний горизонт
  for (let i = 0; i < 34; i++) {
    const a = (i / 34) * Math.PI * 2 + R() * 0.1;
    const r = 120 + R() * 60;
    const x = Math.cos(a) * r, z = Math.sin(a) * r;
    if (map.water && z > 60) {
      if (R() < 0.6) city.building(x, z + 80, 14 + R() * 10, 14 + R() * 10, 12 + R() * 30, R() < 0.5 ? 'glass' : 'office', 0xffffff);
      continue;
    }
    city.building(x, z, 14 + R() * 12, 14 + R() * 12, 30 + R() * 55, R() < 0.6 ? 'glass' : 'office', tints[i % tints.length]);
  }
}

function roadCorridors(ctx) {
  const { map, root } = ctx;
  const mat = new THREE.MeshStandardMaterial({ color: 0x3a3c40, roughness: 0.92 });
  mat.userData.owned = true;
  const ends = [[map.path[0], map.path[1]], [map.path[map.path.length - 1], map.path[map.path.length - 2]]];
  for (const [e, prev] of ends) {
    const dx = e[0] - prev[0], dz = e[1] - prev[1];
    const L = Math.hypot(dx, dz);
    const ux = dx / L, uz = dz / L;
    const len = 120;
    const m = new THREE.Mesh(PLANE1, mat);
    m.rotation.x = -Math.PI / 2;
    m.rotation.z = -Math.atan2(uz, ux);
    m.scale.set(len, ROAD_W + 1.2, 1);
    m.position.set(e[0] + ux * len / 2, 0.015, e[1] + uz * len / 2);
    m.receiveShadow = true;
    root.add(m);
  }
}

function lampsAlongPath(ctx) {
  const { map, mb, obstacles, lampPts, lit } = ctx;
  const pts = map.path;
  for (let s = 0; s < pts.length - 1; s++) {
    const ax = pts[s][0], az = pts[s][1], bx = pts[s + 1][0], bz = pts[s + 1][1];
    const L = Math.hypot(bx - ax, bz - az);
    const ux = (bx - ax) / L, uz = (bz - az) / L;
    const side = s % 2 ? 1 : -1;
    const nx = -uz * side, nz = ux * side;
    for (let d = 7; d < L - 6; d += 15) {
      const off = ROAD_W / 2 + 1.0;
      const x = ax + ux * d + nx * off, z = az + uz * d + nz * off;
      if (Math.abs(x) > 58 || Math.abs(z) > 58) continue;
      if (distToPath(pts, x, z) < ROAD_W / 2 + 0.6) continue;
      const ry = Math.atan2(-nx, -nz);
      propLamp(mb, x, z, ry, lit);
      obstacles.push({ x, z, r: 0.55 });
      lampPts.push([x - nx * 1.9, z - nz * 1.9]);
    }
  }
}

function freeSpot(ctx, x, z, r) {
  if (distToPath(ctx.map.path, x, z) < ROAD_W / 2 + r + 0.8) return false;
  for (const o of ctx.obstacles) if (Math.hypot(o.x - x, o.z - z) < o.r + r) return false;
  return true;
}

function decorAvenue(ctx) {
  const { mb, R, obstacles, root } = ctx;
  // парк с фонтаном
  for (let i = 0; i < 70 && obstacles.length < 200; i++) {
    const x = -54 + R() * 28, z = -14 + R() * 60;
    if (Math.hypot(x + 40, z - 16) < 8) continue;
    if (freeSpot(ctx, x, z, 1.6)) {
      propTree(mb, x, z, 0.85 + R() * 0.45, R);
      obstacles.push({ x, z, r: 1.3 });
    }
    if (i > 26) break;
  }
  mb.cyl('concrete', 0xb9b2a5, 4.2, 0.7, -40, 0.35, 16, 0, 0, 0, 40);
  mb.cyl('porcelain', 0x3f6f8f, 3.8, 0.1, -40, 0.66, 16, 0, 0, 0, 40);
  mb.cyl('concrete', 0xc9c2b5, 0.7, 1.6, -40, 1.1, 16, 0, 0, 0, 20);
  mb.cyl('concrete', 0xc9c2b5, 1.4, 0.25, -40, 1.95, 16, 0, 0, 0, 24);
  mb.cyl('porcelain', 0x5b8fb5, 1.25, 0.06, -40, 2.08, 16, 0, 0, 0, 24);
  obstacles.push({ x: -40, z: 16, r: 4.6 });
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * Math.PI * 2 + 0.4;
    const x = -40 + Math.cos(a) * 7, z = 16 + Math.sin(a) * 7;
    propBench(mb, x, z, -a + Math.PI / 2);
    obstacles.push({ x, z, r: 1.1 });
  }
  // парковка
  const cars = [[-8, -10, 0], [3, -10, 0], [10, 6, Math.PI], [-4, 6, Math.PI]];
  const carCols = [0xb8bcc2, 0x1d2a3a, 0x6b1d1d, 0xe7e7e2, 0x2b2d30, 0x3a4c38];
  cars.forEach((c, i) => {
    propCar(mb, c[0], c[1], c[2], carCols[i % carCols.length]);
    obstacles.push({ x: c[0], z: c[1], r: 2.3 });
  });
  // площадь с памятником
  const st = makeStatue(buildUnitRig('cameraman', 3), ctx.statueMat);
  st.scale.setScalar(2.1);
  st.position.set(42, 2.2, 10);
  st.rotation.y = -Math.PI / 2;
  root.add(st);
  mb.rb('concrete', 0x8d8a84, 4.4, 2.2, 4.4, 0.1, 42, 1.1, 10);
  mb.rb('concrete', 0x9d9a94, 5.2, 0.4, 5.2, 0.1, 42, 0.2, 10);
  obstacles.push({ x: 42, z: 10, r: 3.4 });
  for (const p of [[32, -10], [52, -10], [32, 32], [52, 32]]) {
    mb.rb('concrete', 0x9a958c, 2.6, 0.7, 2.6, 0.08, p[0], 0.35, p[1]);
    propTree(mb, p[0], p[1], 0.75, R);
    obstacles.push({ x: p[0], z: p[1], r: 1.7 });
  }
  propBench(mb, 42, 22, Math.PI);
  propBench(mb, 42, -2, 0);
  propBin(mb, 45, 22);
  propBin(mb, 39, -2);
  obstacles.push({ x: 42, z: 22, r: 1.2 }, { x: 42, z: -2, r: 1.2 });
  // киоск
  mb.rb('plastic', 0x2f5d7a, 3, 2.6, 2.4, 0.08, 52, 1.3, 40);
  mb.rb('plastic', 0xe7e3d8, 3.2, 0.3, 2.6, 0.06, 52, 2.75, 40);
  mb.box('glass', 0x16222e, 2.4, 1.2, 0.05, 52, 1.6, 41.22);
  obstacles.push({ x: 52, z: 40, r: 2.2 });
  // южная полоса деревьев
  for (let x = -50; x <= 50; x += 8 + R() * 4) {
    const z = 48 + R() * 6;
    if (freeSpot(ctx, x, z, 1.5)) {
      propTree(mb, x, z, 0.8 + R() * 0.4, R);
      obstacles.push({ x, z, r: 1.3 });
    }
  }
  // стройка на севере
  for (let i = 0; i < 5; i++) {
    const x = -6 + i * 2.1, z = -44;
    propJersey(mb, x, z, Math.PI / 2);
    obstacles.push({ x, z, r: 1.0 });
  }
  for (let i = 0; i < 6; i++) propCone(mb, -8 + R() * 14, -40 + R() * 3);
  propDumpster(mb, 12, -48, 0.2);
  obstacles.push({ x: 12, z: -48, r: 1.5 });
  for (let i = 0; i < 10; i++) {
    const x = -54 + R() * 108, z = -54 + R() * 6;
    if (freeSpot(ctx, x, z, 1.5)) {
      propTree(mb, x, z, 0.8 + R() * 0.3, R);
      obstacles.push({ x, z, r: 1.3 });
    }
  }
}

function decorPort(ctx) {
  const { mb, R, obstacles, root, map } = ctx;
  // вода и причал
  const wmat = new THREE.MeshStandardMaterial({ color: 0x1f3b52, roughness: 0.08, metalness: 0.2, envMapIntensity: 1.3 });
  wmat.userData.owned = true;
  const water = new THREE.Mesh(new THREE.PlaneGeometry(900, 400), wmat);
  water.rotation.x = -Math.PI / 2;
  water.position.set(0, -1.1, map.water + 200);
  root.add(water);
  ctx.water = water;
  mb.box('concrete', 0x8e8a82, 300, 1.2, 1.2, 0, -0.55, map.water + 0.6);
  for (let x = -70; x <= 70; x += 9) {
    mb.cyl('metal', 0x2b2d31, 0.28, 0.6, x, 0.3, map.water - 0.4, 0, 0, 0, 12);
    mb.cyl('metal', 0x2b2d31, 0.36, 0.1, x, 0.62, map.water - 0.4, 0, 0, 0, 12);
  }
  for (const x of [-46, -6, 34]) {
    propCrane(mb, x, map.water + 4, 0, x === -6 ? 0xc0392b : 0xd99a1e);
    obstacles.push({ x: x - 4, z: map.water - 1, r: 0.9 }, { x: x + 4, z: map.water - 1, r: 0.9 });
  }
  // контейнерные штабели
  const cc = [0xa7462f, 0x2f5f8a, 0x3f7a4a, 0xc9a13b, 0x6c6f74, 0x8d3d5e, 0x2c6d74];
  const stacks = [];
  for (let x = 37; x <= 53; x += 3.2) for (const z of [-14, -6, 4, 12, 22]) stacks.push([x, z]);
  for (let z = -48; z <= 4; z += 7) for (const x of [-52, -48.8]) stacks.push([x, z]);
  stacks.forEach((s) => {
    if (!freeSpot(ctx, s[0], s[1], 2.2)) return;
    if (R() < 0.25) return;
    const h = 1 + Math.floor(R() * 3);
    for (let i = 0; i < h; i++) propContainer(mb, s[0], i * 2.62, s[1], 0, cc[Math.floor(R() * cc.length)]);
    obstacles.push({ x: s[0], z: s[1], r: 2.2 });
    obstacles.push({ x: s[0], z: s[1] + 2.2, r: 1.5 });
    obstacles.push({ x: s[0], z: s[1] - 2.2, r: 1.5 });
  });
  // склад-ангар на севере внутри
  for (let i = 0; i < 6; i++) {
    const x = -20 + R() * 40, z = -50 + R() * 6;
    if (freeSpot(ctx, x, z, 1.2)) {
      propPallet(mb, x, z, R() * 3, 2 + Math.floor(R() * 3));
      obstacles.push({ x, z, r: 1.0 });
    }
  }
  for (let i = 0; i < 12; i++) {
    const x = -50 + R() * 100, z = 28 + R() * 8;
    if (freeSpot(ctx, x, z, 0.7)) {
      mb.cyl('metal', R() < 0.5 ? 0x2f4d7a : 0x8a3b2b, 0.32, 0.9, x, 0.45, z, 0, 0, 0, 14);
      obstacles.push({ x, z, r: 0.5 });
    }
  }
  // прожекторы
  for (const p of [[-20, 34], [40, 34], [-56, -54], [52, -52]]) {
    propFloodlight(mb, p[0], p[1], Math.atan2(-p[0], -p[1]), ctx.lit);
    obstacles.push({ x: p[0], z: p[1], r: 0.7 });
    ctx.lampPts.push([p[0] * 0.85, p[1] * 0.85]);
  }
  // рельсы
  for (let x = -75; x <= 75; x += 1.2) mb.box('wood', 0x4a3a2b, 0.25, 0.12, 2.6, x, 0.06, -57);
  mb.box('metal', 0x6d7075, 150, 0.14, 0.12, 0, 0.17, -57.7);
  mb.box('metal', 0x6d7075, 150, 0.14, 0.12, 0, 0.17, -56.3);
}

function decorPlant(ctx) {
  const { mb, R, obstacles } = ctx;
  // резервуары
  for (const t of [[46, 28, 4], [47, 40, 4.5], [38, 50, 3.6], [-48, 46, 4.2], [-46, 34, 3.4]]) {
    if (!freeSpot(ctx, t[0], t[1], t[2])) continue;
    propTank(mb, t[0], t[1], t[2], 7 + R() * 4, R() < 0.5 ? 0xb9bcc0 : 0x9aa3a8);
    obstacles.push({ x: t[0], z: t[1], r: t[2] + 0.4 });
  }
  // эстакада с трубами над дорогой
  for (const z of [-26, 32]) {
    const y = 5.5;
    for (let x = -56; x <= 56; x += 8) {
      if (distToPath(ctx.map.path, x, z) < ROAD_W / 2 + 0.8) continue;
      mb.box('metal', 0x3b3f44, 0.4, y, 0.4, x, y / 2, z);
      obstacles.push({ x, z, r: 0.6 });
    }
    mb.add('metal', G.cyl(14), 0x8b6f4e, 0, y + 0.3, z, 0, 0, Math.PI / 2, 0.9, 114, 0.9);
    mb.add('metal', G.cyl(14), 0x6d7a84, 0, y + 0.3, z + 0.9, 0, 0, Math.PI / 2, 0.6, 114, 0.6);
    mb.add('metal', G.cyl(14), 0xa85a32, 0, y + 1.05, z + 0.45, 0, 0, Math.PI / 2, 0.45, 114, 0.45);
    mb.box('metal', 0x3b3f44, 114, 0.2, 2.0, 0, y - 0.1, z + 0.45);
  }
  // бочки, поддоны, ограждения
  for (let i = 0; i < 26; i++) {
    const x = -54 + R() * 108, z = -54 + R() * 108;
    if (!freeSpot(ctx, x, z, 1.0)) continue;
    const r = R();
    if (r < 0.4) {
      for (let k = 0; k < 3; k++) mb.cyl('metal', [0x2f5d3a, 0x8a3b2b, 0x2f4d7a][k], 0.3, 0.9, x + (k % 2) * 0.65, 0.45, z + (k > 1 ? 0.6 : 0), 0, 0, 0, 14);
      obstacles.push({ x: x + 0.3, z: z + 0.3, r: 0.9 });
    } else if (r < 0.7) {
      propPallet(mb, x, z, R() * 3, 3);
      obstacles.push({ x, z, r: 1.0 });
    } else {
      propJersey(mb, x, z, R() * 3, 0x9a968e);
      obstacles.push({ x, z, r: 1.0 });
    }
  }
  // прожекторы
  for (const p of [[-44, -26], [44, -24], [0, 8], [-44, 30], [44, 8], [-10, 56], [24, 56]]) {
    if (!freeSpot(ctx, p[0], p[1], 0.8)) continue;
    propFloodlight(mb, p[0], p[1], Math.atan2(-p[0], -p[1] + 10), true);
    obstacles.push({ x: p[0], z: p[1], r: 0.7 });
    ctx.lampPts.push([p[0] * 0.9, p[1] * 0.9 + 1]);
  }
  // трубы-дымоходы за периметром
  for (const c of [[-30, -80], [20, -86], [70, 30], [-78, 10]]) {
    mb.cyl('concrete', 0x6a625a, 2.2, 36, c[0], 18, c[1], 0, 0, 0, 20);
    mb.cyl('concrete', 0x8a3b2b, 2.25, 2, c[0], 33, c[1], 0, 0, 0, 20);
    mb.sph('glow', 0xff2d2d, 0.35, c[0], 36.4, c[1]);
  }
}

function buildBase(ctx) {
  const { map, mb, root } = ctx;
  const n = map.path.length;
  const a = map.path[n - 2], b = map.path[n - 1];
  const dx = b[0] - a[0], dz = b[1] - a[1];
  const L = Math.hypot(dx, dz);
  const ux = dx / L, uz = dz / L;
  const bx = b[0] - ux * 7.5, bz = b[1] - uz * 7.5;
  const ry = Math.atan2(-ux, -uz);
  mb.push().tr(bx, 0, bz).ry(ry);
  const half = ROAD_W / 2 + 1.4;
  for (const sx of [-1, 1]) {
    mb.rb('concrete', 0x7d7a74, 2.2, 5.2, 2.2, 0.08, sx * half, 2.6, 0);
    mb.box('plastic', 0xe0b33a, 2.24, 0.3, 2.24, 0, 0, 0);
    mb.box('plastic', 0xe0b33a, 2.24, 0.3, 2.24, sx * half, 1.0, 0);
    for (let i = 0; i < 6; i++) {
      const xx = sx * (half + 2 + i * 1.1);
      mb.rb('cloth', 0x8b7d5c, 1.1, 0.42, 0.7, 0.16, xx, 0.22, 0.6 + (i % 2) * 0.2);
      mb.rb('cloth', 0x958664, 1.1, 0.42, 0.7, 0.16, xx + 0.5, 0.62, 0.65);
    }
  }
  mb.rb('metal', 0x3a414b, half * 2 + 2.2, 1.0, 1.4, 0.08, 0, 5.6, 0);
  mb.box('glow', 0x45c7ff, half * 2 - 1, 0.08, 0.02, 0, 5.4, 0.72);
  mb.box('glow', 0xff3b3b, 0.3, 0.3, 0.3, half, 6.3, 0);
  mb.box('glow', 0xff3b3b, 0.3, 0.3, 0.3, -half, 6.3, 0);
  mb.rb('concrete', 0x6e6b66, 8, 3.2, 5, 0.12, 0, 1.6, -9);
  mb.box('glass', 0x101820, 5, 0.5, 0.05, 0, 2.4, -6.48);
  mb.cyl('metal', 0x8a9098, 0.06, 9, 3.2, 4.5, -9, 0, 0, 0, 8);
  mb.pop();
  const flagTex = makeTextTex([{ text: 'АЛЬЯНС', font: '900 50px GameFont, Arial', color: '#ffffff', y: 0.52, stroke: '#16203a' }], { w: 256, h: 128, bg: '#2f8cff' });
  flagTex.userData.owned = true;
  const fmat = new THREE.MeshStandardMaterial({ map: flagTex, side: THREE.DoubleSide, roughness: 0.8 });
  fmat.userData.owned = true;
  const flag = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 1.2, 12, 4), fmat);
  const fx = bx + Math.cos(ry) * 3.2 - Math.sin(ry) * -9 * 0;
  flag.position.set(bx + (3.2 * Math.cos(ry)) + (-9 * Math.sin(ry)), 8.2, bz + (-3.2 * Math.sin(ry)) + (-9 * Math.cos(ry)));
  flag.rotation.y = ry;
  flag.position.x += 1.2 * Math.cos(ry);
  flag.position.z -= 1.2 * Math.sin(ry);
  root.add(flag);
  ctx.flag = flag;
  return { x: bx, z: bz, ry, fx };
}

function buildBattleWorld(map) {
  if (map.id === 'canyon') return buildCanyonWorld(map);
  const P = PRESETS[map.preset];
  const R = seeded(map.seed);
  const root = new THREE.Group();
  const ctx = { map, R, root, mb: new MB(), city: new CityBuilder(map.seed), obstacles: [], lampPts: [], lit: P.lamps > 0.3, statueMat: statueMaterial() };
  const groundTex = paintGround(map, Q.groundPx);
  const gmat = new THREE.MeshStandardMaterial({ map: groundTex, roughness: 0.94, metalness: 0 });
  gmat.userData.owned = true;
  const half = GROUND_SIZE / 2;
  const gEnd = map.water ? map.water : half;
  const gDepth = gEnd + half;
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(GROUND_SIZE, gDepth), gmat);
  ground.rotation.x = -Math.PI / 2;
  ground.position.z = (gEnd - half) / 2;
  groundTex.repeat.set(1, gDepth / GROUND_SIZE);
  groundTex.offset.set(0, 1 - gDepth / GROUND_SIZE);
  ground.receiveShadow = true;
  root.add(ground);
  const pal = GROUND_PAL[map.id];
  const outerTex = new THREE.CanvasTexture(noiseCanvas(pal.outer, pal.spk, 0.18, map.seed + 1, 256));
  outerTex.encoding = THREE.sRGBEncoding;
  outerTex.wrapS = outerTex.wrapT = THREE.RepeatWrapping;
  outerTex.repeat.set(60, map.water ? 30 : 60);
  outerTex.userData.owned = true;
  const omat = new THREE.MeshStandardMaterial({ map: outerTex, roughness: 0.95 });
  omat.userData.owned = true;
  const outer = new THREE.Mesh(new THREE.PlaneGeometry(900, map.water ? 450 : 900), omat);
  outer.rotation.x = -Math.PI / 2;
  outer.position.set(0, -0.03, map.water ? map.water - 225 - 0.5 : 0);
  outer.receiveShadow = true;
  root.add(outer);
  roadCorridors(ctx);
  perimeterBuildings(ctx);
  if (map.id === 'avenue') decorAvenue(ctx);
  else if (map.id === 'port') decorPort(ctx);
  else decorPlant(ctx);
  lampsAlongPath(ctx);
  const base = buildBase(ctx);
  root.add(ctx.city.build(P));
  const props = ctx.mb.build({ receive: true });
  root.add(props);
  if (ctx.lit && ctx.lampPts.length) root.add(lampPools(ctx.lampPts, map.preset === 'night' ? 0xffd2a0 : 0xffc890, 12));
  return { root, obstacles: ctx.obstacles, base, flag: ctx.flag, water: ctx.water || null };
}
