"""Regenerate the original sound palette locally with NumPy and SciPy.

Run once when changing the sounds. The Godot game uses just the included
16-bit mono samples. No recordings, third-party samples or animal sounds.
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
rng = np.random.default_rng(4603)
rand = rng.uniform


def timeline(length):
    return np.arange(int(length * RATE)) / RATE


def band(t, lo, hi):
    filt = butter(2, [lo, hi], 'bandpass', fs=RATE, output='sos')
    data = sosfilt(filt, rng.standard_normal(len(t)))
    return data / np.std(data)


def hit(t, attack, decay):
    return -np.expm1(-t / attack) * np.exp(-t / decay)


def add(track, when, clip):
    ix = int(when * RATE)
    n = min(len(clip), len(track) - ix)
    track[ix:ix + n] += clip[:n]


def scatter(track, count, start=0, length=None, *, drops=False):
    """Random tiny impacts. Water drops have a rising bubble resonance."""
    if length is None:
        length = len(track) / RATE
    for _ in range(count):
        when = rand(start, start + length)
        size = rng.random()
        env = hit(tick, .0008, .002 + size ** 3 * .011)
        if drops:
            f = rand(330, 820) * (3 - size * 2)
            carrier = np.sin(np.pi * 2 * f * (tick + tick ** 2 * 9))
            carrier += .6 * rng.standard_normal(len(tick))
        else:
            carrier = rng.standard_normal(len(tick))
        add(track, when, carrier * env * (.6 + 2.4 * size ** 3))


def write(name, audio, loop=False):
    if loop:
        n = int(.45 * RATE)
        angle = np.linspace(0, np.pi / 2, n)
        audio[:n] = audio[:n] * np.sin(angle) + audio[-n:] * np.cos(angle)
        audio = audio[:-n]
    else:
        audio[-640:] *= np.linspace(1, 0, 640)
    # Round the peaks of rain and steps gently, leaving ample mix headroom.
    drive = max(np.std(audio) * 4, np.max(abs(audio)) * .50)
    data = np.tanh(audio / drive) * 29200
    wavfile.write(Path(__file__).with_name(name + '.wav'), RATE, data.astype('<i2'))


tick = timeline(.062)
t = timeline(8.3)
leaves = .06 * band(t, 170, 500) + .05 * band(t, 700, 2600)
scatter(leaves, 2350)
leaves *= .4 + .5 * np.sin(t * 1.57) ** 2 + .28 * np.cos(t * 8.3) ** 4
write('canopy', leaves + .14 * band(t, 85, 220), True)

t = timeline(8.9)
wash = band(t, 100, 350) * .24 + band(t, 400, 1300) * .12
wash *= .9 + np.sin(t * 2.1) * .08 + np.cos(t * 4.1) * .09
scatter(wash, 900, drops=True)
write('river', wash, True)

t = timeline(7.85)
rain = .84 * band(t, 180, 890) + band(t, 1800, 8300) * .55
scatter(rain, 3900)
write('shower', rain, True)

t = timeline(9.4)
drips = np.zeros_like(t)
scatter(drips, 44, drops=True)
write('drips', drips, True)

t = timeline(5.8)
rumble = band(t, 37, 107) + band(t, 160, 240) * .14
rumble *= hit(t, .12, 1.6) * (.4 + np.cos(t * 7.5) ** 2 * .27 + np.sin(t * 2.4) ** 4)
rumble += band(t, 120, 950) * hit(t, .018, .32) * .42
write('thunder', rumble)

# A heel and a softer sole, followed by a small scrape as the foot lifts.
t = timeline(.37)
for surface in ['boards', 'litter', 'water', 'soil', 'brush']:
    track = np.zeros_like(t)
    for delay, level in [(0, 1.), (.091, .52)]:
        body = .9 * band(t, 60, 180) * hit(t, .009, .034)
        grit = np.zeros_like(t)
        if surface == 'boards':
            for f in [98, 163, 370, 435]:
                body += np.sin(np.pi * 2 * t * f) * hit(t, .002, 8 / f)
            body += band(t, 450, 3100) * hit(t, .001, .007)
        elif surface == 'water':
            body += band(t, 220, 830) * hit(t, .01, .069)
            scatter(grit, 68, 0, .14, drops=True)
        elif surface == 'litter':
            scatter(grit, 106, 0, .2)
        elif surface == 'brush':
            body = band(t, 450, 4250) * hit(t, .041, .084)
            scatter(grit, 55, 0, .155)
        else:
            scatter(grit, 18, 0, .07)
            body += .34 * band(t, 220, 1400) * hit(t, .008, .045)
        add(track, delay, level * (body + grit * .29))
    write(surface, track)
