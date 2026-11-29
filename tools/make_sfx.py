"""Generates every sound effect and voice syllable in assets/audio/sfx and
assets/audio/voice from scratch (no samples), so they are ours to use freely.

    python3 tools/make_sfx.py

Retro style: square/triangle waves, pitch sweeps, filtered noise, 22050 Hz mono.
Tweak a sound by changing its function below and running the script again.
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")


def write(name, xs, peak=0.85):
    m = max(1e-9, max(abs(x) for x in xs))
    path = os.path.join(ROOT, name + ".wav")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def n(secs):
    return int(secs * SR)


def square(f, t, duty=0.5):
    return 1.0 if (f * t) % 1.0 < duty else -1.0


def tri(f, t):
    p = (f * t) % 1.0
    return 4 * abs(p - 0.5) - 1


def env(i, total, attack=0.005, release=None):
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = 1.0 - i / total
    return a * (r if release is None else r ** release)


def lowpass(xs, a):
    out, s = [], 0.0
    for x in xs:
        s += a * (x - s); out.append(s)
    return out


def sweep(f0, f1, secs, wave_fn=square, vol=1.0, release=1.5):
    total = n(secs); out = []; ph = 0.0
    for i in range(total):
        f = f0 + (f1 - f0) * i / total
        ph += f / SR
        out.append(wave_fn(1.0, ph) * env(i, total, release=release) * vol)
    return out


def notes(freqs, each, wave_fn=square, gap=0.0, release=1.2):
    out = []
    for f in freqs:
        out += sweep(f, f, each, wave_fn, release=release)
        out += [0.0] * n(gap)
    return out


def mix(*tracks):
    L = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(L)]


random.seed(12)

# --- footsteps on sand: short soft crunches of filtered noise, three variants
for k in range(3):
    total = n(0.07 + 0.01 * k)
    noise = [random.uniform(-1, 1) for _ in range(total)]
    xs = lowpass(noise, 0.18 + 0.05 * k)
    xs = [x * env(i, total, attack=0.004, release=2.5) for i, x in enumerate(xs)]
    # a few grainy pops
    for _ in range(6):
        j = random.randrange(total // 2)
        for d in range(20):
            if j + d < total:
                xs[j + d] += random.uniform(-0.15, 0.15) * (1 - d / 20)
    write(f"sfx/step_sand_{k + 1}", xs, peak=0.5)

# --- jump: quick rising blip
write("sfx/jump", sweep(220, 560, 0.13, lambda f, t: square(f, t, 0.25), release=1.0), peak=0.5)

# --- land: soft low thump + sand puff
total = n(0.12)
thump = [math.sin(2 * math.pi * (90 - 40 * i / total) * i / SR) * env(i, total, release=3) for i in range(total)]
puff = [x * env(i, total, release=3) * 0.5 for i, x in enumerate(lowpass([random.uniform(-1, 1) for _ in range(total)], 0.2))]
write("sfx/land", mix(thump, puff), peak=0.6)

# --- pickup: happy rising arpeggio
write("sfx/pickup", notes([523, 659, 784, 1047], 0.06, lambda f, t: square(f, t, 0.25)) + sweep(1047, 1047, 0.18, tri), peak=0.5)

# --- inventory open / close: two-note blips up / down
write("sfx/inventory_open", notes([392, 587], 0.05, tri), peak=0.5)
write("sfx/inventory_close", notes([587, 392], 0.05, tri), peak=0.5)

# --- dialogue advance and UI
write("sfx/advance", sweep(1320, 1320, 0.025, lambda f, t: square(f, t, 0.5), release=2), peak=0.35)
write("sfx/ui_move", sweep(880, 880, 0.03, tri, release=2), peak=0.35)
write("sfx/ui_select", notes([784, 1175], 0.04, lambda f, t: square(f, t, 0.5)), peak=0.4)

# --- startle hit: a dramatic stab (noise burst + falling minor chord + low boom)
total = n(0.55)
burst = [x * env(i, total, attack=0.001, release=6) for i, x in enumerate([random.uniform(-1, 1) for _ in range(total)])]
chord = mix(*[sweep(f, f * 0.82, 0.55, lambda f_, t: square(f_, t, 0.5), release=2.2) for f in (466, 554, 698)])
boom = [math.sin(2 * math.pi * (70 - 30 * i / total) * i / SR) * env(i, total, attack=0.002, release=2) * 1.5 for i in range(total)]
write("sfx/startle_hit", mix(burst, [c * 0.5 for c in chord], boom), peak=0.8)


# --- wading step: a soft splash (noise, quickly filtered darker) + a little bubble blip
for k in range(2):
    total = n(0.16)
    noise = [random.uniform(-1, 1) for _ in range(total)]
    a = lowpass(noise, 0.45); b = lowpass(noise, 0.08)
    xs = [(a[i] if i < total * 0.25 else b[i] * 1.6) * env(i, total, attack=0.003, release=2.2) for i in range(total)]
    bub = sweep(500 + 120 * k, 900 + 120 * k, 0.05, lambda f, t: math.sin(2 * math.pi * t), release=2)
    write(f"sfx/step_water_{k + 1}", mix(xs, [0.0] * n(0.05) + [x * 0.25 for x in bub]), peak=0.5)

# --- kicking the beach ball: rubbery "boing" thump
total = n(0.18)
boing = [math.sin(2 * math.pi * (180 - 90 * i / total) * i / SR) * env(i, total, attack=0.002, release=2.5) for i in range(total)]
slap = [x * env(i, n(0.03), attack=0.001) for i, x in enumerate([random.uniform(-1, 1) for _ in range(n(0.03))])]
write("sfx/kick", mix(boing, [x * 0.6 for x in slap]), peak=0.7)
# --- ball bouncing on sand: smaller, softer boing
total = n(0.12)
write("sfx/ball_bounce", [math.sin(2 * math.pi * (240 - 100 * i / total) * i / SR) * env(i, total, attack=0.002, release=3) for i in range(total)], peak=0.5)

# --- voices: one short sung syllable per vowel per timbre. The game picks a
# syllable for each letter as the text types out and sets the pitch per
# character (see "voice:" lines in the dialogue file).
FORMANTS = {"a": (800, 1200), "e": (500, 1900), "i": (320, 2300), "o": (500, 900), "u": (350, 750)}


def resonator(xs, f, bw):
    # two-pole band-pass
    r = math.exp(-math.pi * bw / SR)
    c1 = 2 * r * math.cos(2 * math.pi * f / SR); c2 = -r * r
    y1 = y2 = 0.0; out = []
    for x in xs:
        y = (1 - r) * x + c1 * y1 + c2 * y2
        out.append(y); y2 = y1; y1 = y
    return out


TIMBRES = {
    # name: (source wave, syllable length, formant scale)
    "soft":   (lambda t: math.sin(2 * math.pi * 1 * t) + 0.5 * math.sin(2 * math.pi * 2 * t), 0.085, 1.0),
    "buzzy":  (lambda t: 2 * (t % 1.0) - 1, 0.075, 1.0),
    "chirpy": (lambda t: square(1, t, 0.3), 0.06, 1.25),
}
F0 = 220.0   # base pitch; the game raises/lowers it per character
for name, (src, secs, fs) in TIMBRES.items():
    for v, (f1, f2) in FORMANTS.items():
        total = n(secs)
        xs = []
        for i in range(total):
            t = i / SR
            f = F0 * (1.0 + 0.04 * math.sin(i / total * math.pi))   # tiny pitch bend
            xs.append(src(f * t))
        a = resonator(xs, f1 * fs, 90)
        b = resonator(xs, f2 * fs, 120)
        xs = [(a[i] + 0.6 * b[i] + 0.15 * xs[i]) * env(i, total, attack=0.006, release=1.2) for i in range(total)]
        write(f"voice/{name}_{v}", xs, peak=0.6)

# --- breeze: soft, slowly swelling wind with the odd leaf rustle (overgrown city).
# 16 s, made seamless by cross-fading the extra tail into the start.
random.seed(31)
L = n(16.0); X = n(2.0)
white = [random.uniform(-1, 1) for _ in range(L + X)]
low = lowpass(lowpass(white, 0.025), 0.05)        # deep, soft rush
mid = lowpass(white, 0.12)
hiss = [w - m for w, m in zip(white, mid)]          # leafy high end
xs = []
for i in range(L + X):
    t = i / SR
    swell = 0.55 + 0.25 * math.sin(2 * math.pi * t / 16.0) + 0.2 * math.sin(2 * math.pi * t / 5.333 + 1.0)
    xs.append(low[i] * 3.0 * swell + mid[i] * 0.25 * swell * swell)
# rustles: short soft bursts of the high end
k = n(0.4)
while k < L - n(0.6):
    dur = n(random.uniform(0.15, 0.4)); amp = random.uniform(0.04, 0.09)
    for j in range(dur):
        xs[k + j] += hiss[k + j] * amp * math.sin(math.pi * j / dur)
    k += n(random.uniform(0.8, 2.2))
for i in range(X):
    a = i / X
    xs[i] = xs[i] * a + xs[L + i] * (1 - a)
xs = xs[:L]
path = os.path.join(ROOT, "ambience", "breeze_loop.wav")
m = max(abs(x) for x in xs)
with wave.open(path, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b"".join(struct.pack("<h", int(x / m * 0.6 * 32767)) for x in xs))


# --- dive: a falling whoosh (Space in mid-air: Joshpyn throws himself forward)
random.seed(77)
total = n(0.22)
noise = lowpass([random.uniform(-1, 1) for _ in range(total)], 0.35)
whoosh = [x * math.sin(math.pi * i / total) ** 2 for i, x in enumerate(noise)]
blip = sweep(520, 260, 0.12, lambda f, t: square(f, t, 0.25), vol=0.35, release=1.2)
write("sfx/dive", mix(whoosh, blip), peak=0.5)

# --- belly flop: a wet slap + low thump, then a short sandy scrape for the slide
total = n(0.05)
slap = [x * env(i, total, attack=0.001, release=5) for i, x in enumerate([random.uniform(-1, 1) for _ in range(total)])]
total = n(0.16)
thump = [math.sin(2 * math.pi * (80 - 35 * i / total) * i / SR) * env(i, total, release=3) for i in range(total)]
total = n(0.45)
scrape = [x * (1 - i / total) ** 1.5 * 0.35 for i, x in enumerate(lowpass([random.uniform(-1, 1) for _ in range(total)], 0.12))]
write("sfx/belly_flop", mix(slap, thump, scrape), peak=0.65)

print("done")
