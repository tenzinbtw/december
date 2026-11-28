"""Sounds for Kart Park, Bangboo City and Mount Muji, synthesised like tools/make_sfx.py
(22050 Hz mono, retro-simple, no samples).

    python3 tools/make_area3_sfx.py

  assets/audio/sfx/kart_engine.wav         1 s seamless loop: a little two-stroke kart engine
                                           (each kart plays it, pitch follows its speed)
  assets/audio/ambience/kart_loop.wav      16 s loop: open-air breeze, a far highway hum, birds
  assets/audio/ambience/bangboo_loop.wav   16 s loop: the river babbling, evening crickets, a soft
                                           wind chime now and then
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
    n = len(xs); out = xs[:]
    for _ in range(passes):
        y = out[-1]
        for k in range(2):
            for i in range(n):
                y += a * (out[i] - y)
                if k == 1: out[i] = y
    return out


def norm(xs, peak):
    m = max(1e-9, max(abs(x) for x in xs)); return [x / m * peak for x in xs]


# ---------------------------------------------------------------- kart engine (1 s loop)
N = SR
f0 = 110.0   # firing rate: a whole number of cycles in 1 s so the loop is seamless
eng = []
ph = 0.0
for i in range(N):
    t = i / SR
    # pulse train (two-stroke bark) with a slight wobble that also loops (1 Hz and 3 Hz)
    f = f0 * (1 + 0.012 * math.sin(math.tau * 3 * t))
    ph += f / SR
    p = ph % 1.0
    pulse = 1.0 if p < 0.22 else -0.28
    eng.append(pulse * 0.6 + 0.25 * math.sin(math.tau * 2 * ph) + 0.15 * math.sin(math.tau * 3 * ph))
# phase must end on a whole cycle: fix up by resampling the last cycle's error away
noise = lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.25)
eng = [e + 0.35 * n for e, n in zip(eng, norm(noise, 1.0))]
eng = lowpass_loop(eng, 0.35, 1)
# crunchy: sample-and-hold every 2 samples
eng = [eng[i - i % 2] for i in range(N)]
write(os.path.join(ROOT, "sfx", "kart_engine.wav"), eng, 0.7)


# ---------------------------------------------------------------- Kart Park ambience (16 s loop)
N = SR * 16
breeze = norm(lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.01), 0.35)
swell = [0.6 + 0.4 * math.sin(math.tau * i / N * 2) for i in range(N)]
hum = norm(lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.003), 0.25)   # far-off highway
amb = [b * s + h for b, s, h in zip(breeze, swell, hum)]
for k in range(9):   # birds: short chirps
    at = R.randrange(0, N - SR)
    f = R.uniform(2600, 3600)
    for c in range(R.randint(2, 4)):
        st = at + c * int(SR * 0.11)
        for i in range(int(SR * 0.06)):
            if st + i >= N: break
            t = i / SR
            env = math.sin(math.pi * i / (SR * 0.06))
            amb[st + i] += 0.12 * env * math.sin(math.tau * (f + 1800 * t / 0.06) * t)
write(os.path.join(ROOT, "ambience", "kart_loop.wav"), amb, 0.6)


# ---------------------------------------------------------------- Bangboo City ambience (16 s loop)
river = lowpass_loop([R.uniform(-1, 1) for _ in range(N)], 0.08)
bab = lowpass_loop([abs(R.uniform(-1, 1)) for _ in range(N)], 0.0015)        # slow swells
river = norm([r * (0.5 + b) for r, b in zip(river, norm(bab, 1.0))], 0.4)
amb = river[:]
# crickets: a steady pulsed chirp, 4 chirps a second, two voices
for v, (f, off) in enumerate(((4300, 0), (4700, 0.13))):
    for i in range(N):
        t = i / SR
        gate = 1.0 if ((t * 4 + off) % 1.0) < 0.18 and ((t * 0.5 + v * 0.3) % 1.0) < 0.75 else 0.0
        amb[i] += 0.035 * gate * math.sin(math.tau * f * t) * (1 if (i // 40) % 2 else 0.4)
# wind chime: a few soft bell strikes
for k in range(4):
    at = R.randrange(0, N - SR * 2)
    for f in (R.choice([1320, 1480, 1760, 1980]), R.choice([2220, 2640])):
        for i in range(SR * 2):
            t = i / SR
            amb[(at + i) % N] += 0.07 * math.exp(-t * 2.2) * math.sin(math.tau * f * t)
write(os.path.join(ROOT, "ambience", "bangboo_loop.wav"), amb, 0.6)
