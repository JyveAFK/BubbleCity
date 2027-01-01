"""Makes the placeholder sounds in bubble_city/sound/ from nothing: shaped noise, tones and echoes, no recordings.

Needs Python 3 with numpy, ffmpeg, Godot, and a copy of JyveStretch (https://github.com/JyveAFK/JyveStretch),
which stretches the industrial, corporate and nightclub sounds. From the project folder:

    python3 bubble_city/tools/sounds/make_sounds.py --jyvestretch=../JyveStretch [--godot=godot] [--only=till,sea]

The loops have no seam: noise is made as a whole number of waves over the loop, and everything laid on
top (drops, bells, echoes) wraps round its end. The same run always gives the same sounds.
"""
import argparse
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sound")
rng = np.random.default_rng(1)


# ---------------------------------------------------------------- parts

def noise(seconds, curve):
    """Noise that loops, its loudness by frequency (Hz) given by curve(array)."""
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    spectrum = curve(np.maximum(f, 1.0)) * np.exp(2j * np.pi * rng.random(f.size))
    spectrum[0] = 0.0
    out = np.fft.irfft(spectrum, n)
    return out / np.sqrt(np.mean(out ** 2))


def band(low, high, slope=0.0, steep=4):
    """A curve that lets low to high Hz through; slope -0.5 is pink, -1 brown."""
    return lambda f: (f / low) ** slope / np.sqrt((1 + (low / f) ** (2 * steep)) * (1 + (f / high) ** (2 * steep)))


def peaks(centres, narrow=18.0):
    return lambda f: sum(a / (1 + ((f - c) / (c / narrow)) ** 2) for c, a in centres)


def swell(seconds, waves, low, high=1.0):
    """A slow loudness that loops: about this many waves over the loop, from low to high."""
    n = int(seconds * RATE)
    t = np.arange(n) / n
    out = np.zeros(n)
    for k in range(1, waves + 1):
        out += np.sin(2 * np.pi * (k * t + rng.random())) * rng.uniform(0.4, 1.0)
    out = (out - out.min()) / (out.max() - out.min())
    return low + (high - low) * out


def tone(seconds, freq, decay=None, attack=0.002):
    t = np.arange(int(seconds * RATE)) / RATE
    out = np.sin(2 * np.pi * freq * t)
    if decay:
        out *= np.exp(-t / decay)
    return out * np.minimum(t / attack, 1.0)


def bell(seconds, freq, decay, partials=((1, 1), (2.0, .6), (2.4, .45), (3.0, .3), (4.5, .22), (5.33, .15))):
    return sum(a * tone(seconds, freq * p, decay / (1 + 0.5 * (p - 1))) for p, a in partials)


def lay(track, sound, at, gain=1.0):
    """Adds sound to track from at (seconds), wrapping round its end."""
    index = (int(at * RATE) + np.arange(sound.size)) % track.size
    np.add.at(track, index, sound * gain)


def echo(track, seconds, wet, low=200.0, high=5000.0):
    """Echoes like a big space, wrapping round the loop's end."""
    n = track.size
    m = min(int(seconds * 3 * RATE), n)
    tail = rng.standard_normal(m) * np.exp(-np.arange(m) / RATE / seconds * 2.3)
    tail /= np.sqrt(np.sum(tail ** 2))
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / RATE), 1.0)
    return track + wet * np.fft.irfft(np.fft.rfft(track) * np.fft.rfft(tail, n) * band(low, high)(f), n)


def drops(seconds, count, low, high, loud=1.0):
    """Many small drops: short falling pings."""
    out = np.zeros(int(seconds * RATE))
    for _ in range(count):
        lay(out, tone(0.03, np.exp(rng.uniform(np.log(low), np.log(high))), rng.uniform(0.002, 0.006), 0.0005),
            rng.random() * seconds, loud * rng.random() ** 2)
    return out


def drip(freq):
    t = np.arange(int(0.12 * RATE)) / RATE
    return np.sin(2 * np.pi * (freq * t + freq * 2.2 * t * t)) * np.exp(-t / 0.022) * np.minimum(t / 0.001, 1)


def sweep(freqs):
    """A tone following an array of frequencies."""
    return np.sin(2 * np.pi * np.cumsum(freqs) / RATE)


def both(make):
    """Left and right made apart, so the sound is wide."""
    return np.stack([make(), make()], 1)


def silence(seconds):
    return np.zeros(int(seconds * RATE))


# ---------------------------------------------------------------- weather and places (stereo loops)

def rain_light():
    s = 23.0
    return both(lambda: noise(s, band(1200, 8000, -0.4)) * swell(s, 6, 0.75) * 0.25 + drops(s, 2600, 1800, 7000, 0.9))


def rain_heavy():
    s = 27.0
    return both(lambda: noise(s, band(250, 9000, -0.45, 2)) * swell(s, 7, 0.8) + noise(s, band(80, 400, -0.5)) * 0.35
        + drops(s, 5000, 900, 6000, 1.5))


def city_hum():
    s = 41.0
    def side():
        out = noise(s, band(70, 380, -0.6, 2)) * swell(s, 5, 0.7) + noise(s, band(300, 1100, -1.0, 2)) * 0.35 * swell(s, 9, 0.4)
        # Far-off traffic, passing.
        for _ in range(9):
            n = rng.uniform(4, 9)
            lay(out, noise(n, band(150, 700, -0.8, 2)) * np.sin(np.linspace(0, np.pi, int(n * RATE))) ** 2, rng.random() * s, rng.uniform(0.15, 0.4))
        return out
    t = np.arange(int(s * RATE)) / RATE
    mains = sum(a * np.sin(2 * np.pi * f * t) for f, a in ((50, .2), (100, .16), (200, .04)))
    return both(side) + mains[:, None]


def wind():
    s = 37.0
    return both(lambda: noise(s, band(60, 260, -0.6, 2)) * swell(s, 5, 0.3) + noise(s, peaks(((310, 1), (420, .7)), 5)) * swell(s, 8, 0.02, 0.6)
        + noise(s, band(600, 2500, -1.0, 2)) * swell(s, 11, 0.02, 0.2))


def sea():
    s = 31.0
    def side():
        out = noise(s, band(90, 500, -0.7, 2)) * 0.3 * swell(s, 6, 0.4)
        for _ in range(17):
            n = rng.uniform(1.6, 3.5)
            t = np.linspace(0, 1, int(n * RATE))
            lay(out, noise(n, band(300, 3200, -0.7, 2)) * np.sin(np.pi * t ** 0.6) ** 2, rng.random() * s, rng.uniform(0.3, 0.9))
        return out
    return both(side)


def eixample():
    """Homes: fans and air conditioners in the courtyards, a door now and then."""
    s = 33.0
    t = np.arange(int(s * RATE)) / RATE
    def side():
        fan = sum(np.sin(2 * np.pi * round(f * s) / s * t + rng.random() * 6) * a for f, a in ((98, .5), (147, .35), (196, .3), (293, .12)))
        out = fan * swell(s, 4, 0.5) * 0.5 + noise(s, band(200, 1500, -0.7, 2)) * 0.5
        for _ in range(4):
            lay(out, noise(0.4, band(60, 350, -0.5)) * np.exp(-np.arange(int(0.4 * RATE)) / RATE / 0.05), rng.random() * s, rng.uniform(0.5, 1.2))
        return echo(out, 0.8, 0.5)
    return both(side)


def gothic():
    """Narrow stone lanes: hollow wind, drips, a far bell."""
    s = 43.0
    far = silence(s)
    lay(far, bell(9, 174, 3.2), 6.0, 0.5)
    lay(far, bell(9, 174, 3.2), 10.5, 0.4)
    def side():
        out = noise(s, peaks(((185, 1), (277, .8), (415, .5)), 14)) * swell(s, 7, 0.08) + noise(s, band(70, 220, -0.6, 2)) * 0.25
        wet = silence(s)
        for _ in range(16):
            lay(wet, drip(rng.uniform(900, 2000)), rng.random() * s, rng.uniform(0.3, 1.0))
        return out + echo(wet, 1.6, 1.2) + echo(far * 0.5, 3.0, 2.0, 100, 900)
    return both(side)


def fringe():
    """Bars and small businesses: voices with no words, a transformer, loose metal."""
    s = 35.0
    t = np.arange(int(s * RATE)) / RATE
    def side():
        out = silence(s)
        for _ in range(9):
            pitch = rng.uniform(1.0, 1.7)
            voice = noise(s, peaks(((130 * pitch, .8), (480 * pitch, 1), (1150 * pitch, .35), (2300, .1)), 6))
            out += voice * swell(s, 60, 0.0) ** 3 * swell(s, 4, 0.1) * 0.5
        out = echo(out, 0.7, 0.8, 200, 2000) * 0.8
        rattle = silence(s)
        for _ in range(4):
            at = rng.random() * s
            for k in range(rng.integers(3, 8)):
                lay(rattle, bell(0.35, rng.uniform(700, 1500), 0.05), at + k * rng.uniform(0.05, 0.12), rng.uniform(0.1, 0.4))
        return out + echo(rattle, 0.9, 0.7) + noise(s, band(60, 300, -0.8, 2)) * 0.35
    return both(side) + (0.13 * np.sin(2 * np.pi * 100 * t) + 0.05 * np.sin(2 * np.pi * 300 * t))[:, None]


def cricket(seconds, freq, count):
    out = silence(seconds)
    for k in range(count):
        for p in range(3):
            n = int(0.017 * RATE)
            lay(out, np.sin(2 * np.pi * freq * np.arange(n) / RATE) * np.hanning(n), (k + rng.uniform(0, .08)) * seconds / count + p * 0.028)
    return out


def open_park():
    s = 29.0
    return both(lambda: noise(s, band(1500, 7000, -0.6, 2)) * swell(s, 9, 0.12) * 0.7 + noise(s, band(80, 400, -0.8, 2)) * 0.4
        + cricket(s, rng.uniform(3900, 4300), 31) * 0.5)


def country():
    s = 32.0
    def side():
        out = noise(s, band(100, 700, -0.8, 2)) * 0.25 * swell(s, 5, 0.3)
        for k in range(5):
            out += cricket(s, rng.uniform(3600, 5000), int(rng.integers(28, 60))) * rng.uniform(0.2, 0.9) * swell(s, 4, 0.2)
        return echo(out, 0.5, 0.2)
    return both(side)


def waterfront():
    """The working port: water on the quay, straining ropes, a buoy and a far horn."""
    s = 47.0
    far = silence(s)
    t = np.arange(int(4.5 * RATE)) / RATE
    horn = sum(np.sin(2 * np.pi * 82 * k * t) / k for k in (1, 2, 3, 4)) * np.minimum(t / 0.5, 1) * np.minimum((4.5 - t) / 0.9, 1)
    lay(far, horn, 20.0, 0.35)
    for at in (3.0, 4.4, 7.1, 31.0, 32.7, 41.2):
        lay(far, bell(4, 523, 1.0), at, 0.12)
    far = echo(far, 3.5, 1.3, 60, 1500)
    def side():
        out = noise(s, band(80, 400, -0.7, 2)) * 0.4 * swell(s, 6, 0.4)
        for _ in range(22):
            n = rng.uniform(1.0, 2.4)
            lay(out, noise(n, band(350, 2600, -0.6, 2)) * np.sin(np.pi * np.linspace(0, 1, int(n * RATE)) ** 0.5) ** 2, rng.random() * s, rng.uniform(0.2, 0.7))
        for _ in range(4):
            n = int(rng.uniform(0.7, 1.4) * RATE)
            f = rng.uniform(150, 260) * (1 + 0.25 * np.sin(np.linspace(0, 3, n)))
            lay(out, np.sign(sweep(f)) * 0.3 * np.hanning(n) * (0.5 + 0.5 * np.sin(np.arange(n) / RATE * 2 * np.pi * 23)), rng.random() * s, 0.35)
        return out + far
    return both(side)


def birds():
    s = 39.0
    singers = [(rng.uniform(2300, 4800), rng.random(), rng.integers(2, 6)) for _ in range(9)]
    left, right = silence(s), silence(s)
    for freq, pan, notes in singers:
        for _ in range(rng.integers(5, 9)):
            at, loud = rng.random() * s, rng.uniform(0.15, 0.7)
            for k in range(notes):
                n = int(rng.uniform(0.06, 0.16) * RATE)
                x = np.linspace(0, 1, n)
                note = sweep(freq * (1 + 0.18 * np.sin(2 * np.pi * x * rng.uniform(0.5, 2.0)) + 0.1 * k / notes)) * np.hanning(n) * loud
                lay(left, note, at + k * 0.17, 1 - pan)
                lay(right, note, at + k * 0.17, pan)
    return np.stack([echo(left, 1.2, 0.5, 800, 7000), echo(right, 1.2, 0.5, 800, 7000)], 1) + both(lambda: noise(s, band(200, 900, -0.8, 2)) * 0.03)


def drains():
    s = 34.0
    def side():
        out = silence(s)
        for _ in range(38):
            lay(out, drip(rng.uniform(600, 1700)), rng.random() * s, rng.uniform(0.2, 1.0))
        trickle = noise(s, band(500, 2600, -0.5, 2)) * swell(s, 300, 0.1) * 0.12
        return echo(out + trickle, 2.2, 1.6, 150, 3500) + noise(s, peaks(((62, 1), (93, .6), (124, .4)), 8)) * 0.18
    return both(side)


def subway():
    s = 38.0
    t = np.arange(int(s * RATE)) / RATE
    def side():
        out = noise(s, band(65, 300, -0.5, 2)) * 0.6 + noise(s, band(250, 1400, -0.9, 2)) * 0.3
        for _ in range(2):
            n = rng.uniform(8, 11)
            lay(out, noise(n, band(35, 240, -0.7, 2)) * np.sin(np.linspace(0, np.pi, int(n * RATE))) ** 2, rng.random() * s, 1.1)
        return echo(out, 1.8, 0.5, 60, 1500)
    return both(side) + (0.08 * np.sin(2 * np.pi * 120 * t) + 0.05 * np.sin(2 * np.pi * 240 * t))[:, None]


# ---------------------------------------------------------------- stretched by JyveStretch

def source_industrial():
    """Struck metal over a motor."""
    out = silence(6.0)
    for at, f in ((0.0, 98), (1.4, 131), (2.9, 87), (4.2, 147)):
        lay(out, bell(2.5, f, 1.1, ((1, 1), (1.51, .7), (2.32, .5), (3.44, .4), (5.1, .2))), at)
    t = np.arange(out.size) / RATE
    return out + 0.5 * np.sign(np.sin(2 * np.pi * 49 * t)) * (0.7 + 0.3 * np.sin(2 * np.pi * 6 * t)) + noise(6.0, band(100, 900, -0.8, 2)) * 0.2


def source_corporate():
    """Glass and brass, wide and cold."""
    out = silence(6.0)
    for at, f in ((0.0, 110), (0.8, 165), (1.7, 220), (2.6, 247), (3.6, 330), (4.5, 494)):
        lay(out, bell(3.0, f, 1.6, ((1, 1), (2, .35), (3, .12))), at, 0.8)
    return out


def source_club():
    """A crowd and an organ, all wrong."""
    t = np.arange(int(6.0 * RATE)) / RATE
    out = sum(np.sign(np.sin(2 * np.pi * f * (1 + 0.004 * np.sin(2 * np.pi * 0.5 * t)) * t)) * a for f, a in ((55, 1), (82.5, .7), (117, .5), (156, .35)))
    return out * 0.4 + noise(6.0, peaks(((500, 1), (900, .6), (1500, .3)), 5)) * swell(6.0, 20, 0.1) * 0.8


STRETCHED = {
    "industrial": (source_industrial, 40, "fltStretch=30 fltPitchSemitones=0 intBlurBins=3 fltLowpassHz=1800"),
    "corporate": (source_corporate, 45, "fltStretch=45 fltPitchSemitones=0 intBlurBins=4 fltLowpassHz=3500"),
    "club": (source_club, 28, "fltStretch=35 fltPitchSemitones=-3 intBlurBins=5 fltLowpassHz=700"),
}


def after_industrial(x):
    """Far-off machines over the stretched drone."""
    s = x.shape[0] / RATE
    work = silence(s)[:x.shape[0]]
    for k in range(20):
        lay(work, bell(0.7, 210 + 30 * (k % 2), 0.12, ((1, 1), (2.7, .5), (4.1, .3))), k * s / 20, 0.12)
    work = np.resize(echo(work, 1.8, 1.0, 100, 1800), x.shape[0])
    return x / np.sqrt(np.mean(x ** 2)) + work[:, None]


def after_club(x):
    s = x.shape[0] / RATE
    return x.mean(1, keepdims=True) * swell(s, 40, 0.25)[:x.shape[0], None]


AFTER = {"industrial": after_industrial, "club": after_club}


# ---------------------------------------------------------------- close up (mono)

def neon():
    s = 6.0
    t = np.arange(int(s * RATE)) / RATE
    buzz = sum(np.sin(2 * np.pi * 100 * k * t + k * k) / k ** 0.7 for k in range(1, 40))
    crackle = silence(s)
    for _ in range(26):
        lay(crackle, noise(0.02, band(2000, 9000)) * np.hanning(int(0.02 * RATE)), rng.random() * s, rng.uniform(0.3, 2.0))
    return buzz * swell(s, 40, 0.6) * 0.5 + crackle


def steam():
    s = 9.0
    return noise(s, band(1800, 11000, -0.2, 2)) * swell(s, 5, 0.25) + noise(s, band(300, 1200, -0.5, 2)) * 0.2


def till():
    """The cash register: keys, the bell, the drawer and its coins."""
    out = silence(1.7)
    for at in (0.0, 0.11, 0.2):
        lay(out, noise(0.05, band(900, 5000)) * np.exp(-np.arange(int(0.05 * RATE)) / RATE / 0.008), at, 0.35)
    lay(out, bell(1.2, 2093, 0.35), 0.34, 0.5)
    lay(out, noise(0.3, band(200, 1800, -0.5)) * np.hanning(int(0.3 * RATE)), 0.42, 0.35)
    for _ in range(22):
        lay(out, bell(0.12, rng.uniform(3200, 7200), 0.02), 0.62 + rng.random() ** 1.5 * 0.5, rng.uniform(0.04, 0.2))
    return out


def shop_bell():
    out = silence(2.0)
    for at, f, a in ((0.0, 2637, .6), (0.13, 2349, .5), (0.3, 2637, .3), (0.44, 2349, .2)):
        lay(out, bell(1.4, f, 0.3), at, a)
    return out


def news():
    """The phone's chime for the news: three rising notes."""
    out = silence(1.8)
    for at, f, a in ((0.0, 784, .55), (0.14, 988, .55), (0.28, 1319, .7)):
        lay(out, bell(1.4, f, 0.35, ((1, 1), (2.0, .35), (3.0, .12))), at, a)
    return out


def shop_door():
    """A bolt, hinges and a door falling to."""
    out = silence(1.6)
    lay(out, noise(0.06, band(700, 4000)) * np.exp(-np.arange(int(0.06 * RATE)) / RATE / 0.01), 0.0, 0.5)
    n = int(0.6 * RATE)
    lay(out, np.sign(sweep(np.linspace(420, 610, n))) * np.hanning(n), 0.15, 0.05)
    lay(out, noise(0.5, band(60, 500, -0.5)) * np.exp(-np.arange(int(0.5 * RATE)) / RATE / 0.07), 0.95, 0.9)
    return out


def whoosh():
    """A car going by a hand's breadth away: air that swells, brightens and drops off."""
    n = int(0.75 * RATE)
    t = np.arange(n) / n
    swell_in = np.interp(t, (0.0, 0.32, 0.45, 1.0), (0.0, 0.8, 1.0, 0.0)) ** 2.2
    bright = np.interp(t, (0.0, 0.4, 1.0), (0.1, 1.0, 0.0)) ** 1.5
    return (noise(0.75, band(140, 700, -0.5)) * (1 - 0.5 * bright) + 0.7 * noise(0.75, band(700, 3200, -0.5)) * bright) * swell_in


def delivered():
    """A run up of bells to a bright chord, and coins."""
    out = silence(2.4)
    for i, f in enumerate((784, 988, 1175, 1568)):
        lay(out, bell(0.9, f, 0.22), i * 0.09, 0.5)
    for f in (1568, 1976, 2349):
        lay(out, bell(1.8, f, 0.5), 0.4, 0.42)
    for _ in range(26):
        lay(out, bell(0.12, rng.uniform(3200, 7200), 0.02), 0.5 + rng.random() * 0.9, rng.uniform(0.04, 0.16))
    return out * np.minimum(np.arange(out.size)[::-1] / RATE / 0.3, 1)


def far_away(x, seconds):
    out = np.concatenate([x, silence(seconds)])
    return echo(out, 3.0, 1.6, 200, 1600) * np.minimum(np.arange(out.size)[::-1] / RATE / 1.5, 1)


def siren_wail():
    t = np.arange(int(13 * RATE)) / RATE
    x = sweep(560 + 420 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 4.3)))
    return far_away((x + 0.3 * x ** 3) * np.sin(np.pi * t / 13) ** 0.8, 4)


def siren_two_tone():
    t = np.arange(int(11 * RATE)) / RATE
    x = sweep(np.where((t / 0.55).astype(int) % 2 == 0, 440.0, 587.0))
    return far_away((x + 0.3 * x ** 3) * np.sin(np.pi * t / 11) ** 0.8, 4)


BEDS = {"rain_light": rain_light, "rain_heavy": rain_heavy, "city_hum": city_hum, "wind": wind, "sea": sea, "eixample": eixample,
    "gothic": gothic, "fringe": fringe, "open": open_park, "country": country, "waterfront": waterfront, "birds": birds,
    "drains": drains, "subway": subway, "industrial": None, "corporate": None}
CLOSE = {"neon": neon, "steam": steam, "club": None, "till": till, "shop_bell": shop_bell, "shop_door": shop_door, "news": news,
    "siren_wail": siren_wail, "siren_two_tone": siren_two_tone, "whoosh": whoosh, "delivered": delivered}
# Played once, not round and round.
ONCE = ("till", "shop_bell", "shop_door", "news", "siren_wail", "siren_two_tone", "whoosh", "delivered")


# ---------------------------------------------------------------- files

def write_wav(path, x):
    x = x if x.ndim == 2 else x[:, None]
    with wave.open(path, "wb") as f:
        f.setnchannels(x.shape[1])
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def read_wav(path):
    with wave.open(path, "rb") as f:
        return np.frombuffer(f.readframes(f.getnframes()), "<i2").reshape(-1, f.getnchannels()) / 32768.0


def level(x):
    """The same loudness for all (how loud each one plays is in sound_settings.tres), with room at the top."""
    x = x * (0.09 / np.sqrt(np.mean(x ** 2)))
    top = np.abs(x).max()
    return np.tanh(x / 0.8) * 0.8 if top > 0.8 else x


def start_quiet(x):
    """Turns a loop to start where it is quietest: Ogg is least exact at a file's two ends."""
    mono = x.reshape(x.shape[0], -1)
    power = np.fft.irfft(np.fft.rfft((mono ** 2).sum(1)) * np.fft.rfft(np.hanning(RATE // 20), x.shape[0]), x.shape[0])
    return np.roll(x, -(int(np.argmin(power)) - RATE // 40), axis=0)


def stretch(name, options, folder):
    make, seconds, settings = STRETCHED[name]
    source, baked = os.path.join(folder, name + "_in.wav"), os.path.join(folder, name + "_out.wav")
    x = make()
    write_wav(source, x / np.abs(x).max() * 0.8)
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "stretch.gd")
    subprocess.run([options.godot, "--headless", "--path", os.path.abspath(options.jyvestretch), "-s", script, "--",
        source, baked, str(seconds)] + settings.split(), check=True)
    out = read_wav(baked)
    return AFTER[name](out) if name in AFTER else out


def main():
    global rng
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--jyvestretch", default="../JyveStretch")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--only", default="", help="names, with commas between")
    options = parser.parse_args()
    only = options.only.split(",") if options.only else []
    with tempfile.TemporaryDirectory() as folder:
        for where, sounds in (("beds", BEDS), ("close", CLOSE)):
            os.makedirs(os.path.join(OUT, where), exist_ok=True)
            for name, make in sounds.items():
                if only and name not in only:
                    continue
                # Its own numbers, so changing one sound leaves the others alone.
                rng = np.random.default_rng(list(name.encode()))
                x = level(make() if make else stretch(name, options, folder))
                if name not in ONCE:
                    x = start_quiet(x)
                raw = os.path.join(folder, name + ".wav")
                write_wav(raw, x)
                ogg = os.path.join(OUT, where, name + ".ogg")
                subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-c:a", "libvorbis", "-q:a", "3",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", ogg], check=True)
                print("%-15s %5.1f s  %4d KB" % (name, x.shape[0] / RATE, os.path.getsize(ogg) // 1024))


if __name__ == "__main__":
    main()
