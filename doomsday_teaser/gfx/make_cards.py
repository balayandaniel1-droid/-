#!/usr/bin/env python3
"""Титр и слейты-плейсхолдеры (кадр 1920x804 = 2.39:1).

Слейт — это не «нарисованный кадр», а честная заглушка монтажёра:
в offline-монтаже так помечают план, которого ещё нет. На его место
встаёт реальный исходник (съёмка/архив).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 804
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
INTER = "/usr/share/fonts/opentype/inter/InterDisplay-{}.otf"
MONO = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-Regular.ttf"


def tracked(draw, cx, cy, text, font, fill, tracking):
    """Текст с разрядкой (tracking в долях кегля), центрированный по cx, cy."""
    size = font.size
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + tracking * size * (len(text) - 1)
    x = cx - total / 2
    asc, desc = font.getmetrics()
    y = cy - (asc - desc * 0.2) / 2 - size * 0.08
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill)
        x += w + tracking * size


def title(path, flash=False):
    bg = (58, 56, 54) if flash else (0, 0, 0)
    fg = (255, 255, 255) if flash else (233, 229, 220)   # не чисто белый: «печать на плёнке»
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(INTER.format("SemiBold"), 112)
    tracked(d, W / 2, H / 2, "DOOMSDAY", f, fg, 0.42)
    im.save(path)


def slate(path, shot, source, lines, spec):
    im = Image.new("RGB", (W, H), (12, 12, 12))
    d = ImageDraw.Draw(im)
    d.rectangle([48, 40, W - 48, H - 40], outline=(52, 52, 52), width=2)
    small = ImageFont.truetype(MONO, 24)
    mid = ImageFont.truetype(MONO, 36)
    d.text((84, 72), f"ПЛАН {shot}", font=small, fill=(120, 120, 120))
    tag_w = d.textlength(source, font=small)
    d.rectangle([W - 84 - tag_w - 24, 64, W - 84, 64 + 44], outline=(170, 60, 40), width=2)
    d.text((W - 84 - tag_w - 12, 72), source, font=small, fill=(200, 90, 60))
    y = H / 2 - len(lines) * 30
    for ln in lines:
        w = d.textlength(ln, font=mid)
        d.text(((W - w) / 2, y), ln, font=mid, fill=(205, 205, 200))
        y += 60
    w = d.textlength(spec, font=small)
    d.text(((W - w) / 2, H - 112), spec, font=small, fill=(120, 120, 120))
    im.save(path)


os.makedirs(OUT, exist_ok=True)
title(os.path.join(OUT, "title.png"))
title(os.path.join(OUT, "title_flash.png"), flash=True)

slate(os.path.join(OUT, "slate_02_archive.png"), "02 · 00:00:01:12 — 00:00:04:00",
      "АРХИВ", ["Дом на полигоне ДО удара.", "Общий план, статика, тишина."],
      "Operation Doorstep, 1953 · public domain · 60 кадров (2.5 с)")
slate(os.path.join(OUT, "slate_04_archive.png"), "04 · 00:00:04:02 — 00:00:05:12",
      "АРХИВ", ["Ударная волна сносит дом.", "Скоростная съёмка, реальное разрушение."],
      "Operation Doorstep, 1953 · public domain · 34 кадра (1.4 с)")
slate(os.path.join(OUT, "slate_05_character.png"), "05 · 00:00:05:12 — 00:00:07:00",
      "ИСХОДНИК / СЪЁМКА НА ПЛОЩАДКЕ",
      ["ПЕРСОНАЖ выходит из пыли на камеру.", "Силуэт, лица не видно. Камера — с колена, снизу.",
       "Кадр начинается, когда он уже в движении."],
      "50 мм · с рук · контровой HMI сквозь дым/пыль (дым-машина + фуллерова земля) · 36 кадров (1.5 с)")
print("ok")
