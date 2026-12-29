# ROCKET ESCAPE

Симулятор полётов на ракетах для Roblox: 60 ракет, 30 миров, 150 яиц, 180 больших питомцев и 29 стражей, 8 зачарований, личные базы, сюжет со сценами.
Модели, карта, интерфейс и код сделаны для этой игры. Моделей из Toolbox нет.

Игра закрытая: <https://www.roblox.com/games/126770486912450> (universe `10795597637`, place `126770486912450`).

## Как играть

1. Нажми **ЗАПУСК** и смотри: ракета сама летит вверх. Через 3 секунды полёт можно пропустить.
2. Чем выше долетел, тем лучше яйцо. У каждого мира пять своих уровней и пять своих яиц.
3. Открой яйцо. Каждый пятый питомец вылупляется уже зачарованным.
4. Выпусти питомца во двор базы: он гуляет сам, монеты капают на баланс каждую секунду, даже когда тебя нет в игре.
   Места во дворе прибавляются с уровнем базы, ещё десять можно купить за монеты.
5. На монеты прокачай ракету и долети до нового мира. За каждый новый мир прилетает страж: он всегда на 150 % сильнее твоего лучшего питомца.
6. Робот Болт ведёт по сюжету: в каждом новом мире лежит искра, 29 искр зажигают Первую Звезду. Вступление, новый мир, редкий питомец,
   новая ракета, перерождение и финал показаны короткими сценами. Касание ускоряет сцену, долгую можно пропустить кнопкой.
7. Бери задания: сюжет, три заказа одновременно (они не кончаются), пять заданий на день и сундук за все пять, достижения.
8. Забирай подарки за время в игре (каждый день новые) и ежедневную награду, зачаруй питомцев у алтаря за кристаллы.

Слишком ярко или темно? **Настройки → Яркость.**

Кристаллы и яйца зарабатываются в игре. Платных случайных покупок нет.

## Как открыть

- **На телефоне или компьютере:** по ссылке выше, под аккаунтом владельца.
- **В Roblox Studio:** открой `RocketEscape.rbxl` и нажми **Play**. Собрать файл самому: `rojo build -o RocketEscape.rbxl`.
  Чтобы в Studio работали сохранения: **File → Game Settings → Security → Enable Studio Access to API Services**.

Больше ничего включать и загружать не нужно: модели лежат внутри игры, звуки берутся из библиотеки Roblox.

## Где что лежит в Explorer

| Путь | Что это |
| --- | --- |
| `ReplicatedStorage.Shared.Config` | все настройки: цены, ракеты, миры, яйца, питомцы, зачарования, квесты, события, звуки |
| `ServerStorage.Models` | готовые модели, 1257 штук; игрок получает только те, что нужны сейчас |
| `ServerStorage.Places` | списки: какая модель где стоит на базе и в каждом мире |
| `ReplicatedStorage.Shared.FlightModel` | высота полёта, уровни и яйца, движение ракеты |
| `ReplicatedStorage.Shared.Income` | сколько монет приносят питомцы в секунду |
| `ReplicatedStorage.Shared.ModelInfo` | размеры моделей и места сопел, пишется программой |
| `ServerScriptService.Server.Main` | запуск сервера |
| `ServerScriptService.Server.Services` | сохранения, экономика, полёты, базы, события, питомцы, отчёты |
| `StarterPlayer.StarterPlayerScripts.Client.Main` | запуск клиента |
| `StarterPlayer.StarterPlayerScripts.Client.UI` | интерфейс, окна в `UI.Windows` |
| `StarterPlayer.StarterPlayerScripts.Client.Flight` | запуск и полёт |
| `StarterPlayer.StarterPlayerScripts.Client.Story` | сцены: `Cinema` — камера, свет, титры; `Scenes` — сами сцены; слова в `Shared.Config.Story` |
| `StarterPlayer.StarterPlayerScripts.Client.Core.Assets` | очередь загрузки моделей: сначала то, что рядом |
| `StarterPlayer.StarterPlayerScripts.Client.World` | модели на карте, небо, питомцы во дворе (`Yard`) и рядом с игроком (`PetFollow`), таблички |
| `Workspace.Map` | основа карты: `SharedSpaceport`, `PersonalBases`, `Worlds`; модели на неё ставит клиент |

## Технический отчёт

Игра записывает, как прошёл визит: ошибки, кадры в секунду, размер экрана, какие окна открывались.
**Имени и номера игрока в отчёте нет.** Отчёты лежат в DataStore `Reports_v1`, пишет их `ServerScriptService.Server.Services.ReportService`.
Чтобы отключить, убери `Services.ReportService` из списка в `ServerScriptService.Server.Main`.

## Проверки

Нужны [Lune](https://github.com/lune-org/lune), [Rojo](https://rojo.space), [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp).

```
bash tools/check.sh                 # типы и сборка
lune run tests/server               # сервер: сохранения, покупки, полёты, защита
lune run tests/client               # клиент вместе с сервером: окна, обучение, полёты, яйца, алтарь
lune run tests/economy              # сколько минут занимает путь до каждого мира
python3 tools/roblox.py test        # сервер Roblox: модели, карта, пути, звуки, сохранение
python3 tools/roblox.py engine      # сервер Roblox: вся игра играет сама в себя на 4 экранах
```

`engine` собирает отдельную тестовую версию, игрокам она не попадает.
Последней сохранённой версией после неё снова становится сама игра.

Картинки (Python с пакетами `bpy numpy pillow scipy shapely`, Node с Playwright):

```
RE_SHOTS=shots lune run tests/client                         # экраны игры как данные
python blender/icons.py icons Coin Gem                       # иконки для них, нужные имена через пробел
node tests/ui/shoot.mjs shots icons ui fonts phone           # экраны как картинки, шрифты Montserrat и Michroma
RE_DUMP=map.json lune run map/build                          # карта как данные
lune run tests/film frames Infinity Earth walk -2 0 2 4      # кадры запуска: до старта, старт, полёт
RE_PETS=LavaGolem/Fire lune run tests/film frames Infinity Earth show1   # питомец во дворе
python blender/scene.py map.json film 960 444 frames/*.json  # кадры как картинки
```

## Публикация

```
rojo build -o RocketEscape.rbxl
python3 tools/roblox.py save      # новая версия, игроки её не видят
python3 tools/roblox.py publish   # новая версия для игроков
```

Ключ Open Cloud берётся из `ROBLOX_API_KEY`, в проекте его нет. Права: `universe:publish`, `universe.place.luau-execution-session:write`.

**Перед открытием игры для всех поставь размер сервера 8** (сейчас 50): баз на карте восемь.
Игроки без базы живут на космодроме и могут летать оттуда, но украшать им нечего.

## Изменить модели и карту

- **Модели** описаны в `blender/`. `python tools/models.py Имя…` отправляет их на сервер Roblox, там детали соединяются в одно целое.
  Результат: `assets/models/<Имя>.rbxm` и `src/shared/ModelInfo.luau`. Посмотреть: `python blender/preview.py out.png 4 300 Имя… --game`.
- **Карта**: `lune run map/build` заново создаёт `assets/Map.rbxm` и **стирает ручные правки** карты, а с ним и списки `assets/places`.
- **Картинки страницы игры** лежат в `media/`. Нарисовать заново: `RE_FONTS=<папка с Montserrat> python blender/cover.py icon media/icon.png 1024 1024 40`
  и `cover media/cover.png 1920 1080 56`. Промпты для нейросетей и референсы лежат там же.
- **Звуки**: номера записей в `ReplicatedStorage.Shared.Config.Sounds`. В `assets/audio` лежат свои запасные звуки, в игре их нет.

Макеты первого варианта экранов: [Figma](https://www.figma.com/design/FHFlsbARvJGY79qNdVZQKv). Сейчас интерфейс другой.
