"""Rebuild the shipped WAV files with NumPy, SciPy and FFmpeg.

Pass the directory containing Blanket 0.8.0's wind.ogg, stream.ogg
and qubodup's rustle08.flac as the first argument.
See game/CREDITS.md for sources and licenses.
"""
import argparse
import hashlib
import subprocess
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("recordings", type=Path)
args = parser.parse_args()
RATE = 22050
rng = np.random.default_rng(4603)
rand = rng.uniform


def timeline(length):
    return np.arange(int(length * RATE)) / RATE


def band(t, lo, hi):
    filt = butter(3, [lo, hi], 'bandpass', fs=RATE, output='sos')
    data = sosfilt(filt, rng.standard_normal(len(t)))
    return data / np.std(data)


def hit(t, attack, decay):
    return -np.expm1(-t / attack) * np.exp(-t / decay)


def swell(t, center, width):
    return np.exp(-((t - center) / width) ** 2)


def add(track, when, clip):
    ix = int(when * RATE)
    n = min(len(clip), len(track) - ix)
    track[ix:ix + n] += clip[:n]


def write(name, samples, rms_db, peak_db, loop=False):
    audio = sosfilt(butter(4, 4600, fs=RATE, output='sos'), samples)
    if loop:
        # The tail crosses over into the head before the wrap point.
        n = int(.75 * RATE)
        phase = np.linspace(0, np.pi / 2, n)
        audio[:n] = audio[:n] * np.sin(phase) + audio[-n:] * np.cos(phase)
        audio = audio[:-n]
    else:
        audio[:66] *= np.linspace(0, 1, 66)
        audio[-440:] *= np.linspace(1, 0, 440)
    gain = min(10 ** (rms_db / 20) / np.std(audio),
               10 ** (peak_db / 20) / np.max(abs(audio)))
    wavfile.write(Path(__file__).with_name(name + '.wav'),
                  RATE, (audio * gain * 32767).astype('<i2'))


def recording(name, digest, seconds, low, high):
    path = args.recordings / name
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError("Use the credited original recording for " + name)
    raw = subprocess.check_output([
        'ffmpeg', '-loglevel', 'error', '-i', str(path), '-ac', '1',
        '-ar', str(RATE), '-t', str(seconds), '-f', 'f32le', '-',
    ])
    sound = np.frombuffer(raw, dtype='<f4')
    sound = sosfilt(butter(3, [low, high], fs=RATE, btype='bandpass', output='sos'), sound)
    return sound / np.std(sound)


# Keep the soft movement in the wind. A light rustle follows the same
# swells, baked into a single file so it can't accumulate at rest.
wind = recording('wind.ogg', 'cfdc81be69cd5f434ebfeb708bdf094725f3052d76691f550ff0e10eee3e32d2',
                 14, 95, 2750)
t = timeline(14)
gust = sosfilt(butter(2, 1.4, fs=RATE, output='sos'), abs(wind))
leaves = band(t, 700, 2600) * np.clip(gust, 0, 1.4)
write('canopy', wind + .28 * leaves, -18, -3, loop=True)

stream = recording('stream.ogg', 'ce372c5db561168636647dd7d4aac39ef1785ae5d415ad0e589186ce1b7c5796',
                   15, 81, 2400)
# Limit isolated bubbles before level matching, to keep the river present
# without letting an occasional peak dominate the whole loop.
stream = 3 * np.tanh(stream / 3)
write('river', stream, -17.5, -3, loop=True)

t = timeline(9.7)
rain = .47 * band(t, 230, 970) + .52 * band(t, 780, 2500) + .24 * band(t, 2300, 4400)
tick = timeline(.124)
for _ in range(51):
    tap = band(tick, 680, 2650) * hit(tick, .003, rand(.009, .032))
    add(rain, rand(0, t[-1]), rand(.14, .8) * tap)
write('shower', rain, -17.5, -2, loop=True)

t = timeline(11.6)
drips = np.zeros_like(t)
for when in (1.65, 4.8, 5.23, 9.42):
    drop = np.sin(2 * np.pi * rand(460, 870) * tick * (1 + tick * 2.6))
    drop += .72 * band(tick, 470, 2240)
    add(drips, when, drop * hit(tick, .002, .018) * rand(.53, 1))
write('drips', drips, -35, -7, loop=True)

t = timeline(5.8)
rumble = band(t, 37, 107) + band(t, 160, 240) * .14
rumble *= hit(t, .12, 1.6) * (.4 + np.cos(t * 7.5) ** 2 * .27 + np.sin(t * 2.4) ** 4)
rumble += band(t, 120, 950) * hit(t, .018, .32) * .42
write('thunder', rumble, -19, -3)

# Single impacts shorter than the quickest stride. A resonant board,
# folded leaves, a splash or a scuff shape the same soft landing.
t = timeline(.224)
heel = band(t, 68, 182) * hit(t, .005, .036)
wood = sum(np.sin(2 * np.pi * f * t) * hit(t, .004, 9 / f)
           for f in (102, 163, 370, 435))
write('boards', heel + wood * .64 + band(t, 360, 1100) * hit(t, .004, .02),
      -18.5, -5)
# A short part of the recorded leaf crunch, quieter and muffled when wet.
rustle = recording('rustle08.flac', 'c9130555f50f85c36c0eb1604bc9a95afde7e8e0853a321737904a048d8e97b7',
                   1.8, 240, 4900)
folds = rustle[int(.06 * RATE):int(.06 * RATE) + len(t)] * swell(t, .062, .052)
write('litter', heel + .43 * folds, -19, -6)
damp = sosfilt(butter(3, 1160, fs=RATE, output='sos'), folds)
write('wet_litter', heel + .41 * damp + .22 * band(t, 215, 810) * swell(t, .061, .026),
      -19.5, -6)
grit = band(t, 940, 3450) * (swell(t, .048, .021) + .74 * swell(t, .092, .039))
write('sand', .79 * heel + .28 * grit, -19.5, -6)
wash = band(t, 225, 1140) * hit(t, .01, .059)
spray = band(t, 970, 2620) * swell(t, .068, .039)
splash = stream[RATE:RATE + len(t)] * swell(t, .084, .044)
write('water', heel + .64 * wash + .35 * splash + .15 * spray, -19, -5)
write('soil', heel + .4 * band(t, 245, 1150) * hit(t, .008, .036), -18.5, -5)
brush = rustle[RATE:RATE + len(t)] * swell(t, .091, .042)
write('brush', sosfilt(butter(2, 2550, fs=RATE, output='sos'), brush), -21, -6)
