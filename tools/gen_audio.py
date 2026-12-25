#!/usr/bin/env python3
"""UNPLAYED ACT — procedural audio (ambient loops + UI/world SFX), 16-bit mono WAV."""
import os, math, random, wave, struct

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050


def write(name, samples, peak=0.8):
    mx = max(1e-9, max(abs(s) for s in samples))
    k = peak / mx if mx > peak else 1.0
    data = bytearray()
    for s in samples:
        v = int(max(-1.0, min(1.0, s * k)) * 32767)
        data += struct.pack("<h", v)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(bytes(data))
    print("wrote", name, round(len(samples) / SR, 2), "s")


def lowpass(samples, alpha):
    out = []
    y = 0.0
    for s in samples:
        y += alpha * (s - y)
        out.append(y)
    return out


def highpass(samples, alpha):
    out = []
    y = 0.0
    for s in samples:
        y += alpha * (s - y)
        out.append(s - y)
    return out


def crossfade_loop(samples, fade_sec):
    n = int(fade_sec * SR)
    if n * 2 >= len(samples):
        return samples
    out = samples[:]
    for i in range(n):
        t = i / n
        out[i] = samples[i] * t + samples[-n + i] * (1 - t)
    return out[:-n]


def env(samples, attack=0.005, release=0.05):
    n = len(samples)
    a = int(attack * SR); r = int(release * SR)
    out = samples[:]
    for i in range(min(a, n)):
        out[i] *= i / a
    for i in range(min(r, n)):
        out[-1 - i] *= i / r
    return out


def tone(freq, dur, kind="sine", vol=1.0):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        if kind == "sine":
            s = math.sin(2 * math.pi * freq * t)
        elif kind == "square":
            s = 1.0 if math.sin(2 * math.pi * freq * t) >= 0 else -1.0
        elif kind == "tri":
            s = 2 / math.pi * math.asin(math.sin(2 * math.pi * freq * t))
        else:
            s = math.sin(2 * math.pi * freq * t)
        out.append(s * vol)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def pad_at(track, samples, start):
    for i, s in enumerate(samples):
        if 0 <= start + i < len(track):
            track[start + i] += s


# ---------------------------------------------------------------- ambient
def amb_theater():
    dur = 16.0
    n = int(dur * SR)
    rng = random.Random(3)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        hum = 0.10 * math.sin(2 * math.pi * 50 * t) + 0.05 * math.sin(2 * math.pi * 100 * t + 0.4) + 0.025 * math.sin(2 * math.pi * 150 * t + 1.1)
        air = rng.uniform(-1, 1) * 0.05
        # slow breathing of ventilation
        lfo = 0.75 + 0.25 * math.sin(2 * math.pi * t / 8.0)
        out[i] = hum * 0.6 + air * lfo
    out = lowpass(out, 0.08)
    out = crossfade_loop(out, 1.0)
    write("amb_theater.wav", out, 0.35)


def amb_title():
    dur = 20.0
    n = int(dur * SR)
    rng = random.Random(8)
    out = [0.0] * n
    # wind
    wind = [rng.uniform(-1, 1) for _ in range(n)]
    wind = lowpass(lowpass(wind, 0.02), 0.05)
    wind = highpass(wind, 0.01)
    wind = [0.0] + [wind[i] - wind[i - 1] for i in range(1, n)]
    for i in range(n):
        t = i / SR
        gust = 0.45 + 0.35 * math.sin(2 * math.pi * t / 10.0) + 0.2 * math.sin(2 * math.pi * t / 4.3 + 1.0)
        out[i] += wind[i] * 0.55 * max(0.0, gust)
    # soft minor pad
    for f, a in [(55.0, 0.08), (110.0, 0.06), (130.81, 0.045), (164.81, 0.04), (220.0, 0.025)]:
        ph = rng.random() * 6.28
        for i in range(n):
            t = i / SR
            out[i] += a * math.sin(2 * math.pi * f * t + ph) * (0.75 + 0.25 * math.sin(2 * math.pi * t / 13.0 + f))
    out = lowpass(out, 0.15)
    out = crossfade_loop(out, 1.5)
    write("amb_title.wav", out, 0.42)


def amb_yard():
    dur = 12.0
    n = int(dur * SR)
    rng = random.Random(5)
    raw = [rng.uniform(-1, 1) for _ in range(n)]
    w1 = lowpass(raw, 0.10)
    w1 = highpass(w1, 0.02)
    w2 = lowpass(raw, 0.02)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        gust = 0.55 + 0.3 * math.sin(2 * math.pi * t / 3.1) + 0.15 * math.sin(2 * math.pi * t / 1.3 + 0.7)
        out[i] = w1[i] * 0.5 * max(0.1, gust) + w2[i] * 0.6 + 0.03 * math.sin(2 * math.pi * 50 * t)
    out = lowpass(out, 0.35)
    out = crossfade_loop(out, 0.8)
    write("amb_yard.wav", out, 0.55)


# ---------------------------------------------------------------- SFX
def blip(freq, dur=0.024, vol=0.5):
    s = tone(freq, dur, "square", vol)
    s = [x * 0.55 for x in s]
    write(f"sfx_blip_{freq}.wav", env(s, 0.001, 0.012), 0.5)


def sfx_confirm():
    a = env(tone(660, 0.05, "square", 0.4), 0.002, 0.02)
    b = env(tone(990, 0.07, "square", 0.4), 0.002, 0.04)
    write("sfx_confirm.wav", a + b, 0.45)


def sfx_cancel():
    a = env(tone(440, 0.05, "square", 0.35), 0.002, 0.02)
    b = env(tone(330, 0.08, "square", 0.35), 0.002, 0.05)
    write("sfx_cancel.wav", a + b, 0.4)


def sfx_move():
    write("sfx_move.wav", env(tone(720, 0.018, "square", 0.25), 0.001, 0.01), 0.3)


def sfx_step(seed, base=0.12):
    rng = random.Random(seed)
    n = int(0.07 * SR)
    s = [rng.uniform(-1, 1) for _ in range(n)]
    s = lowpass(s, 0.06)
    s = highpass(s, 0.03)
    s = [x * (1.0 - i / n) ** 2 for i, x in enumerate(s)]
    write(f"sfx_step{seed}.wav", s, 0.30)


def sfx_door():
    rng = random.Random(9)
    n = int(0.45 * SR)
    s = []
    for i in range(n):
        t = i / SR
        f = 110 + 40 * math.sin(t * 9.0) - 60 * t
        creak = math.sin(2 * math.pi * f * t) * 0.25 * (0.4 + 0.6 * rng.random())
        thud = math.sin(2 * math.pi * 70 * t) * max(0.0, 1 - t * 8) * 0.8
        s.append(creak + thud)
    s = lowpass(s, 0.3)
    write("sfx_door.wav", env(s, 0.01, 0.1), 0.5)


def sfx_pickup():
    rng = random.Random(12)
    n = int(0.18 * SR)
    s = [rng.uniform(-1, 1) * 0.25 * (1 - i / n) for i in range(n)]
    s = highpass(s, 0.25)
    s = mix(s, [math.sin(2 * math.pi * (520 + 500 * i / n) * i / SR) * 0.3 for i in range(n)])
    write("sfx_pickup.wav", env(s, 0.005, 0.06), 0.45)


def sfx_paper():
    rng = random.Random(14)
    n = int(0.22 * SR)
    s = [rng.uniform(-1, 1) for _ in range(n)]
    s = highpass(lowpass(s, 0.5), 0.2)
    s = [x * (0.5 + 0.5 * math.sin(2 * math.pi * i / SR * 28) ** 2) * (1 - i / n) for i, x in enumerate(s)]
    write("sfx_paper.wav", env(s, 0.005, 0.05), 0.35)


def sfx_heartbeat():
    def thump(f,d):
        n=int(d*SR)
        return [math.sin(2*math.pi*(f - 30*i/n)*i/SR) * (1-i/n)**2 for i in range(n)]
    s = mix(thump(62, 0.12), [0.0]*int(0.16*SR) + thump(54, 0.14))
    write("sfx_heartbeat.wav", env(lowpass(s, 0.4), 0.002, 0.03), 0.65)


def sfx_sting():
    n = int(1.2 * SR)
    rng = random.Random(21)
    s = [0.0] * n
    for i in range(n):
        t = i / SR
        e = min(1.0, t / 0.02) * math.exp(-t * 2.4)
        s[i] = (math.sin(2*math.pi*55*t)*0.6 + math.sin(2*math.pi*82.5*t)*0.25 + rng.uniform(-1,1)*0.15) * e
    write("sfx_sting.wav", lowpass(s, 0.2), 0.55)


def sfx_ending():
    n = int(3.2 * SR)
    s = [0.0] * n
    for i in range(n):
        t = i / SR
        e = min(1.0, t / 0.8) * min(1.0, (3.2 - t) / 1.2)
        s[i] = e * (0.16*math.sin(2*math.pi*110*t) + 0.12*math.sin(2*math.pi*164.81*t) + 0.10*math.sin(2*math.pi*220*t) + 0.06*math.sin(2*math.pi*329.63*t) + 0.04*math.sin(2*math.pi*440*t))
    write("sfx_ending.wav", lowpass(s, 0.25), 0.45)


if __name__ == "__main__":
    amb_theater(); amb_title(); amb_yard()
    for f in (440, 520, 600, 660, 720, 780, 860):
        blip(f)
    sfx_confirm(); sfx_cancel(); sfx_move()
    for sd in (1, 2): sfx_step(sd)
    sfx_door(); sfx_pickup(); sfx_paper(); sfx_heartbeat(); sfx_sting(); sfx_ending()
    print("audio done")
