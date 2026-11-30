#!/usr/bin/env python3
"""Generate original deterministic arcade effects; stdlib only.

Run from any directory. Outputs mono 44.1 kHz signed 16-bit PCM WAV.
Engine uses integer-frequency partials and periodic modulation over exactly
2 seconds, so its final-to-first sample transition is naturally continuous.
"""
import math
from pathlib import Path
import random
import struct
import wave

RATE = 44100
TAU = math.tau
OUT = Path(__file__).resolve().parents[1] / "audio"


def write(name, seconds, synth):
    count = round(seconds * RATE)
    samples = []
    for i in range(count):
        value = synth(i / RATE, i, count)
        samples.append(round(max(-1.0, min(1.0, value)) * 32767))
    with wave.open(str(OUT / name), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(struct.pack(f"<{count}h", *samples))
    print(f"{name}: {count} frames, {seconds:.2f}s, mono PCM16 @ {RATE} Hz")


def transient_envelope(t, i, count, decay):
    # Short attack/release prevent clicks, including noise tails.
    return min(1.0, t / 0.002) * min(1.0, (count - 1 - i) / (RATE * 0.015)) * math.exp(-decay * t)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rng = random.Random(70419)

    def fire(t, i, n):
        # Rapid descending plasma chirp with a soft electrical noise edge.
        phase = TAU * (170 * t + 1500 * (1 - math.exp(-20 * t)) / 20)
        tone = math.sin(phase) + 0.22 * math.sin(phase * 2.01)
        return transient_envelope(t, i, n, 15) * (0.53 * tone + 0.10 * rng.uniform(-1, 1))

    low_noise = 0.0

    def explosion(t, i, n):
        nonlocal low_noise
        noise = rng.uniform(-1, 1)
        low_noise += 0.09 * (noise - low_noise)
        body = math.sin(TAU * (43 * t + 40 * (1 - math.exp(-11 * t)) / 11))
        signal = 1.6 * low_noise + 0.25 * noise * math.exp(-8 * t) + 0.32 * body
        return transient_envelope(t, i, n, 4.5) * math.tanh(signal * 1.5) * 0.85

    def hit(t, i, n):
        clang = math.sin(TAU * 490 * t) + 0.5 * math.sin(TAU * 831 * t)
        return transient_envelope(t, i, n, 24) * (0.35 * clang + 0.30 * rng.uniform(-1, 1))

    def wave_start(t, i, n):
        # Rising three-note beacon with overlapping soft decays.
        result = 0.0
        for start, frequency in ((0.0, 330.0), (0.15, 440.0), (0.30, 660.0)):
            age = t - start
            if age >= 0:
                env = min(1.0, age / 0.012) * math.exp(-6 * age)
                result += env * (math.sin(TAU * frequency * age) + 0.16 * math.sin(TAU * frequency * 2 * age))
        return result * 0.34 * min(1.0, (n - 1 - i) / (RATE * 0.06))

    def engine(t, i, n):
        # All oscillators repeat after 2 s, including the 0.5 Hz modulation.
        modulation = 1 + 0.10 * math.sin(TAU * 0.5 * t)
        return 0.07 * modulation * (
            0.60 * math.sin(TAU * 55 * t)
            + 0.25 * math.sin(TAU * 110 * t)
            + 0.10 * math.sin(TAU * 165 * t)
            + 0.05 * math.sin(TAU * 220 * t)
        )

    write("fire.wav", 0.24, fire)
    write("explosion.wav", 0.90, explosion)
    write("hit.wav", 0.16, hit)
    write("wave.wav", 0.85, wave_start)
    write("engine.wav", 2.00, engine)


if __name__ == "__main__":
    main()
