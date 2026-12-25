"""Render original, mono wildlife foley and stylised calls with no sample inputs."""
import math
import random
import re
import struct
import wave
from pathlib import Path

FAUNA = Path(__file__).resolve().parents[1] / "game/fauna"
RATE = 22050
TAU = math.tau


def render(k, alarm):
    rng = random.Random(2677 * k + alarm)
    # resonant frequency, units per phrase, breath component, syllable length
    if k == 122:  # soft double grunt, rougher and more urgent during an alarm
        base, count, noise, length = (121 if alarm else 87), 2, (.51 if alarm else .32), .302
    elif k in range(44, 53):  # quiet contact hoots, yelps
        base, count, noise, length = [195, 158, 870, 621, 356, 520, 248, 465, 703][k-44], 2, .19, .18
    elif k in range(53, 57):
        base, count, noise, length = (673 if k == 53 else 3400), 3, .13, .078
    elif k in range(82, 93):  # nasal hornbills, raptor whistles and marsh croaks
        base = [495, 653, 1592, 994, 1080, 567, 207, 344, 297, 419, 525][k-82]
        count, noise, length = (2 if k < 88 else 1), (.1 if 84 <= k <= 86 else .36), .23
        if k in (90, 91):  # bill clatter
            count, noise, length = 4, .86, .027
    elif k in range(105, 118):
        base = [1640, 1120, 1320, 2750, 3190, 2480, 3040, 2220, 2520, 2140, 1270, 930, 2850][k-105]
        count, noise, length = 1 + k % 3, .08, .081 + k % 5 * .026
        if alarm:  # calling stops, movement in reeds or water
            count, noise, length = 2, .97, .057
    elif 118 <= k < 122 or k == 104:  # ripples with tiny rising bubbles
        base, count, noise, length = 840, 4, .88, .043
    elif 93 <= k < 104:
        base, count, noise, length = 340, 1, .997, .34
    elif k in (40, 41, 42, 43):
        base, count, noise, length = 236, 2, .89, .155
    else:
        base, count, noise, length = rng.randint(2640, 5080), 3, .92, .062
    samples = []
    if alarm:
        base *= 1.18
        count += 1
        length *= .74
    for j in range(count):
        duration = length * rng.uniform(.84, 1.19)
        f = base * rng.uniform(.79, 1.24)
        amount = rng.uniform(.56, 1.)
        cycles = 0.
        low = high = 0.
        filt = rng.uniform(.12, .46)
        for n in range(int(duration * RATE)):
            t = n / (RATE * duration)
            win = math.sin(math.pi*t)**1.22
            hiss = rng.uniform(-1., 1.)
            low += filt * (hiss - low)
            high += .054 * (low - high)
            pitch = 1. + .24 * win - .19 * t + .022 * math.sin(51*t)
            if 118 <= k < 122:
                pitch = .65 + 1.1*t
            cycles += TAU * f * pitch / RATE
            harmonics = math.sin(cycles) + .36*math.sin(2*cycles) + .16*math.sin(3*cycles)
            if k == 122:
                harmonics += .31*math.sin(4*cycles) + .27*math.sin(5*cycles)
                harmonics *= .79 + .21 * math.sin(.5*cycles)
            tremolo = .7 + .3 * math.sin(TAU * (2+k%7)*t)
            if 105 <= k < 118 and k % 2:
                tremolo **= 3
            samples.append(amount * win * tremolo * ((low-high)*noise + harmonics*(1.-noise)))
        samples.extend([0]*int(RATE * rng.uniform(.012, .07)))
    peak = max(abs(x) for x in samples)
    return [round((18800 if alarm else 14800) * x / peak) for x in samples]


def main():
    output = FAUNA / 'audio/basin'
    output.mkdir(exist_ok=True)
    ids = re.findall(r'^\s*"([a-z_]+)",?$', (FAUNA / 'habitats.gd').read_text(), re.M)
    assert len(ids) == 123
    for k in range(40, len(ids)):
        for alarm in (False, True):
            data = render(k, alarm)
            path = output / (ids[k] + ('_alarm' if alarm else '') + '.wav')
            with wave.open(str(path), "wb") as clip:
                clip.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
                clip.writeframes(struct.pack(f'<{len(data)}h', *data))


if __name__ == "__main__":
    main()
