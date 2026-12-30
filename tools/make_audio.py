"""Synthesizes every theme, sound effect and spatial ambience into assets/audio/. Standard library only.

Run once after changing a score or sound:  python tools/make_audio.py [name ...]
Music themes are 44.1 kHz stereo with lush stereo reverb and seamless loop wrapping.
Effects and spatial ambience loops are 44.1 kHz mono so 3D players pan and attenuate cleanly.
"""
import array
import math
import os
import random
import sys
import wave

RATE = 44100
TWO_PI = 2.0 * math.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = random.Random(1111)


def midi(note):
    if isinstance(note, int):
        return note
    shift = note.count("#") - note.count("b")
    return 12 * (int(note[-1]) + 1) + NAMES[note[0]] + shift


def hz(note):
    return 440.0 * (2.0 ** ((midi(note) - 69) / 12.0))


# --- Filters & DSP utilities ---

def biquad_filter(samples, kind, cutoff, q=0.707):
    """Second-order IIR biquad filter: 'lp', 'hp', or 'bp'."""
    cutoff = max(25.0, min(RATE * 0.45, cutoff))
    w0 = TWO_PI * cutoff / RATE
    cw = math.cos(w0)
    sw = math.sin(w0)
    alpha = sw / (2.0 * max(0.1, q))
    if kind == "lp":
        b0 = (1.0 - cw) * 0.5
        b1 = 1.0 - cw
        b2 = b0
    elif kind == "hp":
        b0 = (1.0 + cw) * 0.5
        b1 = -(1.0 + cw)
        b2 = b0
    else:  # bp
        b0 = alpha
        b1 = 0.0
        b2 = -alpha
    a0 = 1.0 + alpha
    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 = (-2.0 * cw) / a0
    a2 = (1.0 - alpha) / a0
    x1 = x2 = y1 = y2 = 0.0
    out = [0.0] * len(samples)
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x0
        y2, y1 = y1, y0
        out[i] = y0
    return out


def pink_noise(total):
    """Voss-McCartney-style smooth pink noise using Paul Kellet's 7-pole approximation."""
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = [0.0] * total
    uni = rng.uniform
    for i in range(total):
        w = uni(-1.0, 1.0)
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11
        b6 = w * 0.115926
    return out


def white_noise(total):
    uni = rng.uniform
    return [uni(-1.0, 1.0) for _ in range(total)]


def env_noise(seconds, fall, low=1.0, high=0.0, attack=0.0):
    """Shaped noise burst with one-pole LP/HP and exponential decay."""
    total = max(1, int(seconds * RATE))
    out = [0.0] * total
    a = b = 0.0
    uni = rng.uniform
    decay = math.exp(-1.0 / max(1.0, fall * RATE))
    level = 1.0
    att_n = max(1, int(attack * RATE)) if attack > 0.0 else 0
    for i in range(total):
        a += (uni(-1.0, 1.0) - a) * low
        if high > 0.0:
            b += (a - b) * high
            v = a - b
        else:
            v = a
        if att_n and i < att_n:
            v *= i / att_n
        out[i] = v * level
        level *= decay
    return out


def sweep(start, end, seconds, fall, shape=30.0, attack=0.002):
    total = max(1, int(seconds * RATE))
    out = [0.0] * total
    phase = 0.0
    att = max(1, int(attack * RATE))
    for i in range(total):
        t = i / RATE
        freq = end + (start - end) * math.exp(-t * shape)
        phase += TWO_PI * freq / RATE
        env = math.exp(-t / fall)
        if i < att:
            env *= i / att
        out[i] = math.sin(phase) * env
    return out


def partials(freq, seconds, parts, attack=0.003, release=0.04):
    """Additive partials: parts = [(ratio, gain, decay_seconds), ...]."""
    total = max(1, int(seconds * RATE))
    out = [0.0] * total
    for ratio, gain, fall in parts:
        f = freq * ratio
        if f > RATE * 0.44:
            continue
        step = TWO_PI * f / RATE
        damp = math.exp(-1.0 / max(1.0, fall * RATE))
        level = gain
        # Fast recurrence oscillator (cos/sin rotation) avoids math.sin in inner loop.
        c = math.cos(step)
        s = math.sin(step)
        re, im = 1.0, 0.0
        for i in range(total):
            out[i] += im * level
            re, im = re * c - im * s, re * s + im * c
            level *= damp
    rise = max(1, int(attack * RATE))
    fade = max(1, int(release * RATE))
    for i in range(min(rise, total)):
        out[i] *= i / rise
    for i in range(min(fade, total)):
        out[total - 1 - i] *= i / fade
    return out


def mix(*layers):
    """Mix mono layers: (samples, gain, offset_seconds)."""
    length = max(len(s) + int(o * RATE) for s, _, o in layers)
    out = [0.0] * length
    for samples, gain, offset in layers:
        at = int(offset * RATE)
        for i, v in enumerate(samples):
            out[at + i] += v * gain
    return out


def wrap_loop(samples, crossfade_sec=0.8):
    """Makes an ambient recording loop seamlessly by crossfading its tail onto its head."""
    n = len(samples)
    cf = min(int(crossfade_sec * RATE), n // 3)
    body = n - cf
    out = samples[:body]
    for i in range(cf):
        t = i / cf
        w_out = math.cos(t * math.pi * 0.5)
        w_in = math.sin(t * math.pi * 0.5)
        out[i] = out[i] * w_in + samples[body + i] * w_out
    return out


# --- Musical instruments (warm acoustic / orchestral / modern, zero 8-bit) ---

def guitar(freq, seconds, bright=0.52, decay=0.9972):
    """Warm nylon-string acoustic guitar via fractional Karplus-Strong + gentle body resonance."""
    period = max(2, int(RATE / freq + 0.4))
    rest = RATE / freq + 0.5 - period
    tune = (1.0 - rest) / (1.0 + rest)
    # Pluck excitation: soft filtered burst (thumb/nylon feel, not harsh white noise).
    line = [rng.uniform(-1.0, 1.0) for _ in range(period)]
    passes = max(2, int((1.0 - bright) * 10) + 3)
    for _ in range(passes):
        line = [(line[i] + line[i - 1]) * 0.5 for i in range(period)]
    mean = sum(line) / period
    line = [v - mean for v in line]
    peak = max(abs(v) for v in line) or 1.0
    line = [v / peak for v in line]
    total = int((seconds + 0.25) * RATE)
    fade = max(1, int(0.08 * RATE))
    out = [0.0] * total
    k = 0
    last_in = last_out = 0.0
    # Slight frequency-dependent damping so high notes decay naturally like real strings.
    damp = min(0.9985, decay - 0.0005 * max(0.0, (freq - 300.0) / 500.0))
    for i in range(total):
        val = line[k]
        nxt = k + 1 if k + 1 < period else 0
        avg = (val + line[nxt]) * 0.5 * damp
        last_out = tune * (avg - last_out) + last_in
        last_in = avg
        line[k] = last_out
        k = nxt
        out[i] = val
    for i in range(min(fade, total)):
        out[total - 1 - i] *= i / fade
    # Warm acoustic body glow (gentle low-pass).
    return biquad_filter(out, "lp", min(5200.0, freq * 8.0 + 1400.0), 0.72)


def epiano(freq, seconds):
    """Warm Rhodes-style electric piano: mellow fundamental, soft bell tine attack, gentle tremolo."""
    total = int(max(seconds + 0.45, 0.75) * RATE)
    out = [0.0] * total
    w1 = TWO_PI * freq / RATE
    c1, s1 = math.cos(w1), math.sin(w1)
    c2, s2 = math.cos(2.0 * w1), math.sin(2.0 * w1)
    c3, s3 = math.cos(3.0 * w1), math.sin(3.0 * w1)
    c7, s7 = math.cos(7.02 * w1), math.sin(7.02 * w1)
    r1, i1 = 1.0, 0.0
    r2, i2 = 1.0, 0.0
    r3, i3 = 1.0, 0.0
    r7, i7 = 1.0, 0.0
    d1 = math.exp(-1.0 / (max(seconds * 1.15, 0.55) * RATE))
    d2 = math.exp(-1.0 / (max(seconds * 0.55, 0.28) * RATE))
    d3 = math.exp(-1.0 / (0.18 * RATE))
    d7 = math.exp(-1.0 / (0.045 * RATE))
    e1, e2, e3, e7 = 0.78, 0.22, 0.08, 0.075 if freq < 900.0 else 0.02
    rise = max(1, int(0.005 * RATE))
    fade = max(1, int(0.18 * RATE))
    trem_w = TWO_PI * 4.2 / RATE
    for i in range(total):
        trem = 1.0 + 0.045 * math.sin(trem_w * i)
        v = (i1 * e1 + i2 * e2 + i3 * e3 + i7 * e7) * trem
        if i < rise:
            v *= i / rise
        elif i >= total - fade:
            v *= (total - i) / fade
        out[i] = v
        r1, i1 = r1 * c1 - i1 * s1, r1 * s1 + i1 * c1
        r2, i2 = r2 * c2 - i2 * s2, r2 * s2 + i2 * c2
        r3, i3 = r3 * c3 - i3 * s3, r3 * s3 + i3 * c3
        r7, i7 = r7 * c7 - i7 * s7, r7 * s7 + i7 * c7
        e1 *= d1
        e2 *= d2
        e3 *= d3
        e7 *= d7
    return out


def piano(freq, seconds):
    """Warm acoustic piano with subtle string inharmonicity and felt-hammer warmth."""
    inharm = 0.00018
    parts = []
    gains = (0.72, 0.34, 0.18, 0.10, 0.06, 0.035, 0.02)
    for n, g in enumerate(gains, 1):
        ratio = n * math.sqrt(1.0 + inharm * n * n)
        fall = max(0.08, (seconds + 0.35) / (0.65 + 0.55 * n))
        parts.append((ratio, g, fall))
    body = partials(freq, max(seconds + 0.35, 0.5), parts, attack=0.004, release=0.14)
    # Soft felt hammer thump.
    hammer = biquad_filter(env_noise(0.025, 0.006, 0.4), "lp", 900.0, 0.7)
    return mix((body, 1.0, 0.0), (hammer, 0.08, 0.0))


def celesta(freq, seconds):
    """Delicate clockwork celesta / music-box tone, warm and crystal-clear."""
    return partials(
        freq,
        max(seconds + 0.5, 1.5),
        [(1.0, 0.72, 0.95), (2.0, 0.18, 0.48), (3.01, 0.10, 0.22), (4.05, 0.05, 0.10)],
        attack=0.003,
        release=0.12,
    )


def marimba(freq, seconds):
    """Warm wooden marimba bar: round fundamental, quick 4th overtone, soft mallet."""
    body = partials(
        freq,
        max(seconds + 0.15, 0.48),
        [(1.0, 0.85, 0.32), (3.98, 0.16, 0.065), (9.2, 0.03, 0.02)],
        attack=0.002,
        release=0.06,
    )
    mallet = biquad_filter(env_noise(0.014, 0.003, 0.35), "bp", min(2400.0, freq * 2.5), 1.4)
    return mix((body, 1.0, 0.0), (mallet, 0.12, 0.0))


def chime(freq, seconds):
    """Warm bronze harbor bell / chime."""
    return partials(
        freq,
        max(seconds, 2.8),
        [(0.5, 0.24, 2.1), (1.0, 0.56, 1.75), (2.0, 0.22, 1.05), (2.41, 0.18, 0.65), (3.0, 0.10, 0.45), (4.16, 0.05, 0.22)],
        attack=0.004,
        release=0.25,
    )


def warm_bass(freq, seconds):
    """Round electric / upright bass with smooth finger-plucked low-pass contour."""
    total = int((seconds + 0.06) * RATE)
    out = [0.0] * total
    w = TWO_PI * freq / RATE
    c1, s1 = math.cos(w), math.sin(w)
    c2, s2 = math.cos(2.0 * w), math.sin(2.0 * w)
    c3, s3 = math.cos(3.0 * w), math.sin(3.0 * w)
    c4, s4 = math.cos(4.0 * w), math.sin(4.0 * w)
    r1, i1 = 1.0, 0.0
    r2, i2 = 1.0, 0.0
    r3, i3 = 1.0, 0.0
    r4, i4 = 1.0, 0.0
    d_body = math.exp(-1.0 / (max(seconds * 1.4, 0.35) * RATE))
    d_bright = math.exp(-1.0 / (0.11 * RATE))
    eb, eh = 1.0, 1.0
    rise = max(1, int(0.007 * RATE))
    fade = max(1, int(0.05 * RATE))
    for i in range(total):
        v = (0.76 * i1 + 0.34 * i2 * (0.45 + 0.55 * eh) + 0.16 * i3 * eh + 0.07 * i4 * eh) * eb
        if i < rise:
            v *= i / rise
        elif i >= total - fade:
            v *= (total - i) / fade
        out[i] = v
        r1, i1 = r1 * c1 - i1 * s1, r1 * s1 + i1 * c1
        r2, i2 = r2 * c2 - i2 * s2, r2 * s2 + i2 * c2
        r3, i3 = r3 * c3 - i3 * s3, r3 * s3 + i3 * c3
        r4, i4 = r4 * c4 - i4 * s4, r4 * s4 + i4 * c4
        eb *= d_body
        eh *= d_bright
    return biquad_filter(out, "lp", min(1100.0, freq * 6.5 + 260.0), 0.72)


def strings(freq, seconds, attack=0.18, release=0.32):
    """Lush warm string ensemble (3 detuned bowed voices through a silky low-pass)."""
    total = int((seconds + release) * RATE)
    out = [0.0] * total
    rise = max(1, int(attack * RATE))
    fall = max(1, int(release * RATE))
    detunes = (-0.0024, 0.0, 0.0026)
    vib_w = TWO_PI * 5.1 / RATE
    for idx, dt in enumerate(detunes):
        f = freq * (1.0 + dt)
        step = TWO_PI * f / RATE
        phase = idx * 1.3
        for i in range(total):
            vib = 0.0028 * math.sin(vib_w * i + idx) * min(1.0, i / (0.35 * RATE))
            phase += step * (1.0 + vib)
            s = (
                0.55 * math.sin(phase)
                + 0.27 * math.sin(2.0 * phase)
                + 0.13 * math.sin(3.0 * phase)
                + 0.06 * math.sin(4.0 * phase)
                + 0.03 * math.sin(5.0 * phase)
            )
            out[i] += s * 0.34
    for i in range(total):
        env = 1.0
        if i < rise:
            t = i / rise
            env = t * t * (3.0 - 2.0 * t)
        elif i >= total - fall:
            t = (total - i) / fall
            env = t * t * (3.0 - 2.0 * t)
        out[i] *= env
    return biquad_filter(out, "lp", min(3200.0, freq * 4.5 + 900.0), 0.68)


def cello(freq, seconds):
    """Expressive solo cello / low bowed lead."""
    return strings(freq, seconds, attack=0.09, release=0.22)


def spiccato(freq, seconds):
    """Energetic short bowed string hit for battle grooves (replaces 8-bit arps)."""
    total = int(max(seconds + 0.06, 0.16) * RATE)
    out = [0.0] * total
    step = TWO_PI * freq / RATE
    phase = 0.0
    rise = max(1, int(0.008 * RATE))
    damp = math.exp(-1.0 / (max(seconds * 0.72, 0.08) * RATE))
    lvl = 1.0
    for i in range(total):
        phase += step
        s = (
            0.52 * math.sin(phase)
            + 0.28 * math.sin(2.0 * phase)
            + 0.16 * math.sin(3.0 * phase)
            + 0.09 * math.sin(4.0 * phase)
            + 0.04 * math.sin(5.0 * phase)
        )
        v = s * lvl
        if i < rise:
            v *= i / rise
        out[i] = v
        lvl *= damp
    return biquad_filter(out, "lp", min(3000.0, freq * 5.0 + 700.0), 0.8)


def flute(freq, seconds):
    """Airy wooden flute with soft breath transient and gentle natural vibrato."""
    total = int((seconds + 0.14) * RATE)
    out = [0.0] * total
    rise = max(1, int(0.055 * RATE))
    fall = max(1, int(0.14 * RATE))
    step = TWO_PI * freq / RATE
    vib_w = TWO_PI * 5.0 / RATE
    phase = 0.0
    for i in range(total):
        vib = 0.0042 * math.sin(vib_w * i) * min(1.0, i / (0.28 * RATE))
        phase += step * (1.0 + vib)
        env = 1.0
        if i < rise:
            env = math.sin((i / rise) * math.pi * 0.5)
        elif i >= total - fall:
            env = math.sin(((total - i) / fall) * math.pi * 0.5)
        out[i] = env * (0.78 * math.sin(phase) + 0.16 * math.sin(2.0 * phase) + 0.04 * math.sin(3.0 * phase))
    # Subtle breath puff on note onset.
    breath = biquad_filter(env_noise(min(0.18, seconds * 0.5), 0.045, 0.8, 0.0, 0.012), "bp", min(3600.0, freq * 2.0), 2.5)
    return mix((out, 1.0, 0.0), (breath, 0.09, 0.0))


def horn(freq, seconds):
    """Warm orchestral French horn / heroic brass lead with progressive harmonic bloom."""
    total = int((seconds + 0.16) * RATE)
    out = [0.0] * total
    rise = max(1, int(0.032 * RATE))
    fall = max(1, int(0.15 * RATE))
    step = TWO_PI * freq / RATE
    vib_w = TWO_PI * 4.8 / RATE
    phase = 0.0
    for i in range(total):
        t = i / RATE
        bloom = 1.0 - math.exp(-t * 14.0)
        vib = 0.0025 * math.sin(vib_w * i) * min(1.0, t / 0.35)
        phase += step * (1.0 + vib)
        env = 1.0
        if i < rise:
            env = i / rise
        elif i >= total - fall:
            env = (total - i) / fall
        s = (
            0.50 * math.sin(phase)
            + 0.32 * math.sin(2.0 * phase) * (0.5 + 0.5 * bloom)
            + 0.20 * math.sin(3.0 * phase) * bloom
            + 0.12 * math.sin(4.0 * phase) * bloom
            + 0.06 * math.sin(5.0 * phase) * bloom
            + 0.03 * math.sin(6.0 * phase) * bloom
        )
        out[i] = s * env
    return biquad_filter(out, "lp", min(2800.0, freq * 5.2 + 650.0), 0.78)


# --- Organic percussion ---

def kick_soft():
    return mix(
        (sweep(135.0, 48.0, 0.28, 0.11, 32.0, 0.003), 0.95, 0.0),
        (biquad_filter(env_noise(0.02, 0.005, 0.5), "lp", 700.0), 0.22, 0.0),
    )


def kick_punch():
    return mix(
        (sweep(165.0, 44.0, 0.34, 0.12, 38.0, 0.002), 1.0, 0.0),
        (biquad_filter(env_noise(0.018, 0.004, 0.7), "bp", 1600.0, 1.2), 0.28, 0.0),
    )


def snare_acoustic():
    wires = biquad_filter(env_noise(0.18, 0.052, 0.95, 0.0, 0.001), "bp", 2400.0, 0.75)
    body = sweep(255.0, 155.0, 0.13, 0.04, 34.0, 0.001)
    return mix((wires, 0.75, 0.0), (body, 0.65, 0.0))


def brush():
    return biquad_filter(env_noise(0.14, 0.048, 0.95, 0.0, 0.014), "bp", 3400.0, 0.85)


def hat_closed():
    metal = partials(4200.0, 0.055, [(1.0, 0.35, 0.014), (1.34, 0.3, 0.012), (1.71, 0.25, 0.011), (2.18, 0.2, 0.009)], 0.001, 0.01)
    air = biquad_filter(env_noise(0.055, 0.013, 1.0, 0.0, 0.001), "hp", 6200.0, 0.7)
    return mix((metal, 0.45, 0.0), (air, 0.55, 0.0))


def shaker_soft():
    return biquad_filter(env_noise(0.075, 0.02, 0.95, 0.0, 0.009), "bp", 4800.0, 1.2)


def rim_wood(freq=980.0):
    return mix(
        (sweep(freq * 1.35, freq, 0.09, 0.02, 160.0, 0.001), 0.85, 0.0),
        (biquad_filter(env_noise(0.016, 0.004, 0.6), "bp", freq * 1.6, 1.8), 0.3, 0.0),
    )


def taiko(freq=72.0):
    return mix(
        (sweep(freq * 1.9, freq, 0.52, 0.19, 20.0, 0.004), 1.0, 0.0),
        (biquad_filter(env_noise(0.06, 0.016, 0.6), "lp", 900.0), 0.45, 0.0),
    )


def clock_anvil():
    return partials(740.0, 0.28, [(1.0, 0.42, 0.07), (1.52, 0.32, 0.08), (2.68, 0.22, 0.05), (4.12, 0.12, 0.03)], 0.001, 0.04)


# --- Stereo Song Engine with Schroeder-style warm stereo reverb ---

class Song:
    def __init__(self, bpm, beats):
        self.beat = 60.0 / bpm
        self.size = int(beats * self.beat * RATE)
        self.dry_l = [0.0] * self.size
        self.dry_r = [0.0] * self.size
        self.wet_l = [0.0] * self.size
        self.wet_r = [0.0] * self.size
        self.cache = {}

    def put(self, key, make, beat, gain, echo=0.0, pan=0.0):
        """Place a cached mono sound into stereo dry/wet buffers. pan in [-1, 1]."""
        if key not in self.cache:
            self.cache[key] = make()
        samples = self.cache[key]
        at = int(beat * self.beat * RATE)
        size = self.size
        # Equal-power panning.
        ang = (max(-1.0, min(1.0, pan)) + 1.0) * (math.pi * 0.25)
        gl = gain * math.cos(ang)
        gr = gain * math.sin(ang)
        dl, dr = self.dry_l, self.dry_r
        wl, wr = self.wet_l, self.wet_r
        if echo > 0.0:
            el, er = gl * echo, gr * echo
            for i, v in enumerate(samples):
                k = (at + i) % size
                dl[k] += v * gl
                dr[k] += v * gr
                wl[k] += v * el
                wr[k] += v * er
        else:
            for i, v in enumerate(samples):
                k = (at + i) % size
                dl[k] += v * gl
                dr[k] += v * gr

    def note(self, voice, note, beat, length, gain, echo=0.0, pan=0.0):
        seconds = length * self.beat
        self.put((voice.__name__, note, round(seconds, 3)), lambda: voice(hz(note), seconds), beat, gain, echo, pan)

    def line(self, voice, bars, meter, gain, echo=0.0, shift=0, start=0.0, pan=0.0):
        for n, bar in enumerate(bars):
            beat = start + n * meter
            for token in bar.split():
                name, length = token.split(":")
                dur = float(length)
                if name != "r":
                    self.note(voice, midi(name) + shift, beat, dur, gain * rng.uniform(0.92, 1.05), echo, pan)
                beat += dur
            assert abs(beat - start - (n + 1) * meter) < 1e-6, "bar %d has %.2f beats" % (n + 1, beat - start - n * meter)

    def hits(self, name, make, pattern, step, bars, meter, gain, echo=0.0, pan=0.0):
        for bar in range(bars):
            for i, c in enumerate(pattern[bar % len(pattern)]):
                if c != ".":
                    self.put(name, make, bar * meter + i * step, gain * (1.0 if c == "x" else 0.48), echo, pan)

    def _reverb_channel(self, wet, taps):
        """Circular multi-tap reverb smoothed with a warm low-pass filter so loops stay seamless."""
        size = self.size
        acc = [0.0] * size
        for seconds, g in taps:
            d = int(seconds * RATE)
            for i in range(size):
                acc[i] += wet[i - d] * g
        return biquad_filter(acc, "lp", 3400.0, 0.7)

    def finish(self):
        # Decorrelated stereo reflections give wide, natural acoustic space without metallic ring.
        taps_l = ((0.037, 0.34), (0.089, 0.30), (0.163, 0.25), (0.271, 0.20), (0.419, 0.14), (0.617, 0.09), (0.887, 0.05))
        taps_r = ((0.043, 0.34), (0.101, 0.30), (0.179, 0.25), (0.293, 0.20), (0.449, 0.14), (0.653, 0.09), (0.929, 0.05))
        rev_l = self._reverb_channel(self.wet_l, taps_l)
        rev_r = self._reverb_channel(self.wet_r, taps_r)
        # Subtle cross-bleed between L and R reverb tails for natural room cohesion.
        out_l = [self.dry_l[i] + rev_l[i] * 0.82 + rev_r[i] * 0.18 for i in range(self.size)]
        out_r = [self.dry_r[i] + rev_r[i] * 0.82 + rev_l[i] * 0.18 for i in range(self.size)]
        return out_l, out_r


def strum(song, voice, chord, beat, length, gain, echo=0.0, spread=0.028, pan=0.0):
    notes = chord.split()
    for i, note in enumerate(notes):
        song.note(voice, note, beat + i * spread, length, gain, echo, pan)


# --- Music Themes ---

TENDER = [
    "F#5:1.5 A5:.5 E5:1", "D5:2 B4:1", "B4:1 D5:.5 E5:.5 G5:1", "E5:3",
    "A5:1.5 F#5:.5 D5:1", "B4:1 D5:1 B5:1", "G5:1.5 E5:.5 F#5:1", "E5:2 C#5:1",
    "D5:1 F#5:1 B5:1", "A5:1.5 F#5:.5 C#5:1", "B4:1 D5:1 G5:1", "F#5:1 E5:2",
]
TENDER_CHORDS = [
    "D3 A3 E4", "B2 F#3 D4", "G2 D3 B3", "A2 E3 C#4",
    "F#2 D3 A3", "G2 D3 B3", "E2 B2 G3", "A2 E3 C#4",
    "B2 F#3 D4", "F#2 C#3 A3", "G2 D3 B3", "A2 E3 D4",
]


def title():
    """Intimate clockwork waltz: acoustic guitar, celesta, flute and warm strings."""
    s = Song(78, 36)
    s.line(celesta, TENDER, 3, 0.25, 0.65, pan=0.22)
    s.line(flute, TENDER, 3, 0.20, 0.55, pan=-0.12)
    for bar, chord in enumerate(TENDER_CHORDS):
        low, mid, top = chord.split()
        for i, n in enumerate((low, mid, top, mid)):
            s.note(guitar, n, bar * 3 + (0.0, 1.0, 1.5, 2.5)[i], 2.1, 0.28, 0.42, pan=-0.35)
        s.note(warm_bass, midi(low), bar * 3, 2.6, 0.24, 0.15, pan=0.0)
        for idx, n in enumerate((mid, top)):
            s.note(strings, n, bar * 3, 2.9, 0.12, 0.5, pan=-0.45 if idx == 0 else 0.45)
    s.hits("tick", lambda: rim_wood(1480), ["x....."], 0.5, 12, 3, 0.045, 0.25, pan=0.35)
    s.hits("tock", lambda: rim_wood(1120), ["...o.."], 0.5, 12, 3, 0.055, 0.25, pan=0.35)
    return s.finish()


def ending():
    """Warm coastal epilogue: expressive cello, acoustic guitar, soft strings and harbor bell."""
    s = Song(66, 36)
    s.line(cello, TENDER, 3, 0.24, 0.72, shift=-9, pan=-0.15)
    s.line(
        celesta,
        ["r:1 A5:.5 C6:.5 r:1", "r:2 F5:.5 A5:.5", "r:1 D6:1 r:1", "G5:.5 A5:.5 C6:2"] * 3,
        3, 0.15, 0.85, pan=0.3,
    )
    for bar, chord in enumerate(TENDER_CHORDS):
        low, mid, top = (midi(n) + 3 for n in chord.split())
        for i, n in enumerate((low, mid, top, top + 12, top, mid)):
            s.note(guitar, n, bar * 3 + i * 0.5, 2.1, 0.22 if i else 0.30, 0.48, pan=-0.35)
        s.note(warm_bass, low - 12 if low > 48 else low, bar * 3, 2.8, 0.22, 0.2, pan=0.0)
        for idx, n in enumerate((low, mid, top)):
            s.note(strings, n, bar * 3, 2.95, 0.12, 0.55, pan=(-0.5, 0.0, 0.5)[idx])
    s.note(chime, "F5", 0, 3.0, 0.16, 0.85, pan=0.45)
    s.note(chime, "C5", 18, 3.0, 0.13, 0.85, pan=-0.45)
    return s.finish()


def city():
    """Sunny seaside town: relaxed acoustic bossa-folk (24 bars = 60s) that breathes and never fatigues."""
    s = Song(96, 96)
    # Section A (bars 0..7): airy flute & warm Rhodes melody with generous rests.
    a_flute = [
        "D5:.5 B4:.5 r:.5 G4:.5 A4:1 B4:1", "C5:1.5 B4:.5 A4:1 r:1",
        "G4:.5 A4:.5 B4:1 r:.5 E5:.5 D5:1", "A4:2.5 r:1.5",
        "B4:.5 D5:.5 r:.5 G5:.5 F#5:1 D5:1", "E5:1.5 D5:.5 B4:1 r:1",
        "C5:.5 D5:.5 E5:1 r:.5 G5:.5 E5:1", "D5:2.5 r:1.5",
    ]
    # Section B (bars 8..15): playful marimba & Rhodes conversation.
    b_marimba = [
        "E5:1 G5:.5 E5:.5 C5:1 E5:1", "F#5:1 A5:.5 F#5:.5 D5:1.5 r:.5",
        "D5:1 F#5:.5 D5:.5 B4:1 D5:1", "E5:2 B4:1 r:1",
        "C5:.5 E5:.5 A5:1 G5:.5 E5:.5 C5:1", "E5:.5 D5:.5 C5:1 E5:1 G5:1",
        "F#5:1.5 E5:.5 D5:1 A4:1", "D5:1 B4:.5 A4:.5 G4:1 r:1",
    ]
    # Section C (bars 16..23): tranquil harbor bridge so ambient sea & town life shine through.
    c_celesta = [
        "r:1 B5:1 A5:1 G5:1", "E5:2 r:2",
        "r:1 A5:1 G5:1 F#5:1", "D5:2 r:2",
        "r:1 G5:.5 A5:.5 B5:1 D6:1", "C6:1.5 B5:.5 A5:1 r:1",
        "r:1 G5:1 F#5:1 E5:1", "D5:2 r:2",
    ]
    s.line(flute, a_flute, 4, 0.22, 0.48, start=0, pan=-0.12)
    s.line(epiano, a_flute, 4, 0.14, 0.35, shift=-12, start=0, pan=0.28)
    s.line(marimba, b_marimba, 4, 0.26, 0.38, start=32, pan=0.22)
    s.line(epiano, b_marimba, 4, 0.17, 0.35, shift=-12, start=32, pan=-0.22)
    s.line(celesta, c_celesta, 4, 0.18, 0.65, start=64, pan=0.26)
    s.line(flute, ["r:4", "G4:1 B4:1 D5:2", "r:4", "A4:1 B4:1 D5:2", "r:4", "E5:1.5 D5:.5 C5:2", "r:4", "B4:1 A4:1 G4:2"], 4, 0.16, 0.55, start=64, pan=-0.24)

    chords = [
        # A
        "G3 B3 D4 F#4", "G3 C4 E4 B4", "G3 B3 E4 F#4", "F#3 A3 D4 E4",
        "G3 B3 D4 F#4", "F#3 B3 D4 A4", "G3 C4 E4 B4", "F#3 A3 D4 E4",
        # B
        "G3 C4 E4 B4", "F#3 A3 D4 E4", "F#3 B3 D4 A4", "G3 B3 E4 F#4",
        "A3 C4 E4 G4", "G3 C4 E4 B4", "F#3 A3 D4 E4", "F#3 A3 C4 E4",
        # C (serene)
        "G3 B3 D4 F#4", "G3 C4 E4 B4", "F#3 A3 D4 E4", "F#3 B3 D4 A4",
        "G3 B3 E4 F#4", "A3 C4 E4 G4", "G3 C4 E4 B4", "F#3 A3 D4 E4",
    ]
    roots = [
        "G2", "C2", "E2", "D2", "G2", "B2", "C2", "D2",
        "C2", "D2", "B2", "E2", "A2", "C2", "D2", "D2",
        "G2", "C2", "D2", "B2", "E2", "A2", "C2", "D2",
    ]
    for bar, chord in enumerate(chords):
        root = midi(roots[bar]) + (12 if midi(roots[bar]) < 38 else 0)
        in_bridge = bar >= 16
        # Warm upright/electric bass pulse.
        bass_notes = ((0.0, root), (2.0, root + 7)) if in_bridge else ((0.0, root), (1.5, root + 7), (2.0, root), (3.5, root + 7))
        for beat, n in bass_notes:
            s.note(warm_bass, n, bar * 4 + beat, 1.4 if in_bridge else 0.9, 0.28, 0.12, pan=0.0)
        # Acoustic guitar bossa comping on left.
        notes = chord.split()
        if in_bridge:
            for i, n in enumerate((notes[0], notes[1], notes[2], notes[3], notes[2], notes[1])):
                s.note(guitar, n, bar * 4 + i * 0.5 + (0.0 if i < 4 else 0.5), 1.6, 0.19, 0.42, pan=-0.42)
        else:
            for beat, g in ((0.0, 0.18), (1.5, 0.14), (2.5, 0.15), (3.5, 0.12)):
                strum(s, guitar, " ".join(notes[:3]), bar * 4 + beat, 0.85, g, 0.35, 0.018, pan=-0.42)
        # Soft Rhodes chords on right.
        if not in_bridge:
            strum(s, epiano, chord, bar * 4 + 1.0, 1.2, 0.085, 0.35, 0.02, pan=0.38)
        # Airy string bed.
        for idx, n in enumerate(notes[:3]):
            s.note(strings, n, bar * 4, 3.9, 0.055 if not in_bridge else 0.075, 0.5, pan=(-0.5, 0.0, 0.5)[idx])

    # Gentle percussion in A and B, silent in bridge C for contrast.
    s.hits("kick", kick_soft, ["x..x....", "x..x..o."], 0.5, 16, 4, 0.24, 0.05, pan=0.0)
    s.hits("brush", brush, ["..o...x."], 0.5, 16, 4, 0.16, 0.25, pan=0.18)
    s.hits("rim", lambda: rim_wood(1020), ["..x..o.."], 0.5, 16, 4, 0.09, 0.22, pan=-0.28)
    s.hits("shaker", shaker_soft, ["oxoxoxox"], 0.5, 16, 4, 0.095, 0.18, pan=0.35)
    return s.finish()


def battle():
    """Vibrant modern battle theme: driving bass, spiccato strings, heroic horns, acoustic drums."""
    s = Song(134, 64)
    hook = [
        "A4:.5 r:.5 C5:.5 E5:1 D5:.5 C5:1", "B4:.5 C5:.5 r:.5 A4:1.5 E4:1",
        "F4:.5 A4:.5 C5:1 r:.5 F5:.5 E5:1", "D5:1.5 B4:.5 G4:1 B4:1",
        "A4:.5 r:.5 C5:.5 E5:1 G5:.5 E5:1", "G5:1.5 E5:.5 C5:1 D5:1",
        "F5:.5 E5:.5 D5:1 r:.5 A4:.5 D5:1", "E5:2 G#4:1 B4:1",
    ]
    rise = [
        "C6:1.5 A5:.5 F5:1 A5:1", "B5:1.5 G5:.5 D5:1 G5:1",
        "A5:1 E5:.5 C5:.5 r:.5 E5:.5 A5:1", "G5:.5 F5:.5 E5:1 C5:2",
        "D5:.5 F5:.5 A5:1 r:.5 D6:.5 A5:1", "C6:1 A5:.5 F5:.5 C5:1 F5:1",
        "E5:.5 F5:.5 E5:.5 D#5:.5 E5:2", "B5:1 G#5:1 E5:1 D5:1",
    ]
    s.line(horn, hook, 4, 0.24, 0.36, pan=-0.12)
    s.line(piano, hook, 4, 0.14, 0.28, start=0, pan=0.22)
    s.line(horn, rise, 4, 0.21, 0.40, shift=-12, start=32, pan=-0.18)
    s.line(flute, rise, 4, 0.17, 0.42, start=32, pan=0.20)

    roots = "A2 A2 F2 G2 A2 C3 D3 E2 F2 G2 A2 C3 D3 F2 E2 E2".split()
    drive = [0, 0, 12, 0, 0, 12, 0, 0, 7, 0, 12, 0, 0, 12, 7, 10]
    for bar, root in enumerate(roots):
        low = midi(root) - (12 if midi(root) > 43 else 0)
        for i, add in enumerate(drive):
            if i % 2 == 0 or i in (7, 15):
                s.note(warm_bass, low + add, bar * 4 + i * 0.25, 0.38 if i % 2 == 0 else 0.24, 0.38 if i % 4 == 0 else 0.28, 0.08, pan=0.0)
        third = 4 if root[0] in "FGC" or root == "E2" else 3
        chord = (12, 12 + third, 19, 24, 19, 12 + third)
        for idx, n in enumerate(chord[:3]):
            s.note(strings, midi(root) + n, bar * 4, 3.85, 0.07, 0.42, pan=(-0.55, 0.0, 0.55)[idx])
        # Spiccato string ostinato panned stereo (energetic, warm, never 8-bit).
        for i in range(8):
            note_m = midi(root) + chord[i % 6] + 12
            s.note(spiccato, note_m, bar * 4 + i * 0.5, 0.28, 0.13 if i % 2 == 0 else 0.09, 0.32, pan=-0.42 if i % 2 == 0 else 0.42)
        # Rhythmic acoustic guitar strums on off-beats.
        for beat in (1.0, 3.0):
            for k, n in enumerate(chord[:3]):
                s.note(guitar, midi(root) + n, bar * 4 + beat + k * 0.012, 0.35, 0.11, 0.22, pan=0.35)

    s.hits("kick", kick_punch, ["x...x...x...x...", "x...x...x..xx..."], 0.25, 16, 4, 0.56, 0.06, pan=0.0)
    s.hits("snare", snare_acoustic, ["....x.......x...", "....x.......x..o"], 0.25, 16, 4, 0.38, 0.22, pan=0.06)
    s.hits("hat", hat_closed, ["o.x.o.x.o.x.o.xo"], 0.25, 16, 4, 0.22, 0.16, pan=-0.26)
    s.hits("anvil", clock_anvil, ["......o.........", "..o.......x....."], 0.25, 16, 4, 0.12, 0.35, pan=0.45)
    for i in range(8):
        s.put("snare", snare_acoustic, 62.0 + i * 0.25, 0.12 + i * 0.032, 0.22, pan=0.06)
    return s.finish()


def boss():
    """Dramatic 7/8 boss theme: relentless cello ostinato, taiko drums, dark brass and bronze chimes."""
    s = Song(128, 56)
    m = 3.5
    dread = [
        "D5:1.5 Eb5:.5 r:.5 D5:1", "A4:2 C5:1.5", "Bb4:1.5 A4:.5 r:.5 F4:1", "Eb4:2 E4:1.5",
        "D5:1.5 F5:.5 r:.5 Eb5:1", "C5:2 A4:1.5", "Bb4:.5 C5:.5 Db5:1 r:.5 Bb4:1", "A4:3.5",
    ]
    high = [
        "F5:1.5 E5:1 Eb5:1", "D5:2 Ab4:1.5", "G5:1.5 F#5:1 F5:1", "E5:2 Bb4:1.5",
        "A5:1.5 Ab5:1 G5:1", "Eb5:2 D5:1.5", "Bb4:1 D5:1 Eb5:.5 F5:1", "E5:2 C#5:1.5",
    ]
    s.line(horn, dread, m, 0.26, 0.45, shift=-12, pan=-0.12)
    s.line(piano, dread, m, 0.14, 0.45, pan=0.28)
    s.line(horn, high, m, 0.22, 0.48, start=28, pan=0.14)
    s.line(chime, high, m, 0.09, 0.65, start=28, pan=-0.38)

    roots = "D2 D2 Bb1 Eb2 D2 D2 Bb1 A1 D2 D2 Eb2 E2 F2 Eb2 Bb1 A1".split()
    for bar, root in enumerate(roots):
        base = midi(root)
        for i, add in enumerate((0, 0, 12, 0, 7, 12, 6)):
            s.note(warm_bass, base + add, bar * m + i * 0.5, 0.46, 0.44 if i in (0, 4) else 0.30, 0.1, pan=0.0)
        for i, add in enumerate((12, 19, 24, 25, 24, 19, 13)):
            s.note(spiccato, base + add, bar * m + i * 0.5, 0.32, 0.15, 0.38, pan=-0.45 if i % 2 == 0 else 0.45)
        for idx, n in enumerate((12, 19, 24)):
            s.note(strings, base + n, bar * m, m - 0.1, 0.09, 0.48, pan=(-0.55, 0.0, 0.55)[idx])

    s.hits("kick", kick_punch, ["x.....o.x.....", "x.....o.x...x."], 0.25, 16, m, 0.58, 0.08, pan=0.0)
    s.hits("snare", snare_acoustic, ["....x.......x.", "....x.......xo"], 0.25, 16, m, 0.34, 0.28, pan=0.08)
    s.hits("hat", hat_closed, ["x.o.x.o.x.o.o."], 0.25, 16, m, 0.18, 0.18, pan=-0.28)
    s.hits("anvil", clock_anvil, ["x.............", "..........x..."], 0.25, 16, m, 0.18, 0.42, pan=0.45)
    s.hits("taiko", lambda: taiko(76.0), ["x......", ".....ox", "x......", "....oxx"], 0.5, 16, m, 0.48, 0.32, pan=-0.15)
    return s.finish()


def final():
    """Grand emotional climax: sweeping strings, heroic horns, piano, epic percussion and clockwork bells."""
    s = Song(122, 64)
    theme = [
        "E5:1.5 G5:.5 D5:2", "C5:2 A4:1 C5:1", "A4:1 C5:.5 D5:.5 F5:2", "D5:3 r:1",
        "G5:1.5 E5:.5 C5:2", "A4:1 C5:1 A5:2", "F5:1.5 D5:.5 E5:2", "D5:3 r:1",
        "C6:1.5 B5:.5 G5:2", "B5:1.5 G5:.5 E5:2", "A5:1 G5:.5 F5:.5 A5:2", "G5:2 C5:1 E5:1",
        "F5:1 A5:1 C6:2", "B5:1.5 A5:.5 G5:2", "Ab5:1.5 F5:.5 C5:1 Ab4:1", "B4:1 D5:1 G5:2",
    ]
    s.line(horn, theme, 4, 0.24, 0.48, pan=-0.10)
    s.line(cello, theme, 4, 0.18, 0.52, shift=-12, pan=0.22)
    s.line(celesta, theme[8:], 4, 0.16, 0.68, start=32, pan=0.35)
    s.line(flute, theme[8:], 4, 0.15, 0.52, start=32, pan=-0.28)

    chords = [
        "C3 G3 E4", "A2 E3 C4", "F2 C3 A3", "G2 D3 B3",
        "C3 G3 E4", "A2 E3 C4", "D3 A3 F4", "G2 D3 B3",
        "C3 G3 E4", "E2 B2 G3", "F2 C3 A3", "C3 G3 E4",
        "F2 C3 A3", "G2 D3 B3", "F2 C3 Ab3", "G2 D3 B3",
    ]
    for bar, chord in enumerate(chords):
        low, mid, top = (midi(n) for n in chord.split())
        deep = low - (12 if low > 43 else 0)
        for i, add in enumerate((0, 12, 0, 12, 0, 12, 7, 12)):
            s.note(warm_bass, deep + add, bar * 4 + i * 0.5, 0.48, 0.36 if i % 4 == 0 else 0.26, 0.12, pan=0.0)
        arp_notes = (low + 12, mid + 12, top, top + 12)
        for i in range(8):
            s.note(piano, arp_notes[(0, 1, 2, 3, 2, 1, 2, 3)[i]], bar * 4 + i * 0.5, 0.55, 0.14, 0.42, pan=-0.32 if i % 2 == 0 else 0.32)
        for idx, n in enumerate((low, mid, top, top + 12)):
            s.note(strings, n, bar * 4, 3.9, 0.085, 0.52, pan=(-0.6, -0.2, 0.2, 0.6)[idx])

    s.hits("kick", kick_punch, ["x...x...x...x...", "x...x...x...x.x."], 0.25, 16, 4, 0.50, 0.10, pan=0.0)
    s.hits("taiko", lambda: taiko(68.0), ["x.......", "x.....o."], 0.5, 16, 4, 0.36, 0.35, pan=-0.18)
    s.hits("snare", snare_acoustic, ["....x.......x...", "....x.......x.oo"], 0.25, 16, 4, 0.32, 0.28, pan=0.08)
    s.hits("hat", hat_closed, ["..x...x...x...x."], 0.25, 16, 4, 0.19, 0.2, pan=-0.25)
    s.note(chime, "C5", 0, 3.5, 0.22, 0.78, pan=0.4)
    s.note(chime, "G5", 32, 3.5, 0.18, 0.78, pan=-0.4)
    return s.finish()


# --- Sound Effects (44.1 kHz Mono, warm & layered) ---

def jingle(voice, notes, step, length, gain=0.5):
    return mix(*[(voice(hz(n), length), gain, i * step) for i, n in enumerate(notes.split()) if n != "r"])


def clank(freq, seconds=0.28):
    """Struck brass/steel plate with damped inharmonic partials."""
    raw = partials(
        freq, seconds,
        [(1.0, 0.48, 0.09), (1.53, 0.38, 0.07), (2.41, 0.30, 0.09), (3.77, 0.20, 0.05), (5.93, 0.10, 0.03)],
        attack=0.001, release=0.05,
    )
    return biquad_filter(raw, "lp", min(6500.0, freq * 5.0 + 1800.0), 0.75)


def servo(start, end, seconds):
    """Smooth mechanical clockwork motor changing pitch under load (no harsh aliasing)."""
    total = max(1, int(seconds * RATE))
    out = [0.0] * total
    phase = 0.0
    rise = max(1, int(0.015 * RATE))
    fall = max(1, int(0.035 * RATE))
    for i in range(total):
        t = i / total
        freq = start + (end - start) * t * t * (3.0 - 2.0 * t)
        phase += TWO_PI * freq / RATE
        v = 0.55 * math.sin(phase) + 0.28 * math.sin(2.0 * phase) + 0.12 * math.sin(3.0 * phase) + 0.05 * math.sin(5.0 * phase)
        if i < rise:
            v *= i / rise
        elif i >= total - fall:
            v *= (total - i) / fall
        out[i] = v
    return biquad_filter(out, "lp", 2600.0, 0.8)


def hiss(seconds, attack=0.012):
    """Filtered pneumatic air release."""
    return biquad_filter(env_noise(seconds, seconds * 0.32, 0.9, 0.0, attack), "bp", 2600.0, 0.85)


def sfx_bike_bell():
    """Classic brass bicycle bell: bright double ring."""
    def ping(t_len):
        return partials(
            2380.0, t_len,
            [(1.0, 0.62, 0.22), (1.008, 0.50, 0.20), (2.01, 0.24, 0.11), (2.76, 0.14, 0.06), (3.92, 0.06, 0.03)],
            attack=0.001, release=0.06,
        )
    return mix((ping(0.32), 0.72, 0.0), (ping(0.52), 0.95, 0.115))


def sfx_pigeon_coo():
    """Soft, realistic pigeon coo ('coo-roo-coo') with throat warble."""
    def syllable(f0, f1, dur, warble_hz=26.0, warble_depth=0.22):
        total = int(dur * RATE)
        out = [0.0] * total
        phase = 0.0
        for i in range(total):
            t = i / total
            freq = f0 + (f1 - f0) * math.sin(t * math.pi * 0.85)
            phase += TWO_PI * freq / RATE
            env = math.sin(t * math.pi) ** 1.3
            trill = 1.0 - warble_depth * (0.5 - 0.5 * math.cos(TWO_PI * warble_hz * (i / RATE)))
            out[i] = (0.82 * math.sin(phase) + 0.18 * math.sin(2.0 * phase)) * env * trill
        return biquad_filter(out, "bp", (f0 + f1) * 0.55, 1.4)

    return mix(
        (syllable(430.0, 510.0, 0.22, 22.0, 0.14), 0.75, 0.0),
        (syllable(470.0, 560.0, 0.30, 30.0, 0.32), 0.95, 0.24),
        (syllable(490.0, 415.0, 0.26, 20.0, 0.16), 0.80, 0.58),
    )


def sfx_pigeon_flap():
    """Flock taking off: layered organic wingbeats."""
    layers = []
    for i in range(8):
        offset = i * 0.062 + rng.uniform(0.0, 0.018)
        raw = env_noise(0.095, 0.028, 0.85, 0.0, 0.014)
        flap = biquad_filter(raw, "bp", rng.uniform(340.0, 760.0), 1.1)
        thump = sweep(190.0, 85.0, 0.06, 0.02, 25.0, 0.005)
        gain = (1.0 - i * 0.075) * rng.uniform(0.75, 1.0)
        layers.append((flap, gain * 0.85, offset))
        layers.append((thump, gain * 0.28, offset))
    return mix(*layers)


def sfx_gull():
    """Distant coastal seagull call, mellow and atmospheric."""
    def cry(f_hi, f_lo, dur):
        total = int(dur * RATE)
        out = [0.0] * total
        phase = 0.0
        for i in range(total):
            t = i / total
            # Quick rise then plaintive downward glide.
            curve = (t / 0.18) if t < 0.18 else max(0.0, 1.0 - ((t - 0.18) / 0.82) ** 1.15)
            freq = f_lo + (f_hi - f_lo) * curve
            phase += TWO_PI * freq / RATE
            env = math.sin(t * math.pi) ** 0.85
            v = 0.62 * math.sin(phase) + 0.28 * math.sin(2.0 * phase) + 0.14 * math.sin(3.0 * phase)
            out[i] = v * env
        return biquad_filter(out, "bp", 1650.0, 1.5)

    return mix((cry(2050.0, 1180.0, 0.42), 0.72, 0.0), (cry(1880.0, 1060.0, 0.52), 0.85, 0.52))


def sfx_bell_tide():
    """Deep resonant harbor bronze bell for the Tide Bell."""
    return partials(
        293.66, 3.6,
        [
            (0.5, 0.35, 3.1), (1.0, 0.68, 2.5), (1.19, 0.26, 1.6),
            (2.0, 0.34, 1.4), (2.42, 0.22, 0.9), (3.01, 0.14, 0.6), (4.18, 0.08, 0.35),
        ],
        attack=0.004, release=0.4,
    )


def sfx_crowd_cheer():
    """Warm small-crowd cheer & applause around a street duel ring."""
    total = int(1.65 * RATE)
    # Warm vocal swell (band-passed pink noise shaped like distant voices).
    pn = pink_noise(total)
    voices = biquad_filter(pn, "bp", 680.0, 0.9)
    for i in range(total):
        t = i / total
        env = math.sin(t * math.pi) ** 1.4
        voices[i] *= env * 0.65
    # Scattered natural claps.
    layers = [(voices, 0.8, 0.0)]
    for _ in range(28):
        off = rng.uniform(0.04, 1.25)
        clap = biquad_filter(env_noise(0.045, 0.011, 0.9, 0.0, 0.002), "bp", rng.uniform(950.0, 2100.0), 1.3)
        layers.append((clap, rng.uniform(0.18, 0.45), off))
    return mix(*layers)


EFFECTS = {
    "move": lambda: mix((rim_wood(1350.0), 0.32, 0.0), (celesta(hz("D6"), 0.05)[:2400], 0.12, 0.0)),
    "accept": lambda: mix((rim_wood(980.0), 0.28, 0.0), (marimba(hz("E5"), 0.14), 0.45, 0.015), (celesta(hz("B5"), 0.28), 0.42, 0.065)),
    "cancel": lambda: mix((rim_wood(720.0), 0.32, 0.0), (marimba(hz("D5"), 0.12), 0.4, 0.015), (marimba(hz("A4"), 0.18), 0.42, 0.075)),
    "buy": lambda: mix((chime(hz("G6"), 0.42), 0.36, 0.0), (chime(hz("C7"), 0.55), 0.38, 0.075), (clank(3200.0, 0.08), 0.22, 0.02)),
    "equip": lambda: mix((servo(220.0, 440.0, 0.16), 0.38, 0.0), (clank(540.0, 0.25), 0.72, 0.14), (hiss(0.16), 0.30, 0.16), (clank(1280.0, 0.12), 0.36, 0.21)),
    "repair": lambda: mix((servo(480.0, 740.0, 0.20), 0.32, 0.0), (servo(520.0, 790.0, 0.20), 0.32, 0.24), (hiss(0.28), 0.24, 0.12), (chime(hz("A5"), 0.45), 0.42, 0.46)),
    "hit": lambda: mix((sweep(240.0, 62.0, 0.24, 0.075, 28.0), 0.95, 0.0), (biquad_filter(env_noise(0.11, 0.028, 0.75), "bp", 1200.0, 0.9), 0.72, 0.0), (clank(460.0, 0.22), 0.58, 0.005)),
    "heavy_hit": lambda: mix((taiko(58.0), 1.0, 0.0), (biquad_filter(env_noise(0.24, 0.06, 0.65), "lp", 1800.0), 0.85, 0.0), (clank(245.0, 0.48), 0.78, 0.0), (hiss(0.32), 0.35, 0.08), (clank(880.0, 0.22), 0.28, 0.04)),
    "miss": lambda: mix((biquad_filter(env_noise(0.24, 0.08, 0.8, 0.0, 0.055), "bp", 950.0, 1.0), 0.85, 0.0), (servo(340.0, 560.0, 0.18), 0.14, 0.03)),
    "break": lambda: mix(
        (taiko(65.0), 0.85, 0.0),
        (biquad_filter(env_noise(0.28, 0.07, 0.85), "lp", 2600.0), 0.8, 0.0),
        (clank(310.0, 0.48), 0.72, 0.0),
        *[(clank(rng.uniform(720.0, 2200.0), 0.16), 0.42 * (1.0 - i * 0.08), 0.07 + i * 0.058) for i in range(8)],
        (hiss(0.45), 0.28, 0.14),
    ),
    "wind": lambda: mix(*[(clank(640.0 + i * 78.0, 0.075), 0.48, i * 0.082) for i in range(7)], (servo(130.0, 330.0, 0.58), 0.28, 0.0), (hiss(0.18), 0.22, 0.56)),
    "guard": lambda: mix((horn(hz("A3"), 0.38), 0.42, 0.0), (horn(hz("E4"), 0.38), 0.34, 0.025), (clank(680.0, 0.30), 0.52, 0.0), (sweep(150.0, 260.0, 0.32, 0.12, 8.0), 0.25, 0.0)),
    "skill": lambda: mix((servo(180.0, 780.0, 0.36), 0.28, 0.0), (jingle(celesta, "B4 F#5 A5 E6", 0.06, 0.55, 0.52), 1.0, 0.05), (hiss(0.38, 0.12), 0.22, 0.0)),
    "slash": lambda: mix((biquad_filter(env_noise(0.22, 0.055, 0.95, 0.0, 0.025), "bp", 2200.0, 1.1), 0.95, 0.0), (sweep(1450.0, 520.0, 0.16, 0.045, 22.0), 0.32, 0.015), (clank(1650.0, 0.14), 0.26, 0.05)),
    "shot": lambda: mix((taiko(92.0), 0.72, 0.0), (biquad_filter(env_noise(0.15, 0.035, 0.8), "lp", 2400.0), 0.85, 0.0), (sweep(760.0, 110.0, 0.19, 0.055, 28.0), 0.68, 0.0), (clank(1320.0, 0.09), 0.24, 0.05)),
    "spark": lambda: mix(*[(biquad_filter(env_noise(0.03, 0.008, 0.95), "bp", rng.uniform(1800.0, 4800.0), 1.6), rng.uniform(0.38, 0.82), rng.uniform(0.0, 0.24)) for _ in range(11)], (servo(120.0, 165.0, 0.26), 0.24, 0.0)),
    "victory": lambda: mix(
        (jingle(horn, "G4 B4 D5 r A5 F#5 G5", 0.13, 0.34, 0.38), 1.0, 0.0),
        (jingle(celesta, "r r r r D6 A5 B5", 0.13, 1.35, 0.42), 0.75, 0.0),
        (kick_punch(), 0.65, 0.52),
        (snare_acoustic(), 0.35, 0.78),
        (jingle(strings, "G3 B3 D4", 0.0, 1.25, 0.18), 1.0, 0.68),
    ),
    "defeat": lambda: mix(
        (jingle(epiano, "E5 C5 A4 F4 E4", 0.21, 0.85, 0.48), 1.0, 0.0),
        (jingle(cello, "A3 G3 F3 E3", 0.24, 0.9, 0.24), 0.85, 0.15),
        (jingle(strings, "A3 C4 E4", 0.0, 1.25, 0.16), 1.0, 0.72),
    ),
    "level_up": lambda: mix(
        (jingle(marimba, "D5 A5 E5 B5 F#6", 0.085, 0.45, 0.45), 1.0, 0.0),
        (jingle(celesta, "D5 A5 E5 B5 F#6", 0.085, 1.15, 0.45), 0.85, 0.0),
        (jingle(strings, "D4 F#4 A4", 0.0, 0.95, 0.15), 0.8, 0.32),
    ),
    "step": lambda: mix((biquad_filter(env_noise(0.055, 0.014, 0.55), "lp", 680.0), 0.85, 0.0), (rim_wood(210.0), 0.22, 0.0)),
    "talk": lambda: mix((marimba(hz("C5"), 0.08), 0.36, 0.0), (celesta(hz("G5"), 0.07)[:2600], 0.24, 0.025)),
    # Environmental one-shots
    "bike_bell": sfx_bike_bell,
    "pigeon_coo": sfx_pigeon_coo,
    "pigeon_flap": sfx_pigeon_flap,
    "gull": sfx_gull,
    "bell_tide": sfx_bell_tide,
    "crowd_cheer": sfx_crowd_cheer,
}


# --- Seamless Environmental Ambience Loops (44.1 kHz Mono for 3D spatialization) ---

def amb_sea():
    """Gentle seaside waves washing against the quay + soft ocean breeze (11s seamless loop)."""
    dur = 12.0
    total = int(dur * RATE)
    base_pink = pink_noise(total)
    # Deep rolling ocean swell.
    swell = biquad_filter(base_pink, "lp", 260.0, 0.65)
    # Breaking foam layer (brighter pink noise modulated by slow wave crests).
    foam_src = biquad_filter(pink_noise(total), "bp", 920.0, 0.55)
    spray_src = biquad_filter(white_noise(total), "bp", 2400.0, 0.7)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        # Two overlapping natural wave periods (~5.6s and ~3.8s) with asymmetrical surf crest.
        w1 = (0.5 - 0.5 * math.cos(TWO_PI * t / 5.6)) ** 2.2
        w2 = (0.5 - 0.5 * math.cos(TWO_PI * (t + 2.1) / 3.8)) ** 2.6
        surf = 0.22 + 0.58 * w1 + 0.36 * w2
        out[i] = swell[i] * (0.75 + 0.35 * surf) + foam_src[i] * surf * 0.68 + spray_src[i] * (w1 * w1) * 0.14
    return wrap_loop(biquad_filter(out, "lp", 3600.0, 0.7), 1.2)


def amb_canal():
    """Calm canal water: gentle isolated stone/hull laps with minimal background hiss (8s seamless loop)."""
    dur = 9.0
    total = int(dur * RATE)
    # Very quiet, soft low water bed (no surf modulation).
    bed = biquad_filter(pink_noise(total), "bp", 310.0, 1.2)
    out = [v * 0.14 for v in bed]
    layers = [(out, 1.0, 0.0)]
    # Distinct gentle liquid laps and soft boat-hull drips.
    for k in range(18):
        at = (k + rng.uniform(0.1, 0.85)) * (dur / 18.0)
        if at > dur - 0.35:
            continue
        f_lap = rng.uniform(380.0, 920.0)
        lap = biquad_filter(env_noise(0.16, 0.042, 0.8, 0.0, 0.022), "bp", f_lap, 2.8)
        layers.append((lap, rng.uniform(0.28, 0.55), at))
        if k % 3 == 0:
            # Tiny resonant water drop / ripple.
            drop = sweep(f_lap * 0.75, f_lap * 1.45, 0.055, 0.018, 35.0, 0.004)
            layers.append((drop, rng.uniform(0.14, 0.28), at + 0.04))
    return wrap_loop(mix(*layers), 1.0)


def amb_park():
    """Soft breeze through park foliage with occasional gentle songbirds (10s seamless loop)."""
    dur = 11.0
    total = int(dur * RATE)
    leaves = biquad_filter(pink_noise(total), "bp", 680.0, 0.65)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        breeze = 0.55 + 0.45 * math.sin(TWO_PI * t / 5.5) * math.sin(TWO_PI * t / 3.3 + 0.7)
        out[i] = leaves[i] * breeze * 0.42
    layers = [(out, 1.0, 0.0)]

    def chirp(f0, f1, d):
        n = int(d * RATE)
        buf = [0.0] * n
        ph = 0.0
        for i in range(n):
            u = i / n
            f = f0 + (f1 - f0) * math.sin(u * math.pi)
            ph += TWO_PI * f / RATE
            buf[i] = math.sin(ph) * (math.sin(u * math.pi) ** 1.2)
        return buf

    # A few soft, well-spaced park songbirds.
    for at, f0, f1 in ((1.2, 2600.0, 3450.0), (1.42, 2800.0, 3600.0), (4.8, 3100.0, 2450.0), (5.05, 2900.0, 3550.0), (8.2, 2400.0, 3150.0)):
        layers.append((chirp(f0, f1, 0.12), 0.14, at))
    return wrap_loop(mix(*layers), 1.0)


def amb_plaza():
    """Natural human conversation murmur ('walla') for plazas and busy areas — zero ocean-like noise (11s loop)."""
    dur = 12.0
    total = int(dur * RATE)
    out = [0.0] * total
    # Vowel formant pairs (F1, F2) in Hz for warm natural speech cadence.
    vowels = (
        (680.0, 1180.0),  # a
        (500.0, 1750.0),  # e
        (340.0, 2100.0),  # i
        (480.0, 920.0),   # o
        (330.0, 780.0),   # u
    )
    # 16 overlapping background speakers (mix of low/mid/high voices) speaking short natural phrases.
    for spk in range(16):
        female = (spk % 2 == 1)
        base_f0 = rng.uniform(185.0, 245.0) if female else rng.uniform(108.0, 148.0)
        spk_gain = rng.uniform(0.14, 0.28)
        t_cur = rng.uniform(0.0, 1.8)
        while t_cur < dur - 0.9:
            syllables = rng.randint(3, 8)
            phrase_tilt = rng.uniform(-0.08, 0.06)
            for s_idx in range(syllables):
                s_dur = rng.uniform(0.095, 0.19)
                if t_cur + s_dur >= dur - 0.15:
                    break
                n_s = int(s_dur * RATE)
                # Natural pitch inflection across the phrase and within each syllable.
                f_start = base_f0 * (1.0 + phrase_tilt * (s_idx / max(1, syllables)) + rng.uniform(-0.06, 0.07))
                f_end = f_start * rng.uniform(0.92, 1.08)
                f1, f2 = vowels[rng.randrange(len(vowels))]
                if female:
                    f1 *= 1.12
                    f2 *= 1.14
                # Glottal-like warm harmonic source.
                src = [0.0] * n_s
                ph = 0.0
                for i in range(n_s):
                    u = i / n_s
                    f = f_start + (f_end - f_start) * u
                    ph += TWO_PI * f / RATE
                    env = (math.sin(u * math.pi) ** 1.15)
                    # Warm glottal pulse harmonics (1..5).
                    v = (
                        0.55 * math.sin(ph)
                        + 0.34 * math.sin(2.0 * ph)
                        + 0.22 * math.sin(3.0 * ph)
                        + 0.13 * math.sin(4.0 * ph)
                        + 0.07 * math.sin(5.0 * ph)
                    )
                    src[i] = v * env
                # Dual vowel-formant resonances make it unmistakably human chatter.
                b1 = biquad_filter(src, "bp", f1, 4.2)
                b2 = biquad_filter(src, "bp", f2, 5.0)
                at = int(t_cur * RATE)
                g_syl = spk_gain * rng.uniform(0.75, 1.15)
                for i in range(n_s):
                    out[at + i] += (b1[i] * 0.72 + b2[i] * 0.42) * g_syl
                t_cur += s_dur + rng.uniform(0.025, 0.09)
            # Natural pause between phrases so the chatter breathes.
            t_cur += rng.uniform(0.65, 2.2)
    # Soft open-air distance EQ (removes harshness and low rumble, keeping warm voice presence).
    warm = biquad_filter(biquad_filter(out, "hp", 180.0, 0.7), "lp", 2300.0, 0.75)
    return wrap_loop(warm, 1.2)


def amb_shrine():
    """High-plateau breeze and delicate distant wind chimes (10s seamless loop)."""
    dur = 11.0
    total = int(dur * RATE)
    wind = biquad_filter(pink_noise(total), "bp", 360.0, 1.2)
    air = biquad_filter(pink_noise(total), "bp", 980.0, 0.9)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        gust = 0.52 + 0.48 * (0.5 + 0.5 * math.sin(TWO_PI * t / 5.5))
        out[i] = wind[i] * gust * 0.55 + air[i] * gust * 0.18
    layers = [(out, 1.0, 0.0)]
    # Gentle furin (wind chime) notes.
    for at, note in ((2.1, "E6"), (2.45, "B6"), (6.8, "F#6"), (7.2, "A6")):
        layers.append((celesta(hz(note), 1.4), 0.15, at))
    return wrap_loop(mix(*layers), 1.0)


def amb_bike_roll():
    """Smooth bicycle tire hum and soft freewheel chain ticks (2.4s seamless loop)."""
    dur = 2.8
    total = int(dur * RATE)
    tire = biquad_filter(pink_noise(total), "bp", 340.0, 0.9)
    out = [v * 0.38 for v in tire]
    layers = [(out, 1.0, 0.0)]
    # Subtle freewheel ticks.
    step = 0.095
    t = 0.02
    while t < dur - 0.1:
        tick = biquad_filter(env_noise(0.012, 0.003, 0.9), "bp", 2600.0, 2.2)
        layers.append((tick, 0.20, t))
        t += step
    return wrap_loop(mix(*layers), 0.4)


def amb_train():
    """Elevated monorail: viaduct rumble, electric traction hum, rushing air and rail joints (3.2s seamless loop)."""
    dur = 3.6
    total = int(dur * RATE)
    rumble = biquad_filter(pink_noise(total), "bp", 160.0, 0.75)
    rush = biquad_filter(pink_noise(total), "bp", 680.0, 0.85)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        # Electric traction motor hum with clear mid-range harmonics + gentle viaduct resonance.
        hum = (
            0.34 * math.sin(TWO_PI * 138.0 * t)
            + 0.28 * math.sin(TWO_PI * 276.0 * t)
            + 0.16 * math.sin(TWO_PI * 414.0 * t)
            + 0.08 * math.sin(TWO_PI * 552.0 * t)
            + 0.05 * math.sin(TWO_PI * 828.0 * t)
        )
        out[i] = rumble[i] * 0.65 + rush[i] * 0.42 + hum * 0.34
    layers = [(out, 1.0, 0.0)]
    # Crisp rhythmic double-clack of bogies crossing concrete beam joints.
    for beat in (0.18, 0.36, 1.08, 1.26, 1.98, 2.16, 2.88, 3.06):
        thud = sweep(240.0, 88.0, 0.08, 0.025, 28.0, 0.002)
        clack = biquad_filter(env_noise(0.055, 0.015, 0.85), "bp", 920.0, 1.3)
        layers.append((thud, 0.55, beat))
        layers.append((clack, 0.65, beat))
    return wrap_loop(mix(*layers), 0.4)


def amb_gondola():
    """Soft mechanical pulley & taut cable hum of the cable car (3.0s seamless loop)."""
    dur = 3.4
    total = int(dur * RATE)
    cable = biquad_filter(pink_noise(total), "bp", 310.0, 2.6)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        whir = 0.7 + 0.3 * math.sin(TWO_PI * 3.1 * t)
        tone = 0.26 * math.sin(TWO_PI * 185.0 * t) + 0.14 * math.sin(TWO_PI * 370.0 * t)
        out[i] = cable[i] * whir * 0.25 + tone * 0.32
    return wrap_loop(out, 0.4)


def amb_sweeper():
    """Gentle electric brush hum of the street-sweeping robot (2.0s seamless loop)."""
    dur = 2.4
    total = int(dur * RATE)
    brush_s = biquad_filter(pink_noise(total), "bp", 1250.0, 2.2)
    out = [0.0] * total
    for i in range(total):
        t = i / RATE
        swish = 0.72 + 0.28 * math.sin(TWO_PI * 5.2 * t)
        motor = 0.26 * math.sin(TWO_PI * 165.0 * t) + 0.12 * math.sin(TWO_PI * 330.0 * t)
        out[i] = brush_s[i] * swish * 0.22 + motor * 0.34
    return wrap_loop(out, 0.4)


AMBIENCES = {
    "sea": amb_sea,
    "canal": amb_canal,
    "park": amb_park,
    "plaza": amb_plaza,
    "shrine": amb_shrine,
    "bike_roll": amb_bike_roll,
    "train": amb_train,
    "gondola": amb_gondola,
    "sweeper": amb_sweeper,
}

THEMES = {"title": title, "city": city, "battle": battle, "boss": boss, "final": final, "ending": ending}
LOUD = {
    "move": 0.28, "step": 0.28, "talk": 0.28, "miss": 0.52, "accept": 0.52, "cancel": 0.48,
    "bike_bell": 0.65, "pigeon_coo": 0.55, "pigeon_flap": 0.68, "gull": 0.55,
    "bell_tide": 0.82, "crowd_cheer": 0.68,
}


# --- Mastering & WAV writing ---

def soften(samples, drive=1.35):
    top = max((abs(v) for v in samples), default=1.0) or 1.0
    inv = drive / top
    return [math.tanh(v * inv) for v in samples]


def close_loop(samples, span=220):
    """Bends the last 5 ms toward the first sample so loop wrap never clicks."""
    gap = samples[0] - samples[-1]
    for i in range(span):
        samples[i - span] += gap * (0.5 - 0.5 * math.cos(math.pi * (i + 1) / span))
    return samples


def save_mono(name, samples, peak):
    top = max((abs(v) for v in samples), default=1.0) or 1.0
    scale = peak * 32767.0 / top
    data = array.array("h", (int(max(-32767, min(32767, v * scale))) for v in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())
    rms = math.sqrt(sum(v * v for v in samples) / len(samples)) / top * peak
    print("%-18s mono   %5.2fs rms %.3f seam %.4f" % (name, len(samples) / RATE, rms, abs(samples[0] - samples[-1]) / top))


def save_stereo(name, left, right, peak):
    top = max(max((abs(v) for v in left), default=1.0), max((abs(v) for v in right), default=1.0)) or 1.0
    scale = peak * 32767.0 / top
    interleaved = array.array("h")
    for l_val, r_val in zip(left, right):
        interleaved.append(int(max(-32767, min(32767, l_val * scale))))
        interleaved.append(int(max(-32767, min(32767, r_val * scale))))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(interleaved.tobytes())
    rms = math.sqrt(sum(v * v for v in left) / len(left)) / top * peak
    seam = max(abs(left[0] - left[-1]), abs(right[0] - right[-1])) / top
    print("%-18s stereo %5.2fs rms %.3f seam %.4f" % (name, len(left) / RATE, rms, seam))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:]
    for name, make in EFFECTS.items():
        if not wanted or name in wanted or ("sfx_" + name) in wanted:
            samples = make()
            fade = min(440, len(samples))
            for i in range(fade):
                samples[-1 - i] *= i / fade
            save_mono("sfx_" + name, samples, LOUD.get(name, 0.76))
    for name, make in AMBIENCES.items():
        if not wanted or name in wanted or ("amb_" + name) in wanted:
            samples = close_loop(soften(make(), 1.15))
            save_mono("amb_" + name, samples, 0.62)
    for name, make in THEMES.items():
        if not wanted or name in wanted or ("music_" + name) in wanted:
            left, right = make()
            top = max(max((abs(v) for v in left), default=1.0), max((abs(v) for v in right), default=1.0)) or 1.0
            inv = 1.32 / top
            left = close_loop([math.tanh(v * inv) for v in left])
            right = close_loop([math.tanh(v * inv) for v in right])
            save_stereo("music_" + name, left, right, 0.68)
