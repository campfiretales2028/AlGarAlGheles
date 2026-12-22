#!/usr/bin/env python3
"""Synthesize realistic foley-style SFX WAVs into assets/audio/sfx/.
Recorded files take precedence over the synth cues in AudioManager."""
import math, random, struct, wave, os

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
rng = random.Random(97)

def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = 0.89 / peak
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain)) * 32767)) for s in samples))
    print(name, round(len(samples) / SR, 2), "s")

def noise(n):
    return [rng.uniform(-1, 1) for _ in range(n)]

def lowpass(x, alpha):
    y, out = 0.0, []
    for v in x:
        y += alpha * (v - y); out.append(y)
    return out

def bandpass(x, freq, q=8.0):
    # RBJ biquad bandpass (constant 0 dB peak gain)
    w0 = 2 * math.pi * freq / SR
    alpha = math.sin(w0) / (2 * q)
    b0, b1, b2 = alpha, 0.0, -alpha
    a0, a1, a2 = 1 + alpha, -2 * math.cos(w0), 1 - alpha
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for v in x:
        y = (b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return out

def mix(dst, src, start, gain=1.0):
    for i, v in enumerate(src):
        j = start + i
        if 0 <= j < len(dst):
            dst[j] += v * gain

def click(dur=0.03, freq=2400):
    n = int(SR * dur)
    x = bandpass(noise(n), freq, 4)
    return [v * math.exp(-i / (SR * 0.006)) for i, v in enumerate(x)]

def creak(dur, f0, f1, rough=0.5):
    """Stick-slip hinge/stair creak: sawtooth bursts with wandering pitch."""
    n = int(SR * dur)
    out, phase = [], 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(math.pi * i / n) ** 1.5
        f = f0 + (f1 - f0) * (i / n) + 60 * math.sin(2 * math.pi * 13 * t)
        phase += f / SR
        saw = 2 * (phase - math.floor(phase + 0.5))
        stick = 1.0 if (phase * 7) % 1.0 < 0.55 else 0.25
        out.append(env * stick * (0.55 * saw + rough * 0.3 * rng.uniform(-1, 1)))
    return lowpass(out, 0.35)

def thud(dur=0.35, freq=82):
    n = int(SR * dur)
    body = [math.sin(2 * math.pi * freq * i / SR) * math.exp(-i / (SR * 0.09)) for i in range(n)]
    knock = lowpass(noise(n), 0.08)
    return [b + 0.8 * k * math.exp(-i / (SR * 0.03)) for i, (b, k) in enumerate(zip(body, knock))]

def rattle(dur=0.22):
    out = [0.0] * int(SR * dur)
    for k in range(7):
        mix(out, click(0.02, 1600 + 300 * k), int(SR * (0.012 * k + rng.uniform(0, 0.006))), 0.5 * math.exp(-k * 0.35))
    return out

# --- Door open: handle turn, latch retract, hinge creak, soft stop ---
def door_open():
    out = [0.0] * int(SR * 1.05)
    mix(out, click(0.04, 1900), 0, 0.8)                       # handle
    mix(out, click(0.03, 2600), int(SR * 0.07), 0.9)         # latch
    mix(out, creak(0.72, 620, 340), int(SR * 0.14), 0.85)    # hinge
    mix(out, lowpass(noise(int(SR * 0.5)), 0.04), int(SR * 0.2), 0.25)  # air/wood
    mix(out, thud(0.18, 64), int(SR * 0.86), 0.35)           # door meets stop
    return out

# --- Door close: swing whoosh, frame thud, latch snap, rattle ---
def door_close():
    out = [0.0] * int(SR * 0.85)
    whoosh = bandpass(noise(int(SR * 0.34)), 480, 1.2)
    whoosh = [v * math.sin(math.pi * i / len(whoosh)) for i, v in enumerate(whoosh)]
    mix(out, whoosh, 0, 0.5)
    mix(out, thud(0.4, 76), int(SR * 0.30), 1.0)             # frame impact
    mix(out, click(0.03, 2800), int(SR * 0.315), 1.0)        # latch snap
    mix(out, rattle(), int(SR * 0.33), 0.7)                  # handle/frame rattle
    mix(out, creak(0.16, 300, 210, 0.3), int(SR * 0.05), 0.3)
    return out

# --- Stair creaks: four wooden steps, pitch rises going up ---
def stairs(up=True):
    out = [0.0] * int(SR * 1.25)
    for k in range(4):
        f = (240 + 55 * k) if up else (405 - 55 * k)
        at = int(SR * (0.08 + 0.27 * k))
        mix(out, thud(0.16, 58 + 6 * k), at, 0.55)            # footfall
        mix(out, creak(0.24, f, f * 0.72, 0.65), at + int(SR * 0.03), 0.8)
    return out

# --- Alarm clock: twin-bell metallic strikes ---
def alarm():
    out = [0.0] * int(SR * 1.6)
    partials = [(2093, 1.0), (2637, 0.7), (3520, 0.45), (4699, 0.25)]
    strike = 0
    t = 0.0
    while t < 1.45:
        base = 1.0 if strike % 2 == 0 else 1.059
        for f, g in partials:
            n = int(SR * 0.09)
            seg = [g * math.sin(2 * math.pi * f * base * i / SR) * math.exp(-i / (SR * 0.028)) for i in range(n)]
            mix(out, seg, int(SR * t), 0.5)
        mix(out, click(0.015, 3400), int(SR * t), 0.35)
        t += 0.055
        strike += 1
    return out

# --- Pigeons: wing flaps + coos ---
def pigeons():
    out = [0.0] * int(SR * 1.7)
    for k in range(9):                                        # wing flaps
        at = int(SR * (0.05 + 0.085 * k + rng.uniform(0, 0.02)))
        flap = bandpass(noise(int(SR * 0.07)), 700 + 90 * k, 1.0)
        flap = [v * math.sin(math.pi * i / len(flap)) ** 2 for i, v in enumerate(flap)]
        mix(out, flap, at, 0.9 * math.exp(-k * 0.12))
    for start, f0 in [(0.55, 520), (1.05, 470)]:              # coos
        n = int(SR * 0.42)
        coo = []
        phase = 0.0
        for i in range(n):
            tt = i / SR
            f = f0 * (1 + 0.16 * math.sin(2 * math.pi * 9 * tt)) * (1 - 0.18 * tt)
            phase += f / SR
            env = math.sin(math.pi * i / n) ** 1.4
            coo.append(env * (math.sin(2 * math.pi * phase) + 0.3 * math.sin(4 * math.pi * phase)))
        mix(out, coo, int(SR * start), 0.55)
    return out

# --- Bed springs ---
def bed():
    out = [0.0] * int(SR * 0.8)
    for k, f in enumerate([310, 415, 262, 523]):
        n = int(SR * 0.5)
        seg = [math.sin(2 * math.pi * (f + 26 * math.sin(2 * math.pi * 17 * i / SR)) * i / SR)
               * math.exp(-i / (SR * 0.16)) for i in range(n)]
        mix(out, seg, int(SR * 0.05 * k), 0.32)
    mix(out, lowpass(noise(int(SR * 0.4)), 0.06), 0, 0.4)    # mattress rustle
    return out

# --- Plant rustle ---
def plants():
    out = [0.0] * int(SR * 0.7)
    for k in range(14):
        at = int(SR * rng.uniform(0, 0.5))
        seg = bandpass(noise(int(SR * 0.09)), rng.uniform(2400, 5200), 1.4)
        seg = [v * math.sin(math.pi * i / len(seg)) for i, v in enumerate(seg)]
        mix(out, seg, at, 0.5)
    return out

os.makedirs(OUT, exist_ok=True)
save("door_open", door_open())
save("door_close", door_close())
save("upstairs", stairs(True))
save("downstairs", stairs(False))
save("alarm", alarm())
save("pigeons", pigeons())
save("bed_springs", bed())
save("plants_rustle", plants())
