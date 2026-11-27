"""Neon District sounds, synthesised like tools/make_sfx.py (22050 Hz mono, retro-simple).

    python3 tools/make_neon_sfx.py

  assets/audio/ambience/neon_rain_loop.wav  16 s seamless loop: steady rain hiss, drips off
                                            awnings and gutters, a low city hum, a faint neon buzz
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
R = random.Random(11)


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
        for k in range(2):
            for i in range(n):
                y += a * (out[i] - y)
                if k == 1: out[i] = y
    return out


N = SR * 16
noise = [R.uniform(-1, 1) for _ in range(N)]
# rain: noise with the lows taken out (hiss), gently swelling
low = lowpass_loop(noise, 0.08)
hiss = [n - l for n, l in zip(noise, low)]
hiss = lowpass_loop(hiss, 0.5, 1)
hm = max(abs(x) for x in hiss)
rain = [x / hm * 0.5 * (0.85 + 0.15 * math.sin(2 * math.pi * i / N * 3)) for i, x in enumerate(hiss)]
# city hum: very low rumble
hum = lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.003)
um = max(abs(x) for x in hum); hum = [x / um * 0.3 for x in hum]
# neon buzz: a quiet 120 Hz-ish hum with a harmonic (whole cycles so it loops)
f = round(120 * 16) / 16
buzz = [0.025 * (math.sin(2 * math.pi * f * i / SR) + 0.5 * math.sin(4 * math.pi * f * i / SR)) for i in range(N)]
out = [a + b + c for a, b, c in zip(rain, hum, buzz)]
# drips: short pitched plinks off awnings and gutters
for _ in range(70):
    t0 = R.randrange(N); fr = R.uniform(900, 2400); amp = R.uniform(0.08, 0.25); L = int(SR * 0.06)
    for i in range(L):
        k = (t0 + i) % N
        out[k] += amp * math.sin(2 * math.pi * fr * (1 + 0.6 * i / L) * i / SR) * math.exp(-i / (L / 5))
write(os.path.join(ROOT, "ambience", "neon_rain_loop.wav"), out, 0.7)
