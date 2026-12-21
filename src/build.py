"""Builds index.html (offline, Three.js inlined) and artifact.html (Three.js from CDN) from src/."""
import pathlib
SRC = pathlib.Path(__file__).resolve().parent
ROOT = SRC.parent
PARTS = ['01_core.js', '02_assets.js', '03_models.js', '04_data.js', '05_fx.js', '06a_world.js', '06c_canyon.js',
         '06b_battle.js', '07_lobby.js', '07b_plaza.js', '08_ui.js', '08b_quests.js', '09_main.js']
lib = (SRC / 'vendor' / 'three.min.js').read_text(encoding='utf-8').rstrip('\n')
head = (SRC / 'head.html').read_text(encoding='utf-8').replace('/*FONT_FACES*/', (SRC / 'fonts.css').read_text(encoding='utf-8'))
js = '\n'.join((SRC / p).read_text(encoding='utf-8') for p in PARTS if (SRC / p).exists())
assert '</script' not in js.lower(), 'script end tag inside JS'
game = "(function () {\n'use strict';\n" + js + "\n})();\n"
(SRC / 'game.js').write_text(game, encoding='utf-8')
out = (head + '\n<!-- Three.js r149 (MIT License, Copyright 2010-2023 three.js authors) встроен прямо в файл: игра запускается без интернета -->\n'
       '<script id="three-js-r149">\n' + lib + '\n</script>\n<script>\n' + game + '</script>\n</body>\n</html>\n')
(ROOT / 'index.html').write_text(out, encoding='utf-8')
print('index.html bytes:', len(out.encode('utf-8')), ' game js lines:', game.count('\n'))
art = (head + '\n<script src="https://cdn.jsdelivr.net/npm/three@0.149.0/build/three.min.js"></script>\n<script>\n' + game + '</script>\n</body>\n</html>\n')
(SRC / 'artifact.html').write_text(art, encoding='utf-8')
print('artifact.html bytes:', len(art.encode('utf-8')))
