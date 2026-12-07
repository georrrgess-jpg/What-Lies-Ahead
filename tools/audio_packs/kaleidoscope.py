"""The Kaleidoscope (secondary): a brass-and-glass prism hand cannon that lobs
heavy glass marbles. A deep brassy 'thoonk' with a glass ring for the shot, a
crashing tinkle of glass for the burst with a rising chime of the nova over
it, glassy tinks for the shards and the jewels, ratcheting threads for the
tube, and the cartridge swap for the reload. All names start with "kd_"
(audio/mix.d/kaleidoscope.tres puts them in their categories).

    python tools/gen_audio.py kaleidoscope
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx

## The nova's chord: a bright major spread, low to high (Hz).
CHIME = (1046.5, 1318.5, 1568.0, 2093.0, 2637.0)


def _ping(freq, d, gain=1.0):
    """A struck glass: a pure partial with inharmonic shimmer, fast attack, long ring."""
    return additive(freq, d, [(1.0, 1.0, 0.9), (2.32, 0.35, 0.35), (4.25, 0.15, 0.12), (6.8, 0.06, 0.06)]) \
        * adsr(d, 0.0008, d, 1.0, 0.02) * gain


def _tinkle(d, seed, count, low=2400, high=7200, gain=1.0):
    """Shards of glass falling: many short pings scattered over `d` seconds, thinning out."""
    rng = np.random.default_rng(seed)
    out = silence(d)
    for _ in range(count):
        at = (rng.random() ** 1.8) * d * 0.85
        f = rng.uniform(low, high)
        place(out, _ping(f, rng.uniform(0.05, 0.16), rng.uniform(0.25, 0.6)), at, 1.0 - 0.6 * at / d)
    return out * gain


def kd_fire():
    """The trigger: a deep brassy 'thoonk' of a marble leaving a tube, a glass ring over it."""
    d = 0.5
    out = _sub_thump(150, 52, d, 0.11) * 1.4
    place(out, filt(noise(0.06), high=500, low=4200) * env(0.06, 0.0005, 0.03, power=2.0) * 0.8, 0.0, 1.0)
    place(out, sweep(520, 180, 0.16, "tri", 0.8) * env(0.16, 0.002, 0.14, power=1.6) * 0.45, 0.0, 1.0)
    place(out, _ping(1568.0, 0.4, 0.22) + _ping(2349.0, 0.4, 0.12), 0.012, 1.0)
    return fx.fire(out, 9101, 2400, 0.6, (120, 48, 0.12, 1.1), 0.36, 0.05, 0.3, 1.3, 8500)


def kd_shatter():
    """The marble bursts: a glassy crack and thud, then a crashing cascade of tinkling glass."""
    d = 0.9
    out = _sub_thump(130, 46, d, 0.09) * 1.1
    place(out, filt(noise(0.07), high=1800, low=9000) * env(0.07, 0.0004, 0.04, power=2.0) * 1.0, 0.0, 1.0)
    place(out, band(noise(0.22), 4200, 2400) * env(0.22, 0.001, 0.12, power=2.6) * 0.3, 0.004, 1.0)
    place(out, _tinkle(0.85, 9111, 30, 1800, 5600, 0.28), 0.008, 1.0)
    return fx.fire(out, 9112, 3600, 0.7, (110, 44, 0.1, 0.9), 0.45, 0.06, 0.32, 1.25, 9500, 0.25)


def kd_nova():
    """The nova blooms: a fast rising glass-chime arpeggio with a soft shimmer under it."""
    d = 1.1
    out = silence(d)
    for i, f in enumerate(CHIME):
        place(out, _ping(f, 0.7, 0.38), 0.03 + i * 0.045, 1.0)
    shimmer = band(noise(0.8), 6800, 2400) * env(0.8, 0.05, 0.8, power=1.4, release=0.2) * 0.08
    place(out, shimmer, 0.02, 1.0)
    return filt(out, low=10000)


def kd_glint():
    """One glassy tink (a shard's ricochet, a jewel lighting; the game sets the pitch)."""
    d = 0.22
    out = _ping(2793.0, d, 0.7)
    place(out, _ping(4186.0, d * 0.7, 0.2), 0.0, 1.0)
    return filt(out, low=10000)


def kd_unscrew():
    """The tube spinning on its brass threads: a run of ratchet clicks that speeds up and stops."""
    d = 0.4
    out = silence(d)
    t = 0.0
    k = 0
    while t < d - 0.03:
        fx.place_at(out, fx.tick(9121 + k, 3000 + 300 * (k % 3), gain=0.9), t)
        t += 0.042 * (1.0 - 0.45 * t / d)
        k += 1
    place(out, band(noise(d), 1800, 900) * env(d, 0.02, d, power=1.0, release=0.05) * 0.12, 0.0, 1.0)
    return filt(out, low=9000)


def kd_reload():
    """The cartridge swap: the spent drum pops free and clinks away, the fresh one
    prints in with a glassy sweep and seats with a brass clack."""
    out = silence(1.4)
    fx.place_at(out, fx.latch(9131, 300, 0.8), 0.59)
    place(out, _ping(1975.0, 0.25, 0.15), 0.61, 1.0)
    place(out, _tinkle(0.3, 9132, 6, 2200, 4800, 0.2), 0.75, 1.0)
    fx.place_at(out, fx.holo(0.28, 700, 1700, 9133, 0.3), 0.84)
    fx.place_at(out, fx.latch(9134, 220, 1.0), 1.24)
    return filt(out, low=9000)


def kd_equip():
    """Raised: a brass clack and the tube's glass ringing."""
    out = silence(0.5)
    place(out, clunk(240, 0.08, 0.7), 0.0, 1.0)
    fx.place_at(out, fx.tick(9141, 2400, gain=0.7), 0.0)
    place(out, _ping(1318.5, 0.4, 0.3), 0.06, 1.0)
    place(out, _ping(1975.5, 0.35, 0.2), 0.11, 1.0)
    return filt(out, low=9500)


SOUNDS = [kd_fire, kd_shatter, kd_nova, kd_glint, kd_unscrew, kd_reload, kd_equip]

VARIANTS = [(kd_fire, (0.96, 1.04)), (kd_shatter, (0.92, 1.08))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
