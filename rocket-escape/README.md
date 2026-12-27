# ROCKET ESCAPE

Симулятор полётов на ракетах для Roblox: 15 ракет, 6 миров, 12 питомцев, личные базы, события, перерождения.
Весь код, карта, модели и звуки сделаны для этой игры. Моделей из Toolbox нет.

> **Игра ещё ни разу не запускалась в Roblox Studio.** Проверены типы, логика, геометрия и вид экранов вне Studio (раздел «Что проверено»).
> Перед публикацией пройди список из раздела «Первая проверка в Studio».

Макеты экранов: [Figma](https://www.figma.com/design/FHFlsbARvJGY79qNdVZQKv).

## Как открыть

1. Открой `RocketEscape.rbxl` в Roblox Studio. Собрать его самому: `rojo build -o RocketEscape.rbxl`.
2. **File → Publish to Roblox**: без публикации не работают сохранения.
3. **File → Game Settings → Security** (в новых версиях Studio — Experience Settings):
   - включи **Enable Studio Access to API Services**: сохранения и таблицы лидеров в Studio;
   - включи **Allow Mesh / Image APIs**: игра строит модели из `ReplicatedStorage.Shared.MeshData`.
     Для опубликованной игры Roblox может потребовать подтверждённый аккаунт 13+. Если этого пункта нет, загрузи наборы моделей (ниже).
4. Нажми **Play**. Без этих разрешений игра запустится, но вместо моделей будут простые округлые формы, а прогресс не сохранится.

## Где что лежит в Explorer

| Путь | Что это |
| --- | --- |
| `ReplicatedStorage.Shared.Config` | все настройки: цены, ракеты, миры, питомцы, квесты, события |
| `ReplicatedStorage.Shared.MeshData` | геометрия моделей из Blender |
| `ServerScriptService.Server.Main` | запуск сервера |
| `ServerScriptService.Server.Services` | сохранения, экономика, полёты, базы, события, питомцы |
| `StarterPlayer.StarterPlayerScripts.Client.Main` | запуск клиента |
| `StarterPlayer.StarterPlayerScripts.Client.UI` | интерфейс, окна в `UI.Windows` |
| `StarterPlayer.StarterPlayerScripts.Client.Flight` | запуск и полёт |
| `Workspace.Map` | карта: `SharedSpaceport`, базы, `Worlds` |

В Studio на карте стоят невидимые метки, а модели появляются после **Play**: их рисует клиент только для текущего мира.

## Модели: загрузка в аккаунт (рекомендую до публикации)

Так игра грузится быстрее и не зависит от Mesh API.

1. Studio → **Home → Import 3D** → `assets/models/Rockets.glb`, `Pets.glb`, `Props.glb`. Имена деталей не меняй.
2. Создай папку `ReplicatedStorage.Assets` и положи туда три модели с именами `Rockets`, `Pets`, `Props`.

Другой способ: сохрани модели в Roblox и впиши номера в `ReplicatedStorage.Shared.Config.AssetIds`.

## Звуки

В `assets/audio` 15 эффектов и 2 мелодии, синтезированы кодом (`tools/audio.py`), чужих записей нет.

1. Загрузи файлы: [Creator Hub](https://create.roblox.com/dashboard/creations) → **Audio → Upload**.
2. Впиши номера в `ReplicatedStorage.Shared.Config.Sounds`, поле `id`.

Пока `id = 0`, эффекты играют стандартными звуками Roblox, а музыки нет.

## Первая проверка в Studio

1. Обучение: база → ракета → площадка → запуск → награда → первое улучшение.
2. Выйди и зайди снова: монеты и ракета на месте. Выйди посреди полёта: награда не потерялась и не удвоилась.
3. **Test → Clients and Servers**, 2 игрока: базы разные, закрытая база не пускает, виден чужой запуск, работает групповой старт.
4. **Test → Device**: iPhone, Android, планшет. Кнопки не перекрывают джойстик, полётом удобно управлять пальцем.
5. Все 15 запусков, шесть миров, портал и остальные события. В **Output** не должно быть красных строк.
6. На настоящем телефоне проверь плавность. Если тормозит: Настройки → Графика.

## Проверки без Studio

Нужны [Lune](https://github.com/lune-org/lune), Rojo, luau-lsp.

```
lune run tests/server        # сервер: сохранения, покупки, полёты, защита
lune run tests/client        # клиент вместе с сервером: все окна и 15 запусков
lune run tests/meshes 1 4    # геометрия, части 1–4
lune run tests/economy       # сколько часов занимает прогресс
bash tools/check.sh          # типы и сборка
```

## Публикация без Studio

Игра уже создана, она закрытая: universe `10795597637`, place `126770486912450`.

```
rojo build -o RocketEscape.rbxl
python3 tools/roblox.py publish   # новая версия в эту игру
python3 tools/roblox.py test      # запуск сервера игры на Roblox, tests/cloud.luau
```

Ключ Open Cloud берётся из `ROBLOX_API_KEY`, в проекте его нет. Права: `universe:publish`, `universe.place.luau-execution-session:write`.

**Перед открытием игры поставь размер сервера 8.** Баз на карте 8, девятый игрок останется без базы.

## Что проверено

- На настоящем сервере Roblox: все службы запускаются без ошибок, тестовая запись в DataStore сохраняется и читается. Игроков при этом не было.

- 159 проверок сервера (100 прогонов подряд) и 125 проверок клиента вместе с сервером на эмуляторе Roblox.
- 546 деталей моделей: нет вывернутых граней и дыр в данных.
- 71 снимок интерфейса: ПК, телефон, планшет. Снимки сделаны своей программой, а не Roblox: шрифт и отступы могут чуть отличаться.
- Сцены запуска и полёта нарисованы в Blender с игровой камеры, без огня и дыма.

**Не проверено:** физика, освещение, частицы, звук, сохранение настоящего игрока, задержка сети, скорость на телефонах, модерация Roblox.

## Изменить карту или модели

- Карта: `lune run map/build` заново создаёт `assets/Map.rbxm` и **стирает ручные правки** карты.
- Модели: `python blender/export.py` (Blender 5 или пакет `bpy`), результат в `assets/models` и `src/shared/MeshData`.
