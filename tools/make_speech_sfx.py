"""Sounds for the Green District speech (2026-12-02), made from scratch like
make_sfx.py (no samples), 22050 Hz mono:

    sfx/crowd_cheer.wav   the soldiers' "HOO-RAH!": a crowd of rough buzzy shouts
                          rising together, with a noisy roar under them
    sfx/boot_stomp.wav    a squad snapping to attention: a stack of boot thumps

    python3 tools/make_speech_sfx.py
"""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
random.seed(41)


def write(name, xs, peak=0.85):
    m = max(1e-9, max(abs(x) for x in xs))
    path = os.path.join(ROOT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def n(secs):
    return int(secs * SR)


def lowpass(xs, a):
    out, s = [], 0.0
    for x in xs:
        s += a * (x - s); out.append(s)
    return out


def resonator(xs, f, bw):
    # two-pole band-pass: gives noise or buzz a vowel colour
    r = math.exp(-math.pi * bw / SR)
    c = 2 * r * math.cos(2 * math.pi * f / SR)
    y1 = y2 = 0.0
    out = []
    for x in xs:
        y = x + c * y1 - r * r * y2
        y2, y1 = y1, y
        out.append(y * (1 - r))
    return out


def shout(start, f0):
    """One soldier: "hoo" (low, short) then "RAH" (higher, long, falling off)."""
    total = n(2.4)
    xs = [0.0] * total
    phase = 0.0
    parts = [(0.0, 0.32, f0, f0 * 1.05, 320), (0.38, 1.25, f0 * 1.35, f0 * 1.1, 700)]
    for s, d, fa, fb, formant in parts:
        a = n(start + s)
        m = n(d)
        seg = []
        for i in range(m):
            k = i / m
            f = fa + (fb - fa) * k + random.uniform(-4, 4)
            phase += f / SR
            buzz = 2 * (phase % 1.0) - 1
            amp = min(1.0, i / n(0.04)) * (1 - k) ** 0.6
            seg.append(buzz * amp)
        seg = resonator(seg, formant, 220)
        for i, v in enumerate(seg):
            if a + i < total:
                xs[a + i] += v
    return xs


def crowd_cheer():
    total = n(2.4)
    out = [0.0] * total
    for k in range(12):
        s = shout(random.uniform(0.0, 0.12), random.uniform(95, 170))
        for i in range(total):
            out[i] += s[i]
    roar = lowpass([random.uniform(-1, 1) for _ in range(total)], 0.18)
    roar = resonator(roar, 900, 900)
    for i in range(total):
        t = i / SR
        e = min(1.0, t / 0.35) * max(0.0, 1 - max(0.0, t - 1.2) / 1.2)
        out[i] = out[i] * 0.8 + roar[i] * 6.0 * e
    return out


def boot_stomp():
    total = n(0.5)
    out = [0.0] * total
    for k in range(6):
        a = n(random.uniform(0.0, 0.05))
        f = random.uniform(55, 75)
        for i in range(n(0.18)):
            t = i / SR
            e = math.exp(-t * 28)
            v = math.sin(2 * math.pi * f * t * (1 - t * 1.5)) * e
            v += random.uniform(-1, 1) * math.exp(-t * 90) * 0.5   # the crack of the heel
            if a + i < total:
                out[a + i] += v
    return lowpass(out, 0.35)


write("sfx/crowd_cheer", crowd_cheer(), peak=0.6)
write("sfx/boot_stomp", boot_stomp(), peak=0.7)
