/* =====================================================================
   20. БОЙ: состояние, враги, юниты, волны, камера, ввод, HUD
   ===================================================================== */
const BATTLE_SCALE = 1.55;
const ENEMY_SCALE = 1.5;
const GHOST_MAT = new THREE.MeshBasicMaterial({ color: 0x45ff9a, transparent: true, opacity: 0.42, depthWrite: false });
const _mz = new V3(), _tp = new V3(), _dir = new V3(), _pa = new V3(), _pb = new V3();
const _ray = new THREE.Raycaster();
const _ndc = new THREE.Vector2();
const PLACE_R = 24;
const _pk = new V3();
function roadW() { return (B.map && B.map.roadW) || ROAD_W; }

const B = {
  active: false,
  scene: null,
  camera: new THREE.PerspectiveCamera(46, window.innerWidth / window.innerHeight, 0.5, 1400),
  sky: null,
  lights: null,
  env: null,
  world: null,
  map: null,
  diff: null,
  path: null,
  units: [],
  enemies: [],
  projs: [],
  queue: [],
  cash: 0,
  baseHp: 0,
  baseMax: 0,
  wave: 0,
  maxWave: 0,
  wavesDone: 0,
  phase: 'prep',
  spawnT: 0,
  breakT: 0,
  fightT: 0,
  speed: 1,
  paused: false,
  time: 0,
  ended: false,
  enemySeq: 0,
  unitSeq: 0,
  stats: null,
  placing: null,
  ghost: null,
  ghostOk: false,
  ghostReason: '',
  hover: new V3(),
  hoverValid: false,
  selected: null,
  rangeDisc: null,
  rangeRing: null,
  selRing: null,
  projPool: [],
  announceT: 0,
  panelT: 0,
  cam: { x: 0, z: 4, yaw: 0, pitch: 0.95, dist: 80, tx: 0, tz: 4, tyaw: 0, tpitch: 0.95, tdist: 80, shake: 0, zoom: 1, tzoom: 1, fx: 0, fz: 0 },
  camMode: 'follow',
  player: null,
  ghostRot: 0,
  reachRing: null,
  input: { down: false, btn: 0, sx: 0, sy: 0, lx: 0, ly: 0, moved: 0, touches: new Map(), pinch: null, keys: {}, shift: false, px: 0, py: 0, hasPointer: false }
};

function initBattleSystems() {
  const discMat = new THREE.MeshBasicMaterial({ color: 0x45b8ff, transparent: true, opacity: 0.1, depthWrite: false, toneMapped: false });
  const ringMat = new THREE.MeshBasicMaterial({ color: 0x45b8ff, transparent: true, opacity: 0.75, depthWrite: false, toneMapped: false });
  const selMat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.9, depthWrite: false, toneMapped: false });
  B.rangeDisc = new THREE.Mesh(DISC_GEO, discMat);
  B.rangeRing = new THREE.Mesh(new THREE.RingGeometry(0.985, 1.0, 96).rotateX(-Math.PI / 2), ringMat);
  B.selRing = new THREE.Mesh(new THREE.RingGeometry(0.85, 1.0, 48).rotateX(-Math.PI / 2), selMat);
  [B.rangeDisc, B.rangeRing, B.selRing].forEach((m, i) => { m.visible = false; m.renderOrder = 3 + i; m.position.y = 0.09 + i * 0.005; });
  B.reachRing = new THREE.Mesh(new THREE.RingGeometry(0.985, 1.0, 160).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.4, depthWrite: false, toneMapped: false }));
  B.reachRing.visible = false;
  B.reachRing.renderOrder = 2;
  B.reachRing.position.y = 0.085;
  const pg = new THREE.SphereGeometry(0.16, 12, 8);
  const pm = new THREE.MeshStandardMaterial({ color: 0x2b3020, roughness: 0.5, metalness: 0.4 });
  for (let i = 0; i < 30; i++) {
    const m = new THREE.Mesh(pg, pm);
    m.visible = false;
    m.castShadow = true;
    B.projPool.push(m);
  }
}

/* ---------- Запуск и выход ---------- */
function startBattle(mapId, diffId) {
  const map = MAPS[mapId], diff = DIFFS[diffId];
  const P = PRESETS[map.preset];
  B.map = map;
  B.diff = diff;
  const sc = new THREE.Scene();
  B.env = makeEnvMap(P);
  sc.environment = B.env;
  sc.fog = new THREE.FogExp2(P.fog, P.fogD);
  B.sky = makeSky(P);
  sc.add(B.sky);
  B.lights = makeLights(sc, P, 82);
  B.world = buildBattleWorld(map);
  sc.add(B.world.root);
  B.scene = sc;
  B.path = makePath(map.path);
  ER.attach(sc);
  FX.attach(sc, B.camera, Q.shadows);
  sc.add(B.rangeDisc, B.rangeRing, B.selRing, B.reachRing);
  B.projPool.forEach((m) => { m.visible = false; sc.add(m); });
  const sp = map.avatar || avatarSpawn(B.world.base);
  B.player = { rig: buildAvatar(Save.data.avatar), pos: new V3(sp[0], 0, sp[1]), vel: new V3(), yaw: Math.PI, walk: 0, moving: 0 };
  sc.add(B.player.rig.root);
  B.units = [];
  B.enemies = [];
  B.projs = [];
  B.queue = [];
  B.cash = diff.cash;
  B.baseHp = B.baseMax = diff.base;
  B.wave = 0;
  B.wavesDone = 0;
  B.maxWave = diff.waves;
  B.phase = 'prep';
  B.speed = 1;
  B.paused = false;
  B.ended = false;
  B.time = 0;
  B.selected = null;
  B.placing = null;
  B.stats = { kills: 0, leaks: 0, earned: 0, spent: 0, dmg: 0 };
  B.cam.x = B.cam.tx = 0;
  B.cam.z = B.cam.tz = 6;
  B.cam.yaw = B.cam.tyaw = map.camYaw != null ? map.camYaw : Math.atan2(B.player.pos.x, B.player.pos.z);
  B.cam.zoom = B.cam.tzoom = isTouch ? 1.15 : 1;
  B.cam.fx = B.player.pos.x;
  B.cam.fz = B.player.pos.z;
  B.camMode = 'follow';
  B.ghostRot = 0;
  B.cam.pitch = B.cam.tpitch = 0.95;
  B.cam.dist = B.cam.tdist = isTouch ? 58 : 64;
  B.input.keys = {};
  renderer.toneMappingExposure = P.exposure;
  B.active = true;
  $('speedBtn').textContent = 'x1';
  B.auto = !!Save.data.settings.autoWave;
  syncAutoBtn();
  buildHotbar();
  hideUnitPanel();
  announce(map.name.toUpperCase(), diff.name, 2.6);
  if (!Save.data.stats.games) setTimeout(() => { if (B.active && B.phase === 'prep') toast(isTouch ? 'Нажми на карточку внизу, потом на землю у дороги' : 'Выбери юнита внизу (1–5) и кликни у дороги'); }, 2800);
  battleHud(0, true);
}

function exitBattle() {
  if (!B.active) return;
  cancelPlacing();
  hideUnitPanel();
  B.selected = null;
  for (const u of B.units) removeUnitVisual(u);
  B.units = [];
  B.enemies = [];
  for (const p of B.projs) p.m.visible = false;
  B.projs = [];
  ER.detach(B.scene);
  FX.detach();
  B.scene.remove(B.rangeDisc, B.rangeRing, B.selRing, B.reachRing);
  if (B.player) { B.scene.remove(B.player.rig.root); disposeTree(B.player.rig.root); B.player = null; }
  B.projPool.forEach((m) => B.scene.remove(m));
  disposeTree(B.world.root);
  B.sky.geometry.dispose();
  B.sky.material.dispose();
  B.env.dispose();
  B.scene = null;
  B.world = null;
  B.active = false;
  B.boss = null;
}

/* ---------- Враги ---------- */
function spawnEnemy(type, opt) {
  const d = ENEMY_DEFS[type];
  if (!ER.room(type)) return null;
  const w = Math.max(1, B.wave);
  const endless = B.diff.waves === Infinity && w > 30 ? Math.pow(1.045, w - 30) : 1;
  const hp = d.hp * (d.boss ? 1 + 0.1 * (w - 1) : hpMult(w)) * B.diff.hp * endless * (d.boss && B.diff.id === 'nightmare' ? 1.25 : 1);
  const e = {
    type, def: d, hp, maxHp: hp,
    armor: d.armor * (d.boss ? 1 : 1 + 0.025 * (w - 1)),
    speed: d.speed * (1 + Math.min(0.3, 0.008 * (w - 1))) * rand(0.95, 1.05),
    bounty: Math.round(d.bounty * (1 + 0.05 * (w - 1))),
    leak: d.leak,
    scale: d.scale * ENEMY_SCALE,
    pop: 0.02,
    dist: opt && opt.dist !== undefined ? opt.dist : 0,
    lane: (Math.random() * 2 - 1) * Math.max(0.6, roadW() / 2 - 1.6) * (d.boss ? 0.15 : 1),
    pos: new V3(),
    yaw: 0,
    alive: true,
    dying: 0,
    side: Math.random() < 0.5 ? -1 : 1,
    slowT: 0, slowAmt: 0, stunT: 0, flash: 0, knockCd: 0, knockSum: 0,
    phase: Math.random() * 10,
    bob: 0, lean: 0.06, tilt: 0, sway: 0, nod: 0, jawA: 0, lidA: -1.72, legA: 0,
    timer: 0, slot: -1, top: 0, rotA: Math.random() * 6, air: !!d.air,
    id: ++B.enemySeq
  };
  e.top = (1.9 + ER.types[type].lift) * e.scale + 0.3;
  if (!ER.alloc(e)) return null;
  B.enemies.push(e);
  placeEnemy(e, 1);
  pathAt(B.path, e.dist + 2, _pb);
  e.yaw = Math.atan2(_pb.x - e.pos.x, _pb.z - e.pos.z);
  if (d.boss && !(opt && opt.quiet)) {
    Sound.boss();
    announce('БОСС!', d.name, 3, true);
  }
  return e;
}

function placeEnemy(e, dt) {
  const r = 1.8;
  pathAt(B.path, e.dist - r, _pa);
  pathAt(B.path, e.dist + r, _pb);
  const dx = _pb.x - _pa.x, dz = _pb.z - _pa.z;
  const L = Math.hypot(dx, dz) || 1;
  const ux = dx / L, uz = dz / L;
  e.pos.x = (_pa.x + _pb.x) / 2 - uz * e.lane;
  e.pos.z = (_pa.z + _pb.z) / 2 + ux * e.lane;
  if (e.alive) e.pos.y = e.air ? e.def.fly + Math.sin(e.phase * 0.6) * 0.35 : 0;
  e.yaw = angDamp(e.yaw, Math.atan2(ux, uz), 10, dt);
}

function hurt(e, dmg, src, pierce, armorFactor) {
  if (!e.alive) return 0;
  const arm = pierce ? 0 : e.armor * (armorFactor === undefined ? 1 : armorFactor);
  const d = Math.max(dmg * 0.2, dmg - arm);
  if (arm > 0 && d < dmg * 0.5) Sound.hitArmor();
  e.hp -= d;
  e.flash = 0.07;
  if (d >= 30 && Sound.gate('dmgtxt', 110)) FX.text(_v3.set(e.pos.x + rand(-0.4, 0.4), e.pos.y + e.top, e.pos.z), String(Math.round(d)), d >= 150 ? 'crit' : 'dmgn');
  if (src) src.dmgDone += d;
  B.stats.dmg += d;
  if (e.hp <= 0) killEnemy(e, src);
  return d;
}

function killEnemy(e, src) {
  if (e.def.boss) B.stats.bosses = (B.stats.bosses || 0) + 1;
  e.alive = false;
  e.hp = 0;
  e.dying = 0.001;
  B.cash += e.bounty;
  B.stats.kills++;
  B.stats.earned += e.bounty;
  if (src) src.kills++;
  _v1.set(e.pos.x, e.pos.y, e.pos.z);
  FX.splash(_v1, Math.min(2.2, e.scale * 0.75));
  Sound.flush();
  if (e.def.boss || e.bounty >= 25) FX.text(_v2.set(e.pos.x, e.top, e.pos.z), '+$' + fmt(e.bounty), 'gold');
  if (e.def.boss) {
    FX.explosion(_v1, 4);
    Sound.explosion(true);
    B.cam.shake = 0.6;
  }
}

function leakEnemy(e, idx) {
  B.baseHp -= e.leak;
  B.stats.leaks++;
  const base = B.world.base;
  _v1.set(base.x, 1.5, base.z);
  FX.sparks(_v1, 10, 1, 0.3, 0.25, 7);
  FX.flash(base.x, 3, base.z, 0xff4040, 6);
  Sound.leak();
  if (e.def.boss) {
    FX.explosion(_v1, 5);
    B.cam.shake = 0.8;
  }
  ER.free(e);
  B.enemies.splice(idx, 1);
  if (B.baseHp <= 0 && !B.ended) {
    B.baseHp = 0;
    finishBattle(false);
  }
}

function enemiesUpdate(dt) {
  const list = B.enemies;
  for (let i = list.length - 1; i >= 0; i--) {
    const e = list[i];
    if (!e.alive) {
      e.dying += dt;
      e.tilt = Math.min(1.4, e.dying * 5) * e.side;
      e.pos.y = e.air ? Math.max(-1, e.pos.y - dt * (4 + e.dying * 14)) : e.pos.y - dt * 1.4 * e.scale;
      if (e.air) e.rotA += dt * 10;
      e.pop = Math.max(0.02, 1 - e.dying * 1.3);
      if (e.dying > 0.62) {
        ER.free(e);
        list.splice(i, 1);
      }
      continue;
    }
    if (e.flash > 0) e.flash -= dt;
    if (e.knockCd > 0) e.knockCd -= dt;
    let mult = 1;
    if (e.stunT > 0) {
      e.stunT -= dt;
      mult = 0;
    }
    if (e.slowT > 0) {
      e.slowT -= dt;
      mult *= 1 - e.slowAmt;
    } else e.slowAmt = 0;
    if (!B.ended) {
      e.dist += e.speed * mult * dt;
      if (e.dist >= B.path.total) {
        leakEnemy(e, i);
        continue;
      }
      const d = e.def;
      if (d.heal || d.summon || d.scream) e.timer += dt * (mult > 0 ? 1 : 0.3);
      if (d.heal && e.timer >= d.heal.every) {
        e.timer = 0;
        let healed = false;
        const r2 = d.heal.radius * d.heal.radius;
        for (const o of list) {
          if (!o.alive || o === e || o.hp >= o.maxHp) continue;
          const dx = o.pos.x - e.pos.x, dz = o.pos.z - e.pos.z;
          if (dx * dx + dz * dz < r2) {
            o.hp = Math.min(o.maxHp, o.hp + o.maxHp * d.heal.pct);
            healed = true;
          }
        }
        if (healed) FX.heal(e.pos, d.heal.radius);
      }
      if (d.summon && e.timer >= d.summon.every) {
        e.timer = 0;
        for (let k = 0; k < d.summon.count; k++) {
          const m = spawnEnemy(d.summon.type, { dist: Math.max(0, e.dist - 2 - k * 1.2), quiet: true });
          if (m) m.pop = 0.3;
        }
        FX.smoke(e.pos, 6);
      }
      if (d.scream && e.timer >= d.scream.every) {
        e.timer = 0;
        let hit = 0;
        const r2 = d.scream.radius * d.scream.radius;
        for (const u of B.units) {
          if (u.def.attack === 'farm') continue;
          const dx = u.pos.x - e.pos.x, dz = u.pos.z - e.pos.z;
          if (dx * dx + dz * dz < r2) {
            u.stunT = Math.max(u.stunT, d.scream.stun);
            hit++;
          }
        }
        FX.ring(e.pos.x, e.pos.z, 1, d.scream.radius, 0xff4444, 0.9, 0.9);
        FX.ring(e.pos.x, e.pos.z, 1, d.scream.radius * 0.7, 0xff8844, 0.7, 0.6, 2);
        Sound.scream();
        if (hit) announce('КРИК!', 'Юниты оглушены', 1.6, true);
      }
    }
    placeEnemy(e, dt);
    const moving = mult > 0 && !B.ended ? 1 : 0;
    e.phase += dt * (4 + e.speed * 0.9) * (0.15 + 0.85 * mult);
    e.bob = Math.abs(Math.sin(e.phase)) * 0.08 * (moving ? 1 : 0.4);
    e.sway = Math.sin(e.phase * 0.5) * 0.32;
    e.nod = Math.sin(e.phase) * 0.07;
    e.jawA = (Math.sin(e.phase * 1.4) * 0.5 + 0.5) * 0.42;
    e.lidA = -1.72 + Math.sin(e.phase * 0.7) * 0.07;
    e.legA = Math.sin(e.phase * 2) * 0.28;
    if (e.air) {
      e.rotA += dt * 28;
      e.bob = 0;
      e.lean = 0.12;
    }
    if (e.pop < 1) e.pop = Math.min(1, e.pop + dt * 2.5);
  }
}

/* ---------- Юниты ---------- */
function unitRadius(def) {
  return def.radius * BATTLE_SCALE * (def.model.type === 'agent' ? def.model.scale || 1 : 1);
}
function refreshStats(u) {
  const s = unitStats(u.id, u.tier, u.lvl);
  if (s.dmg) s.dmg *= 1 + u.buff.dmg;
  if (s.stomp) s.stomp *= 1 + u.buff.dmg;
  if (s.rate && u.def.attack !== 'beam' && u.def.attack !== 'titanLaser') s.rate /= 1 + u.buff.rate;
  if (s.rate && (u.def.attack === 'beam' || u.def.attack === 'titanLaser')) s.dmg *= 1 + u.buff.rate;
  if (s.range && u.def.attack !== 'support') s.range *= 1 + u.buff.range;
  u.stats = s;
}
function recalcBuffs() {
  for (const u of B.units) u.buff = { dmg: 0, rate: 0, range: 0 };
  for (const t of B.units) {
    if (t.def.attack !== 'support') continue;
    const ts = unitStats(t.id, t.tier, t.lvl);
    for (const u of B.units) {
      if (u === t || u.def.attack === 'farm' || u.def.attack === 'support') continue;
      if (Math.hypot(u.pos.x - t.pos.x, u.pos.z - t.pos.z) > ts.range) continue;
      u.buff.dmg = Math.max(u.buff.dmg, ts.buffDmg);
      u.buff.rate = Math.max(u.buff.rate, ts.buffRate);
      u.buff.range = Math.max(u.buff.range, ts.buffRange);
    }
  }
  for (const u of B.units) refreshStats(u);
}

function makeUnitVisual(u) {
  u.rig = buildUnitRig(u.id, u.tier);
  const s = u.rig.scale * BATTLE_SCALE;
  u.rig.root.scale.setScalar(s);
  u.rig.root.position.copy(u.pos);
  u.rig.root.rotation.y = u.yaw;
  B.scene.add(u.rig.root);
  if (!u.blob && u.def.attack !== 'farm') {
    u.blob = blobShadow(u.def.model.type === 'titan' ? 7 : 2.2);
    u.blob.position.set(u.pos.x, 0.05, u.pos.z);
    B.scene.add(u.blob);
  }
  u.headY = (u.rig.headH || 1.9) * s;
}
function removeUnitVisual(u) {
  if (u.rig) {
    B.scene.remove(u.rig.root);
    disposeTree(u.rig.root);
    u.rig = null;
  }
  if (u.blob) {
    B.scene.remove(u.blob);
    u.blob.material.dispose();
    u.blob = null;
  }
}

function placeUnit(id, x, z) {
  const def = UNIT_DEFS[id];
  if (B.stats) B.stats.placed = (B.stats.placed || 0) + 1;
  const lvl = (Save.data.units[id] && Save.data.units[id].lvl) || 1;
  const near = closestOnPath(B.map.path, x, z);
  const u = {
    id, def, tier: 0, lvl,
    pos: new V3(x, 0, z),
    yaw: Math.atan2(near[0] - x, near[1] - z),
    rig: null, blob: null,
    cd: rand(0.1, 0.4), target: null, retarget: 0, aimOk: false,
    spent: def.cost, mode: def.defaultTarget || 'first',
    stunT: 0, stunFx: 0, kills: 0, dmgDone: 0, earned: 0,
    buff: { dmg: 0, rate: 0, range: 0 }, stats: null,
    stompCd: 2, stomp: 0, pulse: 0, beaming: 0, beamT: [], chainPts: [new V3(), new V3(), new V3(), new V3(), new V3(), new V3(), new V3(), new V3()],
    seq: ++B.unitSeq, radius: unitRadius(def)
  };
  u.key = 'u' + u.seq;
  makeUnitVisual(u);
  B.units.push(u);
  B.cash -= def.cost;
  B.stats.spent += def.cost;
  recalcBuffs();
  FX.dust(u.pos, 2.5);
  Sound.place();
  return u;
}

function upgradeUnit(u) {
  const next = u.def.tiers[u.tier + 1];
  if (!next) return;
  if (B.cash < next.cost) {
    toast('Нужно $' + fmt(next.cost), 'bad');
    Sound.error();
    return;
  }
  B.cash -= next.cost;
  u.spent += next.cost;
  B.stats.spent += next.cost;
  u.tier++;
  if (u.rig) {
    B.scene.remove(u.rig.root);
    disposeTree(u.rig.root);
  }
  makeUnitVisual(u);
  recalcBuffs();
  _v1.set(u.pos.x, 0.5, u.pos.z);
  FX.ring(u.pos.x, u.pos.z, 0.5, u.radius * 2.2, 0xf0b43c, 0.6, 0.9);
  for (let i = 0; i < 14; i++) FX.add.spawn(u.pos.x + rand(-0.8, 0.8), rand(0.2, 2), u.pos.z + rand(-0.8, 0.8), 0, rand(1.5, 3), 0, 1, 0.8, 0.35, rand(0.12, 0.22), rand(0.5, 0.9), 0, 0, 0.5, 1);
  Sound.upgrade();
  renderUnitPanel(true);
}

function sellUnit(u) {
  const refund = Math.floor(u.spent * 0.6);
  B.cash += refund;
  removeUnitVisual(u);
  B.units.splice(B.units.indexOf(u), 1);
  recalcBuffs();
  FX.smoke(u.pos, 6);
  FX.text(_v1.set(u.pos.x, 2, u.pos.z), '+$' + fmt(refund), 'gold');
  Sound.sell();
  deselectUnit();
}

function findTarget(u, range) {
  let best = null, bestV = -Infinity;
  const ux = u.pos.x, uz = u.pos.z;
  for (const e of B.enemies) {
    if (!e.alive || e.pop < 0.5 || (e.air && !u.def.air)) continue;
    const dx = e.pos.x - ux, dz = e.pos.z - uz;
    const rr = range + e.scale * 0.35;
    const d2 = dx * dx + dz * dz;
    if (d2 > rr * rr) continue;
    let v;
    if (u.mode === 'last') v = -e.dist;
    else if (u.mode === 'strong') v = e.hp + e.dist * 0.001;
    else if (u.mode === 'close') v = -d2;
    else v = e.dist;
    if (v > bestV) {
      bestV = v;
      best = e;
    }
  }
  return best;
}
function aimAt(u, dt, range) {
  u.retarget -= dt;
  const t = u.target;
  let bad = !t || !t.alive;
  if (!bad) {
    const dx = t.pos.x - u.pos.x, dz = t.pos.z - u.pos.z;
    const rr = range + t.scale * 0.35 + 0.3;
    bad = dx * dx + dz * dz > rr * rr;
  }
  if (bad || u.retarget <= 0) {
    u.target = findTarget(u, range);
    u.retarget = 0.2;
  }
  if (u.target) {
    const want = Math.atan2(u.target.pos.x - u.pos.x, u.target.pos.z - u.pos.z);
    u.yaw = angDamp(u.yaw, want, 14, dt);
    u.aimOk = Math.abs(wrapAngle(want - u.yaw)) < 0.4;
  } else u.aimOk = false;
}
function muzzleWorld(u, out) {
  if (u.rig.screen) u.rig.screen.getWorldPosition(out);
  else u.rig.muzzle.getWorldPosition(out);
  return out;
}
function enemyChest(e, out) {
  return out.set(e.pos.x, e.pos.y + e.top * 0.55, e.pos.z);
}

function atkHitscan(u, dt) {
  const s = u.stats;
  aimAt(u, dt, s.range);
  u.cd -= dt;
  if (!u.target || u.cd > 0 || !u.aimOk) return;
  u.cd = s.rate;
  const e = u.target;
  muzzleWorld(u, _mz);
  enemyChest(e, _tp);
  hurt(e, s.dmg, u, u.def.pierce);
  const sn = u.def.sound;
  const sniper = sn === 'sniper';
  FX.zap(_mz, _tp, sniper ? 0xffffff : 0xffe2a0, sniper ? 0.07 : 0.035, sniper ? 0.12 : 0.05, 0.9);
  _dir.subVectors(_tp, _mz).normalize();
  FX.muzzle(_mz, _dir, sniper ? 1.8 : 1);
  FX.sparks(_tp, sniper ? 6 : 2, 1, 0.85, 0.5, 4);
  if (sniper) FX.flash(_mz.x, _mz.y, _mz.z, 0xffd090, 4);
  Sound[sn]();
  u.rig.recoil = 1;
}

function atkSplash(u, dt) {
  const s = u.stats;
  aimAt(u, dt, s.range);
  u.cd -= dt;
  if (!u.target || u.cd > 0 || !u.aimOk) return;
  u.cd = s.rate;
  const e = u.target;
  muzzleWorld(u, _mz);
  const dist = Math.hypot(e.pos.x - _mz.x, e.pos.z - _mz.z);
  const T = 0.35 + dist / 26;
  const mv = e.stunT > 0 ? 0 : e.slowT > 0 ? 1 - e.slowAmt : 1;
  pathAt(B.path, e.dist, _pa);
  const ox = e.pos.x - _pa.x, oz = e.pos.z - _pa.z;
  pathAt(B.path, e.dist + e.speed * mv * T, _tp);
  _tp.x += ox;
  _tp.z += oz;
  _tp.y = 0.2;
  const m = B.projPool.find((q) => !q.visible);
  if (m) {
    m.visible = true;
    m.position.copy(_mz);
    B.projs.push({ m, from: _mz.clone(), to: _tp.clone(), t: 0, T, dmg: s.dmg, splash: s.splash, u, h: 2 + dist * 0.18 });
  }
  _dir.subVectors(_tp, _mz).normalize();
  FX.muzzle(_mz, _dir, 1.6);
  FX.smoke(_mz, 2);
  Sound.launcher();
  u.rig.recoil = 1;
}

function projUpdate(dt) {
  for (let i = B.projs.length - 1; i >= 0; i--) {
    const p = B.projs[i];
    p.t += dt;
    const k = Math.min(1, p.t / p.T);
    p.m.position.lerpVectors(p.from, p.to, k);
    p.m.position.y += p.h * 4 * k * (1 - k);
    if (Math.random() < 0.7) FX.alpha.spawn(p.m.position.x, p.m.position.y, p.m.position.z, 0, 0.3, 0, 0.6, 0.6, 0.6, 0.35, 0.5, 1.5, 0, 0.5, 0.45);
    if (k >= 1) {
      const r = p.splash;
      for (const e of B.enemies) {
        if (!e.alive || e.air) continue;
        const d = Math.hypot(e.pos.x - p.to.x, e.pos.z - p.to.z);
        if (d <= r + e.scale * 0.3) hurt(e, p.dmg * (1 - 0.5 * clamp(d / r, 0, 1)), p.u, false, 0.5);
      }
      FX.explosion(p.to, r);
      Sound.explosion(false);
      p.m.visible = false;
      B.projs.splice(i, 1);
    }
  }
}

function enemiesInRange(u, r, cb, withAir) {
  let n = 0;
  for (const e of B.enemies) {
    if (!e.alive || e.pop < 0.5 || (e.air && !withAir)) continue;
    const dx = e.pos.x - u.pos.x, dz = e.pos.z - u.pos.z;
    const rr = r + e.scale * 0.35;
    if (dx * dx + dz * dz <= rr * rr) {
      n++;
      if (cb) cb(e);
      else return 1;
    }
  }
  return n;
}

function knockBack(e, amount) {
  // отбрасывание не складывается: после толчка враг секунду к нему устойчив, и общий откат ограничен
  if (!e.alive || e.def.boss || e.knockCd > 0 || e.knockSum >= 12) return;
  const k = Math.min(amount * (e.armor > 2 ? 0.5 : 1), 12 - e.knockSum);
  e.dist = Math.max(0, e.dist - k);
  e.knockSum += k;
  e.knockCd = 1.0;
}

function atkSonic(u, dt) {
  const s = u.stats;
  aimAt(u, dt, s.range);
  u.cd -= dt;
  if (u.cd > 0) return;
  if (!enemiesInRange(u, s.range)) {
    u.cd = 0.15;
    return;
  }
  u.cd = s.rate;
  enemiesInRange(u, s.range, (e) => {
    hurt(e, s.dmg, u);
    knockBack(e, s.knock);
  });
  const col = u.def.big ? 0xffa060 : 0x8fd0ff;
  FX.ring(u.pos.x, u.pos.z, 0.8, s.range, col, 0.45, 0.75);
  FX.ring(u.pos.x, u.pos.z, 0.5, s.range * 0.7, col, 0.35, 0.5, u.headY * 0.6);
  FX.dust(u.pos, s.range * 0.6);
  Sound.sonic(u.def.big);
  u.pulse = 1;
  if (u.def.big) B.cam.shake = Math.max(B.cam.shake, 0.25);
}

function atkBeam(u, dt) {
  const s = u.stats;
  aimAt(u, dt, s.range);
  const targets = u.beamT;
  targets.length = 0;
  if (u.target) {
    targets.push(u.target);
    let last = u.target;
    const big = u.def.big;
    for (let c = 0; c < (s.chain || 0); c++) {
      let best = null, bd = (big ? 9 : 7) ** 2;
      for (const e of B.enemies) {
        if (!e.alive || targets.indexOf(e) >= 0 || (e.air && !u.def.air)) continue;
        const dx = e.pos.x - last.pos.x, dz = e.pos.z - last.pos.z;
        const d = dx * dx + dz * dz;
        const ux = e.pos.x - u.pos.x, uz = e.pos.z - u.pos.z;
        if (d < bd && ux * ux + uz * uz <= (s.range + 3) ** 2) {
          bd = d;
          best = e;
        }
      }
      if (!best) break;
      targets.push(best);
      last = best;
    }
  }
  if (!targets.length) return;
  u.cd -= dt;
  if (u.cd <= 0) {
    u.cd = s.rate;
    for (const e of targets) {
      hurt(e, s.dmg, u);
      if (e.alive) {
        const sl = e.def.boss ? s.slow * 0.5 : s.slow;
        e.slowAmt = Math.max(e.slowAmt, sl);
        e.slowT = Math.max(e.slowT, 0.6);
      }
    }
    Sound.beam();
  }
  muzzleWorld(u, _mz);
  let from = _mz;
  const big = u.def.big;
  for (let i = 0; i < targets.length; i++) {
    const p = u.chainPts[i] || (u.chainPts[i] = new V3());
    enemyChest(targets[i], p);
    FX.beam(u.key + 'c' + i, from, p, 0xffffff, big ? 0.08 : 0.035, 0.85);
    FX.beam(u.key + 'g' + i, from, p, u.def.beamColor, big ? 0.32 : 0.15, 0.4);
    if (Math.random() < dt * 12) FX.sparks(p, 1, 0.6, 0.8, 1, 2);
    from = p;
  }
  u.beaming = 0.15;
}

function atkTitanLaser(u, dt) {
  const s = u.stats;
  aimAt(u, dt, s.range);
  if (u.target) {
    u.cd -= dt;
    if (u.cd <= 0) {
      u.cd = s.rate;
      hurt(u.target, s.dmg, u, true);
    }
    u.rig.muzzle.getWorldPosition(_mz);
    enemyChest(u.target, _tp);
    FX.beam(u.key + 'c', _mz, _tp, 0xffffff, 0.12, 0.95);
    FX.beam(u.key + 'g', _mz, _tp, u.def.beamColor, 0.48, 0.42);
    if (Math.random() < dt * 20) FX.sparks(_tp, 2, 0.6, 0.9, 1, 4);
    Sound.laser();
    u.beaming = 0.15;
  }
  u.stompCd -= dt;
  if (u.stompCd <= 0) {
    if (!enemiesInRange(u, s.stompR)) {
      u.stompCd = 0.3;
      return;
    }
    u.stompCd = s.stompRate;
    enemiesInRange(u, s.stompR, (e) => {
      hurt(e, s.stomp, u);
      if (e.alive && !e.def.boss) e.stunT = Math.max(e.stunT, 0.5);
    });
    FX.ring(u.pos.x, u.pos.z, 1, s.stompR, 0xffc070, 0.5, 0.9);
    FX.dust(u.pos, s.stompR * 0.8);
    Sound.stomp();
    B.cam.shake = Math.max(B.cam.shake, 0.45);
    u.stomp = 1;
  }
}

function atkTime(u, dt) {
  const s = u.stats;
  u.cd -= dt;
  if (u.cd > 0) return;
  if (!enemiesInRange(u, s.range, null, true)) {
    u.cd = 0.2;
    return;
  }
  u.cd = s.rate;
  enemiesInRange(u, s.range, (e) => {
    hurt(e, s.dmg, u);
    if (!e.alive) return;
    if (e.def.boss) {
      e.slowAmt = Math.max(e.slowAmt, 0.5);
      e.slowT = Math.max(e.slowT, s.stun);
    } else e.stunT = Math.max(e.stunT, s.stun);
  }, true);
  FX.sphere(u.pos.x, 1.2, u.pos.z, s.range, 0xffd36b, 0.8, 0.22);
  FX.ring(u.pos.x, u.pos.z, 1, s.range, 0xffd36b, 0.7, 0.8);
  Sound.timePulse();
  u.pulse = 1;
}

const ATTACKS = { hitscan: atkHitscan, splash: atkSplash, sonic: atkSonic, beam: atkBeam, titanLaser: atkTitanLaser, timestop: atkTime };

function animUnit(u, dt) {
  const rig = u.rig;
  if (!rig) return;
  rig.root.rotation.y = u.yaw;
  rig.recoil = Math.max(0, (rig.recoil || 0) - dt * 7);
  u.pulse = Math.max(0, u.pulse - dt * 3);
  u.stomp = Math.max(0, u.stomp - dt * 2.5);
  u.beaming = Math.max(0, u.beaming - dt);
  const t = B.time + u.seq * 1.7;
  if (rig.kind === 'agent') {
    rig.torso.position.y = 0.92 + Math.sin(t * 2.2) * 0.008;
    if (rig.weapon) rig.weapon.position.y = -0.66 + rig.recoil * 0.07;
    rig.head.scale.setScalar(1 + u.pulse * 0.14);
    if (rig.hands) {
      rig.hands.m.rotation.z -= dt * (1.2 + u.pulse * 30);
      rig.hands.h.rotation.z -= dt * (0.1 + u.pulse * 3);
    }
    if (rig.screen) {
      const b = u.beaming > 0 ? 0.7 + Math.random() * 0.6 : 0.9;
      rig.screen.material.color.setRGB(0.55 * b, 0.82 * b, 1.0 * b);
    }
    rig.body.rotation.z = u.stunT > 0 ? Math.sin(t * 12) * 0.07 : 0;
    if (u.def.attack === 'sonic') {
      rig.armL.rotation.x = 0.05 - u.pulse * 0.6;
      rig.armR.rotation.x = 0.05 - u.pulse * 0.6;
    }
  } else if (rig.kind === 'titan') {
    rig.torso.position.y = 1.18 + Math.sin(t * 1.4) * 0.02;
    rig.head.scale.setScalar(1 + u.pulse * 0.08);
    rig.armL.rotation.x = -0.2 + Math.sin(t * 1.4) * 0.05 - u.pulse * 0.4;
    rig.armR.rotation.x = -0.2 - Math.sin(t * 1.4) * 0.05 - u.pulse * 0.4;
    rig.legR.rotation.x = -u.stomp * 0.7;
    rig.body.position.y = u.stomp * 0.12;
    if (rig.screen) {
      const b = u.beaming > 0 ? 0.7 + Math.random() * 0.6 : 0.9;
      rig.screen.material.color.setRGB(0.78 * b, 0.62 * b, 1.0 * b);
    }
    rig.body.rotation.z = u.stunT > 0 ? Math.sin(t * 10) * 0.04 : 0;
  }
}

function unitsUpdate(dt) {
  for (const u of B.units) {
    animUnit(u, dt);
    if (B.ended) continue;
    if (u.stunT > 0) {
      u.stunT -= dt;
      u.stunFx -= dt;
      if (u.stunFx <= 0) {
        u.stunFx = 0.3;
        FX.stun(_v1.set(u.pos.x, u.headY, u.pos.z));
      }
      continue;
    }
    const f = ATTACKS[u.def.attack];
    if (f) f(u, dt);
  }
}

function payFarms() {
  let total = 0;
  for (const u of B.units) {
    if (u.def.attack !== 'farm') continue;
    const inc = u.stats.income;
    total += inc;
    u.earned += inc;
    _v1.set(u.pos.x, 1.2, u.pos.z);
    FX.coins(_v1);
    FX.text(_v2.set(u.pos.x, 3.2, u.pos.z), '+$' + fmt(inc), 'gold');
  }
  return total;
}

/* ---------- Волны ---------- */
function isFinalWave(w) {
  return B.maxWave !== Infinity && w >= B.maxWave;
}
function startWave(w) {
  B.wave = w;
  B.queue = makeWave(w, B.diff, isFinalWave(w), B.map.seed);
  B.spawnT = 0.4;
  B.fightT = 0;
  B.phase = 'spawn';
  Sound.waveStart();
  Sound.skibidi();
  const boss = B.queue.find((q) => ENEMY_DEFS[q.type].boss);
  if (!boss) announce('ВОЛНА ' + w, B.queue.length + ' туалетов идут на базу', 2.2);
}
function endWave() {
  const w = B.wave;
  B.wavesDone = Math.max(B.wavesDone, w);
  const reward = waveReward(w);
  const farm = payFarms();
  B.cash += reward + farm;
  B.stats.earned += reward + farm;
  Sound.cash();
  return { reward, farm };
}
function nextWaveNow() {
  if (B.ended) return;
  if (B.phase === 'prep') {
    startWave(1);
    return;
  }
  if (B.phase === 'spawn') return;
  if (isFinalWave(B.wave)) return;
  if (B.phase === 'fight') {
    const r = endWave();
    announceSmall('+$' + fmt(r.reward + r.farm) + ' за волну');
  }
  startWave(B.wave + 1);
}
function wavesUpdate(dt) {
  if (B.ended) return;
  if (B.phase === 'spawn') {
    B.spawnT -= dt;
    while (B.spawnT <= 0 && B.queue.length) {
      const it = B.queue[0];
      if (!ER.room(it.type)) {
        B.spawnT = 0.3;
        break;
      }
      B.queue.shift();
      const e = spawnEnemy(it.type);
      if (e && Math.random() < 0.35) FX.smoke(_v1.set(B.path.pts[0].x + 6, 0, B.path.pts[0].z), 2);
      B.spawnT += it.gap;
    }
    if (!B.queue.length) {
      B.phase = 'fight';
      B.fightT = 0;
    }
  } else if (B.phase === 'fight') {
    B.fightT += dt;
    let alive = 0;
    for (const e of B.enemies) if (e.alive) alive++;
    if (alive === 0) {
      if (isFinalWave(B.wave)) {
        B.wavesDone = B.wave;
        finishBattle(true);
        return;
      }
      const r = endWave();
      announceSmall('Волна ' + B.wave + ' отбита! +$' + fmt(r.reward + r.farm));
      B.phase = 'break';
      B.breakT = B.wave < 5 ? 7 : 5;
    } else if (!isFinalWave(B.wave) && (B.fightT > Math.max(25, 50 - B.wave * 0.5) || (B.auto && B.fightT > 2))) {
      const r = endWave();
      announceSmall('Новая волна! +$' + fmt(r.reward + r.farm));
      startWave(B.wave + 1);
    }
  } else if (B.phase === 'break') {
    if (B.auto) B.breakT = Math.min(B.breakT, 0.8);
    B.breakT -= dt;
    if (B.breakT <= 0) startWave(B.wave + 1);
  }
}

function finishBattle(win) {
  if (B.ended) return;
  B.ended = true;
  B.phase = 'ended';
  cancelPlacing();
  const coins = matchCoins(B.wavesDone, B.stats.kills, B.diff, win);
  const d = Save.data;
  d.coins += coins;
  const gems = win ? ({ easy: 2, normal: 5, nightmare: 10, endless: 5 }[B.diff.id] || 3) : 0;
  d.gems = (d.gems || 0) + gems;
  const xp = QUESTS.onBattle({ kills: B.stats.kills, waves: B.wavesDone, placed: B.stats.placed || 0, earned: B.stats.earned, bosses: B.stats.bosses || 0, win, diff: B.diff });
  d.stats.games++;
  if (win) d.stats.wins++;
  d.stats.kills += B.stats.kills;
  const key = B.map.id + ':' + B.diff.id;
  const prev = d.best[key] || { wave: 0, win: false };
  const isBest = B.wavesDone > prev.wave || (win && !prev.win);
  d.best[key] = { wave: Math.max(prev.wave, B.wavesDone), win: prev.win || win };
  Save.write();
  Music.stop();
  if (win) Sound.victory();
  else Sound.defeat();
  setTimeout(() => {
    if (!B.active) return;
    UI.showResults({ win, waves: B.wavesDone, maxWave: B.maxWave, kills: B.stats.kills, leaks: B.stats.leaks, coins, gems, xp, base: B.baseHp / B.baseMax, earned: B.stats.earned, isBest, map: B.map, diff: B.diff });
  }, win ? 1400 : 1900);
}

/* ---------- Аватар игрока на поле боя ---------- */
function avatarSpawn(base) {
  const s = Math.sin(base.ry), c = Math.cos(base.ry);
  return [base.x + s * 13 + c * 7, base.z + c * 13 - s * 7];
}
function mapClamp(pos, pad) {
  const b = B.map.bounds;
  if (b) {
    pos.x = clamp(pos.x, b.x0 - pad, b.x1 + pad);
    pos.z = clamp(pos.z, b.z0 - pad, b.z1 + pad);
  } else {
    pos.x = clamp(pos.x, -BOUNDS - pad, BOUNDS + pad);
    pos.z = clamp(pos.z, -BOUNDS - pad, BOUNDS + pad);
  }
}
function pushOut(pos, x, z, r) {
  const dx = pos.x - x, dz = pos.z - z, d = Math.hypot(dx, dz);
  if (d < r && d > 1e-4) { pos.x = x + (dx / d) * r; pos.z = z + (dz / d) * r; }
}
function playerUpdate(dt) {
  const P = B.player;
  if (!P) return;
  const k = B.input.keys, c = B.cam;
  let ix = 0, iz = 0;
  if (!UI.modalOpen() && !B.ended) {
    if (k.KeyW || k.ArrowUp) iz -= 1;
    if (k.KeyS || k.ArrowDown) iz += 1;
    if (k.KeyA || k.ArrowLeft) ix -= 1;
    if (k.KeyD || k.ArrowRight) ix += 1;
    const j = L.input.joy;
    if (j.id !== null) { ix += j.ax; iz += j.ay; }
  }
  const il = Math.hypot(ix, iz);
  if (il > 1) { ix /= il; iz /= il; }
  const sin = Math.sin(c.yaw), cos = Math.cos(c.yaw);
  const wx = ix * cos + iz * sin, wz = -ix * sin + iz * cos;
  const speed = k.ShiftLeft || k.ShiftRight ? 16 : 11;
  P.vel.x = damp(P.vel.x, wx * speed, 12, dt);
  P.vel.z = damp(P.vel.z, wz * speed, 12, dt);
  P.pos.x += P.vel.x * dt;
  P.pos.z += P.vel.z * dt;
  for (const o of B.world.obstacles) pushOut(P.pos, o.x, o.z, o.r + 0.45);
  for (const u of B.units) pushOut(P.pos, u.pos.x, u.pos.z, u.radius * 0.8 + 0.45);
  mapClamp(P.pos, 2);
  const sp = Math.hypot(P.vel.x, P.vel.z);
  P.moving = damp(P.moving, sp > 0.4 ? 1 : 0, 10, dt);
  if (sp > 0.4) P.yaw = angDamp(P.yaw, Math.atan2(P.vel.x, P.vel.z), 12, dt);
  const prev = P.walk;
  P.walk += dt * sp * 1.25;
  if (sp > 1 && Math.sin(P.walk) * Math.sin(prev) <= 0) Sound.step();
  P.rig.root.position.set(P.pos.x, 0, P.pos.z);
  P.rig.root.rotation.y = P.yaw;
  animateAvatar(P.rig, P.walk, P.moving);
}

/* ---------- Камера: за спиной аватара или обзор всей карты ---------- */
function toggleCamMode() {
  B.camMode = B.camMode === 'follow' ? 'overview' : 'follow';
  Sound.click();
  toast(B.camMode === 'overview' ? 'Обзор карты · V — вернуться к герою' : 'Камера за героем');
}
function battleCamera(dt) {
  const c = B.cam, k = B.input.keys;
  if (!B.placing && !UI.modalOpen()) {
    if (k.KeyQ) c.tyaw += dt * 1.8;
    if (k.KeyE) c.tyaw -= dt * 1.8;
  }
  c.yaw = angDamp(c.yaw, c.tyaw, 10, dt);
  c.tzoom = clamp(c.tzoom, 0.55, 1.9);
  c.zoom = damp(c.zoom, c.tzoom, 8, dt);
  let sx = 0, sy = 0;
  if (c.shake > 0) {
    c.shake = Math.max(0, c.shake - dt * 1.8);
    sx = (Math.random() - 0.5) * c.shake;
    sy = (Math.random() - 0.5) * c.shake;
  }
  const P = B.player;
  if (B.camMode === 'overview' || !P) {
    const b = B.map.bounds;
    const cx = b ? (b.x0 + b.x1) / 2 : 0, cz = b ? (b.z0 + b.z1) / 2 : 0;
    const dist = (b ? Math.max(b.x1 - b.x0, b.z1 - b.z0) : 112) * 0.92 * c.zoom;
    const pitch = 1.05;
    c.x = damp(c.x, cx, 5, dt);
    c.z = damp(c.z, cz, 5, dt);
    B.camera.position.set(c.x + Math.sin(c.yaw) * Math.cos(pitch) * dist + sx, Math.sin(pitch) * dist + sy, c.z + Math.cos(c.yaw) * Math.cos(pitch) * dist);
    B.camera.lookAt(c.x, 0, c.z);
  } else {
    c.fx = damp(c.fx, P.pos.x, 14, dt);
    c.fz = damp(c.fz, P.pos.z, 14, dt);
    c.x = c.fx;
    c.z = c.fz;
    const fx = -Math.sin(c.yaw), fz = -Math.cos(c.yaw), z = c.zoom;
    B.camera.position.set(c.fx - fx * 13 * z + sx, 1 + 9 * z + sy, c.fz - fz * 13 * z);
    B.camera.lookAt(c.fx + fx * 9 * z + sx * 0.5, 1.2, c.fz + fz * 9 * z);
  }
  B.sky.position.copy(B.camera.position);
}

function groundAt(clientX, clientY, out) {
  _ndc.set((clientX / window.innerWidth) * 2 - 1, -(clientY / window.innerHeight) * 2 + 1);
  _ray.setFromCamera(_ndc, B.camera);
  const o = _ray.ray.origin, d = _ray.ray.direction;
  if (Math.abs(d.y) < 1e-4) return false;
  const t = -o.y / d.y;
  if (t < 0) return false;
  out.set(o.x + d.x * t, 0, o.z + d.z * t);
  return true;
}

/* ---------- Ввод в бою ---------- */
function battlePointerDown(e) {
  const I = B.input;
  if (e.pointerType === 'touch') {
    I.touches.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (I.touches.size === 2) {
      const [a, b] = [...I.touches.values()];
      I.pinch = { d: Math.hypot(a.x - b.x, a.y - b.y), a: Math.atan2(b.y - a.y, b.x - a.x), zoom0: B.cam.tzoom, yaw0: B.cam.tyaw };
      I.down = false;
      return;
    }
  }
  I.down = true;
  I.btn = e.button;
  I.sx = I.lx = e.clientX;
  I.sy = I.ly = e.clientY;
  I.moved = 0;
  I.px = e.clientX;
  I.py = e.clientY;
  I.hasPointer = true;
}
function battlePointerMove(e) {
  const I = B.input;
  I.px = e.clientX;
  I.py = e.clientY;
  I.hasPointer = true;
  if (e.pointerType === 'touch' && I.touches.has(e.pointerId)) {
    I.touches.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (I.touches.size === 2 && I.pinch) {
      const [a, b] = [...I.touches.values()];
      const d = Math.hypot(a.x - b.x, a.y - b.y);
      const ang = Math.atan2(b.y - a.y, b.x - a.x);
      B.cam.tzoom = clamp(I.pinch.zoom0 * (I.pinch.d / Math.max(20, d)), 0.55, 1.9);
      B.cam.tyaw = I.pinch.yaw0 - (ang - I.pinch.a);
      return;
    }
  }
  if (!I.down) return;
  const dx = e.clientX - I.lx, dy = e.clientY - I.ly;
  I.lx = e.clientX;
  I.ly = e.clientY;
  I.moved += Math.abs(dx) + Math.abs(dy);
  const c = B.cam;
  if (I.btn === 2 || I.btn === 1 || I.moved > 6) c.tyaw -= dx * 0.006;
}
function battlePointerUp(e) {
  const I = B.input;
  if (e.pointerType === 'touch') {
    I.touches.delete(e.pointerId);
    if (I.touches.size < 2) I.pinch = null;
  }
  if (!I.down) return;
  I.down = false;
  if (I.moved > 8) return;
  if (B.ended) return;
  if (I.btn === 2) {
    if (B.placing) cancelPlacing();
    return;
  }
  if (I.btn !== 0) return;
  if (B.placing) {
    if (groundAt(e.clientX, e.clientY, _v3)) tryPlace(_v3.x, _v3.z);
    return;
  }
  const u = pickUnit(e.clientX, e.clientY);
  if (u) selectUnit(u);
  else deselectUnit();
}
function battleWheel(e) {
  B.cam.tzoom = clamp(B.cam.tzoom * Math.exp(e.deltaY * 0.0011), 0.55, 1.9);
}
function battleKey(e, down) {
  const I = B.input;
  I.keys[e.code] = down;
  I.shift = e.shiftKey;
  if (!down) return;
  if (/^Digit[1-6]$/.test(e.code)) {
    const id = Save.data.loadout[Number(e.code.slice(5)) - 1];
    if (id) {
      if (B.placing === id) cancelPlacing();
      else startPlacing(id);
    }
  } else if (e.code === 'Escape') {
    if (B.placing) cancelPlacing();
    else if (B.selected) deselectUnit();
    else if (!B.ended) UI.togglePause();
  } else if (e.code === 'Space') {
    e.preventDefault();
    nextWaveNow();
  } else if (e.code === 'KeyF') {
    cycleSpeed();
  } else if (e.code === 'KeyG') {
    toggleAuto();
  } else if (e.code === 'KeyR' && B.placing) {
    B.ghostRot += Math.PI / 4;
    Sound.click();
  } else if (e.code === 'KeyQ' && B.placing) {
    cancelPlacing();
  } else if (e.code === 'KeyV') {
    toggleCamMode();
  } else if (e.code === 'KeyU' || e.code === 'KeyR') {
    if (B.selected) upgradeUnit(B.selected);
  } else if (e.code === 'KeyX' || e.code === 'Delete') {
    if (B.selected) sellUnit(B.selected);
  } else if (e.code === 'KeyT') {
    if (B.selected) cycleTarget(B.selected);
  }
}
function toggleAuto() {
  B.auto = !B.auto;
  Save.data.settings.autoWave = B.auto;
  Save.write();
  syncAutoBtn();
  Sound.click();
}
function syncAutoBtn() {
  const b = $('autoBtn');
  b.classList.toggle('gray', !B.auto);
}
function cycleSpeed() {
  B.speed = B.speed === 1 ? 2 : B.speed === 2 ? 3 : 1;
  $('speedBtn').textContent = 'x' + B.speed;
  Sound.click();
}
function cycleTarget(u) {
  if (u.def.attack === 'farm' || u.def.attack === 'support' || u.def.attack === 'timestop') return;
  const i = TARGET_MODES.findIndex((m) => m.id === u.mode);
  u.mode = TARGET_MODES[(i + 1) % TARGET_MODES.length].id;
  u.target = null;
  Sound.click();
  renderUnitPanel(true);
}

/* ---------- Установка, выбор ---------- */
function placeCheck(id, x, z) {
  const def = UNIT_DEFS[id];
  const r = unitRadius(def);
  const b = B.map.bounds;
  if (b ? x < b.x0 || x > b.x1 || z < b.z0 || z > b.z1 : Math.abs(x) > BOUNDS || Math.abs(z) > BOUNDS) return 'За пределами зоны';
  if (B.player && Math.hypot(x - B.player.pos.x, z - B.player.pos.z) > PLACE_R) return 'Подойди ближе';
  if (B.map.water && z > B.map.water - 1.5 - r * 0.5) return 'Там вода';
  if (distToPath(B.map.path, x, z) < roadW() / 2 + r * 0.55) return 'Нельзя ставить на дорогу';
  for (const o of B.world.obstacles) if (Math.hypot(o.x - x, o.z - z) < o.r + r * 0.75) return 'Мешает препятствие';
  for (const u of B.units) if (Math.hypot(u.pos.x - x, u.pos.z - z) < (u.radius + r) * 0.85) return 'Слишком близко';
  let count = 0;
  for (const u of B.units) if (u.id === id) count++;
  if (count >= def.limit) return 'Больше нельзя: лимит ' + def.limit;
  if (B.cash < def.cost) return 'Нужно $' + fmt(def.cost);
  return null;
}
function startPlacing(id) {
  if (B.ended || !UNIT_DEFS[id]) return;
  cancelPlacing();
  deselectUnit();
  const def = UNIT_DEFS[id];
  if (B.cash < def.cost) {
    toast('Нужно $' + fmt(def.cost), 'bad');
    Sound.error();
    return;
  }
  B.placing = id;
  const rig = buildUnitRig(id, 0);
  rig.root.scale.setScalar(rig.scale * BATTLE_SCALE);
  rig.root.traverse((o) => {
    if (o.isMesh) {
      o.material = GHOST_MAT;
      o.castShadow = false;
    }
  });
  B.ghost = rig;
  rig.root.visible = false;
  B.scene.add(rig.root);
  B.ghostRot = 0;
  if (isTouch && B.player) {
    B.hover.set(B.player.pos.x - Math.sin(B.cam.yaw) * 6, 0, B.player.pos.z - Math.cos(B.cam.yaw) * 6);
    B.input.hasPointer = false;
  }
  $('placeHint').innerHTML = isTouch ? 'Нажми на землю рядом с героем' : '<b>ЛКМ</b> поставить · <b>R</b> повернуть · <b>Q</b> отмена';
  $('placeHint').classList.remove('hidden');
  Sound.click();
}
function cancelPlacing() {
  if (B.ghost) {
    B.scene.remove(B.ghost.root);
    disposeTree(B.ghost.root);
    B.ghost = null;
  }
  B.placing = null;
  $('placeHint').classList.add('hidden');
}
function tryPlace(x, z) {
  const id = B.placing;
  if (!id) return false;
  const reason = placeCheck(id, x, z);
  if (reason) {
    toast(reason, 'bad');
    Sound.error();
    return false;
  }
  const u = placeUnit(id, x, z);
  if (!B.input.shift || B.cash < UNIT_DEFS[id].cost) {
    cancelPlacing();
    selectUnit(u);
  }
  return true;
}
function pickUnit(sx, sy) {
  let best = null, bd = Infinity;
  const W = window.innerWidth, H = window.innerHeight;
  for (const u of B.units) {
    _v1.set(u.pos.x, u.headY * 0.5, u.pos.z).project(B.camera);
    const px = (_v1.x * 0.5 + 0.5) * W, py = (-_v1.y * 0.5 + 0.5) * H;
    const d = Math.hypot(px - sx, py - sy);
    const lim = 26 + u.radius * 1000 / Math.max(14, B.camera.position.distanceTo(_pk.set(u.pos.x, 1, u.pos.z)) * 1.6);
    if (d < lim && d < bd) {
      bd = d;
      best = u;
    }
  }
  return best;
}
function selectUnit(u) {
  B.selected = u;
  renderUnitPanel(true);
  $('unitPanel').classList.remove('hidden');
}
function deselectUnit() {
  B.selected = null;
  hideUnitPanel();
}
function hideUnitPanel() {
  $('unitPanel').classList.add('hidden');
}

function updateIndicators() {
  let r = 0, x = 0, z = 0, col = 0x45b8ff, foot = 0;
  if (B.placing && B.ghost) {
    if (B.input.hasPointer) groundAt(B.input.px, B.input.py, B.hover);
    x = B.hover.x;
    z = B.hover.z;
    const reason = placeCheck(B.placing, x, z);
    B.ghostOk = !reason;
    B.ghost.root.visible = true;
    B.ghost.root.position.set(x, 0, z);
    const near = closestOnPath(B.map.path, x, z);
    B.ghost.root.rotation.y = Math.atan2(near[0] - x, near[1] - z) + B.ghostRot;
    GHOST_MAT.color.set(B.ghostOk ? 0x45ff9a : 0xff5a5a);
    const t0 = UNIT_DEFS[B.placing].tiers[0];
    r = t0.range || 0;
    col = !reason ? 0x45ff9a : 0xff5a5a;
    foot = unitRadius(UNIT_DEFS[B.placing]);
  } else if (B.selected) {
    const u = B.selected;
    x = u.pos.x;
    z = u.pos.z;
    r = u.stats.range || 0;
    col = u.def.attack === 'support' ? 0x45ffb0 : 0x45b8ff;
    foot = u.radius;
  }
  const show = r > 0;
  B.rangeDisc.visible = B.rangeRing.visible = show;
  if (show) {
    B.rangeDisc.position.set(x, 0.09, z);
    B.rangeRing.position.set(x, 0.095, z);
    B.rangeDisc.scale.set(r, 1, r);
    B.rangeRing.scale.set(r, 1, r);
    B.rangeDisc.material.color.set(col);
    B.rangeRing.material.color.set(col);
  }
  B.reachRing.visible = !!(B.placing && B.player);
  if (B.reachRing.visible) {
    B.reachRing.position.set(B.player.pos.x, 0.085, B.player.pos.z);
    B.reachRing.scale.set(PLACE_R, 1, PLACE_R);
  }
  B.selRing.visible = foot > 0;
  if (foot > 0) {
    B.selRing.position.set(x, 0.1, z);
    B.selRing.scale.set(foot, 1, foot);
    B.selRing.material.color.set(B.placing ? col : 0xffffff);
  }
}

/* ---------- Интерфейс боя ---------- */
function buildHotbar() {
  const lo = Save.data.loadout;
  const el = $('hotbar');
  el.innerHTML = lo.map((id, i) => {
    if (!id) return '<div class="hcard empty"><span class="k ol-s">' + (i + 1) + '</span><div class="pic"></div><div class="cost"></div></div>';
    const d = UNIT_DEFS[id];
    return '<div class="hcard" data-id="' + id + '" style="--rc:' + RARITY[d.rarity].color + '" title="' + escapeHtml(d.name) + '"><span class="k ol-s">' + (i + 1) + '</span><span class="lim ol-s" data-lim="' + id + '"></span><div class="pic"><img alt="" src="' + (PORTRAITS[id] || '') + '"></div><div class="cost ol-s money">$' + fmt(d.cost) + '</div></div>';
  }).join('');
}
function updateHotbar() {
  const cards = $('hotbar').querySelectorAll('.hcard[data-id]');
  cards.forEach((c) => {
    const id = c.getAttribute('data-id');
    const d = UNIT_DEFS[id];
    c.classList.toggle('poor', B.cash < d.cost);
    c.classList.toggle('sel', B.placing === id);
    let n = 0;
    for (const u of B.units) if (u.id === id) n++;
    const lim = c.querySelector('.lim');
    const txt = n + '/' + d.limit;
    if (lim.textContent !== txt) lim.textContent = txt;
  });
}

function renderUnitPanel(force) {
  const u = B.selected;
  if (!u) return;
  const d = u.def;
  const panel = $('unitPanel');
  panel.style.setProperty('--rc', RARITY[d.rarity].color);
  const img = $('upImg');
  if (img.getAttribute('src') !== PORTRAITS[u.id]) img.setAttribute('src', PORTRAITS[u.id] || '');
  $('upName').textContent = d.name;
  let stars = '';
  for (let i = 1; i < d.tiers.length; i++) stars += '<i class="' + (i <= u.tier ? 'on' : '') + '"></i>';
  $('upTier').innerHTML = stars + '<em>Ур. ' + u.lvl + '</em>';
  const next = d.tiers[u.tier + 1];
  const cur = u.stats;
  let nxt = null;
  if (next) {
    nxt = unitStats(u.id, u.tier + 1, u.lvl);
    if (nxt.dmg) nxt.dmg *= 1 + u.buff.dmg;
    if (nxt.range && d.attack !== 'support') nxt.range *= 1 + u.buff.range;
  }
  let html = '';
  for (const [k, label, f] of STAT_INFO) {
    if (cur[k] === undefined) continue;
    let diff = '';
    if (nxt && nxt[k] !== undefined && Math.abs(nxt[k] - cur[k]) > 1e-6) diff = '<i>→ ' + f(nxt[k]) + '</i>';
    html += '<div><span>' + label + '</span><b>' + f(cur[k]) + diff + '</b></div>';
  }
  if (d.attack === 'farm') html += '<div><span>Заработал</span><b>$' + fmt(u.earned) + '</b></div>';
  else if (d.attack !== 'support') {
    html += '<div><span>Нанёс урона</span><b>' + fmt(u.dmgDone) + '</b></div>';
    html += '<div><span>Уничтожил</span><b>' + u.kills + '</b></div>';
  }
  if (d.attack !== 'farm' && d.attack !== 'support') html += '<div><span>По воздуху</span><b style="color:' + (d.air ? 'var(--good)' : 'var(--bad)') + '">' + (d.air ? 'Да' : 'Нет') + '</b></div>';
  if (u.buff.dmg > 0) html += '<div><span>Усиление техника</span><b style="color:var(--good)">+' + Math.round(u.buff.dmg * 100) + '%</b></div>';
  if (u.stunT > 0) html += '<div><span>Состояние</span><b style="color:var(--bad)">Оглушён</b></div>';
  $('upStats').innerHTML = html;
  const ub = $('upUpgrade');
  if (next) {
    ub.textContent = 'Улучшить $' + fmt(next.cost);
    ub.disabled = B.cash < next.cost || B.ended;
  } else {
    ub.textContent = 'Максимум';
    ub.disabled = true;
  }
  $('upSell').textContent = 'Продать $' + fmt(Math.floor(u.spent * 0.6));
  const tr = $('upTargetRow');
  const canTarget = !(d.attack === 'farm' || d.attack === 'support' || d.attack === 'timestop');
  tr.classList.toggle('hidden', !canTarget);
  if (canTarget) $('upTarget').textContent = (TARGET_MODES.find((m) => m.id === u.mode) || TARGET_MODES[0]).name;
}

const _hudLast = {};
function setTxt(id, v) {
  if (_hudLast[id] !== v) {
    _hudLast[id] = v;
    $(id).textContent = v;
  }
}
function announce(a, b, dur, boss) {
  const el = $('announce');
  $('announce1').textContent = a;
  $('announce1').classList.toggle('bossc', !!boss);
  $('announce2').textContent = b || '';
  el.style.opacity = '1';
  el.classList.remove('show');
  void el.offsetWidth;
  el.classList.add('show');
  B.announceT = dur || 2;
}
function announceSmall(text) {
  toast(text, 'good');
}

function battleHud(dt, force) {
  if (force) Object.keys(_hudLast).forEach((k) => delete _hudLast[k]);
  setTxt('cashText', fmt(B.cash));
  const ratio = clamp(B.baseHp / B.baseMax, 0, 1);
  const bf = $('baseFill');
  bf.style.width = (ratio * 100).toFixed(1) + '%';
  const band = ratio > 0.5 ? 0 : ratio > 0.25 ? 1 : 2;
  if (_hudLast.band !== band) {
    _hudLast.band = band;
    bf.style.background = ['linear-gradient(180deg,#7cf08a,#22b24a)', 'linear-gradient(180deg,#ffe766,#f6ae12)', 'linear-gradient(180deg,#ff8a8a,#d92b2b)'][band];
  }
  setTxt('baseText', Math.ceil(B.baseHp) + ' / ' + B.baseMax);
  const fin = B.maxWave !== Infinity;
  let wt, ws, btn = '', showBtn = false;
  if (B.phase === 'prep') {
    wt = 'ПОДГОТОВКА';
    ws = 'Расставь юнитов у дороги';
    btn = 'Начать бой';
    showBtn = true;
  } else {
    wt = 'ВОЛНА ' + B.wave + (fin ? '/' + B.maxWave : '');
    let alive = 0;
    for (const e of B.enemies) if (e.alive) alive++;
    if (B.phase === 'break') {
      ws = 'Следующая через ' + Math.ceil(B.breakT);
      btn = 'Пропустить';
      showBtn = true;
    } else if (B.phase === 'ended') {
      ws = 'Бой окончен';
    } else {
      ws = 'Врагов: ' + (alive + B.queue.length);
      if (B.phase === 'fight' && !isFinalWave(B.wave)) {
        btn = 'Волна ' + (B.wave + 1) + ' сейчас';
        showBtn = true;
      }
    }
  }
  setTxt('waveText', wt);
  setTxt('waveSub', ws);
  const nb = $('nextWaveBtn');
  if (showBtn) {
    setTxt('nextWaveBtn', btn);
    nb.classList.remove('hidden');
  } else nb.classList.add('hidden');
  let alive2 = 0;
  for (const e of B.enemies) if (e.alive) alive2++;
  setTxt('stKills', String(B.stats.kills));
  setTxt('stField', String(alive2 + B.queue.length));
  setTxt('stUnits', String(B.units.length));
  const nextW = B.wave + 1;
  const showNext = !B.ended && (B.maxWave === Infinity || nextW <= B.maxWave);
  if (_hudLast.nw !== (showNext ? nextW : -1)) {
    _hudLast.nw = showNext ? nextW : -1;
    const box = $('nextWave');
    if (showNext) {
      const cnt = {};
      for (const q of makeWave(nextW, B.diff, isFinalWave(nextW), B.map.seed)) cnt[q.type] = (cnt[q.type] || 0) + 1;
      $('nextWaveList').innerHTML = Object.keys(cnt).slice(0, 5).map((t) => '<div class="nw-e" title="' + escapeHtml(ENEMY_DEFS[t].name) + '"><img alt="" src="' + (PORTRAITS['enemy_' + t] || PORTRAITS.toilet || '') + '"><b class="ol-s">×' + cnt[t] + '</b></div>').join('');
      box.classList.remove('hidden');
    } else box.classList.add('hidden');
  }
  let boss = null;
  for (const e of B.enemies) if (e.alive && e.def.boss && (!boss || e.maxHp > boss.maxHp)) boss = e;
  const bb = $('bossBar');
  if (boss) {
    bb.classList.remove('hidden');
    setTxt('bossName', boss.def.name);
    $('bossFill').style.width = ((boss.hp / boss.maxHp) * 100).toFixed(1) + '%';
  } else bb.classList.add('hidden');
  updateHotbar();
  if (B.announceT > 0) {
    B.announceT -= dt;
    if (B.announceT <= 0) $('announce').style.opacity = '0';
  }
  B.panelT -= dt;
  if (B.selected && B.panelT <= 0) {
    B.panelT = 0.25;
    renderUnitPanel(false);
  }
}

/* ---------- Главный шаг боя ---------- */
function battleStep(dt) {
  B.time += dt;
  wavesUpdate(dt);
  enemiesUpdate(dt);
  unitsUpdate(dt);
  projUpdate(dt);
}
function battleUpdate(rawDt) {
  if (!B.active) return;
  playerUpdate(rawDt);
  battleCamera(rawDt);
  B.sky.material.uniforms.time.value += rawDt;
  const run = !B.paused;
  if (run) {
    const dt = rawDt * B.speed;
    const n = Math.max(1, Math.ceil(dt / (1 / 30)));
    const h = dt / n;
    for (let i = 0; i < n; i++) battleStep(h);
    FX.update(dt);
  }
  for (const e of B.enemies) ER.write(e);
  ER.flush();
  ER.bars(B.enemies, B.camera);
  updateIndicators();
  if (B.world.flag) {
    const t = B.time;
    const g = B.world.flag.geometry.attributes.position;
    for (let i = 0; i < g.count; i++) {
      const x = g.getX(i);
      g.setZ(i, Math.sin(x * 2.2 - t * 5) * 0.12 * (x + 1.2));
    }
    g.needsUpdate = true;
  }
  battleHud(rawDt, false);
}

/* ---------- Отладка и автотесты ---------- */
function battleFastForward(seconds) {
  const step = 1 / 30;
  let t = 0;
  while (t < seconds && B.active && !B.ended) {
    battleStep(step);
    FX.add.clear();
    FX.alpha.clear();
    t += step;
  }
}
