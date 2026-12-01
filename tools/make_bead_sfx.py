"""Bead pickup chimes (green 1, blue 5, yellow 10). Same retro style as
make_sfx.py, kept separate so running it doesn't touch the other sounds.

    python3 tools/make_bead_sfx.py

Each is a short two-note square-wave "plink"; the more a bead is worth, the
higher and longer the chime (the yellow one gets a third note).
"""
import os, struct, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")


def write(name, xs, peak=0.7):
    m = max(1e-9, max(abs(x) for x in xs))
    with wave.open(os.path.join(ROOT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in xs))


def note(f, secs, duty=0.25):
    out, ph, total = [], 0.0, int(secs * SR)
    for i in range(total):
        ph += f / SR
        e = min(1.0, i / SR / 0.003) * (1.0 - i / total) ** 2.2
        # a quieter octave on top makes it glassy, like a bead clicking
        v = (1.0 if ph % 1.0 < duty else -1.0) + 0.35 * (1.0 if (2 * ph) % 1.0 < 0.5 else -1.0)
        out.append(v * e)
    return out


def chime(freqs, step=0.055, tail=0.22):
    total = int((step * (len(freqs) - 1) + tail) * SR)
    out = [0.0] * total
    for k, f in enumerate(freqs):
        start = int(k * step * SR)
        for i, v in enumerate(note(f, tail)):
            if start + i < total:
                out[start + i] += v * (0.8 ** k)
    return out


write("bead_1", chime([1318.5, 1760.0], tail=0.16))          # E6 A6
write("bead_5", chime([1568.0, 2093.0], tail=0.2))           # G6 C7
write("bead_10", chime([1760.0, 2217.5, 2637.0], tail=0.26)) # A6 C#7 E7
print("wrote bead_1, bead_5, bead_10")
