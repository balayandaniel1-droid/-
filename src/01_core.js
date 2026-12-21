/* =====================================================================
   0. ЗАПУСК И ПРОВЕРКИ
   ===================================================================== */
function showFatal(title, text) {
  const b = document.getElementById('boot');
  if (b) b.classList.add('hidden');
  document.getElementById('loadErrorTitle').textContent = title;
  document.getElementById('loadErrorText').textContent = text;
  document.getElementById('loadError').classList.remove('hidden');
}
if (typeof THREE === 'undefined') {
  showFatal('Не удалось запустить игру', 'Встроенный 3D-движок Three.js не загрузился. Обнови страницу или открой файл в другом браузере.');
  return;
}
// Правильная работа с цветом: hex-цвета считаются sRGB и переводятся в линейное пространство
if (THREE.ColorManagement && 'legacyMode' in THREE.ColorManagement) THREE.ColorManagement.legacyMode = false;

/* =====================================================================
   1. УТИЛИТЫ
   ===================================================================== */
const $ = (id) => document.getElementById(id);
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const lerp = (a, b, t) => a + (b - a) * t;
const rand = (a, b) => a + Math.random() * (b - a);
const randInt = (a, b) => Math.floor(a + Math.random() * (b - a + 1));
const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];
const damp = (a, b, k, dt) => lerp(a, b, 1 - Math.exp(-k * dt));
function wrapAngle(a) {
  while (a > Math.PI) a -= Math.PI * 2;
  while (a < -Math.PI) a += Math.PI * 2;
  return a;
}
function angDamp(a, b, k, dt) {
  return a + wrapAngle(b - a) * (1 - Math.exp(-k * dt));
}
const fmt = (n) => Math.round(n).toLocaleString('ru-RU');
function seeded(seed) {
  let s = seed >>> 0;
  return function () {
    s = (s + 0x6D2B79F5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const isTouch = !!((window.matchMedia && window.matchMedia('(pointer: coarse)').matches) || (('ontouchstart' in window) && navigator.maxTouchPoints > 0));
const V3 = THREE.Vector3;
const _v1 = new V3();
const _v2 = new V3();
const _v3 = new V3();
const _q1 = new THREE.Quaternion();
const _m1 = new THREE.Matrix4();
const _e1 = new THREE.Euler();
const nextFrame = () => new Promise((r) => requestAnimationFrame(() => r()));
function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

/* =====================================================================
   2. СОХРАНЕНИЕ ПРОГРЕССА (localStorage)
   ===================================================================== */
const SAVE_KEY = 'alliance-td-v1';
const Save = {
  data: null,
  ok: true,
  defaults() {
    return {
      v: 1,
      coins: 1000,
      units: { cameraman: { lvl: 1 }, speakerman: { lvl: 1 }, depot: { lvl: 1 } },
      loadout: ['cameraman', 'speakerman', 'depot', null, null, null],
      best: {},
      stats: { games: 0, wins: 0, kills: 0 },
      settings: { quality: isTouch ? 'medium' : 'high', volume: 0.7, music: 0.5, fps: false, autoWave: false }
    };
  },
  load() {
    let d = null;
    try {
      d = JSON.parse(localStorage.getItem(SAVE_KEY) || 'null');
    } catch (e) {
      this.ok = false;
    }
    const def = this.defaults();
    if (!d || typeof d !== 'object' || d.v !== 1) d = def;
    d.coins = Number.isFinite(d.coins) ? Math.max(0, Math.floor(d.coins)) : def.coins;
    if (!d.units || typeof d.units !== 'object') d.units = def.units;
    Object.keys(d.units).forEach((k) => {
      if (!UNIT_DEFS[k] || !d.units[k] || typeof d.units[k] !== 'object') delete d.units[k];
      else d.units[k].lvl = clamp(Math.floor(d.units[k].lvl || 1), 1, MAX_LVL);
    });
    STARTER_UNITS.forEach((k) => {
      if (!d.units[k]) d.units[k] = { lvl: 1 };
    });
    if (!Array.isArray(d.loadout)) d.loadout = def.loadout.slice();
    d.loadout = d.loadout.slice(0, 6);
    while (d.loadout.length < 6) d.loadout.push(null);
    const seen = new Set();
    d.loadout = d.loadout.map((k) => {
      if (!k || !d.units[k] || seen.has(k)) return null;
      seen.add(k);
      return k;
    });
    if (!d.loadout.some((k) => k)) d.loadout = def.loadout.slice();
    if (!d.best || typeof d.best !== 'object') d.best = {};
    if (!d.stats || typeof d.stats !== 'object') d.stats = def.stats;
    d.settings = Object.assign({}, def.settings, d.settings || {});
    if (!QUALITY[d.settings.quality]) d.settings.quality = def.settings.quality;
    d.settings.volume = clamp(Number(d.settings.volume) || 0, 0, 1);
    d.settings.music = clamp(Number(d.settings.music), 0, 1);
    if (!Number.isFinite(d.settings.music)) d.settings.music = 0.5;
    this.data = d;
  },
  write() {
    try {
      localStorage.setItem(SAVE_KEY, JSON.stringify(this.data));
      this.ok = true;
    } catch (e) {
      this.ok = false;
    }
  },
  reset() {
    this.data = this.defaults();
    this.write();
  }
};

/* =====================================================================
   3. ЗВУК — всё синтезируется Web Audio API
   ===================================================================== */
const Sound = {
  ctx: null,
  master: null,
  noiseBuf: null,
  brownBuf: null,
  vol: 0.7,
  last: Object.create(null),

  init() {
    if (this.ctx) {
      if (this.ctx.state === 'suspended') this.ctx.resume();
      return;
    }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    try {
      this.ctx = new AC();
    } catch (e) {
      this.ctx = null;
      return;
    }
    this.master = this.ctx.createGain();
    this.master.gain.value = this.vol * 0.6;
    const comp = this.ctx.createDynamicsCompressor();
    comp.threshold.value = -16;
    comp.ratio.value = 5;
    comp.attack.value = 0.004;
    comp.release.value = 0.2;
    this.master.connect(comp);
    comp.connect(this.ctx.destination);
    const len = this.ctx.sampleRate * 2;
    const nb = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const nd = nb.getChannelData(0);
    for (let i = 0; i < len; i++) nd[i] = Math.random() * 2 - 1;
    this.noiseBuf = nb;
    const bb = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const bd = bb.getChannelData(0);
    let l = 0;
    for (let i = 0; i < len; i++) {
      l = (l + 0.02 * (Math.random() * 2 - 1)) / 1.02;
      bd[i] = l * 3.5;
    }
    this.brownBuf = bb;
    if (this.ctx.state === 'suspended') this.ctx.resume();
  },
  setVolume(v) {
    this.vol = v;
    if (this.master) this.master.gain.value = v * 0.6;
  },
  ok() {
    return !!this.ctx && this.vol > 0.001 && this.ctx.state === 'running';
  },
  gate(key, ms) {
    const now = performance.now();
    if (now - (this.last[key] || 0) < ms) return false;
    this.last[key] = now;
    return true;
  },
  tone(type, f0, f1, dur, vol, delay, attack) {
    if (!this.ok()) return;
    const t = this.ctx.currentTime + (delay || 0);
    const o = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(Math.max(1, f0), t);
    if (f1 !== f0) o.frequency.exponentialRampToValueAtTime(Math.max(1, f1), t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0002, vol), t + (attack || 0.005));
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    g.connect(this.master);
    o.start(t);
    o.stop(t + dur + 0.05);
  },
  nz(dur, vol, ftype, f0, f1, q, delay, brown) {
    if (!this.ok()) return;
    const t = this.ctx.currentTime + (delay || 0);
    const s = this.ctx.createBufferSource();
    s.buffer = brown ? this.brownBuf : this.noiseBuf;
    const f = this.ctx.createBiquadFilter();
    f.type = ftype;
    f.frequency.setValueAtTime(f0, t);
    if (f1 && f1 !== f0) f.frequency.exponentialRampToValueAtTime(f1, t + dur);
    f.Q.value = q || 1;
    const g = this.ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0002, vol), t + 0.004);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    s.connect(f);
    f.connect(g);
    g.connect(this.master);
    s.start(t, Math.random() * 1.2);
    s.stop(t + dur + 0.05);
  },
  // ---- оружие
  pistol() {
    if (!this.gate('pistol', 55)) return;
    this.nz(0.09, 0.32, 'bandpass', 2400, 800, 0.9);
    this.tone('square', 380, 110, 0.05, 0.06);
  },
  rifle() {
    if (!this.gate('rifle', 45)) return;
    this.nz(0.06, 0.26, 'bandpass', 3200, 1300, 1);
    this.tone('square', 520, 190, 0.035, 0.045);
  },
  sniper() {
    if (!this.gate('sniper', 90)) return;
    this.nz(0.25, 0.55, 'lowpass', 6000, 300, 0.7);
    this.tone('sine', 150, 38, 0.28, 0.36);
    this.nz(0.45, 0.1, 'bandpass', 900, 300, 1, 0.1);
  },
  launcher() {
    if (!this.gate('launch', 70)) return;
    this.nz(0.18, 0.3, 'lowpass', 1300, 180, 1);
    this.tone('sine', 95, 45, 0.2, 0.28);
  },
  explosion(big) {
    if (!this.gate('boom', big ? 60 : 80)) return;
    this.nz(big ? 1.1 : 0.7, big ? 0.85 : 0.6, 'lowpass', 1600, 70, 0.8, 0, true);
    this.nz(0.25, 0.3, 'bandpass', 1800, 500, 0.8);
    this.tone('sine', 75, 28, big ? 0.8 : 0.5, big ? 0.6 : 0.42);
  },
  sonic(big) {
    if (!this.gate('sonic', 90)) return;
    this.tone('sine', big ? 95 : 130, big ? 32 : 45, big ? 0.7 : 0.45, big ? 0.55 : 0.4);
    this.tone('sawtooth', big ? 180 : 260, 70, 0.32, 0.06);
    this.nz(0.35, 0.16, 'lowpass', 900, 160, 1);
  },
  beam() {
    if (!this.gate('beam', 150)) return;
    this.tone('sawtooth', 880, 830, 0.14, 0.022);
    this.tone('square', 440, 452, 0.14, 0.016);
  },
  laser() {
    if (!this.gate('laser', 140)) return;
    this.tone('sawtooth', 210, 200, 0.18, 0.05);
    this.tone('sine', 1350, 1250, 0.18, 0.04);
  },
  timePulse() {
    if (!this.gate('time', 150)) return;
    this.tone('sine', 1300, 260, 0.7, 0.16);
    this.tone('triangle', 520, 1560, 0.5, 0.07, 0.08);
    this.tone('sine', 1760, 1760, 0.9, 0.06, 0.05);
    this.tone('sine', 2637, 2637, 0.7, 0.04, 0.12);
  },
  stomp() {
    if (!this.gate('stomp', 120)) return;
    this.nz(0.6, 0.6, 'lowpass', 500, 60, 0.9, 0, true);
    this.tone('sine', 60, 30, 0.5, 0.5);
  },
  hitArmor() {
    if (!this.gate('armor', 90)) return;
    this.tone('square', 1900, 1500, 0.04, 0.025);
  },
  // ---- экономика и интерфейс
  place() {
    this.nz(0.14, 0.34, 'lowpass', 900, 180, 1);
    this.tone('sine', 230, 140, 0.13, 0.22);
    this.tone('triangle', 660, 660, 0.06, 0.05, 0.06);
  },
  upgrade() {
    [523, 659, 784, 1047].forEach((f, i) => this.tone('triangle', f, f, 0.12, 0.1, i * 0.055));
  },
  sell() {
    this.tone('sine', 988, 988, 0.08, 0.09);
    this.tone('sine', 740, 740, 0.12, 0.08, 0.07);
  },
  coin() {
    if (!this.gate('coin', 70)) return;
    this.tone('sine', 1568, 1568, 0.07, 0.06);
    this.tone('sine', 2093, 2093, 0.12, 0.05, 0.05);
  },
  cash() {
    this.tone('triangle', 1047, 1047, 0.1, 0.08);
    this.tone('triangle', 1319, 1319, 0.1, 0.08, 0.07);
    this.tone('triangle', 1568, 1568, 0.18, 0.08, 0.14);
  },
  flush() {
    if (!this.gate('flush', 75)) return;
    this.nz(0.5, 0.2, 'lowpass', 2800, 220, 1.1);
    for (let i = 0; i < 3; i++) {
      const f = rand(260, 520);
      this.tone('sine', f, f * 0.5, 0.08, 0.06, 0.12 + i * 0.07);
    }
  },
  leak() {
    if (!this.gate('leak', 260)) return;
    this.tone('square', 560, 560, 0.1, 0.09);
    this.tone('square', 420, 420, 0.14, 0.09, 0.12);
  },
  waveStart() {
    [196, 247, 294].forEach((f) => this.tone('sawtooth', f, f, 0.7, 0.05, 0, 0.08));
    [392, 494, 587].forEach((f) => this.tone('triangle', f, f, 0.45, 0.05, 0.32));
  },
  boss() {
    this.tone('sawtooth', 92, 44, 1.5, 0.3);
    this.tone('square', 138, 69, 1.3, 0.1, 0.12);
    this.nz(1.3, 0.3, 'lowpass', 700, 110, 1, 0, true);
  },
  scream() {
    this.tone('sawtooth', 300, 120, 0.9, 0.18);
    this.tone('sawtooth', 450, 160, 0.9, 0.1);
    this.nz(0.8, 0.25, 'bandpass', 1500, 400, 0.8);
  },
  victory() {
    [523, 659, 784, 1047, 1319, 1568].forEach((f, i) => this.tone('triangle', f, f, 0.3, 0.11, i * 0.1));
    [262, 330, 392].forEach((f) => this.tone('sawtooth', f, f, 1.2, 0.04, 0.6, 0.1));
  },
  defeat() {
    [392, 349, 311, 262, 196].forEach((f, i) => this.tone('sawtooth', f, f * 0.98, 0.42, 0.09, i * 0.28));
    this.nz(1.8, 0.25, 'lowpass', 2500, 120, 1, 1.2);
  },
  click() {
    this.tone('square', 900, 900, 0.025, 0.04);
  },
  error() {
    this.tone('square', 210, 150, 0.14, 0.08);
  },
  step() {
    if (!this.gate('step', 140)) return;
    this.nz(0.05, 0.05, 'lowpass', 500, 180, 1);
  },
  jump() {
    this.tone('sine', 260, 520, 0.12, 0.06);
  },
  skibidi() {
    if (!this.gate('skibidi', 4000)) return;
    const base = rand(300, 380);
    [1, 1.25, 1, 1.5, 1.33, 1.25].forEach((m, i) => this.tone('square', base * m, base * m * 1.03, 0.07, 0.025, i * 0.09));
  },
  crate(tier) {
    this.nz(0.6, 0.16, 'bandpass', 300, 2400, 1.4);
    const notes = [523, 659, 784, 1047, 1319, 1568];
    for (let i = 0; i <= tier + 1; i++) this.tone('triangle', notes[i], notes[i], 0.28, 0.1, 0.55 + i * 0.09);
  },
  portal() {
    this.tone('sine', 220, 880, 0.6, 0.09);
    this.nz(0.6, 0.12, 'bandpass', 400, 3000, 2);
  }
};

/* ---------- Фоновая музыка: простой синтезатор с секвенсором ---------- */
const Music = {
  gain: null,
  timer: null,
  mode: null,
  step: 0,
  next: 0,
  vol: 0.5,
  ensure() {
    if (!Sound.ctx) return false;
    if (!this.gain) {
      this.gain = Sound.ctx.createGain();
      this.gain.gain.value = this.vol * 0.45;
      this.gain.connect(Sound.master);
    }
    return true;
  },
  setVolume(v) {
    this.vol = v;
    if (this.gain) this.gain.gain.value = v * 0.45;
  },
  play(mode) {
    if (!this.ensure()) return;
    if (this.mode === mode && this.timer) return;
    this.mode = mode;
    this.step = 0;
    this.next = Sound.ctx.currentTime + 0.15;
    if (!this.timer) this.timer = setInterval(() => this.tick(), 60);
  },
  stop() {
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
    this.mode = null;
  },
  tick() {
    const ctx = Sound.ctx;
    if (!ctx || ctx.state !== 'running' || this.vol < 0.01) {
      if (ctx) this.next = ctx.currentTime + 0.1;
      return;
    }
    const bpm = this.mode === 'battle' ? 126 : 92;
    const st = 60 / bpm / 4;
    if (this.next < ctx.currentTime) this.next = ctx.currentTime + 0.05;
    while (this.next < ctx.currentTime + 0.3) {
      this.note(this.step, this.next, st);
      this.step = (this.step + 1) % 64;
      this.next += st;
    }
  },
  osc(type, f, t, dur, vol, f2) {
    const ctx = Sound.ctx;
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f, t);
    if (f2) o.frequency.exponentialRampToValueAtTime(f2, t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    g.connect(this.gain);
    o.start(t);
    o.stop(t + dur + 0.05);
  },
  hit(t, dur, vol, type, freq) {
    const ctx = Sound.ctx;
    const s = ctx.createBufferSource();
    s.buffer = Sound.noiseBuf;
    const f = ctx.createBiquadFilter();
    f.type = type;
    f.frequency.value = freq;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.004);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    s.connect(f);
    f.connect(g);
    g.connect(this.gain);
    s.start(t, Math.random());
    s.stop(t + dur + 0.02);
  },
  note(s, t, st) {
    const bar = Math.floor(s / 16) % 4, i = s % 16;
    const MINOR = [1, 1.1892, 1.4983], MAJOR = [1, 1.2599, 1.4983];
    if (this.mode === 'lobby') {
      const roots = [220, 174.61, 261.63, 196.0];
      const q = [MINOR, MAJOR, MAJOR, MAJOR][bar];
      const r = roots[bar];
      if (i === 0 || i === 7 || i === 10) this.osc('sine', 140, t, 0.24, 0.55, 48);
      if (i === 4 || i === 12) this.hit(t, 0.14, 0.22, 'bandpass', 1900);
      if (i % 2 === 0) this.hit(t, 0.035, i % 4 === 2 ? 0.07 : 0.04, 'highpass', 7500);
      if (i % 4 === 0) this.osc('triangle', r / 2, t, st * 3.6, 0.3);
      if (i === 0) q.forEach((m) => this.osc('triangle', r * m, t, st * 15, 0.045));
      if (i % 2 === 1 && i !== 15) this.osc('square', r * 2 * q[[0, 1, 2, 1][(i >> 1) % 4]], t, st * 0.9, 0.022);
    } else {
      const roots = [164.81, 130.81, 146.83, 123.47];
      const q = [MINOR, MAJOR, MAJOR, MAJOR][bar];
      const r = roots[bar];
      if (i % 4 === 0 || i === 14) this.osc('sine', 160, t, 0.2, 0.75, 45);
      if (i === 4 || i === 12) {
        this.hit(t, 0.16, 0.38, 'bandpass', 1700);
        this.osc('triangle', 210, t, 0.07, 0.15, 140);
      }
      this.hit(t, 0.03, i % 2 === 0 ? 0.08 : 0.045, 'highpass', 8000);
      if (i % 2 === 0) this.osc('sawtooth', (i % 8 === 6 ? r : r / 2), t, st * 1.6, 0.11);
      const lead = [0, -1, 2, -1, 1, -1, 2, 1, 0, -1, 2, -1, 1, 2, 1, -1][i];
      if (lead >= 0 && bar % 2 === 1) this.osc('square', r * 2 * q[lead], t, st * 0.85, 0.028);
      if (i === 0 && bar === 0) this.hit(t, 0.6, 0.12, 'lowpass', 900);
    }
  }
};

/* =====================================================================
   4. РЕНДЕР И КАЧЕСТВО ГРАФИКИ
   ===================================================================== */
let renderer;
try {
  renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance', stencil: false });
} catch (err) {
  showFatal('WebGL недоступен', 'Браузер или видеокарта не поддерживают WebGL, а без него 3D-игра не запустится. Включи аппаратное ускорение в настройках браузера или открой файл в Chrome, Firefox или Edge.');
  return;
}
renderer.outputEncoding = THREE.sRGBEncoding;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.0;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.domElement.id = 'game';
renderer.domElement.setAttribute('tabindex', '0');
document.body.prepend(renderer.domElement);
const MAX_ANISO = renderer.capabilities.getMaxAnisotropy();

const QUALITY = {
  low: { name: 'Низкое', pr: 0.85, shadows: false, shadowSize: 1024, groundPx: 1024 },
  medium: { name: 'Среднее', pr: 1.25, shadows: true, shadowSize: 1024, groundPx: 2048 },
  high: { name: 'Высокое', pr: 2, shadows: true, shadowSize: 2048, groundPx: 2048 }
};
let Q = QUALITY.high;
const allMaterials = new Set();
function track(m) {
  allMaterials.add(m);
  return m;
}
function applyQuality(key, scenes) {
  Q = QUALITY[key] || QUALITY.high;
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, Q.pr));
  renderer.setSize(window.innerWidth, window.innerHeight);
  const changed = renderer.shadowMap.enabled !== Q.shadows;
  renderer.shadowMap.enabled = Q.shadows;
  (scenes || []).forEach((sc) => {
    if (!sc) return;
    sc.traverse((o) => {
      if (o.isDirectionalLight && o.castShadow) {
        o.shadow.mapSize.set(Q.shadowSize, Q.shadowSize);
        if (o.shadow.map) {
          o.shadow.map.dispose();
          o.shadow.map = null;
        }
      }
      if (changed && o.material) (Array.isArray(o.material) ? o.material : [o.material]).forEach((m) => { m.needsUpdate = true; });
    });
  });
  if (changed) allMaterials.forEach((m) => { m.needsUpdate = true; });
}

/* =====================================================================
   5. ОСВЕЩЕНИЕ, НЕБО, ОКРУЖЕНИЕ
   ===================================================================== */
const PRESETS = {
  day: { zenith: 0x3d7cc4, horizon: 0xaccbe6, ground: 0x7e8a94, sunDir: [0.42, 0.8, 0.38], sun: 0xfff0d8, sunI: 2.5, hemiSky: 0xc4dcff, hemiGround: 0x5d5a52, hemiI: 0.5, fog: 0xb3cde3, fogD: 0.0052, exposure: 1.0, clouds: 0.5, stars: 0, windows: 0.0, lamps: 0.0 },
  sunset: { zenith: 0x2e4478, horizon: 0xf0b07c, ground: 0x5d4f4a, sunDir: [-0.72, 0.26, 0.32], sun: 0xffc08a, sunI: 2.6, hemiSky: 0xd9d4e8, hemiGround: 0x4f4642, hemiI: 0.62, fog: 0xcfa088, fogD: 0.0055, exposure: 1.12, clouds: 0.45, stars: 0, windows: 0.4, lamps: 0.35 },
  night: { zenith: 0x040811, horizon: 0x1b2b45, ground: 0x0b0f16, sunDir: [0.32, 0.62, -0.5], sun: 0x9ab9ff, sunI: 0.75, hemiSky: 0x3d5888, hemiGround: 0x14171e, hemiI: 0.38, fog: 0x111b2b, fogD: 0.0088, exposure: 1.3, clouds: 0.22, stars: 1, windows: 1.0, lamps: 1.0 },
  canyon: { zenith: 0x3d64a3, horizon: 0xf1c095, ground: 0x8a6a4c, sunDir: [-0.72, 0.52, 0.32], sun: 0xffd2a0, sunI: 2.9, hemiSky: 0xbfd2ec, hemiGround: 0x6b4a33, hemiI: 0.38, fog: 0xd6a983, fogD: 0.003, exposure: 0.8, clouds: 0.62, stars: 0, windows: 0, lamps: 0 },
  golden: { zenith: 0x3a6db0, horizon: 0xf2c08c, ground: 0x786d62, sunDir: [-0.55, 0.42, -0.5], sun: 0xffd2a0, sunI: 2.55, hemiSky: 0xd8e3ff, hemiGround: 0x5c5148, hemiI: 0.52, fog: 0xc9b7a4, fogD: 0.0052, exposure: 1.02, clouds: 0.48, stars: 0, windows: 0.15, lamps: 0.1 }
};

const SKY_VERT = [
  'varying vec3 vDir;',
  'void main() {',
  '  vDir = (modelMatrix * vec4(position, 0.0)).xyz;',
  '  vec4 p = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
  '  gl_Position = p.xyww;',
  '}'
].join('\n');
const SKY_FRAG_HEAD = [
  'uniform vec3 zenith; uniform vec3 horizon; uniform vec3 groundCol; uniform vec3 sunDir; uniform vec3 sunColor;',
  'uniform float time; uniform float clouds; uniform float stars; uniform float sunGain;',
  'varying vec3 vDir;',
  'float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }',
  'float vnoise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);',
  '  return mix(mix(hash(i), hash(i+vec2(1.0,0.0)), f.x), mix(hash(i+vec2(0.0,1.0)), hash(i+vec2(1.0,1.0)), f.x), f.y); }',
  'float fbm(vec2 p){ float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * vnoise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return v; }',
  'vec3 skyColor(vec3 d) {',
  '  float h = d.y;',
  '  vec3 col = h > 0.0 ? mix(horizon, zenith, pow(clamp(h, 0.0, 1.0), 0.5)) : mix(horizon, groundCol, pow(clamp(-h * 2.0, 0.0, 1.0), 0.6));',
  '  float sd = max(dot(d, normalize(sunDir)), 0.0);',
  '  col += sunColor * (pow(sd, 1200.0) * 22.0 * sunGain + pow(sd, 14.0) * 0.32 + pow(sd, 3.0) * 0.07);',
  '  if (h > 0.0 && clouds > 0.0) {',
  '    vec2 uv = d.xz / (h + 0.1) * 1.3 + vec2(time * 0.006, time * 0.0025);',
  '    float n = fbm(uv);',
  '    float c = smoothstep(1.0 - clouds, 1.0 - clouds + 0.36, n) * smoothstep(0.0, 0.2, h);',
  '    vec3 lit = mix(horizon, vec3(1.0), 0.55) * (0.72 + 0.4 * pow(sd, 5.0)) + sunColor * pow(sd, 7.0) * 0.45;',
  '    vec3 shade = mix(lit, horizon * 0.7, smoothstep(0.55, 1.0, n) * 0.35);',
  '    col = mix(col, shade, c * 0.86);',
  '  }',
  '  if (stars > 0.0 && h > 0.0) {',
  '    vec2 sp = d.xz / (h + 0.35) * 150.0;',
  '    float s = step(0.9965, hash(floor(sp))) * smoothstep(0.05, 0.45, h);',
  '    col += vec3(0.9, 0.95, 1.0) * s * stars * (0.6 + 0.4 * hash(floor(sp) + 3.1));',
  '  }',
  '  return col;',
  '}'
].join('\n');
const SKY_FRAG = SKY_FRAG_HEAD + '\nvoid main(){ vec3 col = skyColor(normalize(vDir)); gl_FragColor = vec4(col, 1.0);\n#include <tonemapping_fragment>\n#include <encodings_fragment>\n}';
const ENV_FRAG = SKY_FRAG_HEAD + '\nvoid main(){ vec3 col = skyColor(normalize(vDir)); gl_FragColor = vec4(col, 1.0); }';

function skyUniforms(P, sunGain) {
  return {
    zenith: { value: new THREE.Color(P.zenith) },
    horizon: { value: new THREE.Color(P.horizon) },
    groundCol: { value: new THREE.Color(P.ground) },
    sunDir: { value: new V3().fromArray(P.sunDir).normalize() },
    sunColor: { value: new THREE.Color(P.sun) },
    time: { value: 0 },
    clouds: { value: P.clouds },
    stars: { value: P.stars },
    sunGain: { value: sunGain }
  };
}

function makeSky(P) {
  const mat = new THREE.ShaderMaterial({
    uniforms: skyUniforms(P, 1),
    vertexShader: SKY_VERT,
    fragmentShader: SKY_FRAG,
    side: THREE.BackSide,
    depthWrite: false,
    fog: false
  });
  const mesh = new THREE.Mesh(new THREE.SphereGeometry(500, 48, 24), mat);
  mesh.frustumCulled = false;
  mesh.renderOrder = -10;
  return mesh;
}

function makeEnvMap(P) {
  const envScene = new THREE.Scene();
  const mat = new THREE.ShaderMaterial({
    uniforms: skyUniforms(Object.assign({}, P, { clouds: P.clouds * 0.6, stars: 0 }), 0.25),
    vertexShader: SKY_VERT,
    fragmentShader: ENV_FRAG,
    side: THREE.BackSide,
    depthWrite: false
  });
  const sphere = new THREE.Mesh(new THREE.SphereGeometry(50, 48, 24), mat);
  envScene.add(sphere);
  // мягкие «софтбоксы», чтобы на глянце были блики
  const panel = new THREE.Mesh(new THREE.PlaneGeometry(30, 12), new THREE.MeshBasicMaterial({ color: new THREE.Color(P.horizon).multiplyScalar(1.4), side: THREE.DoubleSide }));
  panel.position.set(0, 18, -40);
  panel.lookAt(0, 0, 0);
  envScene.add(panel);
  const pmrem = new THREE.PMREMGenerator(renderer);
  const rt = pmrem.fromScene(envScene, 0.03);
  pmrem.dispose();
  sphere.geometry.dispose();
  mat.dispose();
  panel.geometry.dispose();
  panel.material.dispose();
  return rt.texture;
}

function makeLights(scene, P, extent) {
  const hemi = new THREE.HemisphereLight(P.hemiSky, P.hemiGround, P.hemiI);
  const sun = new THREE.DirectionalLight(P.sun, P.sunI);
  const dir = new V3().fromArray(P.sunDir).normalize();
  sun.position.copy(dir).multiplyScalar(160);
  sun.target.position.set(0, 0, 0);
  sun.castShadow = true;
  const s = sun.shadow;
  s.mapSize.set(Q.shadowSize, Q.shadowSize);
  s.camera.left = -extent;
  s.camera.right = extent;
  s.camera.top = extent;
  s.camera.bottom = -extent;
  s.camera.near = 20;
  s.camera.far = 360;
  s.bias = -0.0003;
  s.normalBias = 0.035;
  scene.add(hemi, sun, sun.target);
  return { hemi, sun, dir };
}

/* =====================================================================
   6. МАТЕРИАЛЫ
   ===================================================================== */
function std(o) {
  return track(new THREE.MeshStandardMaterial(Object.assign({ vertexColors: true, roughness: 0.6, metalness: 0 }, o)));
}
const MAT = {
  cloth: std({ roughness: 0.86 }),
  matte: std({ roughness: 0.66 }),
  plastic: std({ roughness: 0.34, metalness: 0.05 }),
  metal: std({ roughness: 0.32, metalness: 0.88 }),
  glass: std({ roughness: 0.05, metalness: 0.15, envMapIntensity: 1.8 }),
  porcelain: std({ roughness: 0.13, metalness: 0.0, envMapIntensity: 1.25, side: THREE.DoubleSide }),
  skin: std({ roughness: 0.56 }),
  wood: std({ roughness: 0.78 }),
  concrete: std({ roughness: 0.92 }),
  foliage: std({ roughness: 0.9 }),
  glow: track(new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false })),
  bronze: std({ roughness: 0.38, metalness: 0.85 }),
  rock: std({ roughness: 0.92, flatShading: true })
};

/* =====================================================================
   7. ТЕКСТУРЫ НА CANVAS
   ===================================================================== */
function makeCanvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}
function canvasTex(w, h, draw, opt) {
  const c = makeCanvas(w, h);
  draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  if (!opt || opt.srgb !== false) t.encoding = THREE.sRGBEncoding;
  t.anisotropy = Math.min(8, MAX_ANISO);
  if (opt && opt.repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function speckle(g, x, y, w, h, count, colors, minS, maxS, rnd) {
  const r = rnd || Math.random;
  for (let i = 0; i < count; i++) {
    g.fillStyle = colors[Math.floor(r() * colors.length)];
    const s = minS + r() * (maxS - minS);
    g.fillRect(x + r() * w, y + r() * h, s, s);
  }
}
function blot(g, x, y, r, color, alpha) {
  const gr = g.createRadialGradient(x, y, 0, x, y, r);
  gr.addColorStop(0, color.replace('A', alpha));
  gr.addColorStop(1, color.replace('A', '0'));
  g.fillStyle = gr;
  g.beginPath();
  g.arc(x, y, r, 0, Math.PI * 2);
  g.fill();
}
function hexCss(hex) {
  return '#' + ('000000' + hex.toString(16)).slice(-6);
}

/* =====================================================================
   8. ГЕОМЕТРИЯ: скруглённые коробки, слияние, сборщик моделей
   ===================================================================== */
const _rboxCache = new Map();
function rbox(w, h, d, r, s) {
  r = Math.min(r, w / 2 - 1e-3, h / 2 - 1e-3, d / 2 - 1e-3);
  s = s || 2;
  const key = w.toFixed(3) + '|' + h.toFixed(3) + '|' + d.toFixed(3) + '|' + r.toFixed(3) + '|' + s;
  let g = _rboxCache.get(key);
  if (g) return g;
  const seg = 2 * s + 1;
  g = new THREE.BoxGeometry(w, h, d, seg, seg, seg);
  const pos = g.attributes.position;
  const nor = g.attributes.normal;
  const hw = w / 2, hh = h / 2, hd = d / 2;
  const remap = (v, half) => {
    const step = (2 * half) / seg;
    const i = Math.round((v + half) / step);
    if (i <= s) return -half + (i / s) * r;
    if (i >= seg - s) return half - ((seg - i) / s) * r;
    return v;
  };
  const ix = hw - r, iy = hh - r, iz = hd - r;
  const v = new V3(), c = new V3(), n = new V3();
  for (let i = 0; i < pos.count; i++) {
    v.set(remap(pos.getX(i), hw), remap(pos.getY(i), hh), remap(pos.getZ(i), hd));
    c.set(clamp(v.x, -ix, ix), clamp(v.y, -iy, iy), clamp(v.z, -iz, iz));
    n.subVectors(v, c);
    const L = n.length();
    if (L > 1e-6) {
      n.divideScalar(L);
      v.copy(c).addScaledVector(n, r);
    } else {
      n.set(nor.getX(i), nor.getY(i), nor.getZ(i));
    }
    pos.setXYZ(i, v.x, v.y, v.z);
    nor.setXYZ(i, n.x, n.y, n.z);
  }
  _rboxCache.set(key, g);
  return g;
}
const _geoCache = new Map();
function cached(key, make) {
  let g = _geoCache.get(key);
  if (!g) {
    g = make();
    _geoCache.set(key, g);
  }
  return g;
}
const G = {
  box: () => cached('box', () => new THREE.BoxGeometry(1, 1, 1)),
  cyl: (seg) => cached('cyl' + (seg || 16), () => new THREE.CylinderGeometry(0.5, 0.5, 1, seg || 16)),
  cylT: (rt, rb, seg) => cached('cylT' + rt + '|' + rb + '|' + (seg || 16), () => new THREE.CylinderGeometry(rt, rb, 1, seg || 16)),
  sph: (seg) => cached('sph' + (seg || 16), () => new THREE.SphereGeometry(0.5, seg || 16, Math.max(8, Math.round((seg || 16) * 0.75)))),
  hemi: (seg) => cached('hemi' + (seg || 16), () => new THREE.SphereGeometry(0.5, seg || 16, 10, 0, Math.PI * 2, 0, Math.PI / 2)),
  torus: (r, t, seg) => cached('tor' + r + '|' + t + '|' + (seg || 24), () => new THREE.TorusGeometry(r, t, 8, seg || 24)),
  cone: (seg) => cached('cone' + (seg || 12), () => new THREE.ConeGeometry(0.5, 1, seg || 12)),
  ico: (d) => cached('ico' + (d || 1), () => new THREE.IcosahedronGeometry(0.5, d || 1))
};

function mergeParts(parts, withUv) {
  let vCount = 0, iCount = 0;
  for (const p of parts) {
    const n = p.geo.attributes.position.count;
    vCount += n;
    iCount += p.geo.index ? p.geo.index.count : n;
  }
  const pos = new Float32Array(vCount * 3);
  const nor = new Float32Array(vCount * 3);
  const col = new Float32Array(vCount * 3);
  const uv = withUv ? new Float32Array(vCount * 2) : null;
  const index = vCount > 65535 ? new Uint32Array(iCount) : new Uint16Array(iCount);
  let vo = 0, io = 0;
  const v = new V3();
  const nm = new THREE.Matrix3();
  for (const p of parts) {
    const g = p.geo;
    const P = g.attributes.position, N = g.attributes.normal, U = g.attributes.uv;
    const n = P.count;
    nm.getNormalMatrix(p.m);
    const c = p.c;
    const us = p.uvs || null;
    for (let i = 0; i < n; i++) {
      const o3 = (vo + i) * 3;
      v.fromBufferAttribute(P, i).applyMatrix4(p.m);
      pos[o3] = v.x; pos[o3 + 1] = v.y; pos[o3 + 2] = v.z;
      if (N) {
        v.fromBufferAttribute(N, i).applyMatrix3(nm).normalize();
        nor[o3] = v.x; nor[o3 + 1] = v.y; nor[o3 + 2] = v.z;
      }
      col[o3] = c.r; col[o3 + 1] = c.g; col[o3 + 2] = c.b;
      if (uv) {
        const o2 = (vo + i) * 2;
        if (U) {
          uv[o2] = U.getX(i) * (us ? us[0] : 1) + (us && us[2] ? us[2] : 0);
          uv[o2 + 1] = U.getY(i) * (us ? us[1] : 1) + (us && us[3] ? us[3] : 0);
        }
      }
    }
    if (g.index) {
      const I = g.index.array;
      for (let k = 0; k < I.length; k++) index[io + k] = I[k] + vo;
      io += I.length;
    } else {
      for (let k = 0; k < n; k++) index[io + k] = vo + k;
      io += n;
    }
    vo += n;
  }
  const out = new THREE.BufferGeometry();
  out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  out.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  out.setAttribute('color', new THREE.BufferAttribute(col, 3));
  if (uv) out.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  out.setIndex(new THREE.BufferAttribute(index, 1));
  out.computeBoundingSphere();
  out.computeBoundingBox();
  return out;
}

const _mbQ = new THREE.Quaternion();
const _mbE = new THREE.Euler();
const _mbP = new V3();
const _mbS = new V3();
class MB {
  constructor() {
    this.parts = Object.create(null);
    this.m = new THREE.Matrix4();
    this.stack = [];
  }
  push() { this.stack.push(this.m.clone()); return this; }
  pop() { this.m.copy(this.stack.pop()); return this; }
  tr(x, y, z) { this.m.multiply(_m1.makeTranslation(x, y, z)); return this; }
  rx(a) { this.m.multiply(_m1.makeRotationX(a)); return this; }
  ry(a) { this.m.multiply(_m1.makeRotationY(a)); return this; }
  rz(a) { this.m.multiply(_m1.makeRotationZ(a)); return this; }
  sc(x, y, z) { this.m.multiply(_m1.makeScale(x, y === undefined ? x : y, z === undefined ? x : z)); return this; }
  // add(материал, геометрия, цвет, x,y,z, rx,ry,rz, sx,sy,sz)
  add(mat, geo, color, x, y, z, rx, ry, rz, sx, sy, sz, uvs) {
    _mbP.set(x || 0, y || 0, z || 0);
    _mbE.set(rx || 0, ry || 0, rz || 0);
    _mbQ.setFromEuler(_mbE);
    _mbS.set(sx === undefined ? 1 : sx, sy === undefined ? (sx === undefined ? 1 : sx) : sy, sz === undefined ? (sx === undefined ? 1 : sx) : sz);
    const local = new THREE.Matrix4().compose(_mbP, _mbQ, _mbS);
    const full = this.m.clone().multiply(local);
    const c = color instanceof THREE.Color ? color : new THREE.Color(color);
    (this.parts[mat] || (this.parts[mat] = [])).push({ geo, m: full, c, uvs: uvs || null });
    return this;
  }
  // коробка со скруглением, размеры задаются напрямую (без искажения скругления)
  rb(mat, color, w, h, d, r, x, y, z, rx, ry, rz, s) {
    return this.add(mat, rbox(w, h, d, r, s), color, x, y, z, rx, ry, rz);
  }
  box(mat, color, w, h, d, x, y, z, rx, ry, rz) {
    return this.add(mat, G.box(), color, x, y, z, rx, ry, rz, w, h, d);
  }
  cyl(mat, color, r, h, x, y, z, rx, ry, rz, seg) {
    return this.add(mat, G.cyl(seg), color, x, y, z, rx, ry, rz, r * 2, h, r * 2);
  }
  sph(mat, color, r, x, y, z, sx, sy, sz, seg) {
    return this.add(mat, G.sph(seg), color, x, y, z, 0, 0, 0, r * 2 * (sx || 1), r * 2 * (sy || 1), r * 2 * (sz || 1));
  }
  empty() {
    return Object.keys(this.parts).length === 0;
  }
  build(opts) {
    const g = new THREE.Group();
    const cast = !opts || opts.cast !== false;
    const receive = !!(opts && opts.receive);
    const mats = (opts && opts.materials) || MAT;
    for (const k in this.parts) {
      const geo = mergeParts(this.parts[k], opts && opts.uv);
      const mesh = new THREE.Mesh(geo, mats[k] || MAT[k]);
      mesh.castShadow = cast && k !== 'glow';
      mesh.receiveShadow = receive;
      mesh.userData.matKey = k;
      g.add(mesh);
    }
    return g;
  }
  geometries(withUv) {
    const out = {};
    for (const k in this.parts) out[k] = mergeParts(this.parts[k], withUv);
    return out;
  }
}

function disposeTree(obj) {
  obj.traverse((o) => {
    if (o.isMesh || o.isPoints || o.isLine) {
      if (o.geometry && !o.geometry.userData.shared) o.geometry.dispose();
      const ms = Array.isArray(o.material) ? o.material : [o.material];
      ms.forEach((m) => {
        if (m && m.userData && m.userData.owned) {
          if (m.map && m.map.userData && m.map.userData.owned) m.map.dispose();
          m.dispose();
        }
      });
    }
  });
}
