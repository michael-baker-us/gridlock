#!/usr/bin/env python3
"""Generate Gridlock's original miniature percussion and musical cues."""

from array import array
import math
from pathlib import Path
import random
import sys
import wave

RATE = 44100
ASSETS = Path(__file__).resolve().parents[1] / "assets"


def pluck(t, frequency, decay, strike=1.0):
    if t < 0:
        return 0.0
    attack = min(1.0, t / 0.003)
    fundamental = math.sin(2 * math.pi * frequency * t)
    overtone = 0.18 * math.sin(2 * math.pi * frequency * 2.01 * t)
    wood = 0.10 * math.sin(2 * math.pi * frequency * 3.79 * t) * math.exp(-t / 0.02)
    return (fundamental + overtone + wood) * attack * math.exp(-t / decay) * strike


def write(name, duration, notes, noise=0.0):
    randomizer = random.Random(name)
    samples = array("h")
    for i in range(round(RATE * duration)):
        t = i / RATE
        signal = sum(pluck(t - delay, frequency, decay, gain) for delay, frequency, decay, gain in notes)
        signal += noise * randomizer.uniform(-1, 1) * math.exp(-t / 0.007) * min(1, t / 0.001)
        signal *= min(1.0, (duration - t) / 0.025)
        samples.append(round(max(-0.98, min(0.98, signal)) * 32767))
    if sys.byteorder != "little":
        samples.byteswap()
    with wave.open(str(ASSETS / f"{name}.wav"), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(samples.tobytes())


def main():
    write("release", 0.13, [(0, 523.25, .038, .30), (.008, 1046.5, .015, .10)], .13)
    write("ready", 0.18, [(0, 659.25, .052, .18), (.062, 783.99, .054, .17)])
    write("catch", 0.40, [(0, 523.25, .12, .23), (.032, 659.25, .13, .23), (.066, 783.99, .14, .23), (.103, 1046.5, .12, .20)], .03)
    write("bonus", 0.22, [(0, 1046.5, .065, .17), (.042, 1318.51, .065, .15)])
    write("warning", 0.31, [(0, 233.08, .06, .29), (.125, 196.00, .09, .36)], .045)
    write("loss", 0.36, [(0, 196, .12, .30), (.055, 146.83, .09, .30), (.115, 110, .10, .24)], .18)
    write("reject", 0.085, [(0, 293.66, .022, .19)], .075)


if __name__ == "__main__":
    main()
