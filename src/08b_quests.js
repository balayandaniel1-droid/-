/* =====================================================================
   24. ЗАДАНИЯ (день / неделя / месяц), КРИСТАЛЛЫ, УРОВЕНЬ, НАГРАДА ДНЯ
   ===================================================================== */
const QUEST_POOL = {
  day: [
    { id: 'kill', text: 'Уничтожь {n} туалетов', n: 300, r: { coins: 150 } },
    { id: 'win', text: 'Победи {n} раз на «Нормальном» или сложнее', n: 2, r: { gems: 20 } },
    { id: 'place', text: 'Поставь {n} юнитов', n: 25, r: { coins: 100 } },
    { id: 'earn', text: 'Заработай ${n} за бои', n: 5000, r: { coins: 300 } }
  ],
  week: [
    { id: 'kill', text: 'Уничтожь {n} туалетов', n: 3000, r: { coins: 1500 } },
    { id: 'win', text: 'Победи {n} раз на «Нормальном» или сложнее', n: 7, r: { gems: 60 } },
    { id: 'waves', text: 'Отбей {n} волн', n: 150, r: { coins: 2000 } },
    { id: 'boss', text: 'Победи {n} боссов', n: 5, r: { gems: 40 } }
  ],
  month: [
    { id: 'kill', text: 'Уничтожь {n} туалетов', n: 15000, r: { gems: 100 } },
    { id: 'win', text: 'Победи {n} раз на «Нормальном» или сложнее', n: 25, r: { coins: 6000 } },
    { id: 'nightmare', text: 'Пройди «Кошмар» {n} раза', n: 2, r: { gems: 150 } },
    { id: 'waves', text: 'Отбей {n} волн', n: 600, r: { coins: 5000 } }
  ]
};
const DAILY_REWARDS = [{ coins: 200 }, { coins: 300 }, { gems: 10 }, { coins: 500 }, { gems: 20 }, { coins: 800 }, { gems: 50 }];
function periodKey(kind) {
  const d = new Date();
  if (kind === 'day') return d.getFullYear() + '-' + (d.getMonth() + 1) + '-' + d.getDate();
  if (kind === 'month') return d.getFullYear() + '-' + (d.getMonth() + 1);
  const t = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  t.setDate(t.getDate() - ((t.getDay() + 6) % 7));
  return 'w' + t.getFullYear() + '-' + (t.getMonth() + 1) + '-' + t.getDate();
}
function periodLeft(kind) {
  const d = new Date();
  let end;
  if (kind === 'day') end = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1);
  else if (kind === 'month') end = new Date(d.getFullYear(), d.getMonth() + 1, 1);
  else { end = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1); end.setDate(end.getDate() + ((7 - end.getDay()) % 7) + 1); }
  const s = Math.max(0, Math.floor((end - d) / 1000));
  const dd = Math.floor(s / 86400), hh = Math.floor((s % 86400) / 3600), mm = Math.floor((s % 3600) / 60);
  return dd > 0 ? dd + 'д ' + hh + 'ч' : hh + 'ч ' + mm + 'м';
}
const QUESTS = {
  ensure() {
    const d = Save.data;
    if (!Number.isFinite(d.gems)) d.gems = 0;
    if (!Number.isFinite(d.xp)) d.xp = 0;
    if (!d.quests || typeof d.quests !== 'object') d.quests = {};
    if (!d.daily || typeof d.daily !== 'object') d.daily = { last: '', streak: 0 };
    for (const k of ['day', 'week', 'month']) {
      const key = periodKey(k);
      const q = d.quests[k];
      if (!q || q.key !== key || !Array.isArray(q.items)) d.quests[k] = { key, items: QUEST_POOL[k].map((t) => ({ id: t.id, p: 0, claimed: false })) };
    }
  },
  add(type, n) {
    if (!n) return;
    this.ensure();
    for (const k of ['day', 'week', 'month']) {
      for (const it of Save.data.quests[k].items) if (it.id === type && !it.claimed) it.p += n;
    }
  },
  onBattle(r) {
    this.add('kill', r.kills);
    this.add('waves', r.waves);
    this.add('place', r.placed);
    this.add('earn', Math.round(r.earned));
    this.add('boss', r.bosses);
    if (r.win && r.diff.id !== 'easy') this.add('win', 1);
    if (r.win && r.diff.id === 'nightmare') this.add('nightmare', 1);
    const xp = r.waves * 10 + (r.win ? 100 : 0);
    Save.data.xp += xp;
    return xp;
  },
  ready() {
    this.ensure();
    let n = 0;
    for (const k of ['day', 'week', 'month']) QUEST_POOL[k].forEach((t, i) => { const it = Save.data.quests[k].items[i]; if (!it.claimed && it.p >= t.n) n++; });
    return n;
  },
  claim(k, i) {
    const t = QUEST_POOL[k][i], it = Save.data.quests[k].items[i];
    if (!t || it.claimed || it.p < t.n) return;
    it.claimed = true;
    give(t.r);
    Save.data.xp += 50;
    Save.write();
  }
};
function give(r) {
  const d = Save.data;
  if (r.coins) d.coins += r.coins;
  if (r.gems) d.gems += r.gems;
  toast('Награда: ' + rewardText(r), 'good');
  Sound.coin && Sound.coin();
  UI.coins();
}
function rewardText(r) { return (r.coins ? '+' + fmt(r.coins) + ' монет ' : '') + (r.gems ? '+' + r.gems + ' 💎' : ''); }
function playerLevel(xp) {
  let lvl = 1, need = 150, left = xp;
  while (left >= need) { left -= need; lvl++; need = 150 + lvl * 50; }
  return { lvl, cur: left, need };
}

UI.openQuests = function (tab) {
  QUESTS.ensure();
  tab = tab || this.qtab || 'day';
  this.qtab = tab;
  const names = { day: 'ДЕНЬ', week: 'НЕДЕЛЯ', month: 'МЕСЯЦ' };
  const tabs = Object.keys(names).map((k) => '<button class="rb small ' + (k === tab ? 'yellow' : 'gray') + '" data-act="qtab" data-id="' + k + '">' + names[k] + '</button>').join('');
  const rows = QUEST_POOL[tab].map((t, i) => {
    const it = Save.data.quests[tab].items[i], done = it.p >= t.n, pct = Math.min(100, (it.p / t.n) * 100);
    const btn = it.claimed ? '<button class="rb small gray" disabled>ПОЛУЧЕНО</button>' : done ? '<button class="rb" data-act="qclaim" data-id="' + tab + ':' + i + '">ЗАБРАТЬ</button>' : '<button class="rb small gray" disabled>В ПРОЦЕССЕ</button>';
    return '<div class="quest' + (done && !it.claimed ? ' done' : '') + '"><div class="q-main"><b>' + t.text.replace('{n}', fmt(t.n)) + '</b><div class="hpbar q-bar"><div style="width:' + pct.toFixed(1) + '%"></div><b class="ol-s">' + fmt(Math.min(it.p, t.n)) + ' / ' + fmt(t.n) + '</b></div></div><div class="q-rew ol-s">' + rewardText(t.r) + '</div>' + btn + '</div>';
  }).join('');
  const html = '<div class="panel">' + this.head('Задания', 'orange') + '<div class="pb"><div class="q-tabs">' + tabs + '<span class="q-left">Обновление через ' + periodLeft(tab) + '</span></div>' + rows + '</div></div>';
  this.show(html, 'quests');
};
UI.openRewards = function () {
  QUESTS.ensure();
  const dl = Save.data.daily, today = periodKey('day');
  const can = dl.last !== today;
  const day = can ? dl.streak % 7 : (dl.streak - 1 + 7) % 7;
  const cells = DAILY_REWARDS.map((r, i) => '<div class="dr' + (i < day || (!can && i === day) ? ' got' : '') + (can && i === day ? ' now' : '') + '"><span class="ol-s">День ' + (i + 1) + '</span><b class="ol-s">' + rewardText(r) + '</b></div>').join('');
  const html = '<div class="panel narrow">' + this.head('Награды', 'purple') + '<div class="pb"><p class="desc">Заходи каждый день — награда растёт.</p><div class="daily">' + cells + '</div></div><div class="pf">' + (can ? '<button class="rb big" data-act="dclaim">ЗАБРАТЬ</button>' : '<button class="rb gray" disabled>Приходи завтра</button>') + '</div></div>';
  this.show(html, 'rewards');
};
function claimDaily() {
  const dl = Save.data.daily, today = periodKey('day');
  if (dl.last === today) return;
  const r = DAILY_REWARDS[dl.streak % 7];
  dl.streak++;
  dl.last = today;
  give(r);
  Save.write();
  UI.openRewards();
}
function refreshLobbyBadges() {
  QUESTS.ensure();
  const n = QUESTS.ready();
  const qb = $('qBadge');
  if (qb) { qb.textContent = n; qb.classList.toggle('hidden', !n); }
  const rb = $('rBadge');
  if (rb) rb.classList.toggle('hidden', Save.data.daily.last === periodKey('day'));
  const lv = playerLevel(Save.data.xp);
  const lt = $('lvlText');
  if (lt) lt.textContent = 'УР. ' + lv.lvl;
  const lf = $('lvlFill');
  if (lf) lf.style.width = ((lv.cur / lv.need) * 100).toFixed(1) + '%';
  const g = $('gemsText');
  if (g) g.textContent = fmt(Save.data.gems);
}
