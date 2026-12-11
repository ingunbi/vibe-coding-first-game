"""Generate 16-bit mono WAV combat & growth SFX for Project 3 (3D Auto RPG)."""
import math
import random
import struct
import wave
from pathlib import Path

AUDIO_DIR = Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 22050


def save_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        buf = bytearray()
        for s in samples:
            buf.extend(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)))
        wf.writeframes(bytes(buf))


def make_slash() -> list[float]:
    rng = random.Random(301)
    n = int(RATE * 0.14)
    return [(0.35 * rng.uniform(-1, 1) + 0.2 * math.sin(2 * math.pi * (600 - 400 * i / n) * i / RATE)) * math.exp(-i / (n * 0.35)) for i in range(n)]


def make_hit() -> list[float]:
    rng = random.Random(302)
    n = int(RATE * 0.11)
    return [(0.45 * math.sin(2 * math.pi * (150 - 90 * i / n) * i / RATE) + 0.25 * rng.uniform(-1, 1)) * math.exp(-i / (n * 0.28)) for i in range(n)]


def make_coin() -> list[float]:
    out = []
    for f, d in [(987.77, 0.06), (1318.51, 0.12)]:
        n = int(RATE * d)
        for i in range(n):
            t = i / RATE
            out.append(0.32 * math.sin(2 * math.pi * f * t) * math.exp(-t * 14.0))
    return out


def make_levelup() -> list[float]:
    out = []
    for f in [523.25, 659.25, 783.99, 1046.50]:
        n = int(RATE * 0.09)
        for i in range(n):
            t = i / RATE
            out.append(0.35 * math.sin(2 * math.pi * f * t) * math.exp(-t * 8.0))
    return out


def make_stage_clear() -> list[float]:
    n = int(RATE * 0.65)
    freqs = [293.66, 369.99, 440.00, 587.33]
    out = []
    for i in range(n):
        t = i / RATE
        v = sum(math.sin(2 * math.pi * f * t) for f in freqs) / len(freqs)
        out.append(0.42 * v * min(1.0, t / 0.04) * math.exp(-t * 2.5))
    return out


def main() -> None:
    save_wav(AUDIO_DIR / "slash.wav", make_slash())
    save_wav(AUDIO_DIR / "hit.wav", make_hit())
    save_wav(AUDIO_DIR / "coin.wav", make_coin())
    save_wav(AUDIO_DIR / "levelup.wav", make_levelup())
    save_wav(AUDIO_DIR / "stage_clear.wav", make_stage_clear())
    print("Generated 5 combat WAV SFX in", AUDIO_DIR)


if __name__ == "__main__":
    main()
