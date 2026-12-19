#!/usr/bin/env python3
"""Сборка архивного трейлера: python3 build.py [--clips-only] [--subs]

1. Каждый план карты (shots.py) вырезается из архива (archive_cut.py) с точностью до кадра:
   ч/б или обесцвечивание, кроп 2.39, лёгкое мерцание экспозиции; кадры Дума — в зелёный.
2. Черные, титры и финальная карточка — из gfx/cards.
3. Склейка → плёночный проход (качание кадра, ореол, зерно, виньетка) → поля 1080 →
   реплики субтитрами в нижнем поле → звук sound/mix.wav → out/doomsday_trailer_2min.mp4
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(HERE)
sys.path.insert(0, HERE)
from shots import FPS, rows  # noqa: E402
from archive_cut import CUT, LINES, SOURCES  # noqa: E402

W, H = 1920, 804
B = "build"
CLIPS = os.path.join(B, "clips")
os.makedirs(CLIPS, exist_ok=True)
os.makedirs("out", exist_ok=True)
FF = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"]
ENC = ["-c:v", "ffv1", "-pix_fmt", "yuv444p", "-r", str(FPS)]

GRADE = {
    "bw": "format=gray,eq=contrast=1.15:gamma=0.95",
    "desat": "hue=s=0.22,eq=contrast=1.12:gamma=0.96,colorbalance=rs=0.03:bs=-0.03:rh=0.02:bh=-0.03",
    "fire": "hue=s=0.55,eq=contrast=1.1:gamma=0.97",
    "sun": "hue=s=0.3,eq=contrast=1.08",
    "green": "format=gray,eq=contrast=1.2:gamma=0.92,format=gbrp,colorchannelmixer=rr=0.80:gg=1.0:bb=0.84,eq=gamma=0.96",
}
FLICKER = "eq=brightness='0.016*(random(0)-0.5)':eval=frame"


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit("ffmpeg error:\n" + " ".join(cmd) + "\n" + r.stderr[-2000:])


def cuts(src):
    p = os.path.join(B, "scan", f"{src}.cuts")
    return [float(x) for x in open(p)] if os.path.exists(p) else []


def scan_cuts():
    """Склейки внутри исходных фильмов (чтобы ни один план не захватил чужой кадр)."""
    os.makedirs(os.path.join(B, "scan"), exist_ok=True)
    for name in ("door", "cue", "house", "trin"):
        r = subprocess.run(["ffmpeg", "-hide_banner", "-i", SOURCES[name]["path"], "-an", "-vf",
                            "select='gt(scene,0.3)',showinfo", "-f", "null", "-"], capture_output=True, text=True)
        ts = [ln.split("pts_time:")[1].split()[0] for ln in r.stderr.splitlines() if "pts_time:" in ln]
        open(os.path.join(B, "scan", f"{name}.cuts"), "w").write("\n".join(ts) + "\n")


def check_cut(n, src, t_in, dur):
    """Внутри плана не должно быть чужой склейки исходного фильма."""
    for c in cuts(src):
        if t_in + 0.03 < c < t_in + dur - 0.02:
            print(f"  ! план {n}: в {src} склейка на {c:.2f} внутри [{t_in:.2f}, {t_in + dur:.2f}]")


def archive_clip(n, frames, out):
    src, t_in, y, grade, fx = CUT[n]
    s = SOURCES[src]
    check_cut(n, src, t_in, frames / FPS)
    vf = [s["pre"],
          f"crop=w=iw:h=trunc(iw/2.39/2)*2:x=0:y=(ih-oh)*{y}",
          f"scale={W}:{H}:flags=lanczos",
          GRADE[grade], FLICKER]
    if fx == "white_out":
        vf.append(f"fade=t=out:st=0.35:d={frames / FPS - 0.4:.2f}:color=white")
    vf.append("format=yuv444p")
    run(FF + ["-ss", f"{t_in:.3f}", "-i", s["path"], "-an", "-frames:v", str(frames),
              "-vf", ",".join(vf)] + ENC + [out])


def still(png, frames, out):
    run(FF + ["-loop", "1", "-framerate", str(FPS), "-i", png, "-frames:v", str(frames),
              "-vf", "format=yuv444p"] + ENC + [out])


def black(frames, out):
    run(FF + ["-f", "lavfi", "-i", f"color=c=black:s={W}x{H}:r={FPS}", "-frames:v", str(frames)] + ENC + [out])


def build_clips():
    if not os.path.exists("gfx/cards/title_main.png"):
        run(["python3", "gfx/make_cards.py"])
    if not os.path.exists(os.path.join(B, "scan")):
        scan_cuts()
    R = list(rows())
    files = []
    for r in R:
        n, fr = r["n"], r["frames"]
        out = os.path.join(CLIPS, f"S{n:03d}.mkv")
        if n in CUT:
            archive_clip(n, fr, out)
        elif n == 13:
            still("gfx/cards/title_heroes.png", fr, out)
        elif n == 65:
            a, b = out.replace(".mkv", "a.mkv"), out.replace(".mkv", "b.mkv")
            still("gfx/cards/title_main_flash.png", 1, a)
            still("gfx/cards/title_main.png", fr - 1, b)
            files.append(a)
            out = b
        elif n == 70:
            still("gfx/cards/end_card.png", fr, out)
        elif r["src"] == "ЗВУК":
            black(fr, out)
        else:
            sys.exit(f"план {n} без источника в archive_cut.py")
        files.append(out)
        print(f"  {n:02d} {r['tc_in']} {fr:3d}к  {CUT[n][0] + ' ' + str(CUT[n][1]) if n in CUT else r['src']}")
    with open(os.path.join(B, "list.txt"), "w") as f:
        for p in files:
            f.write(f"file '{os.path.abspath(p)}'\n")
    return R


def ass_time(t):
    h, m = int(t // 3600), int(t % 3600 // 60)
    return f"{h}:{m:02d}:{t % 60:05.2f}"


def make_subs(R):
    start = {}
    pos = 0
    for r in R:
        start[r["n"]] = pos / FPS
        pos += r["frames"]
    head = """[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
WrapStyle: 2

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: VO,Inter Display,38,&H00DCE5E9,&H00DCE5E9,&H00000000,&H00000000,0,1,0,0,100,100,1,0,1,0,0,2,100,100,48,1
Style: DLG,Inter Display,38,&H00DCE5E9,&H00DCE5E9,&H00000000,&H00000000,0,0,0,0,100,100,1,0,1,0,0,2,100,100,48,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
    ev = []
    for n, off, dur, text, vo in LINES:
        t0 = start[n] + off
        ev.append(f"Dialogue: 0,{ass_time(t0)},{ass_time(t0 + dur)},{'VO' if vo else 'DLG'},,0,0,0,,{text}")
    path = os.path.join(B, "subs.ass")
    open(path, "w", encoding="utf-8").write(head + "\n".join(ev) + "\n")
    srt = []
    for i, (n, off, dur, text, vo) in enumerate(LINES, 1):
        t0, t1 = start[n] + off, start[n] + off + dur
        f = lambda t: f"{int(t // 3600):02d}:{int(t % 3600 // 60):02d}:{int(t % 60):02d},{int(round(t % 1 * 1000)):03d}"
        srt.append(f"{i}\n{f(t0)} --> {f(t1)}\n{text}\n")
    open("out/doomsday_trailer_2min.srt", "w", encoding="utf-8").write("\n".join(srt))
    return path


FILM = (
    "[0:v]scale={pw}:{ph},"
    "crop={w}:{h}:x='6+2*sin(n*0.71)+1.6*(random(1)-0.5)':y='3+1.4*sin(n*0.43+1)+1.2*(random(2)-0.5)',"
    "format=gbrp,split[base][hl];"
    "[hl]curves=all='0/0 0.62/0 1/1',gblur=sigma=14,colorchannelmixer=rr=1:gg=0.38:bb=0.16[glow];"
    "[base][glow]blend=all_mode=screen:all_opacity=0.5,format=yuv444p[pic];"
    "color=c=0x808080:s={w}x{h}:r={fps},format=yuv444p,noise=c0s=30:c0f=t+u,gblur=sigma=0.7:planes=1[grain];"
    "[pic][grain]blend=c0_mode=overlay:c0_opacity=0.4:shortest=1,"
    "vignette=angle=PI/7:mode=forward,"
    "pad=1920:1080:0:(1080-{h})/2:black{subs},format=yuv420p,setsar=1[v]"
)


def render(R, subs=True, out="out/doomsday_trailer_2min.mp4"):
    if not os.path.exists("sound/mix.wav"):
        run(["python3", "sound/trailer_sound.py"])
    sub = ""
    if subs:
        sub = f",subtitles={make_subs(R)}:fontsdir=/usr/share/fonts/opentype/inter"
    fc = FILM.format(pw=W + 12, ph=H + 6, w=W, h=H, fps=FPS, subs=sub)
    total = sum(r["frames"] for r in R)
    run(FF + ["-f", "concat", "-safe", "0", "-i", os.path.join(B, "list.txt"), "-i", "sound/mix.wav",
              "-filter_complex", fc, "-map", "[v]", "-map", "1:a",
              "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-tune", "grain", "-pix_fmt", "yuv420p",
              "-c:a", "aac", "-b:a", "320k", "-ar", "48000", "-frames:v", str(total),
              "-movflags", "+faststart", out])
    print("готово:", out)


if __name__ == "__main__":
    R = build_clips()
    if "--clips-only" not in sys.argv:
        make_subs(R)                                   # .srt рядом с видео всегда
        render(R, subs="--subs" in sys.argv)           # озвучка есть — субтитры в кадр только по флагу
