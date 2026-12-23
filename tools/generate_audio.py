"""Synthesize short original 8-bit style effects without external assets."""
import math
import random
import struct
import wave
from pathlib import Path

out = Path(__file__).resolve().parents[1] / "audio"
out.mkdir(exist_ok=True)
rate = 22050
rng = random.Random(24)

def effect(name, duration, sample):
    frames = bytearray()
    for i in range(int(rate * duration)):
        t = i / rate
        envelope = min(1.0, t * 500, (duration - t) * 55)
        value = max(-1, min(1, sample(t) * envelope * 0.32))
        frames.extend(struct.pack("<h", int(value * 32767)))
    with wave.open(str(out / (name + ".wav")), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes(frames)

effect("swing", .14, lambda t: .45 * math.sin(2*math.pi*(650*t-1700*t*t)) + .4*rng.uniform(-1,1))
effect("hit", .12, lambda t: .7*math.sin(2*math.pi*(250*t-700*t*t)) + .25*rng.uniform(-1,1))
effect("hurt", .23, lambda t: .7*math.sin(2*math.pi*(350*t-450*t*t)) + .2*math.sin(2*math.pi*140*t))
notes = [523.25, 659.25, 783.99, 1046.5]
effect("clear", .65, lambda t: .6*math.sin(2*math.pi*notes[min(3,int(t/.15))]*t) + .18*math.sin(2*math.pi*notes[min(3,int(t/.15))]*2*t))
