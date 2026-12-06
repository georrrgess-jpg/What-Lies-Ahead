"""The Hot Rod (hot_rod), a flame-painted lever-action rifle: every shot is a
heavy rifle boom with an engine backfire riding it (a burbly low pop and a
crackle out of the stacks) in a wide garage room; the lever throws down with
a ratcheting clack (the bolt back, the spent case pinging away) and slams
home with a chunky latch; a round thumbed through the side gate is a short
brass slide and a spring click. The reload start is the rifle rolled over
(a cloth rustle and a light knock); the draw is a throttle blip; the inspect revs the engine (a
throaty climb to the redline) and the rare one backfires a string of pops.
All names start with "hr_" (audio/mix.d/hot_rod.tres puts the shots on
"weapon" and the rest on "handling").

    python tools/gen_audio.py hot_rod
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx


def _backfire(seed, gain=1.0, pitch=95.0):
    """An engine backfire: a low, rounded pop with a burble and a spit of crackle."""
    d = 0.16
    rng = np.random.default_rng(seed)
    body = (tone(pitch, d, "tri") * 0.7 + sweep(pitch * 2.2, pitch * 0.8, d) * 0.4) * env(d, 0.001, 0.05, power=2.0)
    burble = filt(noise(d), high=120, low=900) * env(d, 0.002, 0.07, power=1.6) * 0.9
    crackle = (rng.uniform(0, 1, int(SR * d)) > 0.992).astype(float)
    crackle = filt(np.convolve(crackle, np.hanning(24), mode="same"), high=1400, low=6500) * env(d, 0.004, 0.09, power=1.4) * 1.4
    return (body + burble + crackle) * gain


def _clack(seed, pitch, gain=1.0, ring=1.0):
    """Steel on steel: a hard tick, a low body knock and a short ring."""
    d = 0.09
    out = silence(d)
    fx.place_at(out, fx.tick(seed, 2400, 0.012, 1.2), 0.0)
    place(out, clunk(pitch, 0.06, 0.6), 0.0, 1.0)
    for ratio, g in ((1.0, 0.18), (2.7, 0.08)):
        place(out, tone(pitch * 9.0 * ratio, d) * env(d, 0.0005, 0.03, power=2.2) * g * ring, 0.0, 1.0)
    return out * gain


def _ting(freq, d, gain=1.0):
    """A small brass ting (partials falling fast)."""
    out = silence(d)
    for ratio, g in ((1.0, 1.0), (2.41, 0.45), (3.96, 0.2)):
        out += tone(freq * ratio, d) * env(d, 0.0006, d / ratio ** 0.7, power=2.2) * g
    return out * gain


def _engine(d, f0, f1, seed, curve=1.0):
    """A throaty engine note gliding f0 -> f1: firing pulses (a low saw with a
    fast tremolo at the cylinder rate) through a growly band."""
    t = t_axis(d)
    f = f0 + (f1 - f0) * (t / d) ** curve
    phase = np.cumsum(f) / SR
    pulses = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * phase * 4.0))
    saw = 2.0 * (phase % 1.0) - 1.0
    rng = np.random.default_rng(seed)
    grit = filt(rng.uniform(-1, 1, len(t)), high=200, low=1600) * 0.35
    return filt((saw * 0.8 + grit) * (0.55 + 0.45 * pulses), high=45, low=2400)


def hr_fire():
    """One shot: a deep rifle boom, the backfire pop and crackle, a garage room tail."""
    d = 0.42
    out = _sub_thump(120, 42, d, 0.1) * 1.0
    place(out, _backfire(7101, 0.75, 88.0), 0.012, 1.0)
    place(out, filt(noise(d), high=500, low=3800) * env(d, 0.0003, 0.03, power=2.0) * 1.2, 0.0, 1.0)
    return fx.fire(out, 7111, 2600, 0.95, (110, 40, 0.12, 1.1), 0.3, 0.06, 0.28, 1.35, 7800, 0.35)


def hr_lever_open():
    """The lever thrown down: the bolt ratchets back, the case pings out."""
    d = 0.3
    out = silence(d)
    place(out, _clack(7121, 210, 1.0), 0.0, 1.0)
    fx.place_at(out, fx.tick(7122, 1900, 0.02, 0.7), 0.025)
    place(out, filt(noise(0.05), high=1500, low=5000) * env(0.05, 0.002, 0.03) * 0.25, 0.01, 1.0)
    place(out, _ting(2350, 0.07, 0.08), 0.07, 1.0)
    place(out, _ting(3300, 0.05, 0.05), 0.16, 1.0)
    return filt(out, low=8000)


def hr_lever_close():
    """The lever slammed home: the bolt runs forward and the lever latches."""
    d = 0.16
    out = silence(d)
    place(out, _clack(7131, 160, 1.15, ring=0.7), 0.0, 1.0)
    fx.place_at(out, fx.latch(7132, 190, 0.8), 0.018)
    return filt(out, low=7500)


def hr_shell_in():
    """A round thumbed through the gate: a short brass slide, the gate's spring click."""
    d = 0.14
    out = silence(d)
    place(out, filt(noise(0.06), high=1800, low=6000) * env(0.06, 0.004, 0.04, power=1.6) * 0.35, 0.0, 1.0)
    fx.place_at(out, fx.tick(7141, 2700, 0.01, 0.9), 0.045)
    place(out, clunk(330, 0.04, 0.35), 0.05, 1.0)
    place(out, _ting(3100, 0.06, 0.08), 0.05, 1.0)
    return filt(out, low=8000)


def hr_reload():
    """The rifle rolled over for loading: a cloth rustle and a light knock."""
    d = 0.3
    out = silence(d)
    place(out, filt(noise(0.2), high=700, low=3500) * env(0.2, 0.05, 0.12, power=1.4) * 0.3, 0.0, 1.0)
    place(out, clunk(180, 0.06, 0.4), 0.16, 1.0)
    return filt(out, low=6000)


def hr_rev():
    """The inspect rev: a blip of throttle climbing to the redline and dropping back."""
    d = 1.1
    up = _engine(0.6, 32.0, 92.0, 7151, curve=0.7) * env(0.6, 0.05, None, sustain=1.0)
    down = _engine(0.5, 92.0, 36.0, 7152, curve=0.5) * env(0.5, 0.0, 0.45, power=1.5)
    out = silence(d)
    place(out, up, 0.0, 0.9)
    place(out, down, 0.6, 0.9)
    return fade(out, 0.01, 0.08) * 0.9


def hr_backfire():
    """The rare inspect: a string of backfire pops out of the stacks."""
    d = 0.9
    out = silence(d)
    rng = np.random.default_rng(7160)
    at = 0.0
    for i in range(6):
        place(out, _backfire(7161 + i, 0.9 - 0.08 * i, 80.0 + rng.uniform(-10, 18)), at, 1.0)
        at += 0.07 + rng.uniform(0.0, 0.08)
    return fx.glue(fx.room(out, 7170, 0.25, 0.05, 0.25), 1.2, 7000)


def hr_equip():
    """Drawn: a short throttle blip (the view works the lever with its own sounds)."""
    d = 0.4
    out = silence(d)
    place(out, _engine(0.32, 38.0, 74.0, 7181, curve=0.6) * env(0.32, 0.02, 0.28, power=1.5) * 0.6, 0.0, 1.0)
    place(out, clunk(200, 0.05, 0.35), 0.0, 1.0)
    return fade(out, 0.004, 0.05)


SOUNDS = [hr_fire, hr_lever_open, hr_lever_close, hr_shell_in, hr_reload, hr_rev, hr_backfire, hr_equip]

VARIANTS = [(hr_fire, (0.95, 1.05)), (hr_shell_in, (0.94, 1.07)), (hr_lever_open, (0.95, 1.05))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
