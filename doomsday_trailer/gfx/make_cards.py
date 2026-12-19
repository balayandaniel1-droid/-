#!/usr/bin/env python3
"""Слейты на все планы карты + титры. Кадр 1920x804 (2.39:1).

Слейт — честная заглушка монтажёра на месте плана, которого ещё нет.
Персонажа не рисуем: только текст «что здесь будет и как снять».
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from shots import rows  # noqa: E402

W, H = 1920, 804
OUT = os.path.join(HERE, "cards")
INTER = "/usr/share/fonts/opentype/inter/InterDisplay-{}.otf"
MONO = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-Regular.ttf"

TAG = {  # цвет метки источника
    "СЪЁМКА": (200, 92, 60),
    "АРХИВ": (196, 160, 80),
}


def font(path, size):
    return ImageFont.truetype(path, size)


def wrap(draw, text, f, maxw):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=f) <= maxw:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def tracked(draw, cx, y, text, f, fill, tracking):
    widths = [draw.textlength(ch, font=f) for ch in text]
    total = sum(widths) + tracking * f.size * (len(text) - 1)
    x = cx - total / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=f, fill=fill)
        x += w + tracking * f.size


def slate(r, path):
    im = Image.new("RGB", (W, H), (12, 12, 12))
    d = ImageDraw.Draw(im)
    d.rectangle([48, 40, W - 48, H - 40], outline=(48, 48, 48), width=2)
    small = font(MONO, 24)
    kind = r["src"].split(":")[0].split(" ·")[0]
    col = TAG.get(kind, (150, 150, 150))
    d.text((84, 72), f"ПЛАН {r['n']:02d} · {r['tc_in']}–{r['tc_out']} · {r['sec']:.2f} с",
           font=small, fill=(118, 118, 118))
    tag = r["src"]
    tw = d.textlength(tag, font=small)
    d.rectangle([W - 84 - tw - 24, 64, W - 84, 108], outline=col, width=2)
    d.text((W - 84 - tw - 12, 72), tag, font=small, fill=col)

    # главное — что в кадре; короткие планы — крупнее, чтобы читалось за полсекунды
    size = 66 if r["frames"] <= 24 else 52
    big = font(INTER.format("Medium"), size)
    lines = wrap(d, r["shot"], big, W - 360)[:4]
    cam = font(MONO, 26)
    cam_lines = [] if r["cam"] == "—" else wrap(d, r["cam"], cam, W - 360)[:3]
    block = len(lines) * size * 1.25 + (30 + len(cam_lines) * 38 if cam_lines else 0)
    y = (H - block) / 2 + 10
    for ln in lines:
        w = d.textlength(ln, font=big)
        d.text(((W - w) / 2, y), ln, font=big, fill=(214, 212, 206))
        y += size * 1.25
    y += 30
    for ln in cam_lines:
        w = d.textlength(ln, font=cam)
        d.text(((W - w) / 2, y), ln, font=cam, fill=(128, 128, 124))
        y += 38
    im.save(path)


def title(path, lines, flash=False):
    """lines: [(текст, начертание, кегль, разрядка)]"""
    bg = (60, 58, 55) if flash else (0, 0, 0)
    fg = (255, 255, 255) if flash else (233, 229, 220)
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)
    fonts = [font(INTER.format(wt), sz) for _, wt, sz, _ in lines]
    gap = 34
    total = sum(f.size for f in fonts) + gap * (len(lines) - 1)
    y = (H - total) / 2 - 8
    for (txt, _, _, tr), f in zip(lines, fonts):
        tracked(d, W / 2, y, txt, f, fg, tr)
        y += f.size + gap
    im.save(path)


def end_card(path):
    im = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(im)
    fg = (233, 229, 220)
    tracked(d, W / 2, 250, "НЕОФИЦИАЛЬНЫЙ ФАН-ТРЕЙЛЕР", font(INTER.format("Medium"), 40), fg, 0.32)
    credits = [
        "РЕЖИССЁР [ИМЯ]   ОПЕРАТОР [ИМЯ]   МОНТАЖ [ИМЯ]   ЗВУК [ИМЯ]",
        "ДУМ [ИМЯ]   ГОЛОС ДУМА [ИМЯ]   СВЯЗИСТКА [ИМЯ]   ВИОЛОНЧЕЛЬ [ИМЯ]",
        "АРХИВ: U.S. FCDA / DOE / NASA — PUBLIC DOMAIN   ·   ПЕРСОНАЖИ © MARVEL. НЕКОММЕРЧЕСКАЯ ФАН-РАБОТА",
    ]
    f = font(INTER.format("Light"), 24)
    y = 380
    for c in credits:
        tracked(d, W / 2, y, c, f, (150, 147, 140), 0.12)
        y += 46
    im.save(path)


def main():
    os.makedirs(OUT, exist_ok=True)
    for r in rows():
        if r["src"] in ("СЪЁМКА",) or r["src"].startswith(("СЪЁМКА", "АРХИВ")):
            slate(r, os.path.join(OUT, f"S{r['n']:03d}.png"))
    title(os.path.join(OUT, "title_heroes.png"),
          [("КОГДА ГЕРОИ ЗАМОЛЧАТ", "Light", 58, 0.38)])
    main_title = [("МСТИТЕЛИ", "Medium", 40, 0.9), ("СУДНЫЙ ДЕНЬ", "SemiBold", 112, 0.32)]
    title(os.path.join(OUT, "title_main.png"), main_title)
    title(os.path.join(OUT, "title_main_flash.png"), main_title, flash=True)
    end_card(os.path.join(OUT, "end_card.png"))
    print("ok:", len(os.listdir(OUT)), "карточек")


if __name__ == "__main__":
    main()
