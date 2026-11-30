"""Synthesises assets/audio/ambience/casino_loop.wav: the Golden Snout's room tone (2026-11-30).
A low crowd murmur, slot machine dings and reel ticks, chip clacks, a far-off cheer now and then.
Loops seamlessly (events wrap round the end). Run: python3 tools/make_casino_ambience.py"""
import numpy as np, wave, os
SR, LEN = 22050, 20.0
N = int(SR * LEN)
rng = np.random.default_rng(7)
out = np.zeros(N)

def add(sig, at):
    i = int(at * SR) % N
    idx = (np.arange(len(sig)) + i) % N
    np.add.at(out, idx, sig)

def lowpass(x, a):
    y = np.zeros_like(x); acc = 0.0
    for k in range(2):   # run twice so the loop's start matches its end
        for i in range(len(x)):
            acc += a * (x[i] - acc); y[i] = acc
    return y

# crowd murmur: brown-ish noise through a vowel-ish band, slowly swelling
noise = rng.standard_normal(N)
mur = lowpass(noise, 0.08) - lowpass(noise, 0.01)
swell = 0.75 + 0.25 * np.sin(2 * np.pi * np.arange(N) / N * 3) * np.sin(2 * np.pi * np.arange(N) / N * 5 + 1)
out += mur * swell * 0.9

# babble: short voiced blips (many far-away voices)
for _ in range(260):
    f = rng.uniform(110, 260); d = rng.uniform(0.06, 0.18); t = np.arange(int(d * SR)) / SR
    env = np.sin(np.pi * t / d) ** 2
    sig = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.03 * t)) * env * rng.uniform(0.02, 0.05)
    add(sig, rng.uniform(0, LEN))

# slot dings (bell-ish: two partials, quick decay) and runs of reel ticks
for _ in range(14):
    f = rng.choice([1318.5, 1568.0, 1760.0, 2093.0]); t = np.arange(int(0.7 * SR)) / SR
    sig = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t * 7) * 0.07
    at = rng.uniform(0, LEN); add(sig, at)
    if rng.random() < 0.5:
        add(sig * 0.8, at + 0.12)
for _ in range(10):
    at = rng.uniform(0, LEN)
    for k in range(int(rng.uniform(8, 20))):
        t = np.arange(int(0.012 * SR)) / SR
        add(rng.standard_normal(len(t)) * np.exp(-t * 400) * 0.05, at + k * 0.06)

# chip clacks: little pairs of clicks
for _ in range(40):
    t = np.arange(int(0.02 * SR)) / SR
    c = np.sin(2 * np.pi * 3200 * t) * np.exp(-t * 600) * rng.uniform(0.03, 0.07)
    at = rng.uniform(0, LEN); add(c, at); add(c * 0.7, at + rng.uniform(0.03, 0.08))

# two far cheers (noise bursts through a wide voice band, swelling)
for at in (5.5, 15.2):
    d = 1.4; t = np.arange(int(d * SR)) / SR
    n = rng.standard_normal(len(t)); n = lowpass(n, 0.25) - lowpass(n, 0.03)
    add(n * np.sin(np.pi * t / d) ** 1.5 * 0.35, at)

out /= np.max(np.abs(out)) * 1.25
pcm = (out * 32767).astype(np.int16)
path = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio', 'ambience', 'casino_loop.wav')
with wave.open(path, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
print('wrote', path)
