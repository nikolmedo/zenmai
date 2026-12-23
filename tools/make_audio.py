"""Synthesises every sound and theme of the game into assets/audio/. Standard library only.

Run once after changing a score:  python tools/make_audio.py [name ...]
Tails wrap around the end of each theme, so loops have no seam.
"""
import array
import math
import os
import random
import sys
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = random.Random(1111)


def midi(note):
    if isinstance(note, int):
        return note
    shift = note.count("#") - note.count("b")
    return 12 * (int(note[-1]) + 1) + NAMES[note[0]] + shift


def hz(note):
    return 440.0 * 2 ** ((midi(note) - 69) / 12)


# --- Instruments: each returns a list of samples around +-1 ---

def pluck(freq, seconds, bright=0.5, decay=0.996):
    # Averaging shortens the delay by half a sample; an all-pass supplies the rest so high notes stay in tune.
    period = max(2, int(RATE / freq + 0.4))
    rest = RATE / freq + 0.5 - period
    tune, last_in, last_out = (1 - rest) / (1 + rest), 0.0, 0.0
    line = [rng.uniform(-1, 1) for _ in range(period)]
    for _ in range(int((1 - bright) * 6)):
        line = [(line[i] + line[i - 1]) * 0.5 for i in range(period)]
    peak = max(abs(v) for v in line) or 1.0
    line = [v / peak for v in line]
    total = int(seconds * RATE)
    fade = int(0.04 * RATE)
    out, k = [], 0
    for i in range(total):
        value = line[k]
        nxt = k + 1 if k + 1 < period else 0
        average = (value + line[nxt]) * 0.5 * decay
        last_out = tune * (average - last_out) + last_in
        last_in = average
        line[k] = last_out
        k = nxt
        out.append(value * min(1.0, (total - i) / fade))
    return out


def partials(freq, seconds, parts, attack=0.002):
    """parts: (ratio, gain, decay in seconds)."""
    total = int(seconds * RATE)
    out = [0.0] * total
    for ratio, gain, fall in parts:
        step = 2 * math.pi * freq * ratio / RATE
        if freq * ratio > RATE * 0.45:
            continue
        damp, level = math.exp(-1 / (fall * RATE)), gain
        for i in range(total):
            out[i] += math.sin(step * i) * level
            level *= damp
    rise, fade = max(1, int(attack * RATE)), int(0.03 * RATE)
    for i in range(min(rise, total)):
        out[i] *= i / rise
    for i in range(min(fade, total)):
        out[total - 1 - i] *= i / fade
    return out


def box(freq, seconds):
    return partials(freq, max(seconds, 1.4), [(1, .7, .7), (2.0, .16, .4), (4.1, .16, .12), (6.8, .07, .05)])


def bell(freq, seconds):
    return partials(freq, max(seconds, 2.2), [(1, .5, 1.2), (.5, .25, 1.4), (2.4, .2, .5), (3.9, .12, .25), (5.5, .06, .1)])


def pad(freq, seconds):
    total = int((seconds + 0.5) * RATE)
    rise, fall = int(0.35 * RATE), int(0.6 * RATE)
    a, b, c = (2 * math.pi * freq * k / RATE for k in (0.9975, 1.0025, 2.001))
    out = []
    for i in range(total):
        env = min(1.0, i / rise, (total - i) / fall)
        out.append(env * (math.sin(a * i) * .42 + math.sin(b * i) * .42 + math.sin(c * i) * .12))
    return out


def reed(freq, seconds):
    """Soft bowed lead used only for the big moments."""
    total = int((seconds + 0.12) * RATE)
    rise, fall = int(0.05 * RATE), int(0.14 * RATE)
    out, phase, step = [], 0.0, 2 * math.pi * freq / RATE
    for i in range(total):
        phase += step * (1 + 0.004 * math.sin(2 * math.pi * 5.2 * i / RATE) * min(1.0, i / (0.25 * RATE)))
        env = min(1.0, i / rise, (total - i) / fall)
        out.append(env * (math.sin(phase) * .6 + math.sin(2 * phase) * .22 + math.sin(3 * phase) * .13 + math.sin(4 * phase) * .05))
    return out


TABLES = {}


def table(kind, harmonics):
    """One band-limited period: 'saw' or 'pulse' (25 % duty)."""
    key = (kind, harmonics)
    if key not in TABLES:
        out = []
        for i in range(1024):
            a = 2 * math.pi * i / 1024
            if kind == "saw":
                out.append(sum(math.sin(a * n) / n for n in range(1, harmonics + 1)))
            else:
                out.append(sum(math.sin(math.pi * n * .25) * math.cos(a * n) / n for n in range(1, harmonics + 1)))
        peak = max(abs(v) for v in out)
        TABLES[key] = [v / peak for v in out]
    return TABLES[key]


def synth(kind, freq, seconds, bright, dull, closing, attack=0.004, release=0.05, detune=0.0, sustain=1.0):
    """Two oscillators whose timbre closes from `bright` to `dull` harmonics, like a filter envelope."""
    limit = max(1, int(RATE * 0.42 / freq))
    high, low = table(kind, min(bright, limit)), table(kind, min(dull, limit))
    total = int(seconds * RATE)
    rise, fall = max(1, int(attack * RATE)), max(1, int(release * RATE))
    a = b = 0.0
    step_a, step_b = 1024 * freq * (1 - detune) / RATE, 1024 * freq * (1 + detune) / RATE
    damp, body_damp = math.exp(-1 / (closing * RATE)), math.exp(-1 / (closing * 1.6 * RATE))
    mixw, body = 1.0, 1.0
    out = []
    for i in range(total):
        ia, ib = int(a) & 1023, int(b) & 1023
        value = (high[ia] + high[ib]) * mixw + (low[ia] + low[ib]) * (1 - mixw)
        out.append(value * .5 * (sustain + (1 - sustain) * body) * min(1.0, i / rise, (total - i) / fall))
        a += step_a
        b += step_b
        mixw *= damp
        body *= body_damp
    return out


def bass(freq, seconds):
    return synth("saw", freq, seconds * .92, 22, 3, .09, detune=.003, release=.02, sustain=.55)


def lead(freq, seconds):
    return synth("pulse", freq, seconds + .06, 14, 5, .25, attack=.008, release=.07, detune=.004, sustain=.7)


def arp(freq, seconds):
    return synth("saw", freq, max(seconds, .22), 12, 2, .05, release=.08, detune=.005, sustain=.1)


def keys(freq, seconds):
    """Electric piano: a sine whose own overtone bites at the attack."""
    total = int(max(seconds + .3, .7) * RATE)
    w = 2 * math.pi * freq / RATE
    out = []
    for i in range(total):
        t = i / RATE
        out.append(math.sin(w * i + 1.5 * math.exp(-t * 7) * math.sin(w * i)) * math.exp(-t * 1.9) * min(1.0, i / 60, (total - i) / 900))
    return out


def sweep(start, end, seconds, fall, shape=30.0):
    out, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += 2 * math.pi * (end + (start - end) * math.exp(-t * shape)) / RATE
        out.append(math.sin(phase) * math.exp(-t / fall))
    return out


def noise(seconds, fall, low=1.0, high=0.0, attack=0.0):
    """White noise through one-pole filters: `low` 1 = open, `high` 1 = only the top."""
    out, a, b = [], 0.0, 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        a += (rng.uniform(-1, 1) - a) * low
        b += (a - b) * max(0.001, high)
        env = math.exp(-t / fall) * (min(1.0, t / attack) if attack else 1.0)
        out.append((a - b if high else a) * env)
    return out


def mix(*layers):
    """layers: (samples, gain, offset seconds)."""
    out = [0.0] * max(len(s) + int(o * RATE) for s, _, o in layers)
    for samples, gain, offset in layers:
        at = int(offset * RATE)
        for i, v in enumerate(samples):
            out[at + i] += v * gain
    return out


def wood(freq):
    return mix((sweep(freq * 1.5, freq, .12, .025, 200), 1, 0), (noise(.02, .004), .35, 0))


def kick():
    return mix((sweep(190, 46, .32, .1, 42), 1, 0), (noise(.012, .003, .9), .5, 0))


def snare():
    return mix((noise(.17, .045, .9, .2), .8, 0), (sweep(300, 175, .12, .035, 40), .6, 0))


def hat():
    return noise(.05, .012, 1.0, .8)


def anvil():
    return partials(620, .35, [(1, .5, .06), (1.47, .4, .09), (2.63, .3, .07), (4.1, .2, .04)])


def tom(freq):
    return mix((sweep(freq * 1.7, freq, .3, .08), 1, 0), (noise(.03, .008, .5), .25, 0))


def shaker():
    return noise(.07, .018, 1.0, .5, .006)


# --- Score helpers ---

class Song:
    def __init__(self, bpm, beats):
        self.beat = 60.0 / bpm
        self.size = int(beats * self.beat * RATE)
        self.dry = [0.0] * self.size
        self.wet = [0.0] * self.size
        self.cache = {}

    def put(self, key, make, beat, gain, echo=0.0):
        if key not in self.cache:
            self.cache[key] = make()
        at, size, dry, wet = int(beat * self.beat * RATE), self.size, self.dry, self.wet
        for i, v in enumerate(self.cache[key]):
            k = (at + i) % size
            dry[k] += v * gain
            if echo:
                wet[k] += v * gain * echo

    def note(self, voice, note, beat, length, gain, echo=0.0):
        seconds = length * self.beat
        self.put((voice.__name__, note, round(seconds, 3)), lambda: voice(hz(note), seconds), beat, gain, echo)

    def line(self, voice, bars, meter, gain, echo=0.0, shift=0, start=0.0):
        """bars: strings such as 'D5:.5 r:.5 A4:1'."""
        for n, bar in enumerate(bars):
            beat = start + n * meter
            for token in bar.split():
                name, length = token.split(":")
                if name != "r":
                    self.note(voice, midi(name) + shift, beat, float(length), gain * rng.uniform(.9, 1.05), echo)
                beat += float(length)
            assert abs(beat - start - (n + 1) * meter) < 1e-6, "bar %d has %.2f beats" % (n + 1, beat - start - n * meter)

    def hits(self, name, make, pattern, step, bars, meter, gain):
        """pattern: 'x..o' where x is loud and o soft; one string per bar, repeated."""
        for bar in range(bars):
            for i, c in enumerate(pattern[bar % len(pattern)]):
                if c != ".":
                    self.put(name, make, bar * meter + i * step, gain * (1.0 if c == "x" else .5))

    def finish(self):
        for seconds, gain in ((.19, .5), (.31, .34), (.47, .22), (.73, .12)):
            d = int(seconds * RATE)
            for i in range(self.size):
                self.dry[i] += self.wet[i - d] * gain
        return self.dry


def strum(song, voice, chord, beat, length, gain, echo=0.0, spread=0.03):
    for i, note in enumerate(chord.split()):
        song.note(voice, note, beat + i * spread, length, gain, echo)


# --- Themes ---

TENDER = ["F#5:1.5 A5:.5 E5:1", "D5:2 B4:1", "B4:1 D5:.5 E5:.5 G5:1", "E5:3",
          "A5:1.5 F#5:.5 D5:1", "B4:1 D5:1 B5:1", "G5:1.5 E5:.5 F#5:1", "E5:2 C#5:1",
          "D5:1 F#5:1 B5:1", "A5:1.5 F#5:.5 C#5:1", "B4:1 D5:1 G5:1", "F#5:1 E5:2"]
TENDER_CHORDS = ["D3 A3 E4", "B2 F#3 D4", "G2 D3 B3", "A2 E3 C#4", "F#2 D3 A3", "G2 D3 B3",
                 "E2 B2 G3", "A2 E3 C#4", "B2 F#3 D4", "F#2 C#3 A3", "G2 D3 B3", "A2 E3 D4"]


def title():
    s = Song(80, 36)
    s.line(box, TENDER, 3, .34, .7)
    for bar, chord in enumerate(TENDER_CHORDS):
        low, mid, top = chord.split()
        for i, n in enumerate((low, mid, top, mid)):
            s.note(pluck, n, bar * 3 + [0, 1, 1.5, 2.5][i], 2.0, .26, .4)
        for n in (mid, top):
            s.note(pad, n, bar * 3, 3, .1, .3)
    s.hits("tick", lambda: wood(1500), ["x....."], .5, 12, 3, .05)
    s.hits("tock", lambda: wood(1100), ["...o.."], .5, 12, 3, .07)
    return s.finish()


def ending():
    s = Song(66, 36)
    s.line(reed, TENDER, 3, .13, .8, shift=-9)
    s.line(box, ["r:1 A5:.5 C6:.5 r:1", "r:2 F5:.5 A5:.5", "r:1 D6:1 r:1", "G5:.5 A5:.5 C6:2"] * 3, 3, .16, .9)
    for bar, chord in enumerate(TENDER_CHORDS):
        low, mid, top = (midi(n) + 3 for n in chord.split())
        for i, n in enumerate((low, mid, top, top + 12, top, mid)):
            s.note(pluck, n, bar * 3 + i * .5, 2.0, .2 if i else .3, .4)
        for n in (low, mid, top):
            s.note(pad, n, bar * 3, 3, .11, .3)
    s.note(bell, "F5", 0, 3, .16, .8)
    s.note(bell, "C5", 18, 3, .12, .8)
    return s.finish()


def city():
    s = Song(106, 64)
    a = ["D5:.5 B4:.5 r:.5 G4:.5 A4:1 B4:1", "C5:1.5 B4:.5 A4:1 E4:1", "G4:.5 A4:.5 B4:1 r:.5 E5:.5 D5:1", "A4:3 r:1",
         "B4:.5 D5:.5 r:.5 G5:.5 F#5:1 D5:1", "F#5:1.5 E5:.5 D5:1 B4:1", "C5:.5 D5:.5 E5:1 r:.5 G5:.5 E5:1", "D5:3 r:1"]
    b = ["E5:1 G5:.5 E5:.5 C5:1 E5:1", "F#5:1 A5:.5 F#5:.5 D5:2", "D5:1 F#5:.5 D5:.5 B4:1 D5:1", "E5:2 B4:2",
         "C5:.5 E5:.5 A5:1 G5:.5 E5:.5 C5:1", "E5:.5 D5:.5 C5:1 E5:1 G5:1", "F#5:1.5 E5:.5 D5:1 A4:1", "D5:1 C5:.5 A4:.5 F#4:1 r:1"]
    s.line(keys, a, 4, .3, .35)
    s.line(box, b, 4, .2, .5, start=32)
    s.line(keys, b, 4, .2, .2, shift=-12, start=32)
    chords = ["G3 B3 D4", "G3 C4 E4", "G3 B3 E4", "F#3 A3 D4", "G3 B3 D4", "F#3 B3 D4", "G3 C4 E4", "F#3 A3 D4",
              "G3 C4 E4", "F#3 A3 D4", "F#3 B3 D4", "G3 B3 E4", "A3 C4 E4", "G3 C4 E4", "F#3 A3 D4", "F#3 A3 C4"]
    roots = ["G2", "C2", "E2", "D2", "G2", "B2", "C2", "D2", "C2", "D2", "B2", "E2", "A2", "C2", "D2", "D2"]
    for bar, chord in enumerate(chords):
        root = midi(roots[bar]) + (12 if midi(roots[bar]) < 38 else 0)
        for beat, n in ((0, root), (1.5, root + 7), (2, root), (3.5, root + 7)):
            s.note(pluck, n, bar * 4 + beat, .9, .34)
        for beat in (1, 2.5, 3):
            strum(s, keys, chord, bar * 4 + beat, .4, .07, .2, .012)
        for n in chord.split():
            s.note(pad, n, bar * 4, 4, .045)
    s.hits("kick", kick, ["x..x....", "x..x..o."], .5, 16, 4, .3)
    s.hits("rim", lambda: wood(1100), ["..x...x."], .5, 16, 4, .13)
    s.hits("sh", shaker, ["oxoxoxox"], .5, 16, 4, .12)
    return s.finish()


def battle():
    s = Song(140, 64)
    hook = ["A4:.5 r:.5 C5:.5 E5:1 D5:.5 C5:1", "B4:.5 C5:.5 r:.5 A4:1.5 E4:1", "F4:.5 A4:.5 C5:1 r:.5 F5:.5 E5:1", "D5:1.5 B4:.5 G4:1 B4:1",
            "A4:.5 r:.5 C5:.5 E5:1 G5:.5 E5:1", "G5:1.5 E5:.5 C5:1 D5:1", "F5:.5 E5:.5 D5:1 r:.5 A4:.5 D5:1", "E5:2 G#4:1 B4:1"]
    rise = ["C6:1.5 A5:.5 F5:1 A5:1", "B5:1.5 G5:.5 D5:1 G5:1", "A5:1 E5:.5 C5:.5 r:.5 E5:.5 A5:1", "G5:.5 F5:.5 E5:1 C5:2",
            "D5:.5 F5:.5 A5:1 r:.5 D6:.5 A5:1", "C6:1 A5:.5 F5:.5 C5:1 F5:1", "E5:.5 F5:.5 E5:.5 D#5:.5 E5:2", "B5:1 G#5:1 E5:1 D5:1"]
    s.line(lead, hook, 4, .2, .3)
    s.line(lead, rise, 4, .17, .35, start=32)
    s.line(keys, rise, 4, .12, .3, shift=-12, start=32)
    roots = "A2 A2 F2 G2 A2 C3 D3 E2 F2 G2 A2 C3 D3 F2 E2 E2".split()
    drive = [0, 0, 12, 0, 0, 12, 0, 0, 7, 0, 12, 0, 0, 12, 7, 10]
    for bar, root in enumerate(roots):
        low = midi(root) - (12 if midi(root) > 43 else 0)
        for i, add in enumerate(drive):
            s.note(bass, low + add, bar * 4 + i * .25, .25, .3 if i % 4 else .4)
        third = 4 if root[0] in "FGC" or root == "E2" else 3
        chord = (12, 12 + third, 19, 24, 19, 12 + third)
        for n in chord[:3]:
            s.note(pad, midi(root) + n, bar * 4, 4, .045)
        for i in range(16):
            s.note(arp, midi(root) + chord[i % 6] + 12, bar * 4 + i * .25, .25, .055 if i % 3 else .085, .35)
    s.hits("kick", kick, ["x...x...x...x...", "x...x...x..xx..."], .25, 16, 4, .62)
    s.hits("snare", snare, ["....x.......x...", "....x.......x..o"], .25, 16, 4, .34)
    s.hits("hat", hat, ["o.x.o.x.o.x.o.xo"], .25, 16, 4, .2)
    s.hits("anvil", anvil, ["......o.........", "..o.......x....."], .25, 16, 4, .13)
    for i in range(8):
        s.put("snare", snare, 62 + i * .25, .12 + i * .03)
    return s.finish()


def boss():
    s = Song(132, 56)
    # Seven eighths: the clock that skips a beat.
    m = 3.5
    dread = ["D5:1.5 Eb5:.5 r:.5 D5:1", "A4:2 C5:1.5", "Bb4:1.5 A4:.5 r:.5 F4:1", "Eb4:2 E4:1.5",
             "D5:1.5 F5:.5 r:.5 Eb5:1", "C5:2 A4:1.5", "Bb4:.5 C5:.5 Db5:1 r:.5 Bb4:1", "A4:3.5"]
    high = ["F5:1.5 E5:1 Eb5:1", "D5:2 Ab4:1.5", "G5:1.5 F#5:1 F5:1", "E5:2 Bb4:1.5",
            "A5:1.5 Ab5:1 G5:1", "Eb5:2 D5:1.5", "Bb4:1 D5:1 Eb5:.5 F5:1", "E5:2 C#5:1.5"]
    s.line(lead, dread, m, .19, .5, shift=-12)
    s.line(keys, dread, m, .1, .5)
    s.line(lead, high, m, .15, .5, start=28)
    s.line(bell, high, m, .07, .6, start=28)
    roots = "D2 D2 Bb1 Eb2 D2 D2 Bb1 A1 D2 D2 Eb2 E2 F2 Eb2 Bb1 A1".split()
    for bar, root in enumerate(roots):
        for i, add in enumerate((0, 0, 12, 0, 0, 13, 0, 0, 12, 0, 0, 12, 7, 6)):
            s.note(bass, midi(root) + add, bar * m + i * .25, .25, .42 if i in (0, 8) else .3)
        for n in (12, 19, 24):
            s.note(pad, midi(root) + n, bar * m, m, .07)
        for i, n in enumerate((24, 31, 36, 37, 36, 31, 25)):
            s.note(arp, midi(root) + n, bar * m + i * .5, .5, .07, .5)
    s.hits("kick", kick, ["x.....o.x.....", "x.....o.x...x."], .25, 16, m, .66)
    s.hits("snare", snare, ["....x.......x.", "....x.......xo"], .25, 16, m, .3)
    s.hits("hat", hat, ["x.o.x.o.x.o.o."], .25, 16, m, .17)
    s.hits("anvil", anvil, ["x.............", "..........x..."], .25, 16, m, .2)
    s.hits("tom", lambda: tom(105), [".......", ".....ox", ".......", "....oxx"], .5, 16, m, .4)
    return s.finish()


def final():
    s = Song(126, 64)
    theme = ["E5:1.5 G5:.5 D5:2", "C5:2 A4:1 C5:1", "A4:1 C5:.5 D5:.5 F5:2", "D5:3 r:1",
             "G5:1.5 E5:.5 C5:2", "A4:1 C5:1 A5:2", "F5:1.5 D5:.5 E5:2", "D5:3 r:1",
             "C6:1.5 B5:.5 G5:2", "B5:1.5 G5:.5 E5:2", "A5:1 G5:.5 F5:.5 A5:2", "G5:2 C5:1 E5:1",
             "F5:1 A5:1 C6:2", "B5:1.5 A5:.5 G5:2", "Ab5:1.5 F5:.5 C5:1 Ab4:1", "B4:1 D5:1 G5:2"]
    s.line(lead, theme, 4, .2, .45)
    s.line(reed, theme, 4, .13, .5, shift=-12)
    s.line(box, theme[8:], 4, .12, .6, start=32)
    chords = ["C3 G3 E4", "A2 E3 C4", "F2 C3 A3", "G2 D3 B3", "C3 G3 E4", "A2 E3 C4", "D3 A3 F4", "G2 D3 B3",
              "C3 G3 E4", "E2 B2 G3", "F2 C3 A3", "C3 G3 E4", "F2 C3 A3", "G2 D3 B3", "F2 C3 Ab3", "G2 D3 B3"]
    for bar, chord in enumerate(chords):
        low, mid, top = (midi(n) for n in chord.split())
        deep = low - (12 if low > 43 else 0)
        for i, add in enumerate((0, 12, 0, 12, 0, 12, 7, 12)):
            s.note(bass, deep + add, bar * 4 + i * .5, .5, .34 if i % 4 == 0 else .26)
        for i in range(16):
            s.note(arp, (low + 12, mid + 12, top, top + 12)[(0, 1, 2, 3, 2, 1, 2, 3)[i % 8]], bar * 4 + i * .25, .25, .06, .4)
        for n in (low, mid, top, top + 12):
            s.note(pad, n, bar * 4, 4, .065, .3)
    s.hits("kick", kick, ["x...x...x...x...", "x...x...x...x.x."], .25, 16, 4, .55)
    s.hits("snare", snare, ["....x.......x...", "....x.......x.oo"], .25, 16, 4, .32)
    s.hits("hat", hat, ["..x...x...x...x."], .25, 16, 4, .2)
    s.note(bell, "C5", 0, 3, .2, .7)
    s.note(bell, "G5", 32, 3, .16, .7)
    return s.finish()


# --- Effects ---

def jingle(voice, notes, step, length, gain=.5):
    return mix(*[(voice(hz(n), length), gain, i * step) for i, n in enumerate(notes.split()) if n != "r"])


def clank(freq, seconds=.3):
    """Struck steel plate: inharmonic partials."""
    return partials(freq, seconds, [(1, .5, .09), (1.53, .4, .07), (2.41, .35, .1), (3.77, .25, .05), (5.93, .15, .03)])


def servo(start, end, seconds):
    """Small motor changing speed under load."""
    out, phase, total = [], 0.0, int(seconds * RATE)
    for i in range(total):
        t = i / total
        phase += (start + (end - start) * t * t * (3 - 2 * t)) / RATE
        env = min(1.0, i / 200, (total - i) / 500)
        saw = 2 * (phase % 1.0) - 1
        out.append(env * (saw * .35 + math.sin(4 * math.pi * phase) * .4 + math.sin(14 * math.pi * phase) * .12))
    return out


def hiss(seconds, attack=.01):
    """Air leaving a piston."""
    return noise(seconds, seconds * .3, .8, .35, attack)


EFFECTS = {
    "move": lambda: mix((clank(1900, .06), .4, 0)),
    "accept": lambda: mix((clank(900, .12), .5, 0), (keys(hz("E5"), .1), .3, .02), (keys(hz("B5"), .2), .3, .07)),
    "cancel": lambda: mix((clank(600, .1), .5, 0), (keys(hz("E5"), .1), .3, .02), (keys(hz("A4"), .15), .3, .08)),
    "buy": lambda: mix((bell(hz("G6"), .4), .35, 0), (bell(hz("C7"), .5), .3, .07), (noise(.05, .01, 1, .6), .3, 0)),
    "equip": lambda: mix((servo(180, 420, .16), .35, 0), (clank(520), .8, .15), (hiss(.18), .35, .17), (clank(1250, .12), .4, .22)),
    "repair": lambda: mix((servo(500, 760, .22), .3, 0), (servo(500, 760, .22), .3, .26), (noise(.35, .2, 1, .6), .25, .1), (clank(980, .35), .6, .52)),
    "hit": lambda: mix((sweep(260, 80, .22, .06), .9, 0), (noise(.09, .022, .6), .7, 0), (clank(430, .22), .7, 0)),
    "heavy_hit": lambda: mix((sweep(210, 38, .6, .17, 18), 1, 0), (noise(.22, .05, .35), .9, 0), (clank(230, .5), .9, 0), (hiss(.35), .4, .09), (clank(870, .2), .3, .05)),
    "miss": lambda: mix((noise(.26, .09, .5, .25, .08), .8, 0), (servo(320, 620, .2), .15, .03)),
    "break": lambda: mix((noise(.3, .06, .8, .1), .9, 0), (sweep(420, 60, .4, .1, 14), .8, 0), (clank(310, .5), .8, 0),
                         *[(clank(rng.uniform(700, 2400), .15), .5 * (1 - i * .08), .08 + i * .062) for i in range(9)], (hiss(.5), .3, .15)),
    "wind": lambda: mix(*[(clank(620 + i * 85, .08), .6, i * .085) for i in range(7)], (servo(110, 340, .62), .3, 0), (hiss(.2), .25, .6)),
    "guard": lambda: mix((synth("saw", hz("A3"), .5, 10, 2, .2, .03, .2, .006), .5, 0), (synth("saw", hz("E4"), .5, 10, 2, .2, .03, .2, .006), .4, .03), (clank(700, .3), .5, 0), (sweep(140, 260, .4, .16, 6), .3, 0)),
    "skill": lambda: mix((servo(140, 880, .4), .3, 0), (jingle(arp, "B4 F#5 A5 E6", .06, .5), 1, .06), (noise(.45, .2, .9, .5, .2), .2, 0)),
    "slash": lambda: mix((noise(.22, .06, .95, .45, .035), 1, 0), (synth("saw", 1500, .2, 6, 2, .05, .01, .1, .02), .25, .02), (clank(1700, .15), .25, .07)),
    "shot": lambda: mix((noise(.13, .028, .6), .9, 0), (sweep(820, 120, .18, .05, 30), .8, 0), (clank(1400, .08), .3, .06), (noise(.3, .08, 1, .5), .15, .05)),
    "spark": lambda: mix(*[(noise(.035, .01, 1, .35), rng.uniform(.4, .9), rng.uniform(0, .26)) for _ in range(12)], (synth("saw", 118, .3, 24, 14, .3, .01, .08, .01), .3, 0)),
    "victory": lambda: mix((jingle(lead, "G4 B4 D5 r A5 F#5 G5", .13, .3, .4), 1, 0), (jingle(box, "r r r r D6 A5 B5", .13, 1.3), .6, 0), (kick(), .8, .52), (snare(), .4, .78), (jingle(pad, "G3 B3 D4", 0, 1.1, .16), 1, .7)),
    "defeat": lambda: mix((jingle(keys, "E5 C5 A4 F4 E4", .2, .8), 1, 0), (servo(420, 40, 1.1), .3, .3), (jingle(pad, "A3 C4 E4", 0, 1.1, .16), 1, .7)),
    "level_up": lambda: mix((jingle(arp, "D5 A5 E5 B5 F#6", .085, .5), 1, 0), (jingle(box, "D5 A5 E5 B5 F#6", .085, 1.1), .7, 0)),
    "step": lambda: mix((noise(.05, .012, .22), .8, 0), (wood(260), .25, 0)),
    "talk": lambda: mix((wood(760), .3, 0), (keys(hz("C5"), .05)[:1400], .35, 0)),
}
THEMES = {"title": title, "city": city, "battle": battle, "boss": boss, "final": final, "ending": ending}
LOUD = {"move": .3, "step": .3, "talk": .28, "miss": .5, "accept": .55, "cancel": .5}


def save(name, samples, peak):
    top = max(abs(v) for v in samples)
    scale = peak * 32767 / top
    data = array.array("h", (int(max(-32767, min(32767, v * scale))) for v in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    rms = math.sqrt(sum(v * v for v in samples) / len(samples)) / top * peak
    print("%-14s %5.2fs rms %.3f seam %.4f" % (name, len(samples) / RATE, rms, abs(samples[0] - samples[-1]) / top))


def soften(samples, drive=1.6):
    top = max(abs(v) for v in samples)
    return [math.tanh(v / top * drive) for v in samples]


def close_loop(samples, span=110):
    """Bends the last 5 ms towards the first sample so the loop point does not click."""
    gap = samples[0] - samples[-1]
    for i in range(span):
        samples[i - span] += gap * (.5 - .5 * math.cos(math.pi * (i + 1) / span))
    return samples


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:]
    for name, make in EFFECTS.items():
        if not wanted or name in wanted:
            samples = make()
            fade = min(220, len(samples))
            for i in range(fade):
                samples[-1 - i] *= i / fade
            save("sfx_" + name, samples, LOUD.get(name, .75))
    for name, make in THEMES.items():
        if not wanted or name in wanted:
            save("music_" + name, close_loop(soften(make())), .7)
