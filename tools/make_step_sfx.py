"""Footstep and landing sounds for every kind of ground, made from scratch (no
samples) in the same retro style as make_sfx.py: filtered noise, damped tones
and resonators at 22050 Hz mono, a little crunchy (sample-and-hold).

    python3 tools/make_step_sfx.py

Writes assets/audio/sfx/step_<surface>_<1..3>.wav and land_<surface>.wav, plus
stairs_onto.wav (the creak when you step onto a wooden staircase).
Sand (step_sand_*) and wading (step_water_*) come from make_sfx.py.
Which ground makes which sound is decided in scripts/surfaces.gd.
Kept quiet and short on purpose: footsteps sit under the ambience.
"""
import math, os, random, struct, wave
import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = np.random.default_rng(7)
random.seed(7)


def write(name, xs, peak=0.5):
    xs = np.asarray(xs, dtype=np.float64)
    xs = xs - np.mean(xs)
    fade = min(len(xs), 64)
    xs[-fade:] *= np.linspace(1, 0, fade)
    m = max(1e-9, np.max(np.abs(xs)))
    with wave.open(os.path.join(ROOT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def n(secs):
    return int(secs * SR)


def t_(secs):
    return np.arange(n(secs)) / SR


def noise(secs):
    return rng.uniform(-1, 1, n(secs))


def env(secs, attack=0.003, release=2.5):
    t = t_(secs); total = len(t)
    a = np.minimum(1.0, t / attack) if attack > 0 else np.ones(total)
    r = (1.0 - np.arange(total) / total) ** release
    return a * r


def lowpass(xs, a):
    out = np.empty(len(xs)); s = 0.0
    for i, x in enumerate(xs):
        s += a * (x - s); out[i] = s
    return out


def highpass(xs, a):
    return xs - lowpass(xs, a)


def resonate(xs, f, bw):
    """Two-pole band-pass: rings at f (Hz)."""
    r = math.exp(-math.pi * bw / SR)
    c1 = 2 * r * math.cos(2 * math.pi * f / SR); c2 = -r * r
    out = np.empty(len(xs)); y1 = y2 = 0.0
    for i, x in enumerate(xs):
        y = x * (1 - r) + c1 * y1 + c2 * y2
        out[i] = y; y2, y1 = y1, y
    return out


def tone(f, secs, decay, wave="sin", f_end=None):
    t = t_(secs)
    fs = np.full(len(t), f) if f_end is None else np.linspace(f, f_end, len(t))
    ph = np.cumsum(fs) / SR
    if wave == "sin":
        w = np.sin(2 * np.pi * ph)
    elif wave == "tri":
        p = ph % 1.0; w = 4 * np.abs(p - 0.5) - 1
    else:
        w = np.where(ph % 1.0 < 0.5, 1.0, -1.0)
    return w * np.exp(-t * decay)


def mix(*tracks, at=None):
    at = at or [0.0] * len(tracks)
    L = max(n(a) + len(tr) for tr, a in zip(tracks, at))
    out = np.zeros(L)
    for tr, a in zip(tracks, at):
        out[n(a):n(a) + len(tr)] += tr
    return out


def crunch(xs, hold=2):
    """Retro: hold every sample `hold` times (halves the sample rate)."""
    return np.repeat(xs[::hold], hold)[:len(xs)]


def grains(secs, count, length=0.006, spread=0.7):
    """Little gritty pops spread over the start of the sound."""
    out = np.zeros(n(secs))
    for _ in range(count):
        j = rng.integers(0, max(1, int(len(out) * spread)))
        g = rng.uniform(-1, 1, n(length)) * np.linspace(1, 0, n(length))
        out[j:j + len(g)] += g[:len(out) - j]
    return out


def thud(f, secs, decay=40.0):
    """Soft low body of a footfall (the heel)."""
    return tone(f, secs, decay, f_end=f * 0.6)


# ------------------------------------------------------------ surfaces
# each returns one step; k (0..2) varies it a little

def wood(k, land=False):
    s = 0.16 if land else 0.11
    knock = resonate(noise(s) * env(s, 0.001, 6), 260 + 25 * k, 90) * 6
    knock2 = resonate(noise(s) * env(s, 0.001, 8), 610 + 40 * k, 160) * 2
    body = thud(120 + 8 * k, s, 30) * (0.9 if land else 0.5)
    click = lowpass(noise(0.012) * env(0.012, 0.0005, 2), 0.5) * 0.4
    return crunch(mix(knock, knock2, body, click))


def stairs_wood(k, land=False):
    """Hollow boxy stair tread: deeper knock that rings in the space under it."""
    s = 0.2 if land else 0.17
    knock = resonate(noise(s) * env(s, 0.001, 5), 175 + 12 * k, 45) * 9
    box = resonate(noise(s) * env(s, 0.001, 4), 330 + 20 * k, 70) * 3
    body = thud(95 + 6 * k, s, 22) * 0.8
    click = lowpass(noise(0.01) * env(0.01, 0.0005, 2), 0.55) * 0.5
    return crunch(mix(knock, box, body, click))


def stairs_onto():
    """A soft old-board creak when you first step onto the stairs."""
    s = 0.32
    t = t_(s)
    f = 330 + 70 * np.sin(2 * np.pi * 3.2 * t) + 120 * t
    ph = np.cumsum(f) / SR
    saw = 2 * (ph % 1.0) - 1
    jitter = (rng.uniform(0, 1, len(t)) < 0.35).astype(float)   # stick-slip grain
    creak = resonate(saw * jitter, 900, 300) * 3
    e = np.sin(np.pi * np.minimum(1, t / s)) ** 1.5
    return crunch(mix(creak * e * 0.7, stairs_wood(1) * 0.8))


def rock(k, land=False):
    s = 0.09 if land else 0.06
    tap = highpass(noise(s), 0.15) * env(s, 0.0005, 5)
    ring = resonate(noise(s) * env(s, 0.0005, 6), 1400 + 200 * k, 500) * 1.5
    grit = highpass(grains(s, 5, 0.004), 0.3) * 0.5
    body = thud(150, s + 0.04, 50) * (0.8 if land else 0.3)
    return crunch(mix(tap * 0.6, ring, grit, body))


def concrete(k, land=False):
    s = 0.1 if land else 0.07
    scuff = lowpass(highpass(noise(s), 0.05), 0.5) * env(s, 0.001, 4)
    grit = grains(s, 4 + k, 0.005) * 0.35
    body = thud(110 + 10 * k, s + 0.03, 45) * (0.8 if land else 0.45)
    return crunch(mix(scuff * 0.7, grit, body))


def asphalt(k, land=False):
    s = 0.11 if land else 0.08
    scuff = lowpass(noise(s), 0.35 + 0.05 * k) * env(s, 0.002, 3)
    grit = lowpass(grains(s, 10, 0.003, 0.9), 0.6) * 0.5
    body = thud(100, s + 0.03, 45) * (0.7 if land else 0.35)
    return crunch(mix(scuff, grit, body))


def grass(k, land=False):
    s = 0.16 if land else 0.12
    swish = highpass(lowpass(noise(s), 0.55), 0.12) * env(s, 0.02 + 0.005 * k, 2)
    blades = highpass(grains(s, 8, 0.004, 0.8), 0.4) * 0.25
    body = thud(90, s, 50) * (0.5 if land else 0.2)
    return crunch(mix(swish * 0.9, blades, body))


def rubble(k, land=False):
    s = 0.16 if land else 0.12
    out = mix(concrete(k, land) * 0.6)
    for j in range(5 + k + (4 if land else 0)):   # little stones tumbling
        f = rng.uniform(1100, 2600)
        p = resonate(rng.uniform(-1, 1, n(0.01)) * np.linspace(1, 0, n(0.01)), f, 400) * rng.uniform(1, 2.5)
        out = mix(out, p, at=[0.0, rng.uniform(0.005, s * 0.8)])
    return crunch(out)


def metal(k, land=False):
    """Solid steel deck: a dull clank with a short ring."""
    s = 0.2 if land else 0.14
    hit = noise(0.008) * env(0.008, 0.0003, 2)
    ring = sum(resonate(np.pad(hit, (0, n(s) - len(hit))), f * (1 + 0.04 * k), 25) * a
               for f, a in [(520, 4), (1310, 3), (2240, 1.5)])
    body = thud(130 + 10 * k, s, 35) * (0.7 if land else 0.4)
    return crunch(mix(ring * env(s, 0.0003, 3), body))


def grate(k, land=False):
    """Steel grating catwalk: a clank plus the loose grating rattling."""
    base = metal(k, land) * 0.8
    s = 0.18 if land else 0.13
    rattle = np.zeros(n(s))
    for j in range(3 + k):
        at = n(0.012 + j * (0.018 + 0.004 * k))
        h = resonate(rng.uniform(-1, 1, n(0.006)) * np.linspace(1, 0, n(0.006)), 1800 + 300 * j, 200) * 2.5
        rattle[at:at + len(h)] += h[:len(rattle) - at] * (0.8 ** j)
    return crunch(mix(base, rattle))


def tin(k, land=False):
    """Thin corrugated tin roof: a hollow wobbly bong."""
    s = 0.24 if land else 0.17
    hit = noise(0.01) * env(0.01, 0.0003, 2)
    ring = resonate(np.pad(hit, (0, n(s) - len(hit))), 210 + 15 * k, 18) * 5
    wob = 1 + 0.3 * np.sin(2 * np.pi * 9 * t_(s))
    body = thud(110, s, 30) * 0.5
    return crunch(mix(ring * wob * env(s, 0.0005, 2), body, concrete(k) * 0.3))


def wet(k, land=False):
    """Wet pavement: a hard step with a thin slap of water."""
    s = 0.12 if land else 0.09
    slap = highpass(noise(s), 0.25) * env(s, 0.001, 4)
    drip = tone(1300 + 200 * k, 0.03, 90, f_end=2000 + 200 * k) * 0.25
    return crunch(mix(concrete(k, land) * 0.7, slap * 0.45, drip, at=[0, 0, 0.02]))


def puddle(k, land=False):
    """Stepping in a puddle: a proper splash."""
    s = 0.22 if land else 0.16
    nz = noise(s)
    bright, dark = lowpass(nz, 0.5), lowpass(nz, 0.1)
    split = int(len(nz) * 0.25)
    sp = np.concatenate([bright[:split], dark[split:] * 1.6]) * env(s, 0.002, 2.2)
    bub = tone(520 + 110 * k, 0.05, 30, f_end=950 + 110 * k) * 0.3
    return crunch(mix(sp, bub, thud(100, s, 40) * 0.3, at=[0, 0.05, 0]))


def mud(k, land=False):
    s = 0.17 if land else 0.13
    squelch = resonate(lowpass(noise(s), 0.2) * env(s, 0.01, 2), 180 + 20 * k, 120) * 4
    suck = tone(300 + 40 * k, 0.06, 30, f_end=160) * 0.3
    return crunch(mix(squelch, suck, thud(90, s, 35) * 0.4, at=[0, 0.05, 0]))


def rug(k, land=False):
    """Cloth over stone: a soft, muffled pat."""
    s = 0.1 if land else 0.08
    pat = lowpass(noise(s), 0.08 + 0.02 * k) * env(s, 0.004, 3)
    return crunch(mix(pat * 1.3, thud(100 + 8 * k, s, 45) * (0.7 if land else 0.45)))


def sandstone(k, land=False):
    """Soft stone with a dusting of sand: a stone tap plus a little sandy scuff."""
    s = 0.1 if land else 0.075
    tap = rock(k, land) * 0.55
    sandy = lowpass(noise(s), 0.25) * env(s, 0.004, 2.5) * 0.6
    return crunch(mix(tap, sandy, thud(120, s, 45) * 0.3))


def snow(k, land=False):
    """Packed snow: a soft, squeaky crunch (dense little grains, lowpassed, a muffled thud)."""
    s = 0.17 if land else 0.13
    crunchy = lowpass(grains(s, 26 + 4 * k, 0.003, 0.9), 0.45) * 0.8
    squeak = tone(900 + 120 * k, s * 0.6, 30.0) * 0.08
    body = thud(70, s, 45) * (0.6 if land else 0.25)
    return crunch(mix(crunchy, squeak, body))


SURFACES = {
    "wood": wood, "stairs_wood": stairs_wood, "rock": rock, "concrete": concrete,
    "asphalt": asphalt, "grass": grass, "rubble": rubble, "metal": metal, "grate": grate,
    "tin": tin, "wet": wet, "puddle": puddle, "mud": mud, "rug": rug, "sandstone": sandstone,
    "snow": snow,
}

if __name__ == "__main__":
    for name, fn in SURFACES.items():
        for k in range(3):
            write(f"step_{name}_{k + 1}", fn(k), peak=0.5)
        write(f"land_{name}", fn(1, land=True), peak=0.6)
    write("stairs_onto", stairs_onto(), peak=0.45)
    print("wrote", len(SURFACES) * 4 + 1, "sounds")
