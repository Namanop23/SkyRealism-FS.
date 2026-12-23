"""Generate the original synthesized ambience loops and cabin chime as WAV files.
These are pure math waveforms made for SkyRealism Bay (no third party samples).
"""
import math, wave, struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "audio"

def write(name, rate, samples):
    p = ROOT / name
    with wave.open(str(p), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
        w.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(x * 32000)))) for x in samples))
    print(name, len(samples), "samples", p.stat().st_size, "bytes")

# Ambience loops: 2 s at 16 kHz, matching the original runtime formulas.
rate = 16000; n = 32000
for style in range(5):
    state = 0.0
    seed = style + 82
    def rnd():
        global seed
        seed = (seed * 1103515245 + 12345) & 0x7fffffff
        return (seed / 0x7fffffff) * 2.0 - 1.0
    out = []
    for i in range(n):
        t = 2.0 * math.pi * i / rate
        white = rnd()
        state += (white - state) * (0.041 if style != 1 else 0.31)
        v = state
        if style == 0: o = 0.21 * math.sin(67 * t) + 0.074 * math.sin(134 * t) + 0.026 * math.sin(819 * t) + v * 0.3
        elif style == 2: o = 0.57 * v + 0.118 * white
        elif style == 3: o = 1.05 * v + 0.307 * math.sin(44 * t) * math.exp(-(i / rate % math.pi) * 4)
        elif style == 4: o = 0.11 * math.sin(1420 * t) + 0.055 * math.sin(2840 * t) + 0.035 * math.sin(710 * t) + 0.02 * math.sin(120 * t) + v * 0.18
        else: o = v
        out.append(o)
    write(f"amb_{style}.wav", rate, out)

# Two tone cabin chime: 1.05 s at 22.05 kHz.
rate = 22050; total = int(rate * 1.05)
out = []
for i in range(total):
    t = i / rate
    if t < 0.45:
        o = 0.34 * math.sin(2 * math.pi * 783.99 * t) * math.exp(-t * 5.5) + 0.11 * math.sin(2 * math.pi * 1567.98 * t) * math.exp(-t * 9.0)
    else:
        u = t - 0.45
        o = 0.34 * math.sin(2 * math.pi * 659.25 * u) * math.exp(-u * 5.0) + 0.11 * math.sin(2 * math.pi * 1318.5 * u) * math.exp(-u * 9.0)
    out.append(o)
write("chime.wav", rate, out)
