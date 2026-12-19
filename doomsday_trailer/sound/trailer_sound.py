#!/usr/bin/env python3
"""Временный (temp) саунд-дизайн 2-минутного трейлера по монтажной карте shots.py.

Всё синтезировано из шума, синусов, модального и аддитивного синтеза — без
нейросетей. Голоса — «неразборчивая речь в эфире» (шум и пульс через
форманты), сами реплики идут субтитрами: для финала их пишут актёры.
Выход: sound/mix.wav (мастер) и sound/stems/*.wav.
"""
import os
import subprocess
import sys
import wave

import numpy as np
from scipy import signal
from scipy.ndimage import maximum_filter1d

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from shots import FPS, S as SHOTS  # noqa: E402
from archive_cut import VO  # noqa: E402

VO_DIR = os.path.join(HERE, "vo", "raw")
HAVE_VO = all(os.path.exists(os.path.join(VO_DIR, f"{w}.mp3")) for w in ("doom", "operator", "radio"))

SR = 48000
DUR = 120.0
N = int(SR * DUR)
rng = np.random.default_rng(2026)

_start, _pos = {}, 0
for _i, _s in enumerate(SHOTS, 1):
    _start[_i] = _pos / FPS
    _pos += _s[1]
assert _pos == int(DUR * FPS)


def S(n):
    return _start[n]


def E(n):
    return _start[n] + SHOTS[n - 1][1] / FPS


def D(n):
    return SHOTS[n - 1][1] / FPS


# ---------------- утилиты ----------------
def db(x):
    return 10 ** (x / 20)


def ln(sec):
    return max(1, int(round(sec * SR)))


def tt(n):
    return np.arange(n) / SR


def lenv(n, pts):
    ts, gs = zip(*pts)
    return np.interp(tt(n), ts, gs)


def white(n):
    return rng.standard_normal(n)


def sos(kind, f, order=2):
    return signal.butter(order, f, btype=kind, fs=SR, output="sos")


def bp(x, lo, hi, order=2):
    return signal.sosfilt(sos("band", [lo, min(hi, SR / 2 - 100)], order), x)


def lp(x, f, order=2):
    return signal.sosfilt(sos("low", f, order), x)


def hp(x, f, order=2):
    return signal.sosfilt(sos("high", f, order), x)


def peak(x, f, q):
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


def norm(x):
    m = np.max(np.abs(x))
    return x / m if m > 0 else x


def brown(n):
    b = np.cumsum(white(n))
    b = hp(b, 15)
    return b / (np.std(b) + 1e-9)


STEM_NAMES = ["amb", "fol", "sfx", "radio", "music", "pulse", "low", "vo", "deaf", "slam"]
ST = {k: np.zeros((2, N), np.float32) for k in STEM_NAMES}
SEND = {k: np.zeros(N, np.float32) for k in STEM_NAMES}   # посыл в общий зал


def edges(x, fin=0.001, fout=0.004):
    """Микрофейды по краям: жёсткая склейка без щелчка."""
    x = x.copy()
    a, b = min(len(x) // 2, ln(fin)), min(len(x) // 2, ln(fout))
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b)
    return x


def add(stem, sig, at, pan=0.0, gain=0.0, send=0.0):
    sig = edges(np.asarray(sig, dtype=np.float64) * db(gain))
    i = int(round(at * SR))
    if i >= N or i + len(sig) <= 0:
        return
    if i < 0:
        sig, i = sig[-i:], 0
    j = min(N, i + len(sig))
    seg = sig[: j - i]
    a = (pan + 1) * np.pi / 4
    ST[stem][0, i:j] += seg * np.cos(a)
    ST[stem][1, i:j] += seg * np.sin(a)
    if send:
        SEND[stem][i:j] += seg * send


def add2(stem, st, at, gain=0.0):
    st = np.array([edges(c) for c in np.asarray(st, dtype=np.float64)]) * db(gain)
    i = int(round(at * SR))
    j = min(N, i + st.shape[1])
    ST[stem][:, i:j] += st[:, : j - i]


# ---------------- источники ----------------
def click(freqs=(2800, 4100), dec=0.012, q=18):
    n = ln(0.06)
    x = np.zeros(n)
    x[:ln(0.002)] = white(ln(0.002))
    y = sum(peak(x, f, q) for f in freqs)
    return norm(y * np.exp(-tt(n) / dec))


def grains(dur, count, lo, hi, glen=(0.002, 0.012), decay_pow=1.0, seed=None):
    n = ln(dur)
    y = np.zeros(n + ln(0.05))
    for _ in range(count):
        at = int((rng.random() ** decay_pow) * n)
        g = ln(rng.uniform(*glen))
        f0 = rng.uniform(lo, hi)
        s = bp(white(g + 64), f0, min(f0 * 1.8, 20000))[64:]
        s *= np.exp(-np.arange(len(s)) / (0.35 * len(s) + 1)) * rng.uniform(0.15, 1.0)
        y[at:at + len(s)] += s
    return y[:n]


def thud(f=55, dec=0.12, drop=30):
    n = ln(0.5)
    t = tt(n)
    ph = 2 * np.pi * np.cumsum(f + drop * np.exp(-t / 0.03)) / SR
    return norm(np.sin(ph) * np.exp(-t / dec))


def fit(x, n):
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def footstep(kind="grit"):
    if kind == "slow":
        return norm(thud(38, 0.35, 18) + 0.15 * fit(lp(grains(0.3, 40, 300, 1500), 900), ln(0.5)))
    body = thud(60 if kind != "metal" else 90, 0.09)
    if kind == "glass":
        top = fit(grains(0.16, 90, 2500, 9000, (0.001, 0.005)), len(body))
        return norm(body * 0.7 + norm(top) * 0.8)
    if kind == "metal":
        n = ln(0.5)
        m = sum(np.sin(2 * np.pi * f * tt(n)) * np.exp(-tt(n) / d) for f, d in
                [(410, 0.25), (1130, 0.12), (2270, 0.06)])
        return norm(body * 0.8 + norm(m) * 0.5)
    top = fit(grains(0.12, 60, 1800, 7000, (0.001, 0.006)), len(body))
    return norm(body * 0.9 + norm(top) * 0.45)


def metal_groan(length=1.9, f0=46, f1=29):
    n = ln(length)
    t = tt(n)
    f = f0 * (f1 / f0) ** (t / length)
    ph = np.cumsum(f / SR)
    pulses = np.diff(np.floor(ph), prepend=0) * (0.6 + 0.4 * rng.random(n))
    exc = pulses + 0.05 * white(n)
    y = sum(g * peak(exc, fr, q) for fr, q, g in
            [(118, 40, 1), (287, 55, .7), (455, 60, .5), (812, 70, .3), (1340, 80, .15)])
    y = lp(y, 2200)
    return norm(y * np.interp(t, [0, .35, length * .7, length], [0, 1, .8, 0]))


VOWELS = [(700, 1150, 2600), (450, 800, 2500), (400, 1900, 2550), (300, 2250, 3000), (330, 800, 2400)]


def babble(dur, f0=118, voiced=True, rate=5.5):
    """Неразборчивая речь: слоги из пульса/шума через форманты гласных."""
    n = ln(dur)
    y = np.zeros(n)
    pos = 0
    while pos < n:
        syl = ln(rng.uniform(0.10, 0.24))
        if pos + syl > n:
            break
        F = VOWELS[rng.integers(len(VOWELS))]
        t = tt(syl)
        if voiced:
            f = f0 * (1 + 0.06 * np.sin(2 * np.pi * rng.uniform(2, 4) * t + rng.uniform(0, 6))) * rng.uniform(.9, 1.15)
            src = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) + 0.25 * white(syl)
        else:
            src = white(syl)
        v = sum(g * peak(src, fr, 6) for fr, g in zip(F, (1.0, 0.6, 0.25)))
        e = np.minimum(1, t / 0.02) * np.minimum(1, (t[-1] - t) / 0.04 + 0.01)
        y[pos:pos + syl] += v * e
        if rng.random() < 0.45:                      # согласная
            c = ln(0.03)
            y[pos:pos + c] += hp(white(c), 2500) * 0.4
        pos += syl + (ln(rng.uniform(0.08, 0.2)) if rng.random() < 1 / rate * 2 else ln(0.01))
    return norm(y)


def radio(x, drive=3.0):
    y = bp(x, 320, 2900, order=4)
    y = np.tanh(drive * norm(y)) / np.tanh(drive)
    return y


def static(dur, crackle=60):
    n = ln(dur)
    s = bp(white(n), 500, 6000) * 0.35
    s += grains(dur, int(crackle * dur), 1500, 8000, (0.0005, 0.003)) * 1.2
    return s


def radio_voice(dur, f0=118, clean=False):
    v = radio(babble(dur, f0))
    st = static(dur, 30 if clean else 90)
    return v * (1.0 if clean else 0.7) + st * (0.25 if clean else 0.55)


def whisper(dur, sib_end=True):
    w = babble(dur, voiced=False)
    w = bp(w, 900, 7500) + 0.3 * peak(w, 1150, 4) + 0.2 * peak(w, 2300, 4)
    if sib_end:
        n = ln(0.18)
        s = hp(white(n), 4500) * np.interp(tt(n), [0, .05, .18], [0, 1, 0])
        w = np.concatenate([w, s * 0.6])
    return norm(w)


def tinnitus(dur, f=5200):
    t = tt(ln(dur))
    return np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * (f + 12) * t)


def wind(dur, lo=220, hi=1500, gust=0.3):
    n = ln(dur)
    t = tt(n)
    out = []
    for _ in range(2):
        lfo = 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(.2, .35) * t + rng.uniform(0, 6))
        lfo *= 1 + gust * np.sin(2 * np.pi * rng.uniform(.05, .1) * t + rng.uniform(0, 6))
        out.append(bp(white(n), lo, hi) * lfo)
    return np.array(out)


def bunker(dur):
    n = ln(dur)
    t = tt(n)
    base = lp(brown(n), 380) * 0.6 + bp(white(n), 120, 320) * 0.25
    mains = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(50, .05), (100, .04), (150, .015)])
    m = base + mains
    return np.array([m, np.roll(m, 211) * 0.95 + 0.05 * bp(white(n), 120, 320)])


def rain(dur):
    n = ln(dur)
    out = []
    for _ in range(2):
        r = hp(white(n), 900) * (0.7 + 0.3 * lp(np.abs(white(n)), 30))
        r += 0.5 * bp(white(n), 250, 900)
        r += grains(dur, int(70 * dur), 1500, 6000, (0.001, 0.004)) * 2.5
        out.append(r)
    return np.array(out) / 3


def drips(dur, count):
    n = ln(dur)
    y = np.zeros(n + ln(0.2))
    for _ in range(count):
        at = int(rng.random() * n)
        m = ln(0.12)
        f = rng.uniform(1400, 3800)
        tt_ = tt(m)
        d = np.sin(2 * np.pi * (f + 900 * np.exp(-tt_ / 0.01)) * tt_) * np.exp(-tt_ / 0.03)
        y[at:at + m] += d * rng.uniform(.3, 1)
    return y[:n]


def fabric(dur, flap=0.0):
    n = ln(dur)
    t = tt(n)
    x = lp(white(n), 1600) * np.interp(t, [0, dur * .35, dur], [0, 1, 0])
    if flap:
        x *= 0.5 + 0.5 * (np.sin(2 * np.pi * flap * t + 3 * np.sin(2 * np.pi * 1.3 * t)) > 0.2)
    return norm(lp(x, 2500))


def whoosh(dur):
    n = ln(dur)
    t = tt(n)
    x = white(n)
    y = np.zeros(n)
    hop = ln(0.01)
    zi = None
    for k in range(0, n, hop):
        fc = 300 + 2500 * np.sin(np.pi * min(1, k / n))
        s_ = sos("low", fc)
        if zi is None:
            zi = np.zeros((s_.shape[0], 2))
        y[k:k + hop], zi = signal.sosfilt(s_, x[k:k + hop], zi=zi)
    return norm(y * np.sin(np.pi * t / dur) ** 2)


def hum(dur):
    n = ln(dur)
    t = tt(n)
    fl = 1 + 0.004 * np.sin(2 * np.pi * 7 * t)
    h = sum(a * np.sin(2 * np.pi * f * fl * t) for f, a in [(100, 1), (200, .5), (300, .35), (500, .2), (700, .1)])
    h *= 0.8 + 0.2 * (lp(white(n), 12) > 0)
    return norm(h + 0.2 * grains(dur, int(40 * dur), 2000, 8000, (0.0005, 0.002)))


def scrape(dur):
    n = ln(dur)
    t = tt(n)
    exc = white(n) * (0.5 + 0.5 * np.abs(lp(white(n), 25)) * 3)
    y = sum(g * peak(exc, f, 35) for f, g in [(420, 1), (980, .7), (1650, .5), (2400, .35), (3300, .2)])
    return norm(y * np.interp(t, [0, .1, dur * .8, dur], [0, 1, .8, 0]))


def sparks(dur):
    s = grains(dur, int(600 * dur), 3500, 12000, (0.0005, 0.003)) * 1.5
    n = ln(dur)
    s += 0.15 * np.sin(2 * np.pi * 3100 * tt(n)) * np.exp(-tt(n) / (dur * .5))
    return norm(s * np.interp(tt(n), [0, .03, dur], [0, 1, .3]))


def pencil(dur, strokes=3):
    n = ln(dur)
    y = np.zeros(n)
    for k in range(strokes):
        a = int(n * (0.1 + 0.8 * k / strokes))
        m = ln(rng.uniform(.25, .4))
        e = np.sin(np.pi * np.arange(m) / m)
        y[a:a + m] += bp(white(m), 2200, 5500) * e * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * tt(m)))
    return norm(y)


def dust(dur, dens=500):
    return norm(grains(dur, int(dens * dur), 1800, 6000, (0.0008, 0.004)))


def fire(dur):
    n = ln(dur)
    roar = bp(brown(n), 60, 300) * (0.7 + 0.3 * lp(white(n), 3))
    cr = grains(dur, int(90 * dur), 800, 5000, (0.001, 0.01))
    return norm(roar * 0.6 + cr * 2)


def alarm(dur):
    n = ln(dur)
    t = tt(n)
    f = 600 + 600 * ((t / 0.35) % 1)
    x = signal.square(2 * np.pi * np.cumsum(f) / SR) * 0.6
    return norm(lp(x, 2500))


def impact(strength=1.0):
    n = ln(0.7)
    t = tt(n)
    sub = np.sin(2 * np.pi * np.cumsum(40 + 50 * np.exp(-t / 0.04)) / SR) * np.exp(-t / 0.18)
    tr = hp(white(n), 1200) * np.exp(-t / 0.006)
    tick = np.sin(2 * np.pi * 1870 * t) * np.exp(-t / 0.05)
    return norm(sub * 1.0 + tr * 0.5 * strength + tick * 0.12) * strength


def glass(dur=1.0):
    n = ln(dur)
    t = tt(n)
    burst = hp(white(n), 1500) * np.exp(-t / 0.05)
    y = np.zeros(n)
    for _ in range(160):
        a = int((rng.random() ** 1.8) * n * 0.9)
        m = ln(rng.uniform(0.02, 0.12))
        f = rng.uniform(2500, 9000)
        y[a:a + m] += np.sin(2 * np.pi * f * tt(m))[: n - a] * np.exp(-tt(m) / 0.015)[: n - a] * rng.uniform(.1, 1)
    return norm(burst + y * 0.6)


def boom(len_s=3.0, f_hi=70, f_lo=26):
    n = ln(len_s)
    t = tt(n)
    f = f_lo + (f_hi - f_lo) * np.exp(-t / 0.18)
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.9) * np.minimum(1, t / .005)
    harm = bp(np.tanh(5 * sub), 70, 420)
    crack = white(n) * np.exp(-t / 0.012)
    body = np.zeros(n)
    x = white(n)
    hop = ln(0.01)
    zi = None
    for k in range(0, n, hop):
        s_ = sos("low", 150 + 5800 * np.exp(-(k / SR) / 0.25))
        if zi is None:
            zi = np.zeros((s_.shape[0], 2))
        body[k:k + hop], zi = signal.sosfilt(s_, x[k:k + hop], zi=zi)
    body *= np.exp(-t / 0.6)
    return norm(sub) * db(-2), norm(harm) * db(-11) + norm(crack) * db(-8) + norm(body) * db(-7)


def pipe_hit(f=58, strength=1.0):
    n = ln(1.6)
    t = tt(n)
    y = sum(a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6)) * np.exp(-t / d) for r, a, d in
            [(1, 1, 1.1), (2.756, .55, .6), (5.404, .3, .35), (8.933, .15, .2)])
    y *= np.minimum(1, t / 0.002)
    th = np.sin(2 * np.pi * 45 * t) * np.exp(-t / 0.08)
    return norm(y + 0.8 * th) * strength


def slam(tail=4.0):
    n = ln(tail)
    t = tt(n)
    parts = [(92, 1, 3.2), (93.4, .6, 3), (247, .8, 2.4), (431, .6, 1.8), (618, .5, 1.4), (897, .35, 1),
             (1189, .3, .8), (1563, .2, .6), (2047, .15, .45), (2711, .1, .3), (3420, .08, .2)]
    m = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / d) for f, a, d in parts)
    m *= np.minimum(1, t / .0015)
    f = 30 + 28 * np.exp(-t / 0.35)
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 1.4) * np.minimum(1, t / .004)
    harm = bp(np.tanh(5 * norm(sub)), 70, 420)
    tr = hp(white(n), 800) * np.exp(-t / 0.006)
    return norm(m) * db(-5) + norm(sub) * db(-1.5) + norm(harm) * db(-12) + norm(tr) * db(-6)


# ---------------- музыка ----------------
D2, C2, E2, F2 = 73.42, 65.41, 82.41, 87.31
DIES = [F2, E2, F2, D2, E2, C2, D2, D2]          # «Dies irae, dies illa» (обществ. достояние)


def bowed(notes, glide=0.05, bright=2600):
    """Аддитивно-субтрактивная «виолончель»: пила + вибрато + шум смычка + резонансы корпуса.
    notes: [(старт, длит, частота)] в локальном времени."""
    total = max(s + d for s, d, _ in notes) + 0.8
    n = ln(total)
    t = tt(n)
    f = np.full(n, notes[0][2])
    amp = np.zeros(n)
    for s, d, fr in notes:
        a, b = ln(s), ln(s + d)
        f[a:] = fr
        amp += np.interp(t, [s, s + .25, s + d - .15, s + d + .35], [0, 1, .85, 0], left=0, right=0)
    f = lp(f, 1 / glide)                                  # легато
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, (t % 3) / 0.6)
    saw = signal.sawtooth(2 * np.pi * np.cumsum(f * vib) / SR)
    bow = bp(white(n), 1500, 6000) * 0.05 * (0.6 + 0.4 * np.abs(lp(white(n), 8)) * 3)
    x = lp(saw + bow, bright, 2)
    body = peak(x, 210, 3) * 0.8 + peak(x, 480, 2.5) * 0.6 + peak(x, 1450, 3) * 0.3 + x * 0.2
    return norm(body * np.clip(amp, 0, 1))


def choir(notes, voices=6, vowel=(430, 820, 2600), octave=1):
    total = max(s + d for s, d, _ in notes) + 1.2
    n = ln(total)
    t = tt(n)
    out = np.zeros((2, n))
    amp = np.zeros(n)
    f_line = np.full(n, notes[0][2] * octave)
    for s, d, fr in notes:
        f_line[ln(s):] = fr * octave
        amp += np.interp(t, [s, s + .35, s + d - .2, s + d + .6], [0, 1, .9, 0], left=0, right=0)
    f_line = lp(f_line, 12)
    for v in range(voices):
        det = 2 ** (rng.uniform(-9, 9) / 1200)
        vib = 1 + 0.008 * np.sin(2 * np.pi * rng.uniform(4.8, 6) * t + rng.uniform(0, 6))
        src = signal.sawtooth(2 * np.pi * np.cumsum(f_line * det * vib) / SR) + 0.1 * white(n)
        y = sum(g * peak(src, F, 7) for F, g in zip(vowel, (1, .55, .25)))
        out += np.array([y, y]) * np.array([[np.cos((v / voices) * np.pi / 2)], [np.sin((v / voices) * np.pi / 2)]])
    return out / np.max(np.abs(out)) * np.clip(amp, 0, 1)


# ================= КЬЮ-ЛИСТ =================
# ---- АКТ I ----
add2("amb", bunker(E(1) - .3) * lenv(ln(E(1) - .3), [(0, 0), (1.2, 1), (9, 1)]), .3, -35)
for k, tick_t in enumerate(np.arange(0.5, E(3), 1.0)):                       # часы 1–3
    add("fol", click((2800, 4100) if k % 2 == 0 else (2200, 3300)), tick_t, 0.15, -27)
hum1 = choir([(0, .7, F2), (.7, .7, E2), (1.4, .7, F2), (2.1, 1.6, D2)], voices=1, vowel=(300, 870, 2240), octave=2)[0]
add("music", lp(hum1, 1800), .4, 0, -36, send=.5)                       # один голос мычит мотив
add2("amb", wind(D(3)), S(3), -33)
add2("amb", bunker(D(4) + D(5)), S(4), -33)
if not HAVE_VO:
    add("radio", radio_voice(2.3, 125), S(4) + .4, -0.15, -21)
add("radio", static(D(4) + D(5)), S(4), -0.15, -34)
for k in range(5):
    add("fol", click((1900, 3100), dec=.006, q=12), S(5) + .1 + k * .28, .1, -26)
n5 = ln(D(5))
add("radio", np.sin(2 * np.pi * np.cumsum(np.linspace(1200, 2600, n5)) / SR) * .3 + static(D(5)) * .5, S(5), -.15, -31)
add2("amb", wind(D(6)) * lenv(ln(D(6)), [(0, 1), (2.5, .2), (4, .1)]), S(6), -31)
# суб-гул: от 6 до конца 12, растёт; на 12 «раскрывается»
r0, r1 = S(6), S(13)
nr = ln(r1 - r0)
gr = lp(brown(nr), 110) * .8 + .5 * np.sin(2 * np.pi * 38 * tt(nr)) + .35 * np.sin(2 * np.pi * 41.3 * tt(nr) + 1)
gr *= lenv(nr, [(0, db(-40)), (S(12) - r0, db(-17)), (r1 - r0, db(-14))])
opening = bp(brown(nr), 90, 500) * lenv(nr, [(0, 0), (S(12) - r0, 0), (r1 - r0, db(-18))])
add("low", gr + opening, r0)
add("sfx", metal_groan(), S(7) + .2, -.3, -22, send=.9)
add2("amb", bunker(D(8)), S(8), -33)
if not HAVE_VO:
    add("radio", radio_voice(1.2, 125), S(8) + .2, -.15, -21)
add("radio", static(D(8) - 1.4) * 1.3, S(8) + 1.4, -.15, -26)               # мёртвый шум
add("fol", norm(lp(grains(1.2, 35, 200, 900, (0.01, 0.04)), 1000)), S(10) + .3, .2, -26)
add("fol", grains(1.0, 40, 3000, 7000, (0.001, 0.004)), S(10) + .4, .2, -30)
add("low", thud(52, .25), S(10), 0, -12)
add2("amb", bunker(D(11)), S(11), -34)
for k in range(4):
    add("fol", footstep("grit"), S(11) + .45 + k * .62, -.1 + .2 * (k % 2), -20)
add("fol", norm(bp(white(ln(.7)), 300, 2400)) * lenv(ln(.7), [(0, 0), (.15, 1), (.7, 0)]), S(11) + .1, 0, -30)
add("fol", norm(bp(white(ln(1.4)), 500, 5000)) * lenv(ln(1.4), [(0, 0), (1.35, 1), (1.4, 0)]), S(12) + .05, 0, -28)
add("music", bowed([(0, D(13) - .2, D2)]), S(13) + .02, 0, -14, send=.8)

# ---- АКТ II ----
beats = []
t_ = S(14)
while t_ < S(39) - 1e-6:
    if S(27) <= t_ < S(32):
        step = 1.0
    elif t_ >= S(32):
        step = 0.5
    else:
        step = 1.5
    if not (S(31) + .3 < t_ < S(31) + 1.3):                 # пульс пропускает долю
        beats.append(t_)
    t_ += step
for k, b in enumerate(beats):
    strength = 0.55 + 0.45 * k / len(beats)
    add("pulse", pipe_hit(58, strength), b, 0, -9, send=.35)

cello1 = [(i * 3.0, 3.0, f) for i, f in enumerate(DIES)]
add("music", bowed(cello1), S(14), -.1, -15, send=.7)
dr = [(0, S(39) - S(21) - .3, D2 * 2)]
cdr = choir(dr, voices=6, vowel=(430, 820, 2600))
cdr *= lenv(cdr.shape[1], [(0, .3), (S(32) - S(21), .6), (S(39) - S(21), 1), (cdr.shape[1] / SR, 1)])
add2("music", cdr, S(21), -22)
ch2 = [(i * 2.0, 2.0, f) for i, f in enumerate(DIES)]
add2("music", choir(ch2, voices=6, vowel=(700, 1150, 2600), octave=2), S(27), -21)
add("music", bowed(ch2), S(27), .1, -17, send=.6)

add("fol", dust(D(16), 300), S(16), -.2, -27)
add2("amb", bunker(D(17)), S(17), -34)
add("radio", static(D(17)) + .3 * np.sin(2 * np.pi * np.cumsum(np.linspace(900, 3000, ln(D(17)))) / SR), S(17), -.15, -27)
n_ = ln(.35)
scream = bp(white(n_), 900, 1700) * (1 + .5 * np.sin(2 * np.pi * 6 * tt(n_))) * np.sin(np.pi * tt(n_) / .35)
if not HAVE_VO:
    add("radio", radio(norm(scream)), S(17) + .9, -.15, -26)
for k in range(2):
    add("fol", footstep("glass"), S(18) + .3 + k * 1.0, .1, -19)
    add("fol", fabric(.6), S(18) + .2 + k * 1.0, -.1, -29)
add2("amb", wind(D(18) + D(19) + D(20), 200, 1800, .6), S(18), -31)
add("fol", fabric(D(20), flap=9), S(20), .3, -22)
add("sfx", hum(D(21)) * lenv(ln(D(21)), [(0, .2), (D(21), 1)]), S(21), 0, -24, send=.4)
add2("amb", bunker(D(22)) * lenv(ln(D(22)), [(0, 1), (.5, 1), (.52, .35), (9, .35)]), S(22), -33)
add("fol", click((1500, 2600), dec=.004, q=8), S(22) + .5, .1, -19)
add("sfx", metal_groan(1.6, 23, 15), S(23), .3, -20, send=.9)
add("fol", scrape(1.4), S(24) + .4, -.1, -24, send=.3)
add("fol", dust(1.0, 150), S(24) + .5, -.1, -31)
add("sfx", sparks(D(25)), S(25), .2, -24)
add2("amb", bunker(D(26)), S(26), -35)
add("fol", pencil(D(26)), S(26), 0, -27)
add2("amb", wind(D(27)), S(27), -33)
shout = lp(babble(D(28), 180) + babble(D(28), 140), 900)
add("sfx", norm(shout), S(28), 0, -27)
for k in range(8):
    add("fol", lp(footstep("grit"), 1200), S(28) + .05 + k * .18, rng.uniform(-.5, .5), -27)
add2("amb", bunker(D(29)), S(29), -34)
if not HAVE_VO:
    add("radio", radio_voice(1.7, 112, clean=True), S(29) + .25, -.1, -19)
for k in range(3):
    if not HAVE_VO:
        add("radio", radio_voice(.32, 120), S(32) + .3 + k * .55, -.1, -24)
add("sfx", sparks(.4), S(33), .2, -24)
add("sfx", impact(.7), S(33), 0, -16)
clang = slam(1.2)
add("sfx", norm(hp(clang, 300)), S(34) + .05, 0, -15, send=.5)
for n in (35, 36, 37):
    add("sfx", impact(.6), S(n), 0, -17)
add("fol", fabric(.4), S(37), -.2, -24)
add("sfx", glass(1.0), S(38), 0, -12, send=.5)
if not HAVE_VO:
    add("vo", whisper(.75), S(39) + .05, 0, -24)

# ---- АКТ III ----
add("deaf", tinnitus(S(42) - S(40) + 1.5) * lenv(ln(S(42) - S(40) + 1.5),
    [(0, 0), (.3, db(-40)), (S(42) - S(40), db(-42)), (S(42) - S(40) + 1.5, 0)]), S(40) + .03)
add("deaf", lp(grains(S(42) - S(40), 180, 300, 3000, (0.004, 0.03)), 240, 6) * 3, S(40) + .1, 0, -20)
sub_, top_ = boom()
add("low", sub_, S(42))
add("sfx", top_, S(42), 0, 0, send=.6)
add2("sfx", np.array([grains(3.0, 700, 900, 4500, decay_pow=2.2), grains(3.0, 700, 900, 4500, decay_pow=2.2)]), S(42) + .05, -13)
add("fol", dust(2.5, 400), S(42) + .4, 0, -24)
add2("amb", bunker(D(43)), S(43), -36)
add("radio", click((1200, 2400), dec=.005, q=6) + .3 * static(.15)[:ln(.06)], S(43) + .35, -.1, -20)
beats3 = np.arange(S(43), S(63) - 1e-6, 0.5)
for k, b in enumerate(beats3):
    add("pulse", pipe_hit(58, .7 + .3 * k / len(beats3)), b, 0, -8, send=.3)
# хор: Dies Irae по 1 с на ноту, повторы, растёт; сверху октава с плана 60
ch3 = []
t0 = 0.0
while t0 < S(63) - S(43):
    for f in DIES:
        if t0 >= S(63) - S(43):
            break
        ch3.append((t0, 1.0, f))
        t0 += 1.0
c3 = choir(ch3, voices=8, vowel=(700, 1150, 2600), octave=2)
c3 *= lenv(c3.shape[1], [(0, .35), (S(60) - S(43), .8), (S(63) - S(43), 1), (c3.shape[1] / SR, 1)])
add2("music", c3, S(43), -18)
c3b = choir([c for c in ch3 if c[0] >= S(60) - S(43)], voices=6, vowel=(700, 1150, 2600), octave=4)
add2("music", c3b, S(43), -24)
add("music", bowed(ch3), S(43), -.1, -16, send=.5)
for k in range(2):
    add("fol", footstep("slow"), S(44) + .4 + k * 1.0, 0, -14)
add("sfx", fire(D(45)), S(45), .3, -22)
add("sfx", alarm(D(46)), S(46), -.4, -30)
add("sfx", hum(D(46)), S(46), .2, -30)
fast = range(47, 59)
for n in fast:
    add("sfx", impact(.55 + .035 * (n - 47)), S(n), 0, -16)
add("sfx", whoosh(D(47)), S(47), 0, -22)
for k in range(4):
    add("fol", footstep("grit"), S(48) + .05 + k * .24, .2, -23)
add("sfx", hum(D(49)), S(49), 0, -24)
add("sfx", whoosh(.5), S(50), .3, -24)
add("fol", dust(.5, 900), S(51), -.2, -22)
add("fol", footstep("metal"), S(52) + .3, 0, -16)
add("sfx", sparks(D(53)), S(53), 0, -22)
s54, t54 = boom(1.5, 60, 30)
add("low", s54, S(54), 0, -6)
add("sfx", t54, S(54), 0, -8, send=.3)
for k in range(3):
    add("fol", footstep("metal"), S(55) + .05 + k * .3, .1, -22)
add("sfx", hp(white(ln(.1)), 800) * np.exp(-tt(ln(.1)) / .03), S(56), 0, -14)
add("sfx", hum(D(57)), S(57), 0, -22)
add2("sfx", np.array([grains(1.2, 500, 600, 4000, decay_pow=1.6), grains(1.2, 500, 600, 4000, decay_pow=1.6)]), S(58), -14)
add("low", thud(35, .5, 20), S(58), 0, -8)
rain_len = S(63) - S(59)
# пылевая буря после волны (на картинке — пыль и солдаты против зарева)
add2("amb", wind(rain_len, 90, 900, .9), S(59), -19)
add2("amb", wind(rain_len, 900, 4000, .6), S(59), -30)
add2("amb", np.array([grains(rain_len, int(220 * rain_len), 2500, 9000, (0.0005, 0.002)) for _ in range(2)]), S(59), -31)
nr2 = ln(D(62))
riser = np.zeros(nr2)
x = white(nr2)
hop = ln(.01)
zi = None
for k in range(0, nr2, hop):
    fc = 400 + 7000 * (k / nr2) ** 2
    s_ = sos("band", [fc * .7, fc * 1.3])
    if zi is None:
        zi = np.zeros((s_.shape[0], 2))
    riser[k:k + hop], zi = signal.sosfilt(s_, x[k:k + hop], zi=zi)
riser *= np.linspace(.1, 1, nr2) ** 2
tone = np.sin(2 * np.pi * np.cumsum(200 * 4 ** (tt(nr2) / D(62))) / SR) * np.linspace(0, 1, nr2) ** 2
add("sfx", norm(riser) * .8 + .4 * tone, S(62), 0, -12)
if not HAVE_VO:
    add("vo", whisper(1.0, sib_end=False), S(64) + .25, 0, -23)
if not HAVE_VO:
    add("vo", peak(whisper(1.0, sib_end=False), 1150, 8) * .5, S(64) + .25, 0, -30)

# ---- АКТ IV ----
add("slam", slam(4.5), S(65), 0, 0)
SEND["slam"][ln(S(65)):ln(S(65)) + ln(4.5)] += ST["slam"][0, ln(S(65)):ln(S(65)) + ln(4.5)] * .55
# после бури: ветер стихает, сыплется песок, далёкий гул
add2("amb", wind(D(67) + D(68), 120, 1100, .5) * lenv(ln(D(67) + D(68)), [(0, 1), (D(67), .7), (D(67) + D(68), .45)]), S(67), -24)
add("fol", grains(D(67) + D(68), 140, 2500, 8000, (0.0005, 0.002)), S(67), .3, -33)
add("low", lp(brown(ln(D(67) + D(68))), 90) * lenv(ln(D(67) + D(68)), [(0, .6), (D(67) + D(68), .3)]), S(67), 0, -24)
add("fol", footstep("slow"), S(67) + 1.4, 0, -18)                       # он останавливается
add("fol", footstep("metal"), S(69), 0, -10)
add("low", thud(40, .3, 15), S(69), 0, -10)
add2("amb", bunker(D(70)) * lenv(ln(D(70)), [(0, 0), (.6, 1), (D(70) - 1.2, 1), (D(70), 0)]), S(70), -33)
add("radio", ((0 if HAVE_VO else radio_voice(.9, 120)) + static(.9)) * lenv(ln(.9), [(0, 1), (.9, 1)]), S(70) + 1.1, -.15, -24)
add("radio", static(D(70) - .5) * lenv(ln(D(70) - .5), [(0, 1), (D(70) - 1.5, .6), (D(70) - .5, 0)]), S(70) + .4, -.15, -34)


# ================= ОЗВУЧКА (ElevenLabs) =================
def load_take(who):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(VO_DIR, f"{who}.mp3"), "-ac", "1", "-ar", str(SR),
                        "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, dtype=np.float32).astype(np.float64)


def doom_voice(x):
    """Сухо и близко + немного «маски»: короткое металлическое отражение и резонансы."""
    x = hp(x, 60)
    mask = sum(g * peak(x, f, q) for f, q, g in [(1100, 6, 1.0), (2300, 6, .7), (3400, 8, .4)])
    d = ln(0.011)
    comb = np.concatenate([np.zeros(d), x[:-d]]) * 0.35
    y = x + 0.22 * norm(mask) * np.max(np.abs(x)) + comb * 0.5
    return norm(np.tanh(1.6 * norm(y)))


def operator_voice(x):
    return norm(hp(x, 90))


def radio_line(x):
    y = radio(norm(hp(x, 200)), drive=2.5)
    n = len(y)
    y = np.concatenate([click((1200, 2400), dec=.005, q=6)[:ln(.04)] * .6, y,
                        hp(white(ln(.14)), 1500) * np.linspace(.5, 0, ln(.14))])   # тангента и хвост шумоподавителя
    return norm(y + 0.18 * static(len(y) / SR)[:len(y)])


if HAVE_VO:
    takes = {w: load_take(w) for w in ("doom", "operator", "radio")}
    proc = {"doom": (doom_voice, -7, .10), "operator": (operator_voice, -9, .18), "radio": (radio_line, -12, .05)}
    for n, off, who, t0, t1, text in VO:
        seg = takes[who][ln(t0):ln(t1)]
        seg = seg * np.interp(np.arange(len(seg)), [0, ln(.02), len(seg) - ln(.06), len(seg)], [0, 1, 1, 0])
        fn, gain, send = proc[who]
        out = fn(seg)
        if n == 67:                       # на ветру, на открытом месте
            send = .3
        # выравнивание диалога: в полосе речи реплика на 5 дБ над фоном (плюс ещё ~6 дБ даёт дакинг)
        a_, b_ = ln(S(n) + off), ln(S(n) + off) + len(out)
        bed = sum(ST[k][0, a_:b_].astype(np.float64) for k in ["amb", "fol", "sfx", "radio", "music", "pulse", "low"])
        band = lambda x: np.sqrt(np.mean(bp(x, 300, 4000) ** 2)) + 1e-9
        need = 20 * np.log10(band(bed)) + 10 - 20 * np.log10(band(out))
        lo = gain if n in (39, 64) else gain - 4
        gain = float(np.clip(need, lo, gain + 14))
        add("vo", out, S(n) + off, 0.0 if who != "radio" else -0.1, gain, send=send)


# ================= зал, вырезы тишины, мастер =================
def make_ir(sec, seed):
    r = np.random.default_rng(seed)
    n = ln(sec)
    t = tt(n)
    x = r.standard_normal(n)
    ir = lp(x, 600) * np.exp(-t / (sec * .3)) + .7 * bp(x, 600, 3500) * np.exp(-t / (sec * .18)) + \
        .35 * hp(x, 3500) * np.exp(-t / (sec * .09))
    ir[:ln(.006)] = 0
    return ir / np.sqrt(np.sum(ir ** 2))


IR = [make_ir(4.0, 7), make_ir(4.0, 8)]
verb = np.zeros((2, N), np.float32)
send_total = sum(SEND.values())
for c in range(2):
    verb[c] = signal.fftconvolve(send_total, IR[c])[:N] * db(-8)
ST["verb"] = verb


def mute_mask(t0, t1, fade=.003):
    m = np.ones(N, np.float32)
    a, b = ln(t0), ln(t1)
    m[a:b] = 0
    f = ln(fade)
    m[max(0, a - f):a] = np.linspace(1, 0, a - max(0, a - f))
    m[b:b + f] = np.linspace(0, 1, len(m[b:b + f]))
    return m


# (начало, конец, какие стемы НЕ глушить)
SILENCE = [
    (S(9), E(9), []),                         # тишина после обрыва эфира
    (S(39), E(39), ["vo"]),                   # «Преклонитесь.» в пустоте
    (S(40), S(42), ["deaf"]),                 # взрыв без звука
    (S(63), E(64), ["vo"]),                   # секунда тишины + «Дум не просит.»
]
for t0, t1, keep in SILENCE:
    m = mute_mask(t0, t1)
    for k in ST:
        if k not in keep:
            ST[k] *= m
ST["verb"] *= mute_mask(S(63), S(65))       # хвосты зала не возвращаются после секунды тишины
ST["slam"] *= np.interp(np.arange(N) / SR, [0, S(67) - .2, S(67) + 1.5, DUR], [1, 1, 0, 0])   # звон к 67 уходит

if HAVE_VO:
    env = lp(np.abs(ST["vo"][0].astype(np.float64)) + np.abs(ST["vo"][1]), 6, 1)
    env = env / (np.max(env) + 1e-9)
    duck = 1 - 0.6 * np.clip(env / 0.08, 0, 1)            # до −8 дБ под репликой
    for k in ["music", "pulse", "amb", "sfx", "fol", "radio"]:
        ST[k] *= duck.astype(np.float32)
    ST["low"] *= (1 - 0.3 * np.clip(env / 0.08, 0, 1)).astype(np.float32)
mix = sum(ST.values()).astype(np.float64)


def limiter(x, ceiling_db=-1.0, look_ms=5, release=0.12):
    """Пиковый лимитер по блокам 1 мс: упреждение 5 мс, мгновенная атака, плавный отпуск."""
    thr = db(ceiling_db)
    blk = SR // 1000
    nb = -(-x.shape[1] // blk)
    pad = np.zeros((2, nb * blk))
    pad[:, :x.shape[1]] = x
    pk = np.max(np.abs(pad).reshape(2, nb, blk), axis=(0, 2))
    pk = maximum_filter1d(pk, size=2 * look_ms + 1)
    gi = np.minimum(1, thr / np.maximum(pk, 1e-9))
    rel = np.exp(-1 / (release * 1000))
    g = np.empty(nb)
    cur = 1.0
    for i in range(nb):
        cur = gi[i] if gi[i] < cur else rel * cur + (1 - rel) * gi[i]
        g[i] = cur
    gs = np.interp(np.arange(x.shape[1]), np.arange(nb) * blk + blk / 2, g)
    return np.clip(x * gs, -thr, thr)


def write_wav(path, x):
    pcm = (np.clip(x, -1, 1).T * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def lufs(path):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true",
                          "-f", "null", "-"], capture_output=True, text=True).stderr
    summ = out[out.rfind("Summary:"):]
    i = float(summ.split("I:")[1].split("LUFS")[0])
    p = float(summ.split("Peak:")[1].split("dBFS")[0])
    return i, p


os.makedirs(os.path.join(HERE, "stems"), exist_ok=True)
out = os.path.join(HERE, "mix.wav")
gain = 1.0 / np.max(np.abs(mix))
for it in range(4):                                            # подгоняем к −14 LUFS лимитером
    master = limiter(mix * gain, -3.0)
    write_wav(out, master)
    I, P = lufs(out)
    print(f"  проход {it + 1}: {I:.1f} LUFS, пик {P:.1f} dBFS")
    if abs(I + 14) < 0.5:
        break
    gain *= db(-14 - I)
for k, v in ST.items():
    write_wav(os.path.join(HERE, "stems", f"{k}.wav"), v * gain)
print("ok")
