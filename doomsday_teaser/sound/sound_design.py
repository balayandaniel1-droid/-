#!/usr/bin/env python3
"""Саунд-дизайн 10-секундного тизера DOOMSDAY.

Всё синтезируется из шума, синусов и модального синтеза: никаких
нейросетей. В финальном трейлере эти стемы надо заменить или
усилить реальными записями из SFX-библиотек (см. README).

Таймлайн (24 fps, 240 кадров):
  0.00–4.00  нагнетание: суб-гул, ветер, металлический стон, дыхание, засасывание
  4.00       ВСПЫШКА: звук обрезается в ноль
  4.00–5.50  оглушение: только звон в ушах и глухой мусор (как под водой)
  5.50       ударная волна приходит с опозданием (БУМ) + обломки + шаги
  7.00–7.50  абсолютная цифровая тишина
  7.50       удар по титру: металл + суб-падение + хвост зала
  9.60–10.0  хвост гаснет
"""
import os
import sys
import wave

import numpy as np
from scipy import signal

SR = 48000
DUR = 10.0
N = int(SR * DUR)
t = np.arange(N) / SR
rng = np.random.default_rng(1953)

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
STEMS = os.path.join(OUT, "stems")
os.makedirs(STEMS, exist_ok=True)


# ---------- утилиты ----------
def db(x):
    return 10 ** (x / 20)


def env(points):
    """Кусочно-линейная огибающая: [(время, усиление), ...]."""
    ts, gs = zip(*points)
    return np.interp(t, ts, gs, left=gs[0], right=gs[-1])


def gate(t0, t1, fade=0.004):
    """1 внутри [t0, t1], короткие фейды 4 мс по краям: жёсткая склейка без щелчка."""
    return env([(t0 - fade, 0), (t0, 1), (t1, 1), (t1 + fade, 0)])


def bp(x, lo, hi, order=4):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, fc, order=4):
    sos = signal.butter(order, fc, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def hp(x, fc, order=2):
    sos = signal.butter(order, fc, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def white(n=N):
    return rng.standard_normal(n)


def brown(n=N):
    b = np.cumsum(white(n))
    return hp(b, 18) / (np.std(b) + 1e-9)


def norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def place(sig, at, length=N):
    """Положить короткий звук sig на таймлайн в момент at (сек)."""
    out = np.zeros(length)
    i = int(at * SR)
    j = min(length, i + len(sig))
    if i < length:
        out[i:j] = sig[: j - i]
    return out


def make_ir(seconds, damp_hi=0.35, seed=0):
    """Импульс зала: шум с экспоненциальным спадом, верха гаснут быстрее."""
    r = np.random.default_rng(seed)
    n = int(seconds * SR)
    tt = np.arange(n) / SR
    noise = r.standard_normal(n)
    low = lp(noise, 600) * np.exp(-tt / (seconds * 0.30))
    mid = bp(noise, 600, 3500) * np.exp(-tt / (seconds * 0.18))
    high = hp(noise, 3500) * np.exp(-tt / (seconds * damp_hi * 0.25))
    ir = low + 0.7 * mid + 0.35 * high
    # ранние отражения
    for d, g in [(0.011, 0.6), (0.023, 0.45), (0.037, 0.35), (0.052, 0.25)]:
        k = int(d * SR)
        ir[k] += g * 4
    ir[: int(0.004 * SR)] = 0  # pre-delay
    return ir / np.sqrt(np.sum(ir ** 2))


IR_L = make_ir(4.2, seed=11)
IR_R = make_ir(4.2, seed=12)


def reverb(x, wet_db=-12):
    l = signal.fftconvolve(x, IR_L)[:N]
    r = signal.fftconvolve(x, IR_R)[:N]
    g = db(wet_db)
    return np.stack([l * g, r * g])


def stereo(x, pan=0.0):
    """pan -1..1, равная мощность."""
    a = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)])


def resonator_bank(exc, freqs, qs, gains):
    y = np.zeros_like(exc)
    for f, q, g in zip(freqs, qs, gains):
        b, a = signal.iirpeak(f, q, fs=SR)
        y += g * signal.lfilter(b, a, exc)
    return y


# ---------- 1. суб-гул (0–4.0, затем возвращается после БУМа до 7.0) ----------
def sub_rumble():
    body = lp(brown(), 110) * 0.8
    tones = 0.5 * np.sin(2 * np.pi * 38 * t) + 0.35 * np.sin(2 * np.pi * 41.3 * t + 1.1)
    x = body + tones
    e = env([(0, 0), (0.20, 0), (1.5, db(-30)), (3.9, db(-15)), (4.0, db(-14))]) * gate(0.0, 4.0)
    tail = env([(5.5, db(-14)), (6.2, db(-18)), (7.0, db(-22))]) * gate(5.5, 7.0)
    return stereo(x * (e + tail))


# ---------- 2. ветер (экстерьер архива, 1.5–4.0) ----------
def wind():
    lfo_l = 0.6 + 0.4 * np.sin(2 * np.pi * 0.31 * t + rng.uniform(0, 6))
    lfo_r = 0.6 + 0.4 * np.sin(2 * np.pi * 0.27 * t + rng.uniform(0, 6))
    l = bp(white(), 250, 1600) * lfo_l
    r = bp(white(), 250, 1600) * lfo_r
    e = env([(1.4, 0), (2.0, db(-34)), (3.8, db(-30))]) * gate(1.4, 4.0)
    return np.stack([l * e, r * e]) * 0.5


# ---------- 3. металлический стон (корпус, балка) ----------
def metal_groan(at, length=1.9, f_start=46, f_end=29, pan=-0.3):
    n = int(length * SR)
    tt = np.arange(n) / SR
    f = f_start * (f_end / f_start) ** (tt / length)          # частота «трения» плывёт вниз
    f = f * (1 + 0.04 * rng.standard_normal(n).cumsum() / np.sqrt(n))
    phase = np.cumsum(f / SR)
    pulses = np.diff(np.floor(phase), prepend=0) * (0.6 + 0.4 * rng.random(n))
    exc = pulses + 0.05 * white(n)
    y = resonator_bank(exc, [118, 287, 455, 812, 1340], [40, 55, 60, 70, 80],
                       [1.0, 0.7, 0.5, 0.3, 0.15])
    y = lp(y, 2200)                                           # далеко: верхов нет
    y *= np.interp(tt, [0, 0.35, length * 0.7, length], [0, 1, 0.8, 0])
    sig = norm(y) * db(-22)
    s = place(sig, at)
    dry = stereo(s, pan)
    return dry + reverb(s, -6)


# ---------- 4. дыхание (близкий микрофон) ----------
def breath():
    # дрожащий выдох 1.65–2.35
    ex = bp(white(), 280, 2600) + 0.6 * bp(white(), 1100, 1500)
    trem = 1 + 0.25 * np.sin(2 * np.pi * 9 * t)
    e1 = env([(1.65, 0), (1.80, 1), (2.15, 0.6), (2.35, 0)]) * trem
    # вдох 2.60–3.55, обрывается: задержанное дыхание
    inh = bp(white(), 500, 5200) + 0.8 * bp(white(), 2300, 2900) + 0.5 * bp(white(), 1100, 1400)
    e2 = env([(2.60, 0), (3.20, 0.55), (3.52, 1.0), (3.55, 0)])
    x = ex * e1 * db(-27) + inh * e2 * db(-24)
    return stereo(x, 0.05)


# ---------- 5. засасывание (реверс хвоста) в вспышку на 4.00 ----------
def suck_back():
    n = int(1.6 * SR)
    burst = np.zeros(n)
    burst[:int(0.05 * SR)] = white(int(0.05 * SR))
    burst += 0.5 * place(np.sin(2 * np.pi * 50 * np.arange(int(0.3 * SR)) / SR), 0, n)
    tail = signal.fftconvolve(burst, IR_L[: n])[:n]
    rev = norm(tail[::-1])
    sig = np.zeros(N)
    end = int(4.0 * SR)
    sig[end - n:end] = rev
    sig *= gate(0, 4.0, fade=0.002)
    s = sig * db(-13)
    return np.stack([s, np.roll(s, 37)])


# ---------- 6. оглушение 4.0–5.5: звон в ушах + мусор «под водой» ----------
def deafness():
    ring = np.sin(2 * np.pi * 5300 * t) + 0.3 * np.sin(2 * np.pi * 5312 * t)
    e = env([(4.04, 0), (4.40, db(-40)), (5.30, db(-42)), (5.48, 0)])
    crackle = np.zeros(N)
    for _ in range(140):
        at = rng.uniform(4.15, 5.45)
        g = white(int(rng.uniform(0.004, 0.03) * SR))
        crackle += place(g * rng.uniform(0.2, 1.0), at)
    muffled = lp(crackle, 240, order=6) * gate(4.05, 5.5) * db(-20)
    return stereo(ring * e, 0) + stereo(muffled, 0)


# ---------- 7. запоздавшая ударная волна на 5.50 ----------
def boom(at=5.5):
    n = int(2.2 * SR)
    tt = np.arange(n) / SR
    f = 26 + (70 - 26) * np.exp(-tt / 0.18)
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.9)
    sub *= np.minimum(1, tt / 0.005)
    crack = white(n) * np.exp(-tt / 0.012)
    # тело: шум с плывущим вниз фильтром (кусками по 10 мс)
    body = np.zeros(n)
    noise = white(n)
    hop = int(0.01 * SR)
    zi = None
    for k in range(0, n, hop):
        fc = 150 + 5800 * np.exp(-(k / SR) / 0.25)
        sos = signal.butter(2, fc, fs=SR, output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        seg, zi = signal.sosfilt(sos, noise[k:k + hop], zi=zi)
        body[k:k + hop] = seg
    body *= np.exp(-tt / 0.6)
    sub_h = bp(np.tanh(5 * norm(sub)), 70, 420)            # гармоники суба: слышно и на телефоне
    x = norm(sub) * db(-2) + norm(sub_h) * db(-11) + norm(crack) * db(-8) + norm(body) * db(-7)
    s = place(x, at) * gate(0, 7.0)
    return stereo(s) + reverb(s, -9) * gate(0, 7.0)


def debris(t0=5.55, t1=7.0):
    out = np.zeros((2, N))
    for _ in range(520):
        u = rng.random()
        at = t0 + (t1 - t0) * (u ** 2.2)                   # плотность падает со временем
        ln = int(rng.uniform(0.002, 0.018) * SR)
        lo = rng.uniform(900, 4000)
        g = bp(white(ln + 64), lo, min(lo * 2.2, 20000), order=2)[64:]
        g *= np.exp(-np.arange(len(g)) / (0.3 * len(g)))
        out += stereo(place(g * rng.uniform(0.1, 1.0), at), rng.uniform(-0.9, 0.9))
    for _ in range(14):                                    # крупные куски: глухие удары
        at = rng.uniform(t0 + 0.05, t1 - 0.1)
        ln = int(0.25 * SR)
        tt = np.arange(ln) / SR
        th = np.sin(2 * np.pi * rng.uniform(70, 180) * tt) * np.exp(-tt / 0.05)
        out += stereo(place(th * rng.uniform(0.3, 0.8), at), rng.uniform(-0.6, 0.6))
    out = out / (np.max(np.abs(out)) + 1e-9) * db(-14)
    return out * gate(0, 7.0)


def footsteps(times=(6.05, 6.62)):
    out = np.zeros((2, N))
    for i, at in enumerate(times):
        ln = int(0.4 * SR)
        tt = np.arange(ln) / SR
        thud = np.sin(2 * np.pi * (48 + 30 * np.exp(-tt / 0.03)) * tt) * np.exp(-tt / 0.12)
        crunch = np.zeros(ln)
        for _ in range(70):
            k = int(rng.uniform(0, 0.12) * SR)
            gl = int(rng.uniform(0.001, 0.006) * SR)
            crunch[k:k + gl] += bp(white(gl + 64), 2000, 8000, order=2)[64:] * rng.uniform(0.2, 1)
        x = norm(thud) * db(-9) + norm(crunch) * db(-19)
        s = place(x, at)
        out += stereo(s, 0.1 * (-1) ** i) + reverb(s, -16)
    return out * gate(0, 7.0)


# ---------- 8. удар по титру на 7.50 ----------
def title_slam(at=7.5):
    n = N - int(at * SR)
    tt = np.arange(n) / SR
    # модальный синтез: удар по толстой стальной плите
    partials = [(92, 1.0, 3.2), (93.4, 0.6, 3.0), (247, 0.8, 2.4), (431, 0.6, 1.8),
                (618, 0.5, 1.4), (897, 0.35, 1.0), (1189, 0.3, 0.8), (1563, 0.2, 0.6),
                (2047, 0.15, 0.45), (2711, 0.1, 0.3), (3420, 0.08, 0.2)]
    metal = np.zeros(n)
    for f, a, tau in partials:
        metal += a * np.sin(2 * np.pi * f * tt + rng.uniform(0, 6)) * np.exp(-tt / tau)
    metal *= np.minimum(1, tt / 0.0015)
    f = 30 + (58 - 30) * np.exp(-tt / 0.35)
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 1.4) * np.minimum(1, tt / 0.004)
    trans = white(n) * np.exp(-tt / 0.006)
    sub_h = bp(np.tanh(5 * norm(sub)), 70, 420)
    x = norm(metal) * db(-5) + norm(sub) * db(-1.5) + norm(sub_h) * db(-12) + norm(hp(trans, 800)) * db(-6)
    s = np.zeros(N)
    s[int(at * SR):] = x
    out = stereo(s) + reverb(s, -7)
    return out * env([(0, 1), (9.55, 1), (10.0, 0)])


# ---------- сборка ----------
stems = {
    "01_sub_rumble": sub_rumble(),
    "02_wind": wind(),
    "03_metal_groan": metal_groan(0.45) + metal_groan(2.35, 1.6, 52, 34, 0.35),
    "04_breath": breath(),
    "05_suck_back": suck_back(),
    "06_deafness": deafness(),
    "07_boom": boom(),
    "08_debris": debris(),
    "09_footsteps": footsteps(),
    "10_title_slam": title_slam(),
}

# тишина 7.00–7.50 — жёстко, во всех стемах кроме тайтла (у него звук начинается с 7.5)
silence = 1 - gate(7.0, 7.5, fade=0.003)
for k in stems:
    if k != "10_title_slam":
        stems[k] = stems[k] * silence
# в момент вспышки (4.00) всё, что было до неё, обрезается
for k in ["01_sub_rumble", "02_wind", "03_metal_groan", "04_breath"]:
    pre = gate(0, 4.0, fade=0.002)
    post = gate(5.5, 10.0, fade=0.002)
    stems[k] = stems[k] * (pre + post)


def write_wav(path, x):
    x = np.clip(x, -1, 1)
    pcm = (x.T * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


mix = sum(stems.values())
peak = np.max(np.abs(mix))
gain = db(-1.0) / peak
mix = np.tanh(mix * gain * 1.15) / np.tanh(1.15)   # мягкое насыщение шины вместо лимитера
mix *= db(-1.0) / np.max(np.abs(mix))

for k, v in stems.items():
    write_wav(os.path.join(STEMS, k + ".wav"), v * gain)
write_wav(os.path.join(OUT, "mix.wav"), mix)
print("ok: peak gain %.2f dB, stems: %d" % (20 * np.log10(gain), len(stems)))
