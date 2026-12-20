"""Check the original WAV files before loading the game."""
from pathlib import Path
import wave

BASE = Path(__file__).resolve().parents[1]
MONO = "jump land step match bird splash ring light miss gate win click".split()


def inspect(name):
    path = BASE / "sounds" / (name + ".wav")
    expected = 2 if name == "coast" else 1
    with wave.open(str(path), "rb") as clip:
        frames = clip.getnframes()
        rate = clip.getframerate()
        channels = clip.getnchannels()
        width = clip.getsampwidth()
        if (channels, width, rate) != (expected, 2, 22050):
            raise ValueError(f"got {channels}ch, {width * 8}bit, {rate}Hz")
        if frames < 1 or len(clip.readframes(frames)) != frames * channels * width:
            raise ValueError("empty or incomplete samples")
        print(f"OK {name:7} {channels}ch {rate}Hz {width * 8}bit {frames / rate:.3f}s")


def main():
    failed = 0
    for stem in MONO + ["coast"]:
        try:
            inspect(stem)
        except (OSError, EOFError, ValueError, wave.Error) as exc:
            print(f"FAIL {stem}.wav {exc}")
            failed += 1
    if failed:
        raise SystemExit(1)
    print("PASS: 12 mono cues + 1 stereo track")


if __name__ == "__main__":
    main()