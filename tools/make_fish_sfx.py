"""Sound effects for the fishing minigame (scripts/fishing_game.gd). Same retro
style as make_sfx.py, kept separate so running it doesn't touch the other sounds.

    python3 tools/make_fish_sfx.py
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
random.seed(21)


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


def noise(secs, lp=0.2, release=2.0, attack=0.004):
    out, s, total = [], 0.0, n(secs)
    for i in range(total):
        s += lp * (random.uniform(-1, 1) - s)
        out.append(s * env(i, total, attack=attack, release=release))
    return out


def mix(*ts):
    L = max(len(t) for t in ts)
    return [sum(t[i] for t in ts if i < len(t)) for i in range(L)]


def silence(secs): return [0.0] * n(secs)


# the cast: a whippy swish of the rod, then the line zipping off the reel
write("fish_cast", mix(noise(0.18, lp=0.5, release=1.2, attack=0.03), silence(0.06) + sweep(1800, 900, 0.22, duty=0.2, release=1.0, tri=True)), peak=0.5)
# the float landing: a round watery plop
write("fish_plop", mix(sweep(520, 180, 0.12, tri=True, release=1.2), noise(0.08, lp=0.3, release=2.5)), peak=0.6)
# a bite: two quick high blips
write("fish_bite", sweep(1200, 1500, 0.05, duty=0.25, release=0.6) + silence(0.03) + sweep(1500, 1900, 0.07, duty=0.25, release=0.8), peak=0.55)
# the reel clicking round (played over and over while the fish is in the net)
write("fish_reel", mix(sweep(2400, 2200, 0.018, duty=0.3, release=2), noise(0.015, lp=0.8, release=3)), peak=0.4)
# caught it: a little rising tune
tune = []
for f in (523, 659, 784, 1046):
    tune += sweep(f, f, 0.08, duty=0.5, release=0.6, tri=False)
tune += sweep(1046, 1046, 0.22, duty=0.5, release=1.5)
write("fish_caught", tune, peak=0.45)
# it got away: a falling, sulky slide
write("fish_escape", sweep(600, 180, 0.4, duty=0.5, release=1.2, tri=True), peak=0.5)
print("ok")
