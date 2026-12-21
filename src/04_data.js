/* =====================================================================
   14. ДАННЫЕ ИГРЫ: юниты, враги, сложности, карты, контейнеры
   ===================================================================== */
const MAX_LVL = 10;
const STARTER_UNITS = ['cameraman', 'speakerman', 'depot'];
const RARITY = {
  common: { name: 'Обычный', color: '#a7b0ba', mult: 1, dupe: 150 },
  rare: { name: 'Редкий', color: '#4c9aff', mult: 1.4, dupe: 400 },
  epic: { name: 'Эпический', color: '#b26bff', mult: 1.9, dupe: 900 },
  legendary: { name: 'Легендарный', color: '#ffae2b', mult: 2.5, dupe: 1800 },
  mythic: { name: 'Мифический', color: '#ff4d7d', mult: 3.3, dupe: 4000 }
};
const RARITY_ORDER = ['common', 'rare', 'epic', 'legendary', 'mythic'];

const UNIT_DEFS = {
  cameraman: {
    name: 'Камерамен', role: 'Стрелок', rarity: 'common', price: 0, cost: 200, limit: 12, radius: 0.85, air: true,
    attack: 'hitscan', sound: 'pistol', model: { type: 'agent', head: 'camera', weapon: 'pistol' },
    desc: 'Стреляет из пистолета. Дёшево и надёжно.',
    tiers: [
      { dmg: 6, rate: 0.6, range: 11 },
      { cost: 120, dmg: 9, rate: 0.55, range: 12 },
      { cost: 300, dmg: 15, rate: 0.5, range: 12.5 },
      { cost: 700, dmg: 25, rate: 0.45, range: 13.5 },
      { cost: 1500, dmg: 42, rate: 0.38, range: 15 }
    ]
  },
  rifleman: {
    name: 'Камерамен-штурмовик', role: 'Автоматчик', rarity: 'rare', price: 1500, cost: 550, limit: 10, radius: 0.85, air: true,
    attack: 'hitscan', sound: 'rifle', model: { type: 'agent', head: 'camera', weapon: 'rifle', suit: 0x26302a, tie: 0x2c3a24 },
    desc: 'Автомат. Очень быстро стреляет, но броня режет урон.',
    tiers: [
      { dmg: 3, rate: 0.14, range: 12 },
      { cost: 400, dmg: 4.5, rate: 0.13, range: 12.5 },
      { cost: 900, dmg: 7, rate: 0.12, range: 13 },
      { cost: 1800, dmg: 11, rate: 0.1, range: 14 },
      { cost: 3600, dmg: 17, rate: 0.085, range: 15 }
    ]
  },
  speakerman: {
    name: 'Спикермен', role: 'Звук', rarity: 'common', price: 0, cost: 450, limit: 10, radius: 0.85,
    attack: 'sonic', model: { type: 'agent', head: 'speaker', weapon: 'none', suit: 0x23262d },
    desc: 'Бьёт звуком по всем вокруг и отбрасывает назад.',
    tiers: [
      { dmg: 7, rate: 1.1, range: 8, knock: 0.6 },
      { cost: 250, dmg: 11, rate: 1.05, range: 8.5, knock: 0.8 },
      { cost: 600, dmg: 18, rate: 1.0, range: 9, knock: 1.0 },
      { cost: 1300, dmg: 30, rate: 0.9, range: 10, knock: 1.2 },
      { cost: 2600, dmg: 50, rate: 0.8, range: 11, knock: 1.5 }
    ]
  },
  tvman: {
    name: 'ТВ-мен', role: 'Гипноз', rarity: 'rare', price: 2000, cost: 650, limit: 8, radius: 0.85, air: true,
    attack: 'beam', beamColor: 0x8fd3ff, model: { type: 'agent', head: 'tv', weapon: 'none', suit: 0x2b2722, pose: 'cast' },
    desc: 'Гипнотизирует экраном: урон и замедление. Луч прыгает на соседей.',
    tiers: [
      { dmg: 4, rate: 0.25, range: 12, slow: 0.35, chain: 0 },
      { cost: 450, dmg: 6, rate: 0.25, range: 12.5, slow: 0.4, chain: 1 },
      { cost: 1000, dmg: 9, rate: 0.25, range: 13, slow: 0.45, chain: 1 },
      { cost: 2000, dmg: 14, rate: 0.25, range: 14, slow: 0.5, chain: 2 },
      { cost: 4000, dmg: 22, rate: 0.25, range: 15, slow: 0.6, chain: 3 }
    ]
  },
  sniper: {
    name: 'Камерамен-снайпер', role: 'Снайпер', rarity: 'rare', price: 2500, cost: 800, limit: 8, radius: 0.85, air: true,
    attack: 'hitscan', sound: 'sniper', pierce: true, defaultTarget: 'strong', model: { type: 'agent', head: 'camera', weapon: 'sniper', suit: 0x2a2f24, tie: 0x1f251a },
    desc: 'Бьёт очень далеко и сильно. Пробивает броню.',
    tiers: [
      { dmg: 45, rate: 2.2, range: 28 },
      { cost: 600, dmg: 70, rate: 2.1, range: 30 },
      { cost: 1300, dmg: 110, rate: 1.9, range: 32 },
      { cost: 2600, dmg: 180, rate: 1.7, range: 35 },
      { cost: 5000, dmg: 300, rate: 1.4, range: 40 }
    ]
  },
  grenadier: {
    name: 'Большой камерамен', role: 'Взрывы', rarity: 'epic', price: 3500, cost: 1000, limit: 6, radius: 1.0,
    attack: 'splash', sound: 'launcher', model: { type: 'agent', head: 'camera_big', weapon: 'launcher', scale: 1.15, suit: 0x30343b },
    desc: 'Гранатомёт. Взрывы бьют по всей толпе.',
    tiers: [
      { dmg: 28, rate: 1.9, range: 15, splash: 3.2 },
      { cost: 800, dmg: 42, rate: 1.85, range: 15.5, splash: 3.5 },
      { cost: 1700, dmg: 65, rate: 1.75, range: 16, splash: 3.8 },
      { cost: 3400, dmg: 100, rate: 1.6, range: 17, splash: 4.2 },
      { cost: 6500, dmg: 160, rate: 1.45, range: 18, splash: 4.8 }
    ]
  },
  technician: {
    name: 'Техник', role: 'Поддержка', rarity: 'epic', price: 3000, cost: 900, limit: 4, radius: 0.85,
    attack: 'support', model: { type: 'agent', head: 'camera', weapon: 'tablet', gear: 'backpack', suit: 0x2b3440, tie: 0x1b6a8a },
    desc: 'Сам не стреляет. Усиливает всех юнитов рядом.',
    tiers: [
      { range: 9, buffDmg: 0.12, buffRate: 0.0, buffRange: 0.05 },
      { cost: 700, range: 10, buffDmg: 0.18, buffRate: 0.05, buffRange: 0.08 },
      { cost: 1500, range: 11, buffDmg: 0.25, buffRate: 0.08, buffRange: 0.1 },
      { cost: 3000, range: 12, buffDmg: 0.33, buffRate: 0.12, buffRange: 0.12 }
    ]
  },
  clockman: {
    name: 'Часовщик', role: 'Время', rarity: 'legendary', price: 6000, cost: 1800, limit: 3, radius: 0.9, air: true,
    attack: 'timestop', model: { type: 'agent', head: 'clock', weapon: 'none', suit: 0x3a2f22, tie: 0xd4a537 },
    desc: 'Останавливает время вокруг себя. Боссов замедляет.',
    tiers: [
      { dmg: 10, rate: 7, range: 10, stun: 1.2 },
      { cost: 1200, dmg: 20, rate: 6.5, range: 11, stun: 1.5 },
      { cost: 2500, dmg: 40, rate: 6, range: 12, stun: 1.8 },
      { cost: 5000, dmg: 80, rate: 5.2, range: 13, stun: 2.2 }
    ]
  },
  depot: {
    name: 'Склад снабжения', role: 'Ферма', rarity: 'common', price: 0, cost: 250, limit: 8, radius: 1.7,
    attack: 'farm', model: { type: 'depot' },
    desc: 'Ферма. Приносит деньги после каждой волны.',
    tiers: [
      { income: 50 },
      { cost: 200, income: 110 },
      { cost: 450, income: 200 },
      { cost: 900, income: 340 },
      { cost: 1800, income: 550 }
    ]
  },
  bank: {
    name: 'Банк Альянса', role: 'Ферма', rarity: 'legendary', price: 7000, cost: 2200, limit: 2, radius: 2.1,
    attack: 'farm', model: { type: 'bank' },
    desc: 'Большая ферма. Очень много денег за волну.',
    tiers: [
      { income: 300 },
      { cost: 1500, income: 550 },
      { cost: 3000, income: 900 },
      { cost: 6000, income: 1500 }
    ]
  },
  titanCam: {
    name: 'Титан-камерамен', role: 'Титан', rarity: 'mythic', price: 20000, cost: 5000, limit: 1, radius: 2.4, air: true,
    attack: 'titanLaser', beamColor: 0x45c7ff, model: { type: 'titan', head: 'camera', accent: 0x45c7ff, scale: 2.25 },
    desc: 'Титан. Лазер из груди и удар ногой по толпе.',
    tiers: [
      { dmg: 9, rate: 0.12, range: 20, stomp: 120, stompRate: 4.5, stompR: 7 },
      { cost: 3500, dmg: 14, rate: 0.12, range: 21, stomp: 190, stompRate: 4.2, stompR: 7.5 },
      { cost: 7000, dmg: 22, rate: 0.12, range: 22, stomp: 300, stompRate: 3.9, stompR: 8 },
      { cost: 14000, dmg: 35, rate: 0.12, range: 24, stomp: 480, stompRate: 3.5, stompR: 9 }
    ]
  },
  titanSpeaker: {
    name: 'Титан-спикермен', role: 'Титан', rarity: 'mythic', price: 18000, cost: 4500, limit: 1, radius: 2.4,
    attack: 'sonic', big: true, model: { type: 'titan', head: 'speaker', accent: 0xff8a3d, scale: 2.25 },
    desc: 'Титан. Огромная звуковая волна раскидывает толпу.',
    tiers: [
      { dmg: 60, rate: 1.4, range: 16, knock: 2.0 },
      { cost: 3200, dmg: 95, rate: 1.35, range: 17, knock: 2.2 },
      { cost: 6500, dmg: 150, rate: 1.25, range: 18, knock: 2.5 },
      { cost: 13000, dmg: 240, rate: 1.1, range: 20, knock: 3.0 }
    ]
  },
  titanTv: {
    name: 'Титан ТВ-мен', role: 'Титан', rarity: 'mythic', price: 22000, cost: 5500, limit: 1, radius: 2.4, air: true,
    attack: 'beam', big: true, beamColor: 0xc9a0ff, model: { type: 'titan', head: 'tv', accent: 0xb26bff, scale: 2.25 },
    desc: 'Титан. Гипнотизирует сразу много туалетов.',
    tiers: [
      { dmg: 20, rate: 0.25, range: 18, slow: 0.55, chain: 4 },
      { cost: 3800, dmg: 30, rate: 0.25, range: 19, slow: 0.6, chain: 5 },
      { cost: 7500, dmg: 45, rate: 0.25, range: 20, slow: 0.65, chain: 6 },
      { cost: 15000, dmg: 65, rate: 0.25, range: 22, slow: 0.7, chain: 7 }
    ]
  }
};
Object.keys(UNIT_DEFS).forEach((k) => { UNIT_DEFS[k].id = k; });

const TARGET_MODES = [
  { id: 'first', name: 'Первый' },
  { id: 'last', name: 'Последний' },
  { id: 'strong', name: 'Сильный' },
  { id: 'close', name: 'Ближний' }
];

function lvlMult(lvl) {
  return 1 + 0.07 * (lvl - 1);
}
function lvlCost(id, lvl) {
  const d = UNIT_DEFS[id];
  return Math.round((100 * Math.pow(lvl, 1.6) * RARITY[d.rarity].mult) / 10) * 10;
}
function unitStats(id, tier, lvl) {
  const d = UNIT_DEFS[id];
  const s = Object.assign({}, d.tiers[tier]);
  delete s.cost;
  const m = lvlMult(lvl || 1);
  if (s.dmg) s.dmg *= m;
  if (s.stomp) s.stomp *= m;
  if (s.income) s.income = Math.round(s.income * (1 + 0.05 * ((lvl || 1) - 1)));
  return s;
}
const STAT_INFO = [
  ['dmg', 'Урон', (v) => (v >= 100 ? Math.round(v) : v.toFixed(1))],
  ['rate', 'Перезарядка', (v) => v.toFixed(2) + ' с'],
  ['range', 'Дальность', (v) => v.toFixed(1)],
  ['splash', 'Радиус взрыва', (v) => v.toFixed(1)],
  ['knock', 'Отбрасывание', (v) => v.toFixed(1)],
  ['slow', 'Замедление', (v) => Math.round(v * 100) + '%'],
  ['chain', 'Доп. цели', (v) => String(v)],
  ['stun', 'Остановка', (v) => v.toFixed(1) + ' с'],
  ['stomp', 'Удар ногой', (v) => Math.round(v)],
  ['income', 'Доход за волну', (v) => '$' + fmt(v)],
  ['buffDmg', 'Урон соседей', (v) => '+' + Math.round(v * 100) + '%'],
  ['buffRate', 'Скорость соседей', (v) => '+' + Math.round(v * 100) + '%'],
  ['buffRange', 'Дальность соседей', (v) => '+' + Math.round(v * 100) + '%']
];

function buildUnitRig(id, tier) {
  const d = UNIT_DEFS[id];
  const m = d.model;
  let rig;
  if (m.type === 'titan') rig = buildTitan({ head: m.head, tier, accent: m.accent });
  else if (m.type === 'depot') rig = buildDepot(tier);
  else if (m.type === 'bank') rig = buildBank(tier);
  else rig = buildAgent({ head: m.head, weapon: m.weapon, suit: m.suit, tie: m.tie, tier, accent: m.accent, gear: m.gear, pose: m.pose || (m.weapon && m.weapon !== 'none' ? 'aim' : 'idle') });
  const s = (m.scale || 1) * (tier >= 4 ? 1.06 : 1);
  rig.root.scale.setScalar(s);
  rig.scale = s;
  return rig;
}

/* ---------- Враги ---------- */
const ENEMY_DEFS = {
  basic: { name: 'Скибиди', hp: 20, speed: 2.9, armor: 0, bounty: 5, leak: 2, scale: 1.0, gap: 0.55 },
  fast: { name: 'Шустрый скибиди', hp: 12, speed: 5.2, armor: 0, bounty: 4, leak: 1, scale: 0.78, gap: 0.35 },
  armored: { name: 'Бронетуалет', hp: 52, speed: 2.5, armor: 3, bounty: 9, leak: 4, scale: 1.05, gap: 0.8 },
  spider: { name: 'Туалет-паук', hp: 26, speed: 6.2, armor: 0, bounty: 8, leak: 3, scale: 0.95, gap: 0.45 },
  scientist: { name: 'Учёный туалет', hp: 40, speed: 2.8, armor: 0, bounty: 12, leak: 3, scale: 1.0, gap: 1.0, heal: { every: 3, pct: 0.08, radius: 6 } },
  big: { name: 'Громила', hp: 190, speed: 1.9, armor: 2, bounty: 26, leak: 10, scale: 1.65, gap: 1.6 },
  heli: { name: 'Вертолётный туалет', hp: 22, speed: 3.8, armor: 0, bounty: 9, leak: 2, scale: 0.95, gap: 0.6, air: true, fly: 5.5 },
  boss1: { name: 'Скибиди-великан', hp: 1500, speed: 1.35, armor: 2, bounty: 350, leak: 40, scale: 3.0, gap: 2.5, boss: true, summon: { every: 6.5, type: 'fast', count: 3 } },
  boss2: { name: 'Верховный Скибиди', hp: 4000, speed: 1.1, armor: 4, bounty: 1200, leak: 150, scale: 4.0, gap: 3, boss: true, scream: { every: 9, radius: 15, stun: 2.2 } }
};
const ENEMY_CAP = { basic: 260, fast: 220, armored: 160, spider: 160, scientist: 90, big: 90, heli: 120, boss1: 8, boss2: 3 };

/* ---------- Сложности ---------- */
const DIFFS = {
  easy: { id: 'easy', name: 'Лёгкий', waves: 15, hp: 0.7, count: 0.85, cash: 800, base: 150, coinMult: 1.0, winBonus: 250, color: '#3fd28a', desc: '15 волн · старт $800' },
  normal: { id: 'normal', name: 'Нормальный', waves: 25, hp: 1.0, count: 1.0, cash: 650, base: 100, coinMult: 1.5, winBonus: 700, color: '#45b8ff', desc: '25 волн · финальный босс' },
  nightmare: { id: 'nightmare', name: 'Кошмар', waves: 35, hp: 1.45, count: 1.2, cash: 600, base: 75, coinMult: 2.4, winBonus: 1800, color: '#ff5a5a', desc: '35 волн · орды и броня' },
  endless: { id: 'endless', name: 'Бесконечный', waves: Infinity, hp: 1.1, count: 1.05, cash: 600, base: 100, coinMult: 1.6, winBonus: 0, color: '#b26bff', desc: 'Волны без конца' }
};
function hpMult(w) {
  return 1 + 0.14 * (w - 1) + 0.01 * (w - 1) * (w - 1);
}
function waveReward(w) {
  return 90 + 20 * w;
}
function matchCoins(waves, kills, diff, win) {
  return Math.round((waves * 18 + kills * 0.45) * diff.coinMult) + (win ? diff.winBonus : 0);
}

function makeWave(w, diff, isFinal, seed) {
  const R = seeded(w * 7919 + (seed || 1) * 131);
  const total = Math.max(4, Math.round((5 + w * 2.2 + Math.pow(w, 1.32)) * diff.count));
  const weights = {
    basic: Math.max(0.35, 1 - 0.025 * w),
    fast: w >= 3 ? 0.45 : 0,
    armored: w >= 6 ? 0.32 : 0,
    spider: w >= 9 ? 0.28 : 0,
    scientist: w >= 12 ? 0.16 : 0,
    big: w >= 8 ? 0.1 + 0.004 * w : 0,
    heli: w >= 12 ? 0.18 : 0
  };
  const keys = Object.keys(weights).filter((k) => weights[k] > 0);
  const sum = keys.reduce((a, k) => a + weights[k], 0);
  const sample = () => {
    let r = R() * sum;
    for (const k of keys) {
      r -= weights[k];
      if (r <= 0) return k;
    }
    return keys[0];
  };
  const groups = [];
  let left = total;
  while (left > 0) {
    const type = sample();
    const n = Math.min(left, type === 'big' ? 1 + Math.floor(R() * 2) : 3 + Math.floor(R() * 6));
    groups.push({ type, n });
    left -= n;
  }
  const bossWave = w % 10 === 0;
  if (bossWave && !isFinal) {
    const n = 1 + Math.floor(Math.max(0, w - 10) / 25);
    groups.splice(Math.floor(groups.length / 2), 0, { type: 'boss1', n });
  }
  if (isFinal) {
    // финальный босс зависит от сложности
    if (diff.id === 'easy') groups.push({ type: 'boss1', n: 1 });
    else {
      if (diff.id === 'nightmare') groups.push({ type: 'boss1', n: 2 });
      groups.push({ type: 'boss2', n: 1 });
    }
  } else if (diff.waves === Infinity && w >= 40 && w % 20 === 0) {
    groups.push({ type: 'boss2', n: 1 + Math.floor((w - 40) / 40) });
  }
  const speedUp = clamp(1 - w * 0.012, 0.55, 1);
  const list = [];
  for (const gr of groups) {
    for (let i = 0; i < gr.n; i++) list.push({ type: gr.type, gap: ENEMY_DEFS[gr.type].gap * speedUp });
    if (list.length) list[list.length - 1].gap += 0.9;
  }
  return list;
}

/* ---------- Контейнеры снабжения ---------- */
const CRATES = {
  supply: { name: 'Ящик снабжения', price: 900, odds: { common: 56, rare: 30, epic: 10.5, legendary: 3, mythic: 0.5 }, desc: 'Любой юнит. Повтор = +1 уровень.' },
  titan: { name: 'Титанический ящик', price: 6500, odds: { epic: 55, legendary: 35, mythic: 10 }, desc: 'Только эпики и круче. 10% на титана!' }
};
function rollCrate(id) {
  const c = CRATES[id];
  let r = Math.random() * 100;
  let rar = 'common';
  for (const k of RARITY_ORDER) {
    if (!c.odds[k]) continue;
    r -= c.odds[k];
    rar = k;
    if (r <= 0) break;
  }
  const pool = Object.keys(UNIT_DEFS).filter((u) => UNIT_DEFS[u].rarity === rar);
  return pick(pool);
}

/* ---------- Карты ---------- */
const ROAD_W = 7;
const BOUNDS = 56;
const GROUND_SIZE = 150;
const MAPS = {
  canyon: {
    id: 'canyon', name: 'Ржавый каньон', preset: 'canyon', seed: 404,
    desc: 'Каньон на закате. Длинная извилистая дорога.',
    zones: [], roadW: 5.6, bounds: { x0: -37, x1: 37, z0: -52, z1: 62 }, avatar: [0, 54], camYaw: 0,
    path: [[10.4,-58.7],[10.9,-48.6],[11.3,-39.2],[11.5,-33.2],[10.9,-32.2],[10.2,-30.8],[9.2,-29.2],[7.9,-27.6],[6.2,-26.1],[3.9,-24.8],[1.1,-23.6],[-1.9,-22.4],[-4.9,-21.2],[-7.7,-19.9],[-10.4,-18.7],[-13.1,-17.4],[-15.6,-16.1],[-17.9,-14.7],[-19.8,-13.1],[-21.2,-11.3],[-22.3,-9.2],[-23,-7],[-23.4,-4.8],[-23.4,-2.6],[-22.9,-0.2],[-22.1,2.3],[-20.9,4.7],[-19.4,7],[-17.7,8.8],[-15.6,10.2],[-13.2,11.2],[-10.6,12],[-7.8,12.8],[-5.1,13.5],[-2.2,14.3],[0.8,15],[3.9,15.7],[6.9,16.4],[9.6,17.1],[12.1,17.7],[14.5,18.4],[16.8,19.1],[18.7,19.8],[20.2,20.7],[21.2,21.8],[21.8,23],[22.1,24.3],[22,25.6],[21.7,26.9],[21.1,28.1],[20.2,29.3],[19,30.5],[17.6,31.5],[16,32.4],[14.1,33.1],[12,33.6],[9.7,34],[7.3,34.4],[5.1,34.8],[2.8,35.2],[0.5,35.5],[-1.7,35.8],[-3.8,36.2],[-5.6,36.6],[-7.2,37.1],[-8.6,37.7],[-9.8,38.3],[-10.8,39],[-11.5,39.7],[-12,40.4],[-12.2,41.3],[-12.1,42.1],[-11.9,43],[-11.6,43.7],[-11.2,44.5],[-10.6,45.2],[-9.9,45.9],[-9.1,46.5],[-8.1,47],[-6.9,47.4],[-5.5,47.7],[-4.1,48],[-2.6,48.2],[-1.1,48.5],[0.3,48.6],[1.7,48.8],[3.1,48.9],[4.4,49],[5.5,49.2],[6.6,49.4],[7.4,49.7],[8.2,50],[8.9,50.3],[9.5,50.6],[10,50.9],[10.3,51.4],[10.6,51.8],[10.8,52.2],[11,52.6],[11.1,53],[11.2,53.4],[11.2,53.8],[11.2,54.1],[11.2,54.3]]
  },
  avenue: {
    id: 'avenue', name: 'Проспект', preset: 'day', seed: 101,
    desc: 'Город днём. Парк, парковка и площадь.',
    path: [[-66, -24], [-18, -24], [-18, 16], [22, 16], [22, -22], [66, -22]],
    zones: [
      { kind: 'grass', x: -40, z: 16, w: 32, d: 62 },
      { kind: 'lot', x: 2, z: -2, w: 30, d: 26 },
      { kind: 'plaza', x: 41, z: 10, w: 30, d: 50 },
      { kind: 'grass', x: 0, z: 40, w: 60, d: 22 },
      { kind: 'grass', x: 20, z: -42, w: 50, d: 20 }
    ]
  },
  port: {
    id: 'port', name: 'Грузовой порт', preset: 'sunset', seed: 202, camYaw: Math.PI,
    desc: 'Порт на закате. Контейнеры и краны.',
    path: [[-66, 22], [-34, 22], [-34, -28], [-4, -28], [-4, 16], [26, 16], [26, -36], [66, -36]],
    water: 40,
    zones: [
      { kind: 'pad', x: 44, z: 6, w: 26, d: 48 },
      { kind: 'pad', x: -48, z: -20, w: 18, d: 50 },
      { kind: 'pad', x: 11, z: -12, w: 22, d: 30 }
    ]
  },
  plant: {
    id: 'plant', name: 'Промзона', preset: 'night', seed: 303,
    desc: 'Завод ночью. Много поворотов.',
    path: [[-66, -40], [-30, -40], [-30, -10], [30, -10], [30, 20], [-30, 20], [-30, 44], [10, 44], [10, 66]],
    zones: [
      { kind: 'pad', x: 0, z: 5, w: 52, d: 22 },
      { kind: 'pad', x: 42, z: 40, w: 24, d: 30 },
      { kind: 'pad', x: -45, z: 8, w: 20, d: 40 },
      { kind: 'dirt', x: 20, z: -36, w: 60, d: 30 }
    ]
  }
};
const MAP_ORDER = ['canyon', 'avenue', 'port', 'plant'];
