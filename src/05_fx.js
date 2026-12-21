/* =====================================================================
   15. ЭФФЕКТЫ: частицы, кольца, лучи, вспышки, всплывающий текст
   ===================================================================== */
const PART_VERT = [
  'attribute vec3 pcolor; attribute float psize; attribute float palpha;',
  'uniform float scale;',
  'varying vec3 vColor; varying float vAlpha;',
  'void main() {',
  '  vColor = pcolor; vAlpha = palpha;',
  '  vec4 mv = modelViewMatrix * vec4(position, 1.0);',
  '  gl_Position = projectionMatrix * mv;',
  '  gl_PointSize = min(psize * scale / max(-mv.z, 0.1), 600.0);',
  '}'
].join('\n');
const PART_FRAG = [
  'uniform sampler2D map;',
  'varying vec3 vColor; varying float vAlpha;',
  'void main() {',
  '  vec4 t = texture2D(map, gl_PointCoord);',
  '  float a = t.a * vAlpha;',
  '  if (a < 0.004) discard;',
  '  gl_FragColor = vec4(vColor * t.rgb, a);',
  '}'
].join('\n');

class Particles {
  constructor(cap, additive) {
    this.cap = cap;
    this.n = 0;
    this.pos = new Float32Array(cap * 3);
    this.col = new Float32Array(cap * 3);
    this.size = new Float32Array(cap);
    this.alpha = new Float32Array(cap);
    this.vel = new Float32Array(cap * 3);
    this.life = new Float32Array(cap);
    this.max = new Float32Array(cap);
    this.grow = new Float32Array(cap);
    this.grav = new Float32Array(cap);
    this.drag = new Float32Array(cap);
    this.a0 = new Float32Array(cap);
    this.s0 = new Float32Array(cap);
    const g = new THREE.BufferGeometry();
    this.aPos = new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage);
    this.aCol = new THREE.BufferAttribute(this.col, 3).setUsage(THREE.DynamicDrawUsage);
    this.aSize = new THREE.BufferAttribute(this.size, 1).setUsage(THREE.DynamicDrawUsage);
    this.aAlpha = new THREE.BufferAttribute(this.alpha, 1).setUsage(THREE.DynamicDrawUsage);
    g.setAttribute('position', this.aPos);
    g.setAttribute('pcolor', this.aCol);
    g.setAttribute('psize', this.aSize);
    g.setAttribute('palpha', this.aAlpha);
    g.setDrawRange(0, 0);
    this.mat = new THREE.ShaderMaterial({
      uniforms: { map: { value: TEX.soft }, scale: { value: 600 } },
      vertexShader: PART_VERT,
      fragmentShader: PART_FRAG,
      transparent: true,
      depthWrite: false,
      blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending
    });
    this.points = new THREE.Points(g, this.mat);
    this.points.frustumCulled = false;
    this.points.renderOrder = additive ? 6 : 5;
  }
  spawn(x, y, z, vx, vy, vz, r, g, b, size, life, grow, grav, drag, alpha) {
    if (this.n >= this.cap) return;
    const i = this.n++;
    const i3 = i * 3;
    this.pos[i3] = x; this.pos[i3 + 1] = y; this.pos[i3 + 2] = z;
    this.vel[i3] = vx; this.vel[i3 + 1] = vy; this.vel[i3 + 2] = vz;
    this.col[i3] = r; this.col[i3 + 1] = g; this.col[i3 + 2] = b;
    this.size[i] = size;
    this.s0[i] = size;
    this.life[i] = life;
    this.max[i] = life;
    this.grow[i] = grow || 0;
    this.grav[i] = grav || 0;
    this.drag[i] = drag || 0;
    this.a0[i] = alpha === undefined ? 1 : alpha;
    this.alpha[i] = this.a0[i];
  }
  copy(i, j) {
    const i3 = i * 3, j3 = j * 3;
    for (let k = 0; k < 3; k++) {
      this.pos[i3 + k] = this.pos[j3 + k];
      this.vel[i3 + k] = this.vel[j3 + k];
      this.col[i3 + k] = this.col[j3 + k];
    }
    this.size[i] = this.size[j];
    this.s0[i] = this.s0[j];
    this.life[i] = this.life[j];
    this.max[i] = this.max[j];
    this.grow[i] = this.grow[j];
    this.grav[i] = this.grav[j];
    this.drag[i] = this.drag[j];
    this.a0[i] = this.a0[j];
    this.alpha[i] = this.alpha[j];
  }
  update(dt) {
    for (let i = 0; i < this.n; i++) {
      this.life[i] -= dt;
      if (this.life[i] <= 0) {
        const j = --this.n;
        if (i !== j) this.copy(i, j);
        i--;
        continue;
      }
      const i3 = i * 3;
      const dr = Math.max(0, 1 - this.drag[i] * dt);
      this.vel[i3] *= dr;
      this.vel[i3 + 1] = this.vel[i3 + 1] * dr - this.grav[i] * dt;
      this.vel[i3 + 2] *= dr;
      this.pos[i3] += this.vel[i3] * dt;
      this.pos[i3 + 1] += this.vel[i3 + 1] * dt;
      this.pos[i3 + 2] += this.vel[i3 + 2] * dt;
      if (this.pos[i3 + 1] < 0.05 && this.grav[i] > 0) {
        this.pos[i3 + 1] = 0.05;
        this.vel[i3 + 1] *= -0.25;
        this.vel[i3] *= 0.6;
        this.vel[i3 + 2] *= 0.6;
      }
      const t = 1 - this.life[i] / this.max[i];
      this.size[i] = this.s0[i] * (1 + this.grow[i] * t);
      const fadeIn = Math.min(1, t * 8);
      this.alpha[i] = this.a0[i] * (1 - t) * fadeIn;
    }
    this.points.geometry.setDrawRange(0, this.n);
    if (this.n > 0) {
      this.aPos.needsUpdate = true;
      this.aCol.needsUpdate = true;
      this.aSize.needsUpdate = true;
      this.aAlpha.needsUpdate = true;
    }
  }
  clear() {
    this.n = 0;
    this.points.geometry.setDrawRange(0, 0);
  }
}

const BEAM_GEO = new THREE.CylinderGeometry(1, 1, 1, 10, 1, true);
BEAM_GEO.translate(0, 0.5, 0);
BEAM_GEO.userData.shared = true;
const RING_GEO = new THREE.RingGeometry(0.9, 1.0, 72);
RING_GEO.rotateX(-Math.PI / 2);
RING_GEO.userData.shared = true;
const DISC_GEO = new THREE.CircleGeometry(1, 72);
DISC_GEO.rotateX(-Math.PI / 2);
DISC_GEO.userData.shared = true;
const UP = new V3(0, 1, 0);

const FX = {
  add: null,
  alpha: null,
  rings: [],
  spheres: [],
  beams: [],
  beamKeys: new Map(),
  lights: [],
  floats: [],
  scene: null,
  cam: null,
  init() {
    this.add = new Particles(2600, true);
    this.alpha = new Particles(2200, false);
    for (let i = 0; i < 40; i++) {
      const mat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, toneMapped: false });
      const m = new THREE.Mesh(RING_GEO, mat);
      m.visible = false;
      m.renderOrder = 4;
      this.rings.push({ m, mat, life: 0, max: 1, r0: 1, r1: 2, a: 1 });
    }
    for (let i = 0; i < 6; i++) {
      const mat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, toneMapped: false });
      const m = new THREE.Mesh(new THREE.SphereGeometry(1, 32, 16), mat);
      m.visible = false;
      m.renderOrder = 4;
      this.spheres.push({ m, mat, life: 0, max: 1, r: 1, a: 1 });
    }
    for (let i = 0; i < 70; i++) {
      const mat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 1, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false });
      const m = new THREE.Mesh(BEAM_GEO, mat);
      m.visible = false;
      m.renderOrder = 7;
      m.frustumCulled = false;
      this.beams.push({ m, mat, life: 0, max: 0, key: null, a: 1 });
    }
    for (let i = 0; i < 2; i++) {
      const l = new THREE.PointLight(0xffb060, 0, 16, 2);
      this.lights.push(l);
    }
    const layer = $('floaters');
    for (let i = 0; i < 40; i++) {
      const el = document.createElement('div');
      el.className = 'fl';
      el.style.opacity = '0';
      layer.appendChild(el);
      this.floats.push({ el, life: 0, max: 1, p: new V3(), cls: '' });
    }
  },
  attach(scene, cam, withLights) {
    this.scene = scene;
    this.cam = cam;
    scene.add(this.add.points, this.alpha.points);
    this.rings.forEach((r) => scene.add(r.m));
    this.spheres.forEach((s) => scene.add(s.m));
    this.beams.forEach((b) => scene.add(b.m));
    this.useLights = !!withLights;
    if (withLights) this.lights.forEach((l) => scene.add(l));
    this.resize();
  },
  detach() {
    if (!this.scene) return;
    const sc = this.scene;
    sc.remove(this.add.points, this.alpha.points);
    this.rings.forEach((r) => { sc.remove(r.m); r.m.visible = false; r.life = 0; });
    this.spheres.forEach((s) => { sc.remove(s.m); s.m.visible = false; s.life = 0; });
    this.beams.forEach((b) => { sc.remove(b.m); b.m.visible = false; b.life = 0; b.key = null; });
    this.beamKeys.clear();
    this.lights.forEach((l) => { sc.remove(l); l.intensity = 0; });
    this.floats.forEach((f) => { f.life = 0; f.el.style.opacity = '0'; });
    this.add.clear();
    this.alpha.clear();
    this.scene = null;
  },
  resize() {
    if (!this.cam) return;
    const h = renderer.domElement.height;
    const s = h / (2 * Math.tan((this.cam.fov * Math.PI) / 360));
    this.add.mat.uniforms.scale.value = s;
    this.alpha.mat.uniforms.scale.value = s;
  },
  update(dt) {
    this.add.update(dt);
    this.alpha.update(dt);
    for (const r of this.rings) {
      if (r.life <= 0) continue;
      r.life -= dt;
      if (r.life <= 0) { r.m.visible = false; continue; }
      const t = 1 - r.life / r.max;
      const e = 1 - Math.pow(1 - t, 3);
      const s = lerp(r.r0, r.r1, e);
      r.m.scale.set(s, 1, s);
      r.mat.opacity = r.a * (1 - t);
    }
    for (const s of this.spheres) {
      if (s.life <= 0) continue;
      s.life -= dt;
      if (s.life <= 0) { s.m.visible = false; continue; }
      const t = 1 - s.life / s.max;
      const e = 1 - Math.pow(1 - t, 2);
      s.m.scale.setScalar(s.r * (0.2 + 0.8 * e));
      s.mat.opacity = s.a * (1 - t) * (1 - t);
    }
    for (const b of this.beams) {
      if (b.life <= 0) continue;
      b.life -= dt;
      if (b.life <= 0) {
        b.m.visible = false;
        if (b.key) { this.beamKeys.delete(b.key); b.key = null; }
        continue;
      }
      if (b.max > 0) b.mat.opacity = b.a * (b.life / b.max);
    }
    for (const l of this.lights) if (l.intensity > 0) l.intensity = Math.max(0, l.intensity - dt * 40);
    if (this.cam) {
      const w = window.innerWidth, h = window.innerHeight;
      for (const f of this.floats) {
        if (f.life <= 0) continue;
        f.life -= dt;
        if (f.life <= 0) { f.el.style.opacity = '0'; continue; }
        f.p.y += dt * 1.6;
        _v1.copy(f.p).project(this.cam);
        if (_v1.z > 1) { f.el.style.opacity = '0'; continue; }
        const x = (_v1.x * 0.5 + 0.5) * w, y = (-_v1.y * 0.5 + 0.5) * h;
        const t = f.life / f.max;
        f.el.style.opacity = String(Math.min(1, t * 2.5));
        f.el.style.transform = 'translate(' + x.toFixed(1) + 'px,' + y.toFixed(1) + 'px) translate(-50%,-50%)';
      }
    }
  },
  // ---- кольца, сферы, лучи
  ring(x, z, r0, r1, color, life, alpha, y) {
    let r = this.rings.find((q) => q.life <= 0);
    if (!r) r = this.rings[0];
    r.life = r.max = life;
    r.r0 = r0; r.r1 = r1; r.a = alpha === undefined ? 0.8 : alpha;
    r.mat.color.set(color);
    r.m.position.set(x, y === undefined ? 0.12 : y, z);
    r.m.scale.set(r0, 1, r0);
    r.m.visible = true;
  },
  sphere(x, y, z, rad, color, life, alpha) {
    let s = this.spheres.find((q) => q.life <= 0);
    if (!s) s = this.spheres[0];
    s.life = s.max = life;
    s.r = rad;
    s.a = alpha === undefined ? 0.35 : alpha;
    s.mat.color.set(color);
    s.m.position.set(x, y, z);
    s.m.visible = true;
  },
  _beamObj(key) {
    if (key && this.beamKeys.has(key)) return this.beamKeys.get(key);
    let b = this.beams.find((q) => q.life <= 0);
    if (!b) return null;
    if (key) {
      b.key = key;
      this.beamKeys.set(key, b);
    }
    return b;
  },
  _place(b, from, to, width) {
    _v2.subVectors(to, from);
    const len = _v2.length() || 0.001;
    _v2.divideScalar(len);
    b.m.position.copy(from);
    b.m.quaternion.setFromUnitVectors(UP, _v2);
    b.m.scale.set(width, len, width);
    b.m.visible = true;
  },
  beam(key, from, to, color, width, alpha) {
    const b = this._beamObj(key);
    if (!b) return;
    b.life = 0.09;
    b.max = 0;
    b.a = alpha === undefined ? 1 : alpha;
    b.mat.opacity = b.a;
    b.mat.color.set(color);
    this._place(b, from, to, width);
  },
  zap(from, to, color, width, life, alpha) {
    const b = this._beamObj(null);
    if (!b) return;
    b.life = b.max = life;
    b.a = alpha === undefined ? 1 : alpha;
    b.mat.color.set(color);
    this._place(b, from, to, width);
  },
  flash(x, y, z, color, intensity) {
    if (!this.useLights) return;
    let l = this.lights[0];
    for (const q of this.lights) if (q.intensity < l.intensity) l = q;
    l.position.set(x, y, z);
    l.color.set(color);
    l.intensity = intensity;
  },
  text(p, str, cls) {
    let f = this.floats.find((q) => q.life <= 0);
    if (!f) return;
    f.life = f.max = 1.1;
    f.p.copy(p);
    f.el.textContent = str;
    f.el.className = 'fl' + (cls ? ' ' + cls : '');
    f.el.style.opacity = '0';
  },
  // ---- готовые эффекты
  muzzle(p, dir, scale) {
    const s = scale || 1;
    for (let i = 0; i < 4; i++) {
      const k = rand(0.5, 3);
      this.add.spawn(p.x, p.y, p.z, dir.x * k, dir.y * k, dir.z * k, 1, 0.82, 0.45, rand(0.25, 0.5) * s, rand(0.04, 0.07), 0.6, 0, 0, 1);
    }
  },
  sparks(p, n, r, g, b, speed) {
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2, u = rand(-0.2, 1);
      const sp = (speed || 6) * rand(0.4, 1);
      this.add.spawn(p.x, p.y, p.z, Math.cos(a) * sp * 0.8, u * sp, Math.sin(a) * sp * 0.8, r, g, b, rand(0.08, 0.16), rand(0.2, 0.4), 0, 14, 1.5, 1);
    }
  },
  explosion(p, rad) {
    const R = rad || 3;
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2, u = Math.random();
      const sp = rand(1, 4) * (R / 3);
      this.add.spawn(p.x, p.y + 0.4, p.z, Math.cos(a) * sp, u * sp + 1, Math.sin(a) * sp, 1, rand(0.45, 0.65), 0.15, rand(0.9, 1.8) * (R / 3), rand(0.3, 0.5), 1.4, -1, 2, 0.95);
    }
    for (let i = 0; i < 10; i++) {
      const a = Math.random() * Math.PI * 2;
      this.alpha.spawn(p.x + Math.cos(a) * rand(0, 1), p.y + 0.5, p.z + Math.sin(a) * rand(0, 1), Math.cos(a) * rand(0.5, 1.5), rand(1, 2.5), Math.sin(a) * rand(0.5, 1.5), 0.22, 0.21, 0.2, rand(1.4, 2.4) * (R / 3), rand(1.2, 1.9), 1.6, -0.6, 0.8, 0.55);
    }
    this.sparks(p, 12, 1, 0.75, 0.35, 9);
    this.ring(p.x, p.z, 0.3, R * 1.1, 0xffa040, 0.35, 0.7);
    this.flash(p.x, p.y + 1.5, p.z, 0xffa050, 8);
  },
  splash(p, s) {
    const k = s || 1;
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = rand(1.5, 4) * k;
      this.alpha.spawn(p.x, p.y + 0.6 * k, p.z, Math.cos(a) * sp, rand(3, 6) * k, Math.sin(a) * sp, 0.72, 0.86, 1, rand(0.16, 0.3) * k, rand(0.6, 0.9), 0, 16, 0.4, 0.85);
    }
    for (let i = 0; i < 5; i++) this.alpha.spawn(p.x + rand(-0.4, 0.4), p.y + 0.5 * k, p.z + rand(-0.4, 0.4), 0, rand(0.5, 1.5), 0, 0.95, 0.97, 1, rand(0.6, 1.0) * k, rand(0.3, 0.5), 1.5, 0, 1, 0.55);
    for (let i = 0; i < 7; i++) {
      const a = Math.random() * Math.PI * 2;
      this.alpha.spawn(p.x, p.y + 0.5 * k, p.z, Math.cos(a) * rand(2, 5), rand(2, 5), Math.sin(a) * rand(2, 5), 0.95, 0.95, 0.94, rand(0.12, 0.2) * k, rand(0.5, 0.8), 0, 18, 0.2, 1);
    }
  },
  heal(p, r) {
    this.ring(p.x, p.z, 0.4, r, 0x5dff8a, 0.6, 0.6);
    for (let i = 0; i < 10; i++) this.add.spawn(p.x + rand(-r, r) * 0.6, p.y + 0.5, p.z + rand(-r, r) * 0.6, 0, rand(1, 2.5), 0, 0.35, 1, 0.5, rand(0.2, 0.35), rand(0.6, 1.0), 0, -0.5, 0.5, 0.9);
  },
  coins(p) {
    for (let i = 0; i < 12; i++) this.add.spawn(p.x + rand(-0.8, 0.8), p.y + rand(0.5, 1.5), p.z + rand(-0.8, 0.8), rand(-0.5, 0.5), rand(1.5, 3.5), rand(-0.5, 0.5), 1, 0.82, 0.3, rand(0.15, 0.28), rand(0.6, 1.0), 0, 2, 0.5, 1);
  },
  dust(p, r) {
    for (let i = 0; i < 14; i++) {
      const a = (i / 14) * Math.PI * 2;
      this.alpha.spawn(p.x + Math.cos(a) * r * 0.3, 0.3, p.z + Math.sin(a) * r * 0.3, Math.cos(a) * r * 1.2, rand(0.3, 1), Math.sin(a) * r * 1.2, 0.5, 0.47, 0.42, rand(0.6, 1.1), rand(0.5, 0.8), 1.4, 0, 2.5, 0.35);
    }
  },
  smoke(p, n) {
    for (let i = 0; i < (n || 6); i++) this.alpha.spawn(p.x + rand(-1, 1), p.y + 0.4, p.z + rand(-1, 1), rand(-0.3, 0.3), rand(0.5, 1.4), rand(-0.3, 0.3), 0.16, 0.16, 0.18, rand(1.0, 1.8), rand(0.9, 1.4), 1.2, 0, 0.6, 0.5);
  },
  stun(p) {
    for (let i = 0; i < 6; i++) {
      const a = Math.random() * Math.PI * 2;
      this.add.spawn(p.x + Math.cos(a) * 0.5, p.y, p.z + Math.sin(a) * 0.5, Math.cos(a), rand(0.5, 1.2), Math.sin(a), 0.55, 0.8, 1, rand(0.15, 0.25), rand(0.4, 0.7), 0, 0, 1, 1);
    }
  }
};
