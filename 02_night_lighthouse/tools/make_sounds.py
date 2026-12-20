"""Original synth score and Foley for Lighthouse Watch. Run with Python 3.10+."""

from array import array
from math import exp, pi, sin, tau
from pathlib import Path
from random import Random
import sys
import wave


RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "sounds"


def empty(seconds):
    return array("f", [0]) * round(seconds * RATE)


def save(name, *channels):
    count = len(channels[0])
    assert all(len(c) == count for c in channels)
    peak = max(max(max(c), -min(c)) for c in channels)
    gain = 25000 / peak
    data = array("h", (round(gain * x) for f in zip(*channels) for x in f))
    if sys.byteorder != "little":
        data.byteswap()
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((len(channels), 2, RATE, count, "NONE", "not compressed"))
        wav.writeframes(data.tobytes())


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def tone(out, start, duration, freq, volume, end=None, color="bell", attack=.006):
    # A swept oscillator, with a different set of partials for each instrument.
    first = round(start * RATE)
    n = round(duration * RATE)
    slope = ((end or freq) - freq) / (2 * duration)
    for i in range(n):
        t = i / RATE
        p = tau * t * (freq + slope * t)
        a = min(1, t / attack, (n - i) / (.012 * RATE))
        if color == "pad":
            sample = (sin(p) + .24 * sin(2.003 * p)) * sin(pi * i / n) ** 2
        elif color == "chip":
            sample = (sin(p) + .28 * sin(3 * p) + .14 * sin(5 * p)) * (1 - i / n)
        elif color == "soft":
            sample = sin(p) * exp(-3.4 * i / n)
        else:
            sample = (sin(p) + .34 * sin(2.002 * p) + .16 * sin(4.01 * p)) * exp(-5 * i / n)
        out[(first + i) % len(out)] += volume * a * sample


def noise(out, start, duration, volume, color, attack=.005):
    rng = Random(41 + round(start * RATE))
    slow = fast = 0.0
    n = round(duration * RATE)
    off = round(start * RATE)
    for i in range(n):
        fast += color * (rng.uniform(-1, 1) - fast)
        slow += color * .16 * (fast - slow)
        env = min(1, i / (attack * RATE)) * (1 - i / n) ** 2
        out[off + i] += volume * env * (fast - slow)


def cues():
    a = empty(.24)
    tone(a, 0, .145, 290, .7, 665, "chip")
    tone(a, .063, .16, 503, .26, 910, "soft")
    save("jump", a)
    for name, height in (("land", 153), ("step", 328)):
        a = empty(.17)
        noise(a, 0, .11, .75, .38)
        tone(a, 0, .15, height, .36, 80, "soft")
        tone(a, .017, .09, height * 2, .13, height, "soft")
        save(name, a)
    a = empty(.58)
    noise(a, 0, .08, 1.2, .76)
    noise(a, .03, .27, .4, .42, .07)
    tone(a, .04, .21, hz(76), .35)
    tone(a, .12, .4, hz(83), .32)
    save("match", a)
    a = empty(.46)
    for t, low, high in [(0, 1070, 1710), (.102, 1670, 1380), (.24, 1350, 1920)]:
        tone(a, t, .115, low, .58, high, "pad")
    save("bird", a)
    a = empty(.82)
    noise(a, 0, .68, 2.1, .14, .06)
    noise(a, .07, .51, .8, .7, .08)
    tone(a, .0, .25, 246, .47, 69, "soft")
    for i, f in enumerate((422, 626, 555, 813)):
        tone(a, .19 + .073 * i, .15, f, .13, f * 1.48, "soft")
    save("splash", a)
    a = empty(.43)
    tone(a, 0, .21, 420, .6, 330, "chip")
    tone(a, .12, .29, 288, .6, 210, "chip")
    save("miss", a)
    a = empty(.12)
    tone(a, 0, .10, hz(79), .5, hz(76), "chip", .002)
    save("click", a)
    for name, notes, stride, tail in (
        ("ring", (81, 86), .06, .42),
        ("light", (62, 69, 74, 78, 81, 86), .076, .86),
        ("gate", (59, 66, 71, 74), .08, .56),
        ("win", (62, 69, 74, 78, 76, 81, 86), .145, 1.48),
    ):
        a = empty(len(notes) * stride + tail)
        for i, note in enumerate(notes):
            tone(a, stride * i, tail, hz(note), .85 - i * .053)
            tone(a, stride * i, tail * .55, hz(note - 12), .31, color="chip")
        save(name, a)


def coast(side):
    # 16 bars at 96 BPM. Pre-roll the noise filter across the seam so even
    # the quiet gaps in the melody have uninterrupted surf.
    rng = Random(2026 + side)
    beat = .625
    s = empty(64 * beat)
    white = array("f", (rng.uniform(-1, 1) for _ in range(len(s))))
    slow = mid = fast = 0.0
    for i in range(-RATE, len(s)):
        fast += .48 * (white[i] - fast)
        mid += .075 * (fast - mid)
        slow += .016 * (mid - slow)
        if i < 0:
            continue
        phase = tau * i / len(s)
        swell = .5 + .5 * sin(phase * 6 + 1.3 * sin(phase * 2) + .2 * side)
        foam = .5 + .5 * sin(phase * 9 + .5 * sin(phase * 3) + .26 * side)
        s[i] = .25 * (.38 + swell) * (mid - slow) + .045 * (.16 + swell * foam) * (fast - mid)

    # Each pair is a quiet sustained bass and a fifth. Bell notes pass
    # between the stereo channels, with a short response from the other side.
    bass = [47, 43, 50, 45, 47, 43, 45, 42, 43, 50, 45, 47, 43, 45, 50, 45]
    for bar, root in enumerate(bass):
        tone(s, bar * 4 * beat - .22, 3.16, hz(root), .054, color="pad")
        tone(s, bar * 4 * beat, 2.82, hz(root + 7) * (1 + side * .0009), .027, color="pad")
    phrases = [
        (0, [(-.5, 66), (0, 74), (1.5, 73), (2, 69), (4, 71), (6.5, 66)]),
        (8, [(0, 69), (1, 74), (2.5, 76), (3, 78), (5, 76)]),
        (16, [(1, 66), (2, 69), (2.5, 73), (3, 74), (5, 71), (7, 67)]),
        (24, [(0, 69), (1.5, 64), (3, 61), (4.5, 66)]),
        (32, [(0, 71), (1.5, 74), (2, 78), (4, 81), (6, 78), (7, 74)]),
        (40, [(0, 76), (1, 73), (2.5, 69), (4, 71), (5.5, 74), (6, 66)]),
        (48, [(0, 67), (2, 71), (3, 74), (4, 73), (5.5, 69)]),
        (56, [(0, 66), (2, 64), (3, 62), (5, 69)]),
    ]
    for index, (base, notes) in enumerate(phrases):
        pan = .85 if index % 2 == side else 1.0
        for offset, midi in notes:
            t = (base + offset) * beat
            tone(s, t, 1.6, hz(midi), .073 * pan, attack=.025)
            tone(s, t, .51, hz(midi - 12), .023 * pan, color="chip", attack=.035)
            tone(s, t + .31 + side * .14, 1.75, hz(midi), .016, color="soft", attack=.055)
    return s


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    cues()
    save("coast", coast(0), coast(1))
