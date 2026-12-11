"""Generate reproducible 16-bit retro WAV SFX for Night Sea Lighthouse (zero copyright risk)."""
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
        frames = bytearray()
        for s in samples:
            val = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(val * 32767)))
        wf.writeframes(bytes(frames))


def make_step() -> list[float]:
    rng = random.Random(101)
    n = int(RATE * 0.07)
    return [rng.uniform(-0.35, 0.35) * math.exp(-i / (n * 0.3)) for i in range(n)]


def make_match() -> list[float]:
    rng = random.Random(202)
    n = int(RATE * 0.22)
    out = []
    for i in range(n):
        t = i / RATE
        env = math.exp(-t * 10.0)
        freq = 320.0 + 700.0 * (i / n)
        tone = 0.25 * math.sin(2.0 * math.pi * freq * t)
        crackle = 0.28 * rng.uniform(-1.0, 1.0)
        out.append((tone + crackle) * env)
    return out


def make_note() -> list[float]:
    out = []
    for freq, dur in [(523.25, 0.11), (659.25, 0.16)]:
        n = int(RATE * dur)
        for i in range(n):
            t = i / RATE
            env = math.exp(-t * 9.0)
            out.append(0.32 * math.sin(2.0 * math.pi * freq * t) * env)
    return out


def make_beacon_lit() -> list[float]:
    n = int(RATE * 0.85)
    freqs = [261.63, 329.63, 392.00, 523.25]
    out = []
    for i in range(n):
        t = i / RATE
        attack = min(1.0, t / 0.06)
        decay = math.exp(-t * 2.2)
        val = sum(math.sin(2.0 * math.pi * f * t) for f in freqs) / len(freqs)
        out.append(0.45 * val * attack * decay)
    return out


def main() -> None:
    save_wav(AUDIO_DIR / "step.wav", make_step())
    save_wav(AUDIO_DIR / "match.wav", make_match())
    save_wav(AUDIO_DIR / "note.wav", make_note())
    save_wav(AUDIO_DIR / "beacon_lit.wav", make_beacon_lit())
    print("Generated 4 retro WAV files in", AUDIO_DIR)


if __name__ == "__main__":
    main()
