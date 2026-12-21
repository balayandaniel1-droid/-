/* =====================================================================
   23. ГЛАВНЫЙ ЦИКЛ, ПЕРЕХОДЫ, ВВОД
   ===================================================================== */
let STATE = 'boot';
const clock = { last: performance.now(), fpsT: 0, frames: 0 };
let transitioning = false;
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

function setBootProgress(p, text) {
  $('bootBar').style.width = Math.round(p * 100) + '%';
  if (text) $('bootStatus').textContent = text;
}

async function fadeTo(fn) {
  if (transitioning) return;
  transitioning = true;
  $('fade').classList.add('on');
  await wait(380);
  try {
    fn();
  } catch (err) {
    console.error(err);
    toast('Ошибка: ' + (err && err.message ? err.message : err), 'bad');
  }
  await nextFrame();
  await nextFrame();
  $('fade').classList.remove('on');
  transitioning = false;
}

function showLobbyHud() {
  $('lobbyHud').classList.remove('hidden');
  $('joy').classList.toggle('hidden', !isTouch);
  $('joy').classList.remove('inb');
  $('jumpBtn').classList.toggle('hidden', !isTouch);
  UI.coins();
}

function goBattle(mapId, diffId) {
  fadeTo(() => {
    if (B.active) exitBattle();
    L.active = false;
    $('lobbyHud').classList.add('hidden');
    $('prompt').classList.add('hidden');
    startBattle(mapId, diffId);
    Music.play('battle');
    STATE = 'battle';
    $('battleHud').classList.remove('hidden');
    $('joy').classList.toggle('hidden', !isTouch);
    $('joy').classList.add('inb');
    onResize();
  });
}

function goLobby() {
  fadeTo(() => {
    exitBattle();
    $('battleHud').classList.add('hidden');
    $('bossBar').classList.add('hidden');
    STATE = 'lobby';
    L.active = true;
    renderer.toneMappingExposure = PRESETS.canyon.exposure;
    showLobbyHud();
    refreshLobbyDisplay();
    Music.play('lobby');
    onResize();
  });
}

function onResize() {
  const w = window.innerWidth, h = window.innerHeight;
  renderer.setSize(w, h);
  B.camera.aspect = w / h;
  B.camera.updateProjectionMatrix();
  L.camera.aspect = w / h;
  L.camera.updateProjectionMatrix();
  FX.resize();
}

function setupInput() {
  const cv = renderer.domElement;
  cv.addEventListener('pointerdown', (e) => {
    cv.focus();
    if (UI.modalOpen() || transitioning) return;
    if (STATE === 'battle') battlePointerDown(e);
    else if (STATE === 'lobby' && !L.cinematic) lobbyPointerDown(e);
    try { cv.setPointerCapture(e.pointerId); } catch (_) { /* не важно */ }
  });
  cv.addEventListener('pointermove', (e) => {
    if (STATE === 'battle') battlePointerMove(e);
    else if (STATE === 'lobby') lobbyPointerMove(e);
  });
  const up = (e) => {
    if (STATE === 'battle') battlePointerUp(e);
    else if (STATE === 'lobby') lobbyPointerUp(e);
  };
  cv.addEventListener('pointerup', up);
  cv.addEventListener('pointercancel', up);
  cv.addEventListener('wheel', (e) => {
    e.preventDefault();
    if (UI.modalOpen()) return;
    if (STATE === 'battle') battleWheel(e);
    else if (STATE === 'lobby') lobbyWheel(e);
  }, { passive: false });
  cv.addEventListener('contextmenu', (e) => e.preventDefault());
  window.addEventListener('keydown', (e) => {
    if (e.target && e.target.tagName === 'INPUT') return;
    if (STATE === 'battle') {
      if (UI.modalOpen()) {
        if (e.code === 'Escape' && (UI.open === 'pause' || UI.open === 'settings-battle')) UI.close();
        return;
      }
      if (e.code === 'Space' || e.code.indexOf('Arrow') === 0) e.preventDefault();
      battleKey(e, true);
    } else if (STATE === 'lobby' && !L.cinematic) {
      if (e.code === 'Escape' && UI.modalOpen()) {
        UI.close();
        return;
      }
      if (UI.modalOpen()) return;
      if (e.code === 'Space' || e.code.indexOf('Arrow') === 0) e.preventDefault();
      L.input.keys[e.code] = true;
      if (e.repeat) return;
      if (e.code === 'KeyE' || e.code === 'Enter') lobbyInteract();
      else if (e.code === 'KeyQ') UI.openSquad();
      else if (e.code === 'KeyB') UI.openShop();
      else if (e.code === 'KeyM') UI.openBattles();
    }
  });
  window.addEventListener('keyup', (e) => {
    if (STATE === 'battle') battleKey(e, false);
    L.input.keys[e.code] = false;
  });
  window.addEventListener('blur', () => {
    L.input.keys = {};
    B.input.keys = {};
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden && STATE === 'battle' && B.active && !B.ended && !UI.modalOpen()) UI.togglePause();
    if (Sound.ctx) {
      if (document.hidden) Sound.ctx.suspend();
      else Sound.ctx.resume();
    }
  });
  window.addEventListener('resize', onResize);
}

function loop(now) {
  requestAnimationFrame(loop);
  let dt = (now - clock.last) / 1000;
  clock.last = now;
  if (!(dt > 0)) dt = 0.016;
  dt = Math.min(dt, 0.1);
  if (STATE === 'battle' && B.active) {
    battleUpdate(dt);
    renderer.render(B.scene, B.camera);
  } else if (L.scene) {
    lobbyUpdate(dt);
    renderer.render(L.scene, L.camera);
  }
  clock.frames++;
  clock.fpsT += dt;
  if (clock.fpsT >= 0.5) {
    if (Save.data && Save.data.settings.fps) $('fps').textContent = Math.round(clock.frames / clock.fpsT) + ' FPS · ' + renderer.info.render.calls + ' DC';
    clock.frames = 0;
    clock.fpsT = 0;
  }
}

async function boot() {
  Save.load();
  applyQuality(Save.data.settings.quality, []);
  applyVolume();
  $('fps').classList.toggle('hidden', !Save.data.settings.fps);
  setBootProgress(0.05, 'Загрузка…');
  try {
    await Promise.race([Promise.all([document.fonts.load('900 40px GameFont'), document.fonts.load('700 20px GameFont')]), wait(1500)]);
  } catch (e) { /* без шрифта тоже работает */ }
  await nextFrame();
  initTextures();
  FX.init();
  setBootProgress(0.15, 'Собираем туалеты…');
  await nextFrame();
  ER.init();
  initBattleSystems();
  setBootProgress(0.3, 'Готовим агентов…');
  await nextFrame();
  await makePortraits((p) => setBootProgress(0.3 + p * 0.45, 'Готовим агентов…'));
  setBootProgress(0.8, 'Строим штаб…');
  await nextFrame();
  buildPlaza();
  setupUI();
  setupJoystick();
  setupInput();
  L.active = true;
  L.cinematic = true;
  STATE = 'lobby';
  renderer.toneMappingExposure = PRESETS.canyon.exposure;
  onResize();
  setBootProgress(1, 'Готово!');
  $('bootLoad').classList.add('hidden');
  const btn = $('bootBtn');
  btn.classList.remove('hidden');
  btn.addEventListener('click', () => {
    Sound.init();
    applyVolume();
    Sound.portal();
    $('boot').classList.add('hidden');
    L.cinematic = false;
    showLobbyHud();
    Music.play('lobby');
    setTimeout(() => toast(isTouch ? 'Джойстик — ходить, подойди к воротам и нажми «Тап»' : 'WASD — ходить, подойди к воротам и нажми E'), 900);
  });
  requestAnimationFrame((t) => {
    clock.last = t;
    loop(t);
  });
}

window.__td = {
  Save, B, L, UI, ER, FX, renderer,
  state: () => STATE,
  goBattle, goLobby, startBattle, exitBattle,
  placeUnit: (id, x, z) => placeUnit(id, x, z),
  placeCheck, upgradeUnit, sellUnit, nextWaveNow, spawnEnemy,
  ff: battleFastForward,
  finish: finishBattle,
  enter: () => $('bootBtn').click()
};

boot().catch((err) => {
  console.error(err);
  showFatal('Ошибка запуска', String((err && err.message) || err));
});
