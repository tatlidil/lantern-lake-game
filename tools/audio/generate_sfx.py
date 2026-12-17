#!/usr/bin/env python3
"""Generates Lantern Lake's ORIGINAL sounds (16-bit mono WAV, 22.05 kHz):
  assets/audio/sfx/        effects and footsteps
  assets/audio/ambience/   seamless ambience beds (loop points in a WAV "smpl" chunk), birds, night calls
  assets/audio/music/      instrument notes for the generative music (scripts/audio/music_director.gd)

Run from the project root:  python3 tools/audio/generate_sfx.py
Pure Python, deterministic (fixed noise seeds): same code -> same files. Every sound is synthesized
here (oscillators, noise, simple filters, Karplus-Strong strings); nothing is sampled or recorded.
Helpers and the base instruments come from DiscoDino's generator.
"""
import math
import os
import struct

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")
OUT_AMB = os.path.join(ROOT, "assets", "audio", "ambience")
OUT_MUSIC = os.path.join(ROOT, "assets", "audio", "music")
RATE = 22050


class Noise:
    """Deterministic white noise in -1..1 (xorshift)."""

    def __init__(self, seed):
        self.s = seed * 2654435761 & 0xFFFFFFFF or 1

    def __call__(self):
        s = self.s
        s ^= (s << 13) & 0xFFFFFFFF
        s ^= s >> 17
        s ^= (s << 5) & 0xFFFFFFFF
        self.s = s & 0xFFFFFFFF
        return self.s / 2147483648.0 - 1.0


class BandPass:
    """RBJ biquad band-pass (constant peak gain); the centre frequency may change every sample."""

    def __init__(self, q):
        self.q = q
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0

    def __call__(self, x, f0):
        w = 2 * math.pi * max(20.0, min(f0, RATE * 0.45)) / RATE
        alpha = math.sin(w) / (2 * self.q)
        b0, b2 = alpha, -alpha
        a0, a1, a2 = 1 + alpha, -2 * math.cos(w), 1 - alpha
        y = (b0 * x + b2 * self.x2 - a1 * self.y1 - a2 * self.y2) / a0
        self.x2, self.x1 = self.x1, x
        self.y2, self.y1 = self.y1, y
        return y


class LowPass:
    def __init__(self):
        self.y = 0.0

    def __call__(self, x, cutoff):
        a = 1.0 - math.exp(-2 * math.pi * cutoff / RATE)
        self.y += a * (x - self.y)
        return self.y


def env(t, dur, attack=0.01, release=None):
    """Attack-decay envelope: linear attack, then an exponential-ish fade to 0 at `dur`."""
    if t < attack:
        return t / attack
    if release is None:
        release = dur - attack
    k = (t - (dur - release)) / max(release, 1e-4)
    return 1.0 if k < 0 else max(0.0, 1.0 - k) ** 1.6


def lerp(a, b, t):
    return a + (b - a) * t


def render(dur, fn):
    n = int(RATE * dur)
    return [fn(i / RATE, i / max(1, n - 1)) for i in range(n)]


def normalize(samples, peak=0.85):
    m = max(1e-6, max(abs(s) for s in samples))
    return [s / m * peak for s in samples]


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] if i < len(p) else 0.0 for p in parts) for i in range(n)]


def delay(samples, seconds):
    return [0.0] * int(RATE * seconds) + samples


def echo(samples, seconds, gain, repeats=3):
    """Simple feedback-free echo (distant calls over the lake)."""
    out = list(samples)
    for k in range(1, repeats + 1):
        out = mix(out, [s * gain ** k for s in delay(samples, seconds * k)])
    return out


def karplus(freq, dur, seed, decay=0.996, bright=0.5):
    """Karplus-Strong plucked string: a noise burst circulating through an averaging delay line."""
    nz, lp = Noise(seed), LowPass()
    n = max(2, int(round(RATE / freq)))
    buf = [lp(nz(), 1200 + 5000 * bright) for _ in range(n)]
    out = []
    i = 0
    for _ in range(int(RATE * dur)):
        a = buf[i % n]
        b = buf[(i + 1) % n]
        v = (a + b) * 0.5 * decay
        buf[i % n] = v
        out.append(a)
        i += 1
    return out


# ---------------------------------------------------------------- effects

def pickup_stick():
    """Picking up a twig: a short leaf rustle and a light wooden tick."""
    nz, bp, bp2 = Noise(61), BandPass(1.2), BandPass(6.0)

    def f(t, u):
        n = nz()
        rustle = bp(n, 3000) * env(t, 0.16, 0.01, 0.12) * 0.7
        tick = bp2(n, 1250) * math.exp(-max(0.0, t - 0.05) * 60) * (1.0 if t > 0.05 else 0.0) * 2.0
        return rustle + tick
    return normalize(render(0.22, f), 0.55)


def ignite():
    """Lighting the campfire: a soft rising whoosh with a warm low bloom and first crackles."""
    nz, bp, lp = Noise(62), BandPass(0.9), LowPass()

    def f(t, u):
        n = nz()
        whoosh = bp(n, lerp(400, 1800, min(1.0, t / 0.5))) * env(t, 1.1, 0.25, 0.8)
        bloom = lp(n, 160) * 3.0 * env(t, 1.1, 0.3, 0.7)
        pop = (1.0 if abs(n) > 0.995 and t > 0.3 else 0.0) * math.exp(-(t - 0.3) * 2)
        return whoosh + bloom + pop * 0.8
    return normalize(render(1.2, f), 0.6)


def add_wood():
    """A branch dropped on the fire: a woody thunk and a burst of crackles."""
    nz, bp, bp2 = Noise(63), BandPass(5.0), BandPass(1.0)

    def f(t, u):
        n = nz()
        thunk = bp(n, 420) * math.exp(-t * 28) * 3.0 + math.sin(2 * math.pi * 150 * t) * math.exp(-t * 30) * 0.6
        crackle = bp2(n, 2600) * (1.0 if abs(n) > 0.97 else 0.0) * 3.0 * math.exp(-t * 3)
        return thunk + crackle
    return normalize(render(0.6, f), 0.55)


def sit():
    """Sitting down on a log: a cloth rustle and a soft bump."""
    nz, bp, lp = Noise(64), BandPass(0.8), LowPass()

    def f(t, u):
        n = nz()
        cloth = bp(n, lerp(1800, 900, u)) * env(t, 0.3, 0.04, 0.2) * 0.6
        bump = lp(n, 140) * 4.0 * (math.exp(-(t - 0.18) * 30) if t > 0.18 else 0.0)
        return cloth + bump
    return normalize(render(0.32, f), 0.45)


def ui_tick():
    """Soft wooden UI click."""
    nz, bp = Noise(65), BandPass(8.0)

    def f(t, u):
        return bp(nz(), 1500) * math.exp(-t * 70) * 3 + math.sin(2 * math.pi * 880 * t) * math.exp(-t * 50) * 0.3
    return normalize(render(0.08, f), 0.4)


def fail_soft():
    """Not enough wood: two low muted wooden knocks (never harsh)."""
    def knock(f0):
        nz, bp = Noise(int(f0)), BandPass(7.0)
        return render(0.12, lambda t, u: bp(nz(), f0) * math.exp(-t * 45) * 3)
    return normalize(mix(knock(500), delay(knock(380), 0.11)), 0.4)


# ---------------------------------------------------------------- M1: gathering, crafting, fishing, cooking

def chop():
    """Stone axe biting into a trunk: a sharp knock, a woody body and a little leaf shiver."""
    nz, bp, bp2, bp3 = Noise(70), BandPass(9.0), BandPass(4.0), BandPass(1.2)

    def f(t, u):
        n = nz()
        crack = bp2(n, 2200) * math.exp(-t * 90) * 2.5
        body = bp(n, 260) * math.exp(-t * 22) * 5.0 + math.sin(2 * math.pi * 180 * t) * math.exp(-t * 30) * 0.5
        leaves = bp3(n, 3400) * env(t, 0.5, 0.05, 0.4) * 0.25
        return crack + body + leaves
    return normalize(render(0.5, f), 0.7)


def timber():
    """A tree going down: a slow wooden creak, rushing leaves and a soft heavy thud."""
    nz, bp, bp2, lp = Noise(71), BandPass(14.0), BandPass(0.9), LowPass()
    ph = [0.0]

    def f(t, u):
        n = nz()
        creak = 0.0
        if t < 0.9:
            ph[0] += lerp(160, 95, t / 0.9) / RATE
            creak = bp((1.0 if (ph[0] % 1.0) < 0.15 else 0.0), lerp(700, 420, t / 0.9)) * 3.0 * env(t, 0.9, 0.1, 0.3)
        rush = bp2(n, lerp(1800, 3200, min(1.0, max(0.0, (t - 0.6) / 0.6)))) * env(max(0.0, t - 0.6), 0.9, 0.3, 0.5) * (1.0 if t > 0.6 else 0.0) * 0.8
        thud = lp(n, 120) * 9.0 * (math.exp(-(t - 1.25) * 9) if t > 1.25 else 0.0)
        return creak + rush + thud
    return normalize(render(1.9, f), 0.7)


def pull_grass():
    """Pulling a handful of tall grass: a short fibrous tear."""
    nz, bp = Noise(72), BandPass(1.6)

    def f(t, u):
        n = nz()
        gate = 1.0 if (int(t * 180) % 3) else 0.35
        return bp(n, lerp(2600, 1600, u)) * gate * env(t, 0.26, 0.02, 0.2)
    return normalize(render(0.28, f), 0.5)


def berry_pick():
    nz, bp = Noise(73), BandPass(1.0)

    def pop(t0, f0):
        return delay(render(0.06, lambda t, u: math.sin(2 * math.pi * lerp(f0, f0 * 1.6, u) * t) * math.exp(-t * 60)), t0)
    rustle = render(0.25, lambda t, u: bp(nz(), 2800) * env(t, 0.25, 0.02, 0.2) * 0.5)
    return normalize(mix(rustle, pop(0.08, 900), pop(0.17, 1100)), 0.5)


def bell_note(freq, dur, decay=3.0):
    def f(t, u):
        return (math.sin(2 * math.pi * freq * t) * math.exp(-t * decay)
                + math.sin(2 * math.pi * freq * 2.76 * t) * math.exp(-t * decay * 2.5) * 0.25) * min(1.0, t / 0.003)
    return render(dur, f)


def craft():
    """Something made: three wooden knocks and a small two-note chime."""
    def knock(f0, seed):
        nz, bp = Noise(seed), BandPass(8.0)
        return render(0.1, lambda t, u: bp(nz(), f0) * math.exp(-t * 50) * 3)
    parts = [knock(420, 1), delay(knock(480, 2), 0.12), delay(knock(400, 3), 0.24),
             delay([x * 0.35 for x in bell_note(784, 0.9)], 0.38), delay([x * 0.35 for x in bell_note(1047, 1.0)], 0.5)]
    return normalize(mix(*parts), 0.55)


def place():
    """Setting something down on the grass: a soft thump and a rustle."""
    nz, lp, bp = Noise(74), LowPass(), BandPass(1.0)

    def f(t, u):
        n = nz()
        return lp(n, 160) * 5.0 * math.exp(-t * 18) + bp(n, 2400) * env(t, 0.25, 0.02, 0.2) * 0.3
    return normalize(render(0.3, f), 0.55)


def chest_open():
    """Old hinges: a short rising creak and the lid knocking back."""
    nz, bp, bp2 = Noise(75), BandPass(18.0), BandPass(8.0)
    ph = [0.0]

    def f(t, u):
        ph[0] += lerp(70, 140, min(1.0, t / 0.35)) / RATE
        creak = bp((1.0 if (ph[0] % 1.0) < 0.2 else 0.0), lerp(900, 1300, min(1.0, t / 0.35))) * 2.5 * env(t, 0.4, 0.03, 0.15)
        knock = bp2(nz(), 330) * (math.exp(-(t - 0.4) * 35) if t > 0.4 else 0.0) * 3.0
        return creak + knock
    return normalize(render(0.6, f), 0.5)


def chest_close():
    nz, bp = Noise(76), BandPass(7.0)
    return normalize(render(0.2, lambda t, u: bp(nz(), 300) * math.exp(-t * 30) * 3
                            + math.sin(2 * math.pi * 120 * t) * math.exp(-t * 35) * 0.5), 0.5)


def cast():
    """Casting: a rod swish and the line zipping out."""
    nz, bp = Noise(77), BandPass(1.4)

    def f(t, u):
        swish = bp(nz(), lerp(3500, 900, min(1.0, t / 0.25))) * env(t, 0.3, 0.05, 0.2)
        zip_ = math.sin(2 * math.pi * lerp(2600, 1900, u) * t) * 0.08 * (1.0 if t > 0.12 else 0.0) * (1 - u)
        return swish + zip_
    return normalize(render(0.5, f), 0.5)


def plop():
    """The bobber landing on the water."""
    nz, bp = Noise(78), BandPass(1.2)
    ph = [0.0]

    def f(t, u):
        ph[0] += lerp(700, 260, min(1.0, t / 0.08)) / RATE
        return math.sin(2 * math.pi * ph[0]) * math.exp(-t * 30) + bp(nz(), 2600) * env(t, 0.25, 0.005, 0.2) * 0.4
    return normalize(render(0.3, f), 0.5)


def nibble():
    ph = [0.0]

    def f(t, u):
        ph[0] += lerp(1100, 1700, u) / RATE
        return math.sin(2 * math.pi * ph[0]) * math.exp(-t * 55)
    return normalize(render(0.09, f), 0.35)


def bite():
    """A real bite: the bobber pulled under with a deep bloop and a splash."""
    nz, bp = Noise(79), BandPass(1.0)
    ph = [0.0]

    def f(t, u):
        ph[0] += lerp(380, 140, min(1.0, t / 0.15)) / RATE
        return math.sin(2 * math.pi * ph[0]) * math.exp(-t * 14) * 1.2 + bp(nz(), 1800) * env(t, 0.4, 0.01, 0.35) * 0.6
    return normalize(render(0.45, f), 0.65)


def reel_tick():
    nz, bp = Noise(80), BandPass(6.0)
    return normalize(render(0.03, lambda t, u: bp(nz(), 3200) * math.exp(-t * 200) * 3), 0.35)


def splash():
    nz, bp, lp = Noise(81), BandPass(0.8), LowPass()

    def f(t, u):
        n = nz()
        return bp(n, lerp(2600, 1400, u)) * env(t, 0.55, 0.01, 0.5) + lp(n, 300) * 2.0 * math.exp(-t * 12)
    return normalize(render(0.6, f), 0.55)


def catch():
    """Fish landed: a bright little arpeggio on the music-box bell."""
    notes = [523.25, 659.25, 783.99, 1046.5]
    return normalize(mix(*[delay([x * 0.5 for x in bell_note(f0, 1.4, 2.6)], i * 0.09) for i, f0 in enumerate(notes)]), 0.55)


def escape():
    """The fish got away: two soft falling notes (never harsh)."""
    return normalize(mix([x * 0.5 for x in bell_note(392.0, 0.8, 4)], delay([x * 0.5 for x in bell_note(329.6, 1.0, 3.5)], 0.18)), 0.45)


def sizzle():
    """Food on the fire: fat crackle and hiss that settles."""
    nz, bp, bp2 = Noise(82), BandPass(0.7), BandPass(3.0)

    def f(t, u):
        n = nz()
        hiss = bp(n, 5200) * env(t, 1.3, 0.08, 1.0) * 0.6
        crack = bp2(n, 3000) * (1.0 if abs(n) > 0.96 else 0.0) * 3.0 * (1 - u)
        return hiss + crack
    return normalize(render(1.3, f), 0.5)


def eat():
    """Two cosy munches."""
    def munch(seed):
        nz, bp = Noise(seed), BandPass(1.3)
        return render(0.12, lambda t, u: bp(nz(), 1500) * (1.0 if int(t * 400) % 3 else 0.3) * math.exp(-t * 22))
    return normalize(mix(munch(1), delay(munch(2), 0.22)), 0.5)


def lantern():
    """A lantern relit: a soft whoosh and a warm bell chord that rings out."""
    nz, bp = Noise(83), BandPass(0.9)
    whoosh = render(0.8, lambda t, u: bp(nz(), lerp(500, 2200, u)) * env(t, 0.8, 0.3, 0.4) * 0.6)
    chord = mix(*[delay([x * 0.4 for x in bell_note(f0, 3.0, 1.2)], 0.35 + i * 0.05) for i, f0 in enumerate((523.25, 659.25, 783.99, 1046.5))])
    return normalize(mix(whoosh, chord), 0.6)


def page():
    nz, bp = Noise(84), BandPass(1.5)
    return normalize(render(0.18, lambda t, u: bp(nz(), lerp(3000, 5000, u)) * math.sin(math.pi * u)), 0.35)


def pop():
    ph = [0.0]

    def f(t, u):
        ph[0] += lerp(620, 980, u) / RATE
        return math.sin(2 * math.pi * ph[0]) * math.exp(-t * 35)
    return normalize(render(0.1, f), 0.35)


# ---------------------------------------------------------------- mini-games and events

def meteor():
    """A shooting star: a faint high shimmer sliding down."""
    ph = [0.0]
    nz, bp = Noise(90), BandPass(3.0)

    def f(t, u):
        ph[0] += lerp(3400, 1800, u) / RATE
        return (math.sin(2 * math.pi * ph[0]) * 0.4 + bp(nz(), lerp(6000, 3000, u)) * 0.6) * math.sin(math.pi * u) ** 1.5
    return normalize(render(0.9, f), 0.3)


def wish():
    """A wish made: a quick sparkling run up the music-box bell."""
    notes = [1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
    return normalize(mix(*[delay([x * 0.4 for x in bell_note(f0, 1.2, 3.5)], i * 0.06) for i, f0 in enumerate(notes)]), 0.45)


def aurora():
    """The northern lights: a slow, airy chord swelling in and out."""
    ph = [0.0, 0.0, 0.0]
    lp = LowPass()

    def f(t, u):
        s0 = 0.0
        for i, fr in enumerate((220.0, 277.2, 329.6)):
            ph[i] += fr * (1 + 0.003 * math.sin(t * 2 + i)) / RATE
            s0 += math.sin(2 * math.pi * ph[i]) + 0.3 * math.sin(4 * math.pi * ph[i])
        return lp(s0, 900) * math.sin(math.pi * u) ** 2
    return normalize(render(6.0, f), 0.35)


def merchant_bell():
    """The merchant's little hand bell: three bright rings."""
    return normalize(mix(*[delay([x * 0.5 for x in bell_note(1568.0 if i % 2 == 0 else 1760.0, 0.9, 5)], i * 0.14) for i in range(3)]), 0.45)


def trade():
    """A fair trade: a wooden knock, a soft clink and a happy two-note chime."""
    nz, bp = Noise(91), BandPass(8.0)
    knock = render(0.1, lambda t, u: bp(nz(), 380) * math.exp(-t * 45) * 3)
    clink = [x * 0.3 for x in bell_note(2400.0, 0.4, 12)]
    chime = mix(delay([x * 0.35 for x in bell_note(784.0, 0.8)], 0.12), delay([x * 0.35 for x in bell_note(1175.0, 1.0)], 0.24))
    return normalize(mix(knock, delay(clink, 0.05), chime), 0.55)


def derby_horn():
    """The lake derby horn: two soft, round brass-like notes."""
    def note(f0, dur):
        ph = [0.0]

        def f(t, u):
            ph[0] += f0 * (1 + 0.004 * math.sin(2 * math.pi * 5 * t)) / RATE
            s0 = sum(math.sin(2 * math.pi * ph[0] * k) / k for k in (1, 2, 3, 4))
            return s0 * min(1.0, t / 0.06) * (1.0 if t < dur - 0.2 else max(0.0, (dur - t) / 0.2))
        return render(dur, f)
    return normalize(mix(note(392.0, 0.45), delay(note(523.25, 0.9), 0.5)), 0.5)


def split_crack():
    """The axe splitting a log: a sharp crack and two halves knocking down."""
    nz, bp, bp2 = Noise(92), BandPass(2.0), BandPass(7.0)

    def f(t, u):
        n = nz()
        crack = bp(n, 2400) * math.exp(-t * 60) * 3.0
        fall = bp2(n, 320) * ((math.exp(-(t - 0.16) * 30) if t > 0.16 else 0.0) + (math.exp(-(t - 0.24) * 30) if t > 0.24 else 0.0)) * 3.0
        return crack + fall
    return normalize(render(0.45, f), 0.65)


def split_miss():
    """A glancing blow: a dull thunk."""
    nz, bp = Noise(93), BandPass(6.0)
    return normalize(render(0.2, lambda t, u: bp(nz(), 230) * math.exp(-t * 30) * 4), 0.5)


def flare():
    """A marshmallow catching fire: a soft fwoomp."""
    nz, bp, lp = Noise(94), BandPass(0.9), LowPass()

    def f(t, u):
        n = nz()
        return bp(n, lerp(500, 1400, min(1.0, t / 0.15))) * env(t, 0.5, 0.03, 0.4) + lp(n, 150) * 2.0 * math.exp(-t * 10)
    return normalize(render(0.5, f), 0.5)


def chime(seed):
    """Wind chime: two or three gentle tubes ringing."""
    notes = [[1046.5, 1318.5, 1568.0], [1174.7, 1568.0], [1318.5, 1760.0, 2093.0]][seed]
    return normalize(mix(*[delay([x * 0.3 for x in bell_note(f0, 2.2, 1.6)], i * 0.18) for i, f0 in enumerate(notes)]), 0.35)


def card():
    nz, bp = Noise(95), BandPass(2.0)
    return normalize(render(0.12, lambda t, u: bp(nz(), lerp(2000, 4000, u)) * math.sin(math.pi * u) + (bp(nz(), 900) * math.exp(-(t - 0.09) * 80) * 2 if t > 0.09 else 0)), 0.4)


# ---------------------------------------------------------------- footsteps (soft, short)

def step(kind, seed):
    nz, bp, lp = Noise(seed), BandPass(1.4), LowPass()
    jit = 1.0 + (seed % 5 - 2) * 0.06
    if kind == "grass":
        dur = 0.09

        def f(t, u):
            return bp(nz(), 2100 * jit) * env(t, dur, 0.012, 0.07) * 0.9
    elif kind == "dirt":
        dur = 0.08

        def f(t, u):
            n = nz()
            grit = bp(n, 1700 * jit) * (1.0 if n > 0.55 else 0.25)
            return (grit * 0.8 + math.sin(2 * math.pi * 110 * jit * t) * 0.5) * math.exp(-t * 45)
    elif kind == "sand":
        dur = 0.1

        def f(t, u):
            return bp(nz(), 3600 * jit) * env(t, dur, 0.02, 0.07) * 0.6
    elif kind == "needles":   # forest floor: soft, dry and crunchy
        dur = 0.1

        def f(t, u):
            n = nz()
            return bp(n, 2800 * jit) * (1.0 if abs(n) > 0.6 else 0.3) * env(t, dur, 0.01, 0.08)
    else:   # wood: a hollow plank knock with a short resonance (dock, bridge)
        dur = 0.16
        bp2 = BandPass(9.0)

        def f(t, u):
            n = nz()
            body = bp2(n, 210 * jit) * math.exp(-t * 26) * 4.0
            click = bp(n, 1900) * math.exp(-t * 90)
            return body + click * 0.5
    return normalize(render(dur, f), 0.6)


# ---------------------------------------------------------------- calls (positional / distant)

def owl():
    """Tawny-like owl: a soft 'hoo ... hoo-hoo'."""
    def hoot(t0, dur, f0):
        nz, bp = Noise(int(f0 * 3)), BandPass(12.0)

        def f(t, u):
            fr = f0 * (1 - 0.06 * u)
            return (math.sin(2 * math.pi * fr * t) + bp(nz(), fr) * 0.3) * math.sin(math.pi * u) ** 1.2
        return delay(render(dur, f), t0)
    return normalize(echo(mix(hoot(0.0, 0.42, 410), hoot(0.75, 0.18, 400), hoot(0.98, 0.5, 395)), 0.22, 0.25), 0.5)


def loon():
    """A distant loon-like wail rising, holding and falling, echoing over the water."""
    ph = [0.0]

    def f(t, u):
        if u < 0.25:
            fr = lerp(560, 820, u / 0.25)
        elif u < 0.7:
            fr = 820 + 12 * math.sin(2 * math.pi * 5.5 * t)
        else:
            fr = lerp(820, 620, (u - 0.7) / 0.3)
        ph[0] += fr / RATE
        tone = math.sin(2 * math.pi * ph[0]) + 0.25 * math.sin(4 * math.pi * ph[0])
        return tone * math.sin(math.pi * u) ** 0.8
    return normalize(echo(render(2.2, f), 0.35, 0.3, 4), 0.38)


def frog():
    """Small pond frog: two quick nasal 'creek' pulses."""
    def pulse(t0, f0):
        bp = BandPass(5.0)
        ph = [0.0]

        def f(t, u):
            ph[0] += f0 / RATE
            buzz = 1.0 if (ph[0] % 1.0) < 0.12 else 0.0
            return bp(buzz, f0 * 6) * math.sin(math.pi * u) * 4
        return delay(render(0.14, f), t0)
    return normalize(mix(pulse(0.0, 95), pulse(0.2, 105)), 0.45)


def fish_jump():
    """A small fish breaking the surface somewhere on the lake: plip and a soft splash."""
    nz, bp, bp2 = Noise(66), BandPass(6.0), BandPass(1.0)

    def f(t, u):
        n = nz()
        plip = math.sin(2 * math.pi * lerp(900, 1500, min(1.0, t / 0.03)) * t) * math.exp(-t * 60)
        splash = bp2(n, 2400) * env(t, 0.35, 0.01, 0.3) * 0.6
        drops = bp(n, 3200) * (1.0 if abs(n) > 0.98 else 0.0) * 2 * math.exp(-t * 6)
        return plip + splash + drops
    return normalize(render(0.4, f), 0.45)


def bird(kind):
    """Distant songbird calls (generic)."""
    if kind == 1:   # quick trill
        dur = 0.5

        def f(t, u):
            k = (t % 0.06) / 0.06
            return math.sin(2 * math.pi * (3300 + 700 * k) * t) * math.sin(math.pi * k) * env(t, dur, 0.01, 0.2)
    elif kind == 2:   # two-note whistle (chickadee-like "fee-bee")
        dur = 0.75

        def f(t, u):
            f0 = 3900 if t < 0.32 else 3300
            k = (t % 0.38) / 0.32
            return math.sin(2 * math.pi * f0 * t) * (math.sin(math.pi * k) if k < 1.0 else 0.0)
    elif kind == 3:   # warble
        dur = 0.6

        def f(t, u):
            f0 = 2700 + 450 * math.sin(2 * math.pi * 14 * t)
            return math.sin(2 * math.pi * f0 * t) * math.sin(math.pi * u) ** 1.5
    else:   # woodpecker: a quick roll of knocks far away
        dur = 0.7
        bp = BandPass(8.0)
        nz = Noise(77)

        def f(t, u):
            k = t % 0.045
            return bp(nz(), 1100) * math.exp(-k * 160) * 3 * (1 - u)
    return normalize(render(dur, f), 0.4)


# ---------------------------------------------------------------- ambience (seamless loops)

def seamless(samples, fade):
    """Crossfades the extra `fade` seconds at the end into the start: a click-free loop."""
    n = int(RATE * fade)
    body = samples[:-n]
    tail = samples[-n:]
    for i in range(n):
        k = i / n
        body[i] = body[i] * k + tail[i] * (1.0 - k)
    return body


def amb_forest():
    """Soft wind through leaves and pines (slow swells, integer cycles over the loop)."""
    nz, lp, bp = Noise(41), LowPass(), BandPass(0.7)
    loop, fade = 8.0, 0.6

    def f(t, u):
        n = nz()
        swell = 0.55 + 0.25 * math.sin(2 * math.pi * t / 4.0) + 0.2 * math.sin(2 * math.pi * t / 8.0 + 1.3)
        wind = lp(n, 380) * 2.2
        leaves = bp(n, 2600) * (0.25 + 0.2 * math.sin(2 * math.pi * t / 2.0 + 0.5))
        return (wind + leaves) * swell
    return normalize(seamless(render(loop + fade, f), fade), 0.5)


def amb_night():
    """Night: a quiet breeze with cricket trills."""
    nz, lp = Noise(44), LowPass()
    loop, fade = 4.0, 0.3

    def f(t, u):
        wind = lp(nz(), 260) * 1.2
        k = t % 1.0
        trill = 0.0
        if k < 0.32:
            g = math.sin(math.pi * ((k % 0.04) / 0.04)) ** 2
            trill = math.sin(2 * math.pi * 4300 * t) * g * 0.22
        k2 = (t + 0.5) % 2.0
        if k2 < 0.26:
            g2 = math.sin(math.pi * ((k2 % 0.05) / 0.05)) ** 2
            trill += math.sin(2 * math.pi * 3700 * t) * g2 * 0.12
        return wind + trill
    return normalize(seamless(render(loop + fade, f), fade), 0.45)


def amb_lake():
    """Small waves lapping the shore: low swells with soft irregular laps."""
    nz, lp, bp, bp2 = Noise(46), LowPass(), BandPass(0.9), BandPass(1.5)
    loop, fade = 8.0, 0.6
    laps = [0.3, 1.7, 2.6, 3.9, 5.2, 6.1, 7.3]

    def f(t, u):
        n = nz()
        swell = 0.5 + 0.5 * math.sin(2 * math.pi * t / 8.0)
        low = lp(n, 220) * 1.6 * (0.6 + 0.4 * swell)
        lap = 0.0
        for l0 in laps:
            d = t - l0
            if 0 <= d < 0.5:
                lap += math.sin(math.pi * d / 0.5) ** 2
        return low + bp(n, 900) * lap * 0.5 + bp2(n, 2400) * lap * 0.12
    return normalize(seamless(render(loop + fade, f), fade), 0.5)


def amb_fire():
    """Campfire: a warm low roar with irregular crackles and the odd bright pop."""
    nz, lp, bp, bp2 = Noise(47), LowPass(), BandPass(0.8), BandPass(3.0)
    loop, fade = 6.0, 0.4
    pops = Noise(48)
    state = {"c": 0.0, "f": 2000.0}

    def f(t, u):
        n = nz()
        roar = lp(n, 120) * 2.6 * (0.8 + 0.2 * math.sin(2 * math.pi * t / 3.0))
        r = pops()
        if r > 0.996:
            state["c"] = 1.0
            state["f"] = 1500 + (r - 0.996) * 900000
        elif r < -0.9995:
            state["c"] = 2.2   # bigger pop
            state["f"] = 900
        state["c"] *= 0.992
        crackle = bp2(n, state["f"]) * state["c"] * 2.0
        hiss = bp(n, 4200) * 0.05
        return roar + crackle + hiss
    return normalize(seamless(render(loop + fade, f), fade), 0.6)


def amb_rain():
    """Steady rain: dense soft hiss with a few heavier drops."""
    nz, bp, lp = Noise(45), BandPass(0.6), LowPass()
    loop, fade = 4.0, 0.3

    def f(t, u):
        n = nz()
        drops = bp(n, 1600) * (1.0 if abs(n) > 0.985 else 0.0) * 4.0
        return bp(n, 3800) * 0.7 + lp(n, 900) * 0.6 + drops
    return normalize(seamless(render(loop + fade, f), fade), 0.5)


# ---------------------------------------------------------------- music instruments (one note each)

C2, C3, C4, C5 = 65.41, 130.81, 261.63, 523.25


def inst_pluck():
    """Kalimba-like pluck (C4): soft tine with a quick inharmonic shimmer."""
    dur = 1.8

    def f(t, u):
        a = math.sin(2 * math.pi * C4 * t) * math.exp(-t * 2.6)
        b = math.sin(2 * math.pi * C4 * 2.01 * t) * math.exp(-t * 7.0) * 0.25
        c = math.sin(2 * math.pi * C4 * 5.4 * t) * math.exp(-t * 30.0) * 0.12
        return (a + b + c) * min(1.0, t / 0.004)
    return normalize(render(dur, f), 0.7)


def inst_bell():
    """Music-box bell (C5) with gentle partials."""
    dur = 2.6

    def f(t, u):
        p = (math.sin(2 * math.pi * C5 * t) * math.exp(-t * 1.6)
             + math.sin(2 * math.pi * C5 * 2.76 * t) * math.exp(-t * 3.5) * 0.3
             + math.sin(2 * math.pi * C5 * 5.4 * t) * math.exp(-t * 8.0) * 0.12)
        return p * min(1.0, t / 0.003)
    return normalize(render(dur, f), 0.6)


def inst_pad():
    """Warm pad (C3): detuned soft saws through a gentle low-pass, slow swell and long release."""
    lp1, lp2 = LowPass(), LowPass()
    ph = [0.0, 0.0, 0.0]
    dur = 5.5

    def f(t, u):
        s = 0.0
        for i, d in enumerate((1.0, 1.004, 0.996)):
            ph[i] += C3 * d / RATE
            s += 2 * (ph[i] % 1.0) - 1
        e = min(1.0, t / 1.2) * (1.0 if t < 3.0 else max(0.0, 1.0 - (t - 3.0) / 2.5) ** 1.5)
        return lp2(lp1(s, 700), 900) * e
    return normalize(render(dur, f), 0.6)


def inst_flute():
    """Breathy flute-like tone (C5) with a soft vibrato."""
    nz, bp = Noise(51), BandPass(10.0)
    ph = [0.0]
    dur = 1.9

    def f(t, u):
        f0 = C5 * (1 + 0.006 * math.sin(2 * math.pi * 5.2 * t) * min(1.0, t / 0.4))
        ph[0] += f0 / RATE
        tone = math.sin(2 * math.pi * ph[0]) + 0.12 * math.sin(4 * math.pi * ph[0])
        breath = bp(nz(), f0 * 2) * 0.25
        e = min(1.0, t / 0.14) * (1.0 if t < 1.2 else max(0.0, 1.0 - (t - 1.2) / 0.7))
        return (tone + breath) * e
    return normalize(render(dur, f), 0.5)


def inst_bass():
    """Round, soft bass note (C2)."""
    dur = 2.2

    def f(t, u):
        s = math.sin(2 * math.pi * C2 * t) + 0.3 * math.sin(4 * math.pi * C2 * t) * math.exp(-t * 3)
        return s * math.exp(-t * 1.2) * min(1.0, t / 0.02)
    return normalize(render(dur, f), 0.7)


def inst_guitar():
    """Nylon-ish plucked string (C4), Karplus-Strong with a soft attack: the campfire lead."""
    s = karplus(C4, 2.4, 52, decay=0.9965, bright=0.25)
    lp = LowPass()
    s = [lp(x, 2600) for x in s]
    return normalize([x * min(1.0, i / 60.0) for i, x in enumerate(s)], 0.6)


def inst_strum():
    """Gentle down-strum of a C3 power chord (C3 G3 C4), strings 28 ms apart: campfire chords."""
    parts = []
    for k, (fr, seed) in enumerate(((C3, 53), (C3 * 1.5, 54), (C4, 55))):
        parts.append(delay(karplus(fr, 3.6, seed, decay=0.9975, bright=0.2), 0.028 * k))
    lp = LowPass()
    s = [lp(x, 2200) for x in mix(*parts)]
    return normalize(s, 0.55)


SOUNDS = {
    "pickup_stick": pickup_stick, "ignite": ignite, "add_wood": add_wood, "sit": sit,
    "ui_tick": ui_tick, "fail_soft": fail_soft,
    "chop": chop, "timber": timber, "pull_grass": pull_grass, "berry_pick": berry_pick, "craft": craft,
    "place": place, "chest_open": chest_open, "chest_close": chest_close, "cast": cast, "plop": plop,
    "nibble": nibble, "bite": bite, "reel_tick": reel_tick, "splash": splash, "catch": catch,
    "escape": escape, "sizzle": sizzle, "eat": eat, "lantern": lantern, "page": page, "pop": pop,
    "meteor": meteor, "wish": wish, "aurora": aurora, "merchant_bell": merchant_bell, "trade": trade,
    "derby_horn": derby_horn, "split_crack": split_crack, "split_miss": split_miss, "flare": flare,
    "chime_1": lambda: chime(0), "chime_2": lambda: chime(1), "chime_3": lambda: chime(2), "card": card,
}
STEP_KINDS = ("grass", "dirt", "sand", "needles", "wood")
for _k in STEP_KINDS:
    for _i in (1, 2, 3):
        SOUNDS["step_%s_%d" % (_k, _i)] = (lambda k, i: lambda: step(k, i * 7 + len(k)))(_k, _i)
AMBIENCE = {"amb_forest": amb_forest, "amb_night": amb_night, "amb_lake": amb_lake, "amb_fire": amb_fire,
            "amb_rain": amb_rain, "bird_1": lambda: bird(1), "bird_2": lambda: bird(2),
            "bird_3": lambda: bird(3), "bird_4": lambda: bird(4), "owl": owl, "loon": loon,
            "frog": frog, "fish_jump": fish_jump}
LOOPS = ("amb_forest", "amb_night", "amb_lake", "amb_fire", "amb_rain")
MUSIC = {"inst_pluck": inst_pluck, "inst_bell": inst_bell, "inst_pad": inst_pad, "inst_flute": inst_flute,
         "inst_bass": inst_bass, "inst_guitar": inst_guitar, "inst_strum": inst_strum}


def write_wav(path, samples, loop=False):
    """16-bit mono PCM WAV. `loop` adds a "smpl" chunk (forward loop over the whole file), which
    Godot's importer reads with its default loop mode (Detect From WAV)."""
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
    fmt = struct.pack("<HHIIHH", 1, 1, RATE, RATE * 2, 2, 16)
    chunks = b"fmt " + struct.pack("<I", len(fmt)) + fmt
    if loop:
        smpl = struct.pack("<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<6I", 0, 0, 0, len(samples) - 1, 0, 0)
        chunks += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    chunks += b"data" + struct.pack("<I", len(data)) + data
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def main():
    for out, table in ((OUT, SOUNDS), (OUT_AMB, AMBIENCE), (OUT_MUSIC, MUSIC)):
        os.makedirs(out, exist_ok=True)
        for name, fn in table.items():
            write_wav(os.path.join(out, name + ".wav"), fn(), loop=name in LOOPS)
        print("OK: wrote %d sounds to %s" % (len(table), os.path.relpath(out, ROOT)))


if __name__ == "__main__":
    main()
