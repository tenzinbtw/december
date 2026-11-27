"""Rust Yards sounds, synthesised like tools/make_sfx.py (22050 Hz mono, retro-simple).

    python3 tools/make_yards_sfx.py

  assets/audio/ambience/yards_loop.wav  16 s seamless loop: low industrial rumble, a far-off
                                        machine hum, water lapping at the stilts, distant clanks
  assets/audio/sfx/splash.wav           falling into the water
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
R = random.Random(7)


def write(path, xs, peak=0.8):
    m = max(1e-6, max(abs(x) for x in xs))
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))
    print("wrote", os.path.relpath(path))


def lowpass_loop(xs, a, passes=2):
    """One-pole lowpass run twice round the loop so the start and end join up."""
    n = len(xs); out = xs[:]
    for _ in range(passes):
        y = out[-1]
        for k in range(2):           # second lap settles the wrap-around state
            for i in range(n):
                y += a * (out[i] - y)
                if k == 1: out[i] = y
    return out


# ---------------------------------------------------------------- ambience loop
N = SR * 16
noise = [R.uniform(-1, 1) for _ in range(N)]
rumble = lowpass_loop(noise, 0.004)
rm = max(abs(x) for x in rumble); rumble = [x / rm * 0.55 for x in rumble]
# far-off machine hum: 55 Hz + a little 110 Hz, slowly swelling (whole cycles over the loop)
hum = [(0.16 * math.sin(2 * math.pi * 55 * i / SR) + 0.06 * math.sin(2 * math.pi * 110 * i / SR))
       * (0.7 + 0.3 * math.sin(2 * math.pi * 2 * i / N)) for i in range(N)]
# water lapping: short bursts of soft filtered noise, wrapping round the loop
lap = [0.0] * N
water_noise = lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.06, 1)
wm = max(abs(x) for x in water_noise); water_noise = [x / wm for x in water_noise]
t = 0.0
while t < 16.0:
    start = int(t * SR); L = int(R.uniform(0.35, 0.7) * SR); vol = R.uniform(0.25, 0.5)
    for j in range(L):
        e = math.sin(math.pi * j / L) ** 2
        lap[(start + j) % N] += water_noise[(start + j) % N] * e * vol
    t += R.uniform(0.9, 1.8)
# distant clanks: inharmonic metal partials with a long decay, quiet
clank = [0.0] * N
for at in (2.3, 7.9, 12.6):
    start = int(at * SR); f0 = R.uniform(180, 320)
    for j in range(int(1.6 * SR)):
        tt = j / SR; e = math.exp(-tt * 3.2)
        v = sum(math.sin(2 * math.pi * f0 * k * tt) / (k * 1.3) for k in (1, 2.76, 5.4))
        clank[(start + j) % N] += v * e * 0.12
write(os.path.join(ROOT, "ambience", "yards_loop.wav"), [rumble[i] + hum[i] + lap[i] + clank[i] for i in range(N)], 0.7)

# ---------------------------------------------------------------- splash
L = int(0.7 * SR); xs = []; y = 0.0
for i in range(L):
    tt = i / SR
    a = 0.5 if tt < 0.05 else 0.18   # bright hit, then duller sloshing
    y += a * (R.uniform(-1, 1) - y)
    e = min(1.0, tt / 0.008) * math.exp(-tt * 6.0)
    blip = math.sin(2 * math.pi * (300 + 900 * math.exp(-tt * 20)) * tt) * math.exp(-tt * 14) * 0.3   # "bloop"
    xs.append(y * e + blip)
write(os.path.join(ROOT, "sfx", "splash.wav"), xs, 0.8)
