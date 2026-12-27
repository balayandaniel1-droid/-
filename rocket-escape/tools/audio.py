"""Synthesises every sound of the game from scratch: python tools/audio.py [name ...] -> assets/audio/*.ogg
Needs numpy and ffmpeg. Names match src/shared/Config/Sounds.luau. No samples, so there is nobody else's audio inside."""
import os, subprocess, sys
import numpy as np

R = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(7)


def t(sec): return np.arange(int(sec * R)) / R
def note(n): return 440 * 2 ** ((n - 69) / 12)
def env(sec, attack=.004, decay=6.0): x = t(sec); return np.minimum(x / attack, 1) * np.exp(-decay * x / sec) * np.minimum((sec - x) / .01, 1).clip(0)
def sweep(a, b, sec, curve=1.0): k = (t(sec) / sec) ** curve; return np.sin(2 * np.pi * np.cumsum(a * (b / a) ** k) / R)
def osc(f, sec, shape="sine", detune=0.0):
    p = f * (1 + detune) * t(sec)
    if shape == "sine": return np.sin(2 * np.pi * p)
    if shape == "tri": return 2 * np.abs(2 * (p % 1) - 1) - 1
    # band-limited saw: harmonics below 9 kHz only
    out = np.zeros(len(p))
    for k in range(1, max(2, min(24, int(9000 / f)))): out += np.sin(2 * np.pi * k * p) / k
    return out * .6


def filt(x, lo=None, hi=None, circular=False):
    """Smooth band filter in the frequency domain."""
    n = len(x) if circular else len(x) * 2
    s, f = np.fft.rfft(x, n), np.fft.rfftfreq(n, 1 / R)
    if hi: s = s / np.sqrt(1 + (f / hi) ** 6)
    if lo: s = s * np.sqrt((f / lo) ** 4 / (1 + (f / lo) ** 4))
    return np.fft.irfft(s, n)[:len(x)]
def noise(sec, lo=None, hi=None): return filt(rng.standard_normal(int(sec * R)), lo, hi)
def add(base, x, at=0.0, gain=1.0):
    i = int(at * R); n = min(len(x), len(base) - i)
    if n > 0: base[i:i + n] += x[:n] * gain
    return base
def bell(f, sec): return (osc(f, sec) + .45 * osc(f * 2.01, sec) * np.exp(-6 * t(sec)) + .2 * osc(f * 3.98, sec) * np.exp(-12 * t(sec))) * env(sec, .003, 5)
def chime(notes, step, sec, total):
    x = np.zeros(int(total * R))
    for i, n in enumerate(notes): add(x, bell(note(n), sec), i * step)
    return x
def room(x, amount=.25, sec=.7):
    tail = noise(sec, 300, 5000) * np.exp(-7 * t(sec) / sec)
    n = len(x) + len(tail)
    wet = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(tail, n), n)
    return np.concatenate([x, np.zeros(len(tail))]) + wet / (np.abs(wet).max() + 1e-9) * np.abs(x).max() * amount
def loopable(x, fade=.5):
    """The end is cross-faded into the beginning, so the loop has no click."""
    n = int(fade * R); k = np.linspace(0, 1, n)
    y = x[:-n].copy(); y[:n] = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return y


def click(): return osc(1100, .07) * env(.07, .002, 7) + .5 * osc(1750, .07) * env(.07, .001, 12)
def open_(): return sweep(420, 980, .16, .6) * env(.16, .01, 4) + .25 * noise(.16, 2500, 7000) * env(.16, .02, 5)
def coin(): return add(add(np.zeros(int(.34 * R)), bell(note(88), .12)), bell(note(93), .26), .055)
def buy(): return room(chime([76, 79, 84], .06, .35, .55) + add(np.zeros(int(.55 * R)), noise(.05, 1500, 6000) * env(.05), 0, .25), .15)
def reward(): return room(chime([72, 76, 79, 84, 88], .075, .5, .95), .25)
def rare():
    x = chime([67, 72, 76, 79, 84, 88, 91], .085, .9, 1.7)
    return room(add(x, sweep(1500, 5200, .9) * env(.9, .3, 3), .3, .08), .4, 1.2)
def error(): return add(add(np.zeros(int(.3 * R)), osc(note(57), .13, "tri") * env(.13, .004, 3)), osc(note(52), .17, "tri") * env(.17, .004, 3), .12)
def beep(): return (osc(880, .16) + .3 * osc(1760, .16)) * np.minimum(t(.16) / .004, 1) * np.minimum((.16 - t(.16)) / .05, 1)
def ignition():
    x = noise(2.6, 30, 900) * np.minimum(t(2.6) / .05, 1) * np.exp(-1.1 * t(2.6)) * 1.3
    add(x, sweep(120, 34, .7, .5) * env(.7, .003, 4), 0, 2.2)
    add(x, noise(1.8, 900, 5000) * np.exp(-3 * t(1.8)), 0, .35)
    return np.tanh(x * 1.3) * np.minimum((2.6 - t(2.6)) / .5, 1)
def engine():
    s = 4.5; x = noise(s, 40, 420) * 1.2 + noise(s, 700, 2600) * .16
    x += .35 * np.sin(2 * np.pi * 46 * t(s)) + .2 * np.sin(2 * np.pi * 92 * t(s) + 1)
    return loopable(np.tanh(x * (1 + .12 * np.sin(2 * np.pi * 7 * t(s)))))
def boost():
    x = noise(.9, 500, 7000) * np.minimum(t(.9) / .06, 1) * np.exp(-3.4 * t(.9))
    return x * .8 + .5 * sweep(180, 900, .9, .5) * env(.9, .03, 3.5)
def ring(): return room(chime([84, 91], .05, .45, .55), .2, .5)
def hit():
    x = np.tanh(noise(.5, 60, 1800) * np.exp(-11 * t(.5)) * 3)
    return add(x, sweep(190, 45, .35, .5) * env(.35, .002, 4), 0, 1.3)
def world():
    x = noise(1.7, 250, 3500) * np.sin(np.pi * t(1.7) / 1.7) ** 2 * .5
    add(x, sweep(160, 1300, 1.5, 1.4) * np.sin(np.pi * t(1.5) / 1.5), .05, .35)
    return room(add(x, chime([79, 84, 91], .09, .6, .8), .95, .6)[:int(1.75 * R)], .3)
def rebirth():
    x = np.zeros(int(3.4 * R))
    add(x, sweep(70, 700, 1.3, 1.8) * (t(1.3) / 1.3) ** 2, 0, .6)
    add(x, noise(1.3, 400, 6000) * (t(1.3) / 1.3) ** 3, 0, .5)
    add(x, sweep(150, 36, 1, .4) * env(1, .003, 3.5), 1.33, 1.5)
    add(x, noise(1.4, 200, 7000) * np.exp(-3.5 * t(1.4)), 1.33, .5)
    return room(add(x, chime([60, 67, 72, 76, 79, 84, 91], .07, 1.3, 1.9), 1.4, .8), .4, 1.3)


def song(bpm, bars, chords, lead, energy):
    """Loop of `bars` bars. Tails wrap around to the beginning."""
    beat = 60 / bpm; n = int(round(bars * 4 * beat * R)); mix = np.zeros((n, 2))
    def put(x, at, gain, pan=0.0):
        idx = (int(at * R) + np.arange(len(x))) % n
        for ch, g in ((0, 1 - max(pan, 0)), (1, 1 + min(pan, 0))): np.add.at(mix[:, ch], idx, x * gain * g)
    for bar in range(bars):
        root, tones = chords[bar % len(chords)]
        start = bar * 4 * beat; length = 4 * beat + .5
        for i, tone in enumerate(tones):  # soft pad
            f = note(root + 12 + tone); x = t(length)
            swell = np.minimum(x / .5, 1) * np.minimum((length - x) / .5, 1)
            pad = filt(osc(f, length, "saw", .0015) + osc(f, length, "saw", -.0017), 120, 1300) * swell
            put(pad, start, .045, (-.5, 0, .5, .2)[i % 4])
        steps = 8 if energy else 4  # bass
        for s in range(steps):
            at = start + s * 4 * beat / steps; sec = 4 * beat / steps * .92
            put((osc(note(root - 12), sec) + .35 * osc(note(root), sec, "tri")) * env(sec, .008, 2.2), at, .26 if energy else .2)
        for s in range(16):  # arpeggio
            if not energy and s % 2 and bar % 4 < 2: continue
            tone = tones[(s * 3 + bar) % len(tones)] + 24 + 12 * ((s // 4) % 2)
            pluck = (osc(note(root + tone), .32, "tri") + .3 * osc(note(root + tone) * 2, .32)) * env(.32, .003, 6)
            for echo in range(3): put(pluck, start + s * beat / 4 + echo * beat * .75, .075 * .45 ** echo, (.45, -.45, .3)[echo])
        for at, tone, sec in lead[bar % len(lead)]:  # melody
            x = t(sec * beat + .35)
            f = note(tone) * (1 + .004 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(x / .3, 1))
            v = np.sin(2 * np.pi * np.cumsum(f) / R) + .25 * np.sin(4 * np.pi * np.cumsum(f) / R)
            v *= np.minimum(x / .03, 1) * np.exp(-1.2 * x) * np.minimum((x[-1] - x) / .2, 1)
            for echo in range(3): put(v, start + at * beat + echo * beat * .75, .12 * .4 ** echo, (0, .5, -.5)[echo])
        for q in range(4):  # drums
            at = start + q * beat
            if energy or q % 2 == 0: put(sweep(150, 44, .24, .4) * env(.24, .002, 4.5), at, .42 if energy else .3)
            if q % 2: put(noise(.17, 700, 7000) * env(.17, .001, 6), at, .1 if energy else .05)
            for h in range(2 if energy else 1): put(noise(.05, 6000, 14000) * env(.05, .001, 6), at + beat / 2 * (h if energy else 1), .05, .3)
    return mix


C, M = [0, 4, 7, 11], [0, 3, 7, 10]
def music():
    lead = [[(0, 79, 1.5), (2, 76, 1)], [(0, 74, 2)], [(0, 72, 1), (1.5, 74, 1), (3, 76, 1)], [], [(0, 79, 1), (1.5, 83, 1.5)], [(0, 81, 2), (3, 79, 1)], [(0, 76, 1.5), (2, 74, 1.5)], []]
    return song(92, 16, [(48, C), (45, M), (41, C), (43, [0, 4, 7, 9])], lead, False)
def flightMusic():
    lead = [[(0, 76, .5), (.75, 79, .5), (1.5, 81, 1), (3, 79, .5)], [(0, 83, 1.5), (2, 81, 1)], [(0, 79, .5), (.75, 81, .5), (1.5, 84, 1.5)], [(0, 83, 1), (2, 79, 1.5)]]
    return song(132, 16, [(45, M), (41, C), (48, C), (43, [0, 4, 7, 9])], lead, True)


ALL = dict(click=click, open=open_, coin=coin, buy=buy, reward=reward, rare=rare, error=error, beep=beep, ignition=ignition, engine=engine, boost=boost, ring=ring, hit=hit, world=world, rebirth=rebirth, music=music, flightMusic=flightMusic)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ALL:
        x = ALL[name]()
        x = x / np.abs(x).max() * .89
        channels = 1 if x.ndim == 1 else 2
        path = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(channels), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", path], input=x.astype("<f4").tobytes(), check=True)
        jump = float(np.abs(x[0] - x[-1]).max())
        print(f"{name:12} {len(x) / R:6.2f}s rms {np.sqrt((x ** 2).mean()):.3f} ends differ by {jump:.3f} {os.path.getsize(path) // 1024} KB")
