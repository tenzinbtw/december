"""Music for the general's speech in the Green District (2026-12-03): a short,
triumphant military march, written and synthesised from scratch for December
(original tune, no samples, nothing copied), so it is ours to use.

    music/green_speech_march.ogg   ~51 s, B-flat major, 112 bpm, 4/4
                                   bars 1-2   fanfare (plays once)
                                   bars 3-24  the march: loops from bar 3 back to bar 3

Band: two brass sections (melody + chord stabs on the off-beats), tuba
oom-pah, glockenspiel doubling the tune, snare, bass drum, cymbal crashes, and
a little reverb like a big open square.

    python3 tools/make_speech_music.py         (needs numpy; ffmpeg for the .ogg)

The loop point (seconds) is printed and written into scripts/sound.gd's caller
(green_speech.gd MUSIC_LOOP) by hand if the tune changes length.
"""
import os, subprocess, wave
import numpy as np

SR = 22050
BPM = 112
BEAT = 60.0 / BPM
BAR = 4 * BEAT
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music")
rng = np.random.default_rng(1203)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


# ------------------------------------------------------------------ the score
# melody: (midi note or None for a rest, beats). B-flat major: Bb4 = 70.
INTRO = [
    [(65, 1 / 3), (65, 1 / 3), (65, 1 / 3), (70, 1), (74, 1), (77, 1)],
    [(82, 3), (None, 1)],
]
A = [
    [(77, 1.5), (74, 0.5), (70, 1), (74, 1)],
    [(75, 1.5), (79, 0.5), (77, 1), (75, 1)],
    [(74, 1), (77, 1), (82, 1.5), (81, 0.5)],
    [(79, 1), (77, 1), (72, 2)],
    [(77, 1.5), (74, 0.5), (70, 1), (74, 1)],
    [(75, 1.5), (79, 0.5), (82, 1), (79, 1)],
    [(77, 1), (81, 1), (84, 1), (81, 1)],
    [(82, 3), (None, 1)],
]
A2 = A[:6] + [
    [(84, 1.5), (81, 0.5), (77, 1), (72, 1)],
    [(70, 2), (72, 0.5), (74, 0.5), (75, 0.5), (77, 0.5)],
]
B = [
    [(79, 1.5), (77, 0.5), (74, 1), (79, 1)],
    [(82, 1.5), (79, 0.5), (75, 2)],
    [(77, 1), (74, 1), (77, 1), (82, 1)],
    [(84, 2), (81, 1), (77, 1)],
    [(79, 1), (75, 1), (81, 1), (84, 1)],
    [(86, 3), (None, 1)],
]
MELODY = INTRO + A + A2 + B
# chords, one per bar (two per bar where written as a pair): name -> (bass root midi, chord tones midi)
CH = {
    "I": (46, [62, 65, 70]),    # Bb: D F Bb
    "IV": (39, [63, 67, 70]),   # Eb: Eb G Bb
    "V": (41, [60, 65, 69]),    # F: C F A
    "vi": (43, [62, 67, 70]),   # Gm: D G Bb
}
CHORDS = (["I", "I"] + ["I", "IV", "I", "V", "I", "IV", "V", "I"] + ["I", "IV", "I", "V", "I", "IV", "V", "I"]
          + ["vi", "IV", "I", "V", ("IV", "V"), "I"])
INTRO_BARS = len(INTRO)
BARS = len(MELODY)
assert len(CHORDS) == BARS
for b in MELODY:
    assert abs(sum(d for _, d in b) - 4) < 1e-6, b

TOTAL = int((BARS * BAR + 2.5) * SR)   # + a tail for the last chord / reverb
mix = {k: np.zeros(TOTAL) for k in ("brass", "horns", "tuba", "glock", "snare", "kick", "cym")}


# ------------------------------------------------------------------ instruments
def brass(f, dur, vel=1.0, bright=1.0):
    """additive brass: harmonics that open up on the attack (the 'blat'), a touch of vibrato."""
    n = int((dur + 0.12) * SR)
    t = np.arange(n) / SR
    att = np.clip(t / 0.03, 0, 1)
    rel = np.clip((dur + 0.12 - t) / 0.12, 0, 1)
    env = att * rel * (0.8 + 0.2 * np.exp(-t * 6))
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    open_ = bright * (0.55 + 0.45 * np.exp(-t * 9))   # brighter at the start of each note
    y = np.zeros(n)
    for k in range(1, 14):
        if f * k > SR / 2 - 500:
            break
        y += (1.0 / k) * np.exp(-(k - 1) / (2.2 * open_ + 0.3)) * np.sin(k * ph)
    return y * env * vel


def tuba(f, dur, vel=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t * 3.5) * np.clip((dur - t) / 0.05, 0, 1)
    ph = 2 * np.pi * f * t
    y = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph) + 0.1 * np.sin(4 * ph)
    return y * env * vel


def glock(f, vel=1.0):
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 8)
    return y * np.exp(-t * 4.5) * vel


def snare(vel=1.0, short=False):
    n = int((0.09 if short else 0.22) * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    noise = np.convolve(noise, np.ones(3) / 3, mode="same")         # take the fizz off the top
    body = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 40)
    return (noise * np.exp(-t * (40 if short else 18)) * 0.8 + body * 0.6) * vel


def kick(vel=1.0):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 42 + 50 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * vel


def cymbal(vel=1.0):
    n = int(2.4 * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    hp = noise - np.concatenate([[0], noise[:-1]])                 # high-passed
    hp = hp - np.concatenate([[0], hp[:-1]]) * 0.5
    return hp * np.exp(-t * 1.6) * (0.4 + 0.6 * np.exp(-t * 12)) * vel


def put(track, at_s, y):
    i = int(at_s * SR)
    j = min(TOTAL, i + len(y))
    mix[track][i:j] += y[: j - i]


# ------------------------------------------------------------------ play the score
for b, bar in enumerate(MELODY):
    t0 = b * BAR
    # melody: lead brass (two players, a hair apart) + glockenspiel on each note
    pos = 0.0
    for note, d in bar:
        if note is not None:
            dur = d * BEAT * (0.92 if d >= 1 else 0.8)
            vel = 1.0 if pos == 0 else 0.85
            put("brass", t0 + pos * BEAT, brass(hz(note), dur, vel))
            put("brass", t0 + pos * BEAT + 0.012, brass(hz(note) * 1.003, dur, vel * 0.6, 0.8))
            put("glock", t0 + pos * BEAT, glock(hz(note + 12), 0.6 if d >= 1 else 0.45))
        pos += d
    # harmony
    ch = CHORDS[b]
    halves = [ch, ch] if isinstance(ch, str) else list(ch)
    for h, name in enumerate(halves):
        root, tones = CH[name]
        for beat in (h * 2, h * 2 + 1):
            ts = t0 + beat * BEAT
            if b < INTRO_BARS:
                continue
            if beat % 2 == 0:   # oom: tuba root (beat 1), fifth (beat 3)
                put("tuba", ts, tuba(hz(root if beat == 0 else root + 7), BEAT * 0.9))
            else:               # pah: horn chord stab
                for k, m in enumerate(tones):
                    put("horns", ts, brass(hz(m), BEAT * 0.45, 0.55, 0.6))
    # the intro: a held chord under the fanfare, and a snare roll swelling into the march
    if b < INTRO_BARS:
        for m in CH["I"][1]:
            put("horns", t0, brass(hz(m - 12), BAR * 0.95, 0.5, 0.5))
        put("tuba", t0, tuba(hz(34), BAR * 0.95, 1.0))
        if b == INTRO_BARS - 1:
            steps = 24
            for k in range(steps):
                put("snare", t0 + k * (3 * BEAT / steps), snare(0.25 + 0.6 * k / steps, short=True))
    # drums (from the march on)
    if b >= INTRO_BARS:
        put("kick", t0, kick(1.0))
        put("kick", t0 + 2 * BEAT, kick(0.8))
        # a march snare pattern: 1, 2&, 3, 4 e & a; a roll at the end of each phrase
        phrase_end = (b - INTRO_BARS) % 8 == 7 or b == BARS - 2
        pat = [(0, 1.0), (1.5, 0.6), (2, 0.9), (3, 0.7), (3.5, 0.55), (3.75, 0.55)]
        if phrase_end:
            pat = [(0, 1.0), (1, 0.8)] + [(2 + k * 0.125, 0.35 + 0.05 * k) for k in range(16)]
        for at, v in pat:
            put("snare", t0 + at * BEAT, snare(v, short=v < 0.6))
    # crashes at the top of each phrase
    if b in (INTRO_BARS, INTRO_BARS + 8, INTRO_BARS + 16, BARS - 1):
        put("cym", t0, cymbal(1.0))
        put("kick", t0, kick(1.0))

# the last chord, held big
t_end = (BARS - 1) * BAR
for m in CH["I"][1] + [58]:
    put("horns", t_end, brass(hz(m), 3 * BEAT, 0.6))
put("tuba", t_end, tuba(hz(34), 3 * BEAT, 1.2))

# ------------------------------------------------------------------ mixdown
LEVELS = {"brass": 0.42, "horns": 0.26, "tuba": 0.5, "glock": 0.12, "snare": 0.15, "kick": 0.5, "cym": 0.1}
out = sum(mix[k] * LEVELS[k] for k in mix)

# a little open-square reverb (four combs + an all-pass), mixed low
def comb_fast(x, d, g):
    # a feedback comb, a block of d samples at a time (each block only depends on the one before)
    y = x.copy()
    for s in range(d, len(y), d):
        e = min(s + d, len(y))
        y[s:e] += g * y[s - d:e - d]
    return y

wet = sum(comb_fast(out, int(SR * ms / 1000), 0.62) for ms in (29.7, 37.1, 41.1, 43.7)) / 4
out = out + 0.18 * wet
# gentle tape-ish saturation and normalise
out = np.tanh(out * 1.0)
out = out / np.max(np.abs(out)) * 0.89
# fade the very end
fade = int(0.8 * SR)
out[-fade:] *= np.linspace(1, 0, fade)

os.makedirs(ROOT, exist_ok=True)
wav = os.path.join(ROOT, "green_speech_march.wav")
with wave.open(wav, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype("<i2").tobytes())
ogg = wav[:-4] + ".ogg"
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
os.remove(wav)
print("wrote", ogg, "length %.2f s, loop from %.3f s to %.3f s" % (len(out) / SR, INTRO_BARS * BAR, BARS * BAR))
