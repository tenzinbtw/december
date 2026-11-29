"""Sound effects for the daytime Lone Cove shell quest (gold shell hopping,
the coconut shell game, the eels' shock). Same retro style as make_sfx.py,
kept separate so running it doesn't touch the other sounds.

    python3 tools/make_sfx_quest.py
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
random.seed(7)


def write(name, xs, peak=0.8):
    m = max(1e-9, max(abs(x) for x in xs))
    with wave.open(os.path.join(ROOT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def n(s): return int(s * SR)
def square(ph, duty=0.5): return 1.0 if ph % 1.0 < duty else -1.0
def env(i, total, attack=0.004, release=1.5):
    return min(1.0, i / SR / attack) * (1.0 - i / total) ** release


def sweep(f0, f1, secs, duty=0.5, release=1.5, tri=False):
    out, ph, total = [], 0.0, n(secs)
    for i in range(total):
        ph += (f0 + (f1 - f0) * i / total) / SR
        v = (4 * abs(ph % 1.0 - 0.5) - 1) if tri else square(ph, duty)
        out.append(v * env(i, total, release=release))
    return out


def noise(secs, lp=0.2, release=2.0):
    out, s, total = [], 0.0, n(secs)
    for i in range(total):
        s += lp * (random.uniform(-1, 1) - s)
        out.append(s * env(i, total, release=release))
    return out


def mix(*ts):
    L = max(len(t) for t in ts)
    return [sum(t[i] for t in ts if i < len(t)) for i in range(L)]


# shell pops up out of reach: a quick bubbly "bloop" upward
write("shell_pop", sweep(300, 900, 0.09, duty=0.25, release=1.0, tri=True) + sweep(700, 1300, 0.07, tri=True), peak=0.55)
# digging into the sand: a soft sandy swish
write("shell_dig", noise(0.22, lp=0.35, release=1.6), peak=0.5)
# hollow coconut knock
write("coconut_clack", mix(sweep(520, 380, 0.07, tri=True, release=3), noise(0.03, lp=0.6, release=3)), peak=0.6)
# coconut sliding over the crate
write("shell_slide", noise(0.16, lp=0.12, release=0.8), peak=0.35)
# eel zap: buzzy crackle with a falling square
zap = []
total = n(0.8)
ph = 0.0
for i in range(total):
    ph += (90 + 40 * math.sin(i / SR * 60)) / SR
    crackle = random.uniform(-1, 1) if random.random() < 0.35 else 0.0
    zap.append((square(ph, 0.3) * 0.6 + crackle * 0.5) * env(i, total, release=0.7))
write("zap", mix(zap, sweep(1400, 200, 0.5, duty=0.15, release=1.0)), peak=0.75)
# wrong guess: two low buzzes
write("wrong_buzz", sweep(150, 140, 0.16, duty=0.3, release=0.6) + [0.0] * n(0.04) + sweep(120, 110, 0.26, duty=0.3, release=0.8), peak=0.55)
print("done")
