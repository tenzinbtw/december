"""Spin dash sounds (Shift: Joshpyn curls into a ball and rolls). Same retro
style as make_sfx.py, kept separate so running it doesn't touch the others.

    python3 tools/make_spin_sfx.py

spin_curl  - a quick rising whirr as he tucks into a ball
spin_loop  - a looping buzzy whirr while he rolls (the game pitches it up with speed)
spin_bonk  - hitting a wall at full tilt: a hollow "boink"
spin_pop   - uncurling: a little falling blip
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")


def write(name, xs, peak=0.6):
    m = max(1e-9, max(abs(x) for x in xs))
    with wave.open(os.path.join(ROOT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def sq(ph, duty=0.5):
    return 1.0 if ph % 1.0 < duty else -1.0


def lowpass(xs, a):
    out, s = [], 0.0
    for x in xs:
        s += a * (x - s); out.append(s)
    return out


random.seed(31)

# --- curl: square sweep that warbles upward fast (a revving spin)
total = int(0.32 * SR); out = []; ph = 0.0
for i in range(total):
    t = i / total
    f = 180 + 900 * t ** 1.6 + 60 * math.sin(2 * math.pi * 38 * i / SR)
    ph += f / SR
    e = min(1.0, i / SR / 0.01) * (1.0 - t) ** 0.6
    out.append(sq(ph, 0.25) * e)
noise = lowpass([random.uniform(-1, 1) for _ in range(total)], 0.3)
out = [o + 0.35 * nz * (i / total) for i, (o, nz) in enumerate(zip(out, noise))]
write("spin_curl", out, 0.5)

# --- loop: whirr = filtered noise chopped at a steady rate + a low buzz.
# Exactly whole cycles of everything so it loops without a click.
L = int(0.4 * SR)
chop_hz = 30.0          # 12 chops in 0.4 s
buzz_hz = 110.0         # 44 cycles in 0.4 s
noise = lowpass([random.uniform(-1, 1) for _ in range(L)], 0.25)
# blend the noise's tail into its head so the loop seam is smooth
fade = int(0.05 * SR)
for i in range(fade):
    a = i / fade
    noise[i] = noise[i] * a + noise[L - fade + i] * (1 - a)
out = []
for i in range(L):
    tt = i / SR
    chop = 0.55 + 0.45 * math.sin(2 * math.pi * chop_hz * tt)
    buzz = sq(buzz_hz * tt, 0.3) * 0.35
    out.append(noise[i] * chop * 1.3 + buzz * chop)
write("spin_loop", out, 0.45)

# --- bonk: hollow two-tone boink (bouncing off a wall)
total = int(0.22 * SR); out = []; ph = 0.0
for i in range(total):
    t = i / total
    f = 520 * (1 - 0.55 * t) if i < total * 0.35 else 300 * (1 - 0.3 * t)
    ph += f / SR
    e = min(1.0, i / SR / 0.002) * (1.0 - t) ** 1.8
    out.append((0.7 * sq(ph, 0.5) + 0.3 * math.sin(2 * math.pi * ph * 0.5)) * e)
write("spin_bonk", out, 0.55)

# --- pop: uncurl, a quick falling blip
total = int(0.1 * SR); out = []; ph = 0.0
for i in range(total):
    t = i / total
    ph += (700 - 380 * t) / SR
    out.append(sq(ph, 0.25) * (1 - t) ** 1.4)
write("spin_pop", out, 0.4)
