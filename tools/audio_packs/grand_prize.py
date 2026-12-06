"""The Grand Prize (grand_prize), a gold-plated .50 hand cannon: every shot is
a deep boom (a hard supersonic crack, a chest-deep sub drop, the
compensator's blast chuffing out of its ports and a long rolling tail in a
big room); the slide's slam is a heavy steel clack; the jackpot is a prize
bell with a little shower of coins. The reload (2.5 s) clicks the release,
drops the heavy magazine, prints a hologram one and slaps it home (the
slide's slam after an empty magazine is gp_slide, played by the reload
script only then). All names start with "gp_" (audio/mix.d/grand_prize.tres
puts the shot on "weapon" and the rest on "handling").

    python tools/gen_audio.py grand_prize
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx


def _ting(freq, d, gain=1.0, partials=((1.0, 1.0), (2.76, 0.45), (5.4, 0.2))):
    """A bright metal ting (its partials falling faster the higher they are)."""
    out = silence(d)
    for ratio, g in partials:
        out += tone(freq * ratio, d) * env(d, 0.0006, d / ratio ** 0.6, power=2.0) * g
    return out * gain


def _chuff(d, seed, gain=1.0):
    """The compensator's blast: a short low-mid noise burst through the ports."""
    return filt(fx.hiss(d, seed), high=180, low=2400) * env(d, 0.0008, d * 0.5, power=1.8) * gain


def gp_fire():
    """One .50 shot: crack, sub drop, port chuff, a long rolling tail."""
    d = 0.9
    out = _sub_thump(150, 58, d, 0.14) * 0.75
    place(out, _sub_thump(300, 90, 0.16, 0.05) * 0.7, 0.0, 1.0)
    place(out, _chuff(0.12, 9401, 1.1), 0.002, 1.0)
    place(out, filt(noise(d), high=500, low=3600) * env(d, 0.0003, 0.05, power=2.0) * 0.9, 0.0, 1.0)
    # The rolling tail: low rumble that comes back off far walls.
    tail = filt(fx.hiss(0.8, 9402), high=110, low=700) * env(0.8, 0.04, 0.5, power=1.4) * 0.7
    place(out, tail, 0.06, 1.0)
    shot = fx.fire(out, 9411, 2600, 1.0, (110, 50, 0.13, 0.9), 0.5, 0.09, 0.32, 1.45, 8200, 0.36)
    # Keep the chest-deep drop above the sub-bass mud the house mix leaves out.
    return filt(shot, high=62)


def gp_slide():
    """The slide dropping home: a heavy steel clack with a ring."""
    out = silence(0.3)
    place(out, clunk(170, 0.12, 0.9), 0.0, 1.0)
    fx.place_at(out, fx.tick(9421, 2600, 0.016, 1.4), 0.0)
    fx.place_at(out, fx.latch(9422, 150, 1.0), 0.004)
    place(out, _ting(2150, 0.22, 0.12), 0.002, 1.0)
    return filt(out, low=8500) * 1.2


def gp_equip():
    """Drawn: a heavy draw, a press of the slide and the safety thumbed off."""
    out = silence(0.5)
    place(out, filt(fx.hiss(0.2, 9431), high=900, low=4200) * env(0.2, 0.05, 0.12, power=1.6) * 0.3, 0.0, 1.0)
    place(out, clunk(190, 0.08, 0.45), 0.14, 1.0)
    fx.place_at(out, fx.tick(9432, 2300, 0.012, 0.8), 0.14)
    fx.place_at(out, fx.latch(9433, 200, 0.9), 0.36)
    fx.place_at(out, fx.tick(9434, 2900, 0.01, 0.7), 0.42)
    return filt(out, low=8000) * 1.3


def gp_reload():
    """Mag dump and slap (2.5 s): the release, the heavy magazine sliding out,
    the hologram printing in, the slap home and the grip taken again."""
    out = silence(2.5)
    fx.place_at(out, fx.tick(9441, 2400, 0.012, 1.0), 0.24)                          # the release
    place(out, filt(fx.hiss(0.18, 9442), high=1200, low=5200) * env(0.18, 0.01, 0.14, power=1.6) * 0.25, 0.26, 1.0)
    place(out, clunk(210, 0.07, 0.4), 0.42, 1.0)                                      # out of the well
    fx.place_at(out, fx.holo(0.55, 420, 1180, 9443, 0.18), 0.95)                      # the hologram prints in
    place(out, clunk(160, 0.1, 0.95), 1.74, 1.0)                                      # slapped home
    fx.place_at(out, fx.latch(9444, 190, 1.1), 1.74)
    place(out, _ting(1900, 0.18, 0.08), 1.745, 1.0)
    place(out, filt(fx.hiss(0.12, 9445), high=800, low=3000) * env(0.12, 0.02, 0.08, power=1.6) * 0.2, 2.3, 1.0)
    return filt(out, low=8000)


def gp_jackpot():
    """The rare inspect: a prize bell and a little shower of coins."""
    d = 1.3
    out = silence(d)
    # A struck bell's partials are inharmonic and crowded: no single whistle.
    bell = ((0.5, 0.6), (1.0, 0.55), (1.19, 0.5), (1.56, 0.45), (2.0, 0.35), (2.74, 0.25))
    place(out, _ting(1046.5, 1.2, 0.45, bell), 0.0, 1.0)
    place(out, _ting(1396.9, 1.0, 0.3, bell), 0.12, 1.0)
    rng = np.random.default_rng(9451)
    for i in range(9):
        at = 0.2 + i * 0.07 + rng.uniform(0.0, 0.03)
        place(out, _ting(rng.uniform(2600, 3400), 0.1, 0.1), at, 1.0)
        fx.place_at(out, fx.tick(9452 + i, 3200, 0.008, 0.35), at)
    return filt(out, low=9000)


SOUNDS = [gp_fire, gp_slide, gp_equip, gp_reload, gp_jackpot]

VARIANTS = [(gp_fire, (0.95, 1.05))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
