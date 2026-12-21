/* =====================================================================
   22. ИНТЕРФЕЙС: окна отряда, магазина, режимов, настроек, итогов
   ===================================================================== */
const CLOSE_SVG = '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>';
const DIFF_COLOR = { easy: 'green', normal: 'blue', nightmare: 'red', endless: 'purple' };
const PRESET_TAG = { day: ['День', '#2f8cff'], sunset: ['Закат', '#ff8a3d'], night: ['Ночь', '#6a3df0'] };

function toast(msg, kind) {
  const box = $('toasts');
  while (box.children.length > 3) box.removeChild(box.firstChild);
  const el = document.createElement('div');
  el.className = 'toast' + (kind ? ' ' + kind : '');
  el.textContent = msg;
  box.appendChild(el);
  setTimeout(() => { if (el.parentNode) el.parentNode.removeChild(el); }, 2300);
}

function drawMapPreview(cv, map) {
  const w = cv.width, h = cv.height;
  const g = cv.getContext('2d');
  const S = 132;
  const k = w / S;
  const X = (x) => w / 2 + x * k, Z = (z) => h / 2 + z * k;
  const base = { canyon: '#c99256', avenue: '#b9b4a9', port: '#a9a59c', plant: '#5c5c5e' }[map.id];
  g.fillStyle = base;
  g.fillRect(0, 0, w, h);
  for (const zn of map.zones) {
    g.fillStyle = zn.kind === 'grass' ? '#5fa046' : zn.kind === 'lot' ? '#55575c' : zn.kind === 'dirt' ? '#7a6a55' : zn.kind === 'plaza' ? '#d6ccbb' : 'rgba(255,255,255,0.12)';
    g.fillRect(X(zn.x - zn.w / 2), Z(zn.z - zn.d / 2), zn.w * k, zn.d * k);
  }
  if (map.water) {
    g.fillStyle = '#2e7fc4';
    g.fillRect(0, Z(map.water), w, h);
  }
  g.lineJoin = 'miter';
  g.lineCap = 'butt';
  const line = (width, col) => {
    g.beginPath();
    map.path.forEach((p, i) => (i ? g.lineTo(X(p[0]), Z(p[1])) : g.moveTo(X(p[0]), Z(p[1]))));
    g.lineWidth = width;
    g.strokeStyle = col;
    g.stroke();
  };
  line(ROAD_W * k + 6, '#16203a');
  line(ROAD_W * k, '#3a3c42');
  g.setLineDash([5, 5]);
  line(2, '#ffd23f');
  g.setLineDash([]);
  const s = map.path[0], e = map.path[map.path.length - 1];
  const dot = (x, y, col) => {
    g.fillStyle = col;
    g.strokeStyle = '#16203a';
    g.lineWidth = 3;
    g.beginPath();
    g.arc(clamp(x, 10, w - 10), clamp(y, 10, h - 10), 9, 0, Math.PI * 2);
    g.fill();
    g.stroke();
  };
  dot(X(s[0]), Z(s[1]), '#e23636');
  dot(X(e[0]), Z(e[1]), '#22b24a');
}

const UI = {
  open: null,
  sel: null,
  modeSel: { map: 'canyon', diff: 'easy' },
  modalOpen() {
    return !!this.open;
  },
  show(html, id) {
    const m = $('modal');
    m.innerHTML = html;
    m.classList.remove('hidden');
    this.open = id;
  },
  close() {
    const wasPause = this.open === 'pause' || this.open === 'settings-battle';
    $('modal').classList.add('hidden');
    $('modal').innerHTML = '';
    this.open = null;
    if (wasPause && B.active && !B.ended) B.paused = false;
  },
  coins() {
    $('coinsText').textContent = fmt(Save.data.coins);
    refreshLobbyBadges();
  },
  head(title, color, closeAct) {
    return '<div class="ph ' + (color || '') + '"><h2>' + title + '</h2><div class="ph-right"><div class="pill ol-s"><span class="coin"></span><b>' + fmt(Save.data.coins) + '</b></div><button class="close" data-act="' + (closeAct || 'close') + '" aria-label="Закрыть">' + CLOSE_SVG + '</button></div></div>';
  },

  /* ---------- Бой: выбор карты ---------- */
  openBattles() {
    const html = '<div class="panel">' + this.head('Бой', 'red') + '<div class="pb"><div class="maps">' + MAP_ORDER.map((id) => {
      const m = MAPS[id];
      const best = DIFFS_ORDER.map((d) => Save.data.best[id + ':' + d]).filter(Boolean);
      const bw = best.length ? Math.max(...best.map((b) => b.wave)) : 0;
      const tag = PRESET_TAG[m.preset];
      return '<div class="mapcard" data-act="mode" data-map="' + id + '"><canvas width="320" height="200" data-prev="' + id + '"></canvas><div class="mc-b"><h4>' + m.name + '</h4><p>' + m.desc + '</p><span class="tag" style="background:' + tag[1] + '">' + tag[0] + '</span>' + (bw ? ' <span class="tag" style="background:#22b24a">Рекорд: волна ' + bw + '</span>' : '') + '</div></div>';
    }).join('') + '</div></div></div>';
    this.show(html, 'battles');
    $('modal').querySelectorAll('canvas[data-prev]').forEach((c) => drawMapPreview(c, MAPS[c.getAttribute('data-prev')]));
  },
  openMode(mapId) {
    this.modeSel.map = mapId;
    const m = MAPS[mapId];
    const dsel = this.modeSel.diff;
    const lo = Save.data.loadout;
    const diffs = DIFFS_ORDER.map((id) => {
      const d = DIFFS[id];
      const best = Save.data.best[mapId + ':' + id];
      const rew = d.waves === Infinity ? '+' + Math.round(d.coinMult * 40) + '/волна' : 'до ' + fmt(matchCoins(d.waves, d.waves * 60, d, true));
      return '<div class="diff ' + DIFF_COLOR[id] + (id === dsel ? ' sel' : '') + '" data-act="diff" data-diff="' + id + '"><div><h4>' + d.name + '</h4><p>' + d.desc + '</p>' + (best ? '<div class="best-line">' + (best.win ? '✔ Пройдено' : 'Рекорд') + ': волна ' + best.wave + '</div>' : '') + '</div><div class="rew"><span class="coin"></span>' + rew + '</div></div>';
    }).join('');
    const squad = lo.map((id) => (id ? '<img alt="" src="' + (PORTRAITS[id] || '') + '" title="' + escapeHtml(UNIT_DEFS[id].name) + '">' : '<span class="empty"></span>')).join('');
    const html = '<div class="panel">' + this.head(m.name, 'red') + '<div class="pb"><div class="split"><div><div class="st">Сложность</div><div class="diffs">' + diffs + '</div></div><div class="detail"><canvas class="mapprev" width="400" height="250" id="modePrev" style="border:3px solid var(--ink);border-radius:12px"></canvas><div class="st" style="margin-top:12px">Твой отряд</div><div class="squad-mini">' + squad + '</div></div></div></div><div class="pf"><button class="rb blue" data-act="squad">Отряд</button><button class="rb big" data-act="start">В БОЙ!</button></div></div>';
    this.show(html, 'mode');
    drawMapPreview($('modePrev'), m);
  },

  /* ---------- Отряд ---------- */
  openSquad(selId) {
    const d = Save.data;
    if (selId) this.sel = selId;
    if (!this.sel || !UNIT_DEFS[this.sel]) this.sel = d.loadout.find((x) => x) || 'cameraman';
    const slots = d.loadout.map((id, i) => {
      if (!id) return '<div class="slot" data-act="slot" data-i="' + i + '"><span class="sk ol-s">' + (i + 1) + '</span>Пусто</div>';
      const u = UNIT_DEFS[id];
      return '<div class="slot filled" data-act="slot" data-i="' + i + '" style="--rc:' + RARITY[u.rarity].color + '"><span class="sk ol-s">' + (i + 1) + '</span><img alt="" src="' + (PORTRAITS[id] || '') + '"><div class="snm ol-s">' + u.name + '</div></div>';
    }).join('');
    const ids = Object.keys(UNIT_DEFS).sort((a, b) => {
      const oa = d.units[a] ? 0 : 1, ob = d.units[b] ? 0 : 1;
      if (oa !== ob) return oa - ob;
      return RARITY_ORDER.indexOf(UNIT_DEFS[a].rarity) - RARITY_ORDER.indexOf(UNIT_DEFS[b].rarity);
    });
    const grid = ids.map((id) => {
      const u = UNIT_DEFS[id];
      const own = d.units[id];
      const inSquad = d.loadout.indexOf(id) >= 0;
      return '<div class="ucard' + (own ? '' : ' locked') + (id === this.sel ? ' sel' : '') + '" data-act="pick" data-id="' + id + '" style="--rc:' + RARITY[u.rarity].color + '">' + (inSquad ? '<span class="badge">В отряде</span>' : '') + (own ? '<span class="lvlb ol-s">Ур. ' + own.lvl + '</span>' : '') + '<div class="pic"><img alt="" src="' + (PORTRAITS[id] || '') + '"></div><div class="nm">' + u.name + '</div><div class="meta"><span>' + u.role + '</span><span class="ol-s money">$' + fmt(u.cost) + '</span></div></div>';
    }).join('');
    const html = '<div class="panel">' + this.head('Отряд', 'blue') + '<div class="pb"><div class="st">В бой берёшь 5 юнитов</div><div class="slots">' + slots + '</div><div class="split"><div><div class="st">Все юниты</div><div class="ugrid">' + grid + '</div></div><div class="detail">' + this.detailHtml(this.sel) + '</div></div></div></div>';
    this.show(html, 'squad');
  },
  detailHtml(id) {
    const d = Save.data;
    const u = UNIT_DEFS[id];
    const own = d.units[id];
    const lvl = own ? own.lvl : 1;
    const s = unitStats(id, 0, lvl);
    const sn = own && lvl < MAX_LVL ? unitStats(id, 0, lvl + 1) : null;
    let stats = '<div><span>Цена в бою</span><b class="ol-s money">$' + fmt(u.cost) + '</b></div><div><span>Сколько можно</span><b>' + u.limit + '</b></div>';
    for (const [k, label, f] of STAT_INFO) {
      if (s[k] === undefined) continue;
      const diff = sn && Math.abs(sn[k] - s[k]) > 1e-6 ? ' <span style="color:var(--good)">→ ' + f(sn[k]) + '</span>' : '';
      stats += '<div><span>' + label + '</span><b>' + f(s[k]) + diff + '</b></div>';
    }
    if (u.attack !== 'farm' && u.attack !== 'support') stats += '<div><span>По воздуху</span><b style="color:' + (u.air ? 'var(--good)' : 'var(--bad)') + '">' + (u.air ? 'Да' : 'Нет') + '</b></div>';
    let pips = '';
    for (let i = 1; i <= MAX_LVL; i++) pips += '<span class="pip' + (i <= lvl && own ? ' on' : '') + '"></span>';
    let actions = '';
    if (own) {
      const inSquad = d.loadout.indexOf(id) >= 0;
      actions += '<button class="rb ' + (inSquad ? 'gray' : 'green') + '" data-act="' + (inSquad ? 'unequip' : 'equip') + '" data-id="' + id + '">' + (inSquad ? 'Убрать' : 'В отряд') + '</button>';
      if (lvl < MAX_LVL) {
        const c = lvlCost(id, lvl);
        actions += '<button class="rb yellow" data-act="lvl" data-id="' + id + '"' + (d.coins < c ? ' disabled' : '') + '>Прокачать <span class="coin"></span>' + fmt(c) + '</button>';
      } else actions += '<button class="rb gray" disabled>Макс. уровень</button>';
    } else if (u.price > 0) {
      actions += '<button class="rb" data-act="buy" data-id="' + id + '"' + (d.coins < u.price ? ' disabled' : '') + '>Купить <span class="coin"></span>' + fmt(u.price) + '</button>';
    }
    return '<div class="big" style="--rc:' + RARITY[u.rarity].color + '"><img alt="" src="' + (PORTRAITS[id] || '') + '"></div><h3>' + u.name + '</h3><span class="rar" style="--rc:' + RARITY[u.rarity].color + '">' + RARITY[u.rarity].name + '</span><p class="desc">' + u.desc + '</p>' + (own ? '<div class="lvl">Уровень ' + lvl + ' <span class="pips">' + pips + '</span></div>' : '<div class="lvl" style="color:var(--muted)">Нет в коллекции. Купи в магазине или выбей из ящика.</div>') + '<div class="stats">' + stats + '</div><div class="row">' + actions + '</div>';
  },

  /* ---------- Магазин ---------- */
  openShop() {
    const d = Save.data;
    const crateCol = { supply: '#2f8cff', titan: '#ff3f6c' };
    const crates = Object.keys(CRATES).map((id) => {
      const c = CRATES[id];
      const odds = RARITY_ORDER.filter((r) => c.odds[r]).map((r) => '<span><i style="background:' + RARITY[r].color + '"></i>' + RARITY[r].name + ' ' + c.odds[r] + '%</span>').join('');
      return '<div class="crate"><div class="cimg" style="--rc:' + crateCol[id] + '"><img alt="" src="' + (PORTRAITS['crate_' + id] || '') + '"></div><div><h4>' + c.name + '</h4><p class="desc" style="margin:0 0 8px">' + c.desc + '</p><div class="odds">' + odds + '</div><button class="rb" data-act="crate" data-id="' + id + '"' + (d.coins < c.price ? ' disabled' : '') + '>Открыть <span class="coin"></span>' + fmt(c.price) + '</button></div></div>';
    }).join('');
    const list = Object.keys(UNIT_DEFS).filter((id) => UNIT_DEFS[id].price > 0).sort((a, b) => UNIT_DEFS[a].price - UNIT_DEFS[b].price).map((id) => {
      const u = UNIT_DEFS[id];
      const own = d.units[id];
      return '<div class="ucard" data-act="info" data-id="' + id + '" style="--rc:' + RARITY[u.rarity].color + '">' + (own ? '<span class="lvlb ol-s">Ур. ' + own.lvl + '</span>' : '') + '<div class="pic"><img alt="" src="' + (PORTRAITS[id] || '') + '"></div><div class="nm">' + u.name + '</div><div class="meta">' + (own ? '<span class="owned">Уже есть</span>' : '<button class="rb small" data-act="buy" data-id="' + id + '"' + (d.coins < u.price ? ' disabled' : '') + '><span class="coin"></span>' + fmt(u.price) + '</button>') + '</div></div>';
    }).join('');
    const html = '<div class="panel">' + this.head('Магазин', 'green') + '<div class="pb"><div class="st">Ящики</div><div class="crates">' + crates + '</div><div class="st">Юниты</div><div class="shop-list">' + list + '</div></div></div>';
    this.show(html, 'shop');
  },
  openCrate(id) {
    const c = CRATES[id];
    const d = Save.data;
    if (d.coins < c.price) return;
    d.coins -= c.price;
    const uid = rollCrate(id);
    const u = UNIT_DEFS[uid];
    let note;
    if (!d.units[uid]) {
      d.units[uid] = { lvl: 1 };
      note = 'Новый юнит!';
      const empty = d.loadout.indexOf(null);
      if (empty >= 0) {
        d.loadout[empty] = uid;
        note += ' Уже в отряде.';
      }
    } else if (d.units[uid].lvl < MAX_LVL) {
      d.units[uid].lvl++;
      note = 'Повтор! Уровень ' + d.units[uid].lvl;
    } else {
      const refund = RARITY[u.rarity].dupe;
      d.coins += refund;
      note = 'Уровень уже максимальный: +' + fmt(refund) + ' монет';
    }
    Save.write();
    this.coins();
    refreshLobbyDisplay();
    Sound.crate(RARITY_ORDER.indexOf(u.rarity));
    const r = $('reveal');
    r.innerHTML = '<div class="reveal-card" style="--rc:' + RARITY[u.rarity].color + '"><span class="rar" style="--rc:' + RARITY[u.rarity].color + '">' + RARITY[u.rarity].name + '</span><img alt="" src="' + (PORTRAITS[uid] || '') + '"><h3 class="ol">' + u.name + '</h3><p>' + note + '</p><button class="rb big" data-act="revealOk">Круто!</button></div>';
    r.classList.remove('hidden');
    this.openShop();
  },

  /* ---------- Настройки ---------- */
  openSettings(fromBattle) {
    const s = Save.data.settings;
    const seg = Object.keys(QUALITY).map((k) => '<button class="rb small ' + (s.quality === k ? '' : 'gray') + '" data-act="quality" data-q="' + k + '">' + QUALITY[k].name + '</button>').join('');
    const html = '<div class="panel narrow">' + this.head('Опции', 'purple', fromBattle ? 'pause' : 'close') + '<div class="pb">' +
      '<div class="setrow"><b>Графика</b><div class="seg">' + seg + '</div></div>' +
      '<div class="setrow"><b>Звук</b><input type="range" min="0" max="100" value="' + Math.round(s.volume * 100) + '" id="volRange" aria-label="Громкость"></div>' +
      '<div class="setrow"><b>Музыка</b><input type="range" min="0" max="100" value="' + Math.round(s.music * 100) + '" id="musRange" aria-label="Музыка"></div>' +
      '<div class="setrow"><b>FPS</b><div class="seg"><button class="rb small ' + (s.fps ? '' : 'gray') + '" data-act="fps" data-v="1">Вкл</button><button class="rb small ' + (!s.fps ? '' : 'gray') + '" data-act="fps" data-v="0">Выкл</button></div></div>' +
      '<div class="setrow" style="display:block"><b>Управление</b><p class="desc" style="margin:6px 0 0">Штаб: WASD — ходить, Shift — бег, Пробел — прыжок, E — открыть.<br>Бой: 1–5 — выбрать юнита, клик — поставить, тяни мышью — двигать камеру, ПКМ — крутить, колесо — зум, U — улучшить, X — продать, T — цель, Пробел — волна, F — скорость, Esc — пауза.</p></div>' +
      (fromBattle ? '' : '<div class="setrow"><b>Сбросить прогресс</b><button class="rb red small" data-act="reset1">Сбросить</button></div>') +
      (Save.ok ? '' : '<p class="desc" style="color:var(--bad)">Браузер не даёт сохранять прогресс.</p>') +
      '</div></div>';
    this.show(html, fromBattle ? 'settings-battle' : 'settings');
    const vr = $('volRange');
    vr.addEventListener('input', () => {
      Save.data.settings.volume = vr.value / 100;
      Sound.setVolume(Save.data.settings.volume);
      Save.write();
    });
    const mr = $('musRange');
    mr.addEventListener('input', () => {
      Save.data.settings.music = mr.value / 100;
      Music.setVolume(Save.data.settings.music);
      Save.write();
    });
  },

  /* ---------- Пауза и итоги ---------- */
  togglePause() {
    if (!B.active || B.ended) return;
    if (this.open === 'pause' || this.open === 'settings-battle') {
      this.close();
      return;
    }
    B.paused = true;
    cancelPlacing();
    const html = '<div class="panel narrow" id="pauseMenu">' + this.head('Пауза', 'blue') + '<div class="pb"><button class="rb big" data-act="close">Продолжить</button><button class="rb blue" data-act="bsettings">Опции</button><button class="rb red" data-act="surrender">Сдаться и выйти</button></div></div>';
    this.show(html, 'pause');
  },
  showResults(r) {
    const st = r.win ? (r.base > 0.9 ? 3 : r.base > 0.5 ? 2 : 1) : 0;
    const stars = '<div class="res-stars">' + [0, 1, 2].map((i) => '<i class="' + (i < st ? 'on' : '') + (i === 1 ? ' mid' : '') + '"></i>').join('') + '</div>';
    const head = '<div class="ph ' + (r.win ? 'green' : 'red') + '"><h2>' + (r.win ? 'ПОБЕДА!' : 'ШТАБ ПАЛ') + '</h2></div>' + stars;
    const html = '<div class="panel narrow">' + head + '<div class="pb">' +
      '<div class="res-stats"><div><b>' + r.waves + (r.maxWave !== Infinity ? '/' + r.maxWave : '') + '</b><span>Волны</span></div><div><b>' + fmt(r.kills) + '</b><span>Убито</span></div><div><b>' + r.leaks + '</b><span>Прорвались</span></div><div><b class="ol-s money">$' + fmt(r.earned) + '</b><span>Заработал</span></div></div>' +
      '<div class="reward ol"><span class="coin"></span>+' + fmt(r.coins) + (r.gems ? ' <span style="font-size:.8em">💎+' + r.gems + '</span>' : '') + ' <span style="font-size:.6em;color:#7cd3ff">+' + (r.xp || 0) + ' опыта</span></div><div class="reward-note">' + (r.isBest ? 'Новый рекорд!' : 'Монеты для магазина') + '</div></div>' +
      '<div class="pf"><button class="rb blue" data-act="retry">Ещё раз</button><button class="rb big" data-act="tolobby">В штаб</button></div></div>';
    this.show(html, 'results');
  }
};
const DIFFS_ORDER = ['easy', 'normal', 'nightmare', 'endless'];

function onModalClick(e) {
  const t = e.target.closest('[data-act]');
  if (!t) {
    if (e.target.id === 'modal' && UI.open !== 'results' && UI.open !== 'pause') UI.close();
    return;
  }
  if (t.disabled) return;
  const act = t.getAttribute('data-act');
  const id = t.getAttribute('data-id');
  const d = Save.data;
  Sound.click();
  switch (act) {
    case 'qtab': UI.openQuests(id); return;
    case 'qclaim': { const [k, i] = id.split(':'); QUESTS.claim(k, Number(i)); UI.openQuests(k); return; }
    case 'dclaim': claimDaily(); return;
    case 'close':
      UI.close();
      break;
    case 'mode':
      UI.openMode(t.getAttribute('data-map'));
      break;
    case 'diff':
      UI.modeSel.diff = t.getAttribute('data-diff');
      UI.openMode(UI.modeSel.map);
      break;
    case 'squad':
      UI.openSquad();
      break;
    case 'start':
      if (!d.loadout.some((x) => x)) {
        toast('Добавь в отряд хотя бы одного юнита', 'bad');
        return;
      }
      UI.close();
      goBattle(UI.modeSel.map, UI.modeSel.diff);
      break;
    case 'pick':
    case 'info':
      UI.sel = id;
      UI.openSquad(id);
      break;
    case 'slot': {
      const i = Number(t.getAttribute('data-i'));
      if (d.loadout[i]) {
        UI.sel = d.loadout[i];
        if (d.loadout.filter((x) => x).length > 1) {
          d.loadout[i] = null;
          Save.write();
          refreshLobbyDisplay();
        } else toast('Хотя бы один юнит должен остаться', 'bad');
      }
      UI.openSquad();
      break;
    }
    case 'equip': {
      const i = d.loadout.indexOf(null);
      if (i < 0) {
        toast('Отряд полный. Нажми на слот, чтобы освободить', 'bad');
        return;
      }
      d.loadout[i] = id;
      Save.write();
      refreshLobbyDisplay();
      UI.openSquad(id);
      break;
    }
    case 'unequip': {
      if (d.loadout.filter((x) => x).length <= 1) {
        toast('Хотя бы один юнит должен остаться', 'bad');
        return;
      }
      const i = d.loadout.indexOf(id);
      if (i >= 0) d.loadout[i] = null;
      Save.write();
      refreshLobbyDisplay();
      UI.openSquad(id);
      break;
    }
    case 'lvl': {
      const own = d.units[id];
      if (!own || own.lvl >= MAX_LVL) return;
      const c = lvlCost(id, own.lvl);
      if (d.coins < c) {
        Sound.error();
        return;
      }
      d.coins -= c;
      own.lvl++;
      Save.write();
      UI.coins();
      Sound.upgrade();
      toast(UNIT_DEFS[id].name + ': уровень ' + own.lvl + '!', 'good');
      UI.openSquad(id);
      break;
    }
    case 'buy': {
      const u = UNIT_DEFS[id];
      if (d.units[id] || d.coins < u.price) return;
      d.coins -= u.price;
      d.units[id] = { lvl: 1 };
      const i = d.loadout.indexOf(null);
      if (i >= 0) d.loadout[i] = id;
      Save.write();
      UI.coins();
      refreshLobbyDisplay();
      Sound.upgrade();
      toast(u.name + (i >= 0 ? ' в отряде!' : ' получен!'), 'good');
      if (UI.open === 'shop') UI.openShop();
      else UI.openSquad(id);
      break;
    }
    case 'crate':
      UI.openCrate(id);
      break;
    case 'quality': {
      d.settings.quality = t.getAttribute('data-q');
      Save.write();
      applyQuality(d.settings.quality, [L.scene, B.scene]);
      FX.resize();
      UI.openSettings(UI.open === 'settings-battle');
      break;
    }
    case 'fps':
      d.settings.fps = t.getAttribute('data-v') === '1';
      Save.write();
      $('fps').classList.toggle('hidden', !d.settings.fps);
      UI.openSettings(UI.open === 'settings-battle');
      break;
    case 'reset1':
      t.outerHTML = '<button class="rb red small" data-act="reset2">Точно?</button>';
      break;
    case 'reset2':
      Save.reset();
      applyVolume();
      UI.coins();
      refreshLobbyDisplay();
      toast('Прогресс сброшен', 'good');
      UI.close();
      break;
    case 'pause':
      UI.open = null;
      UI.togglePause();
      break;
    case 'bsettings':
      UI.openSettings(true);
      break;
    case 'surrender':
      UI.close();
      B.paused = false;
      finishBattle(false);
      break;
    case 'retry': {
      const m = B.map.id, df = B.diff.id;
      UI.close();
      goBattle(m, df);
      break;
    }
    case 'tolobby':
      UI.close();
      goLobby();
      break;
    default:
      break;
  }
}

function applyVolume() {
  Sound.setVolume(Save.data.settings.volume);
  Music.setVolume(Save.data.settings.music);
}

function setupUI() {
  $('modal').addEventListener('click', onModalClick);
  $('reveal').addEventListener('click', (e) => {
    if (e.target.closest('[data-act="revealOk"]') || e.target.id === 'reveal') {
      $('reveal').classList.add('hidden');
      $('reveal').innerHTML = '';
    }
  });
  document.querySelectorAll('.tile[data-open]').forEach((b) => {
    b.addEventListener('click', () => {
      Sound.click();
      const w = b.getAttribute('data-open');
      if (w === 'battles') UI.openBattles();
      else if (w === 'squad') UI.openSquad();
      else if (w === 'shop') UI.openShop();
      else if (w === 'quests') UI.openQuests();
      else if (w === 'rewards') UI.openRewards();
      else UI.openSettings(false);
    });
  });
  if (PORTRAITS.cameraman) $('tileSquad').src = PORTRAITS.cameraman;
  if (PORTRAITS.crate_supply) $('tileShop').src = PORTRAITS.crate_supply;
  $('nextWaveBtn').addEventListener('click', () => { Sound.click(); nextWaveNow(); });
  $('speedBtn').addEventListener('click', () => cycleSpeed());
  $('autoBtn').addEventListener('click', () => toggleAuto());
  $('viewBtn').addEventListener('click', () => toggleCamMode());
  $('pauseBtn').addEventListener('click', () => { Sound.click(); UI.togglePause(); });
  $('hotbar').addEventListener('click', (e) => {
    const c = e.target.closest('.hcard[data-id]');
    if (!c) return;
    const id = c.getAttribute('data-id');
    if (B.placing === id) cancelPlacing();
    else startPlacing(id);
  });
  $('upUpgrade').addEventListener('click', () => { if (B.selected) upgradeUnit(B.selected); });
  $('upSell').addEventListener('click', () => { if (B.selected) sellUnit(B.selected); });
  $('upTarget').addEventListener('click', () => { if (B.selected) cycleTarget(B.selected); });
  $('upClose').addEventListener('click', () => deselectUnit());
}
