"""The Flare Fun (flare_fun), a break-action flare pistol: the shot is a fat
hollow "thoomp" (a big-bore pop with a low punch) with the flare's rocket
hiss tearing away after it; a flare that strikes a zombie lands a smacking
thud with a fizz; fire catching is a soft "whumph" of air with crackle; a
flare landing burns with a sputtering sizzle that fades; the gun breaks open
with a latch click and a hinge clack, and snaps shut with a sharp clack. The
reload (1.45 s) breaks it open, pops the spent shell out with a hollow tock,
prints a hologram shell, thumbs it home, snaps the barrel shut and cocks the
hammer. The inspect's rare flourish is a little party-horn toot. All names
start with "ff_" (audio/mix.d/flare_fun.tres puts the shot on "weapon", the
fire and hits on "impact", the rest on "handling").

    python tools/gen_audio.py flare_fun
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx

RELOAD = 1.45


def _hiss_burn(d, seed, centre=3200.0, gain=1.0, sputter=0.0):
    """A burning flare: bright hiss, a rough low roar under it and, with
    `sputter`, random pops and gaps."""
    rng = np.random.default_rng(seed)
    n = fx.hiss(d, seed)
    out = band(n, centre, centre * 0.6) * 1.4 + filt(n, high=180, low=900) * 0.9
    if sputter > 0.0:
        hop = int(SR * 0.03)
        amp = np.repeat(rng.uniform(1.0 - sputter, 1.0, len(out) // hop + 1), hop)[:len(out)]
        amp = np.convolve(amp, np.hanning(400) / np.hanning(400).sum(), mode="same")
        out *= amp
        pops = (rng.uniform(0, 1, len(out)) > 0.9992).astype(float)
        out += filt(np.convolve(pops, np.hanning(60), mode="same"), high=900, low=5000) * 1.6 * sputter
    return out * gain


def _tock(pitch, seed, gain=1.0):
    """A hollow tube knock (a shell popping out, the barrel seating)."""
    d = 0.08
    out = (tone(pitch, d, "tri") * 0.7 + sweep(pitch * 1.6, pitch * 0.9, d) * 0.4) * env(d, 0.0006, 0.045, power=2.4)
    fx.place_at(out, fx.tick(seed, 2200, 0.01, 1.0), 0.0)
    return out * gain


def _clack(seed, pitch=260.0, gain=1.0):
    """Steel on steel: the barrel slamming home on the frame."""
    d = 0.12
    out = clunk(pitch, d, 0.7)
    fx.place_at(out, fx.tick(seed, 3000, 0.012, 1.6), 0.0)
    fx.place_at(out, fx.tick(seed + 1, 2000, 0.01, 0.8), 0.012)
    return out * gain


def ff_fire():
    """The shot: a fat big-bore pop, a low punch and the flare's hiss tearing away."""
    d = 0.55
    out = silence(d)
    place(out, _sub_thump(120, 42, 0.2, 0.09) * 1.1, 0.0, 1.0)
    pop = (tone(210, 0.1, "tri") * 0.7 + sweep(340, 150, 0.1) * 0.5) * env(0.1, 0.0006, 0.06, power=2.2)
    place(out, pop, 0.0, 0.9)
    tear = _hiss_burn(0.46, 9501, 2800, 0.55) * env(0.46, 0.01, 0.4, power=1.3)
    # The hiss leaves: it falls in pitch as the flare flies away.
    tear = filt(tear, low=6500) * np.linspace(1.0, 0.4, len(tear))
    place(out, tear, 0.02, 1.0)
    return fx.fire(out, 9511, 2400, 0.75, (110, 45, 0.11, 1.0), 0.22, 0.05, 0.26, 1.25, 8000, 0.3)


def ff_hit():
    """A flare striking a zombie: a smacking thud and a spray of fizz."""
    d = 0.32
    out = silence(d)
    place(out, _sub_thump(160, 60, 0.12, 0.05) * 0.9, 0.0, 1.0)
    place(out, filt(noise(0.05), high=400, low=3000) * env(0.05, 0.0005, 0.03, power=2.0), 0.0, 0.9)
    place(out, filt(_hiss_burn(0.28, 9521, 3600, 0.5, 0.6), low=7000) * env(0.28, 0.005, 0.24, power=1.5), 0.01, 1.0)
    return fx.glue(out, 1.2, 8500)


def ff_ignite():
    """Fire catching on a zombie: a soft whumph of air and a crackle."""
    d = 0.6
    out = silence(d)
    whoosh = filt(noise(0.35), high=260, low=1400) * env(0.35, 0.04, 0.3, power=1.6) * 1.6
    place(out, whoosh, 0.0, 1.0)
    place(out, _sub_thump(110, 70, 0.14, 0.08) * 0.2, 0.02, 1.0)
    crackle = filt(_hiss_burn(0.5, 9531, 2400, 0.4, 0.9), low=5500) * env(0.5, 0.05, 0.45, power=1.4)
    place(out, crackle, 0.06, 1.6)
    return fx.glue(out, 1.8, 7000)


def ff_land():
    """A flare landing: a light knock, then a sputtering sizzle that burns down."""
    d = 2.2
    out = silence(d)
    place(out, _tock(520, 9541, 0.5), 0.0, 1.0)
    burn = filt(_hiss_burn(2.15, 9542, 2200, 0.7, 0.55), low=4800) * env(2.15, 0.06, 2.0, power=0.8)
    place(out, burn, 0.02, 1.0)
    return out


def ff_break():
    """The gun breaking open: the latch clicks and the barrel drops to its stop."""
    out = silence(0.3)
    fx.place_at(out, fx.tick(9551, 2600, 0.012, 1.2), 0.0)
    fx.place_at(out, fx.latch(9552, 200, 0.8), 0.07)
    place(out, clunk(180, 0.08, 0.5), 0.13, 1.0)
    return filt(out, low=8000)


def ff_snap():
    """Flicked shut: a sharp clack as the barrel slams home and the latch catches."""
    out = silence(0.25)
    place(out, _clack(9561, 280, 1.0), 0.0, 1.0)
    fx.place_at(out, fx.tick(9563, 3200, 0.01, 0.9), 0.03)
    return filt(out, low=8500)


def ff_toot():
    """The rare inspect: a little party-horn toot with a paper rattle."""
    d = 0.42
    t = t_axis(d)
    wob = 1.0 + 0.03 * np.sin(2 * np.pi * 18 * t)
    horn = np.zeros(len(t))
    for ratio, g in ((1.0, 1.0), (2.0, 0.5), (3.0, 0.3), (4.0, 0.15)):
        horn += np.sin(2 * np.pi * 620 * ratio * np.cumsum(wob) / SR) * g
    horn *= env(d, 0.02, d, sustain=0.6, release=0.1, power=1.2)
    rattle = band(fx.hiss(d, 9571), 3500, 1500) * (0.5 + 0.5 * np.sin(2 * np.pi * 34 * t)) * env(d, 0.03, d, power=1.0) * 0.3
    return filt(horn * 0.35 + rattle, low=7000)


def ff_equip():
    """Drawn: a palm slap on the barrel, the latch checked and the hammer cocked."""
    out = silence(0.4)
    place(out, _tock(300, 9581, 0.7), 0.0, 1.0)
    fx.place_at(out, fx.tick(9582, 2800, 0.012, 0.8), 0.12)
    fx.place_at(out, fx.tick(9583, 2300, 0.012, 1.0), 0.26)
    fx.place_at(out, fx.latch(9584, 230, 0.9), 0.28)
    return filt(out, low=8000) * 1.3


def ff_reload():
    """The break-open reload, timed to scripts/weapons/reloads/flare_fun_reload.gd."""
    d = RELOAD + 0.1
    out = silence(d)
    fx.place_at(out, fx.tick(9591, 2600, 0.012, 1.1), 0.07 * RELOAD)          # the thumb on the latch
    fx.place_at(out, fx.latch(9592, 200, 0.8), 0.12 * RELOAD)                 # it gives
    place(out, clunk(170, 0.09, 0.55), 0.19 * RELOAD, 1.0)                     # the barrel drops to its stop
    place(out, _tock(440, 9593, 0.9), 0.23 * RELOAD, 1.0)                      # the spent shell pops out
    place(out, filt(_hiss_burn(0.25, 9594, 3000, 0.25), low=6000) * env(0.25, 0.01, 0.2, power=1.6), 0.23 * RELOAD, 1.0)
    place(out, _tock(900, 9595, 0.25), 0.42 * RELOAD, 1.0)                     # it clatters away
    fx.place_at(out, fx.holo(0.22, 480, 1150, 9596, 0.15), 0.4 * RELOAD)      # the hologram shell prints in
    place(out, _tock(360, 9597, 0.6), 0.64 * RELOAD, 1.0)                      # thumbed home
    fx.place_at(out, fx.tick(9598, 1900, 0.014, 0.7), 0.65 * RELOAD)
    place(out, _clack(9599, 280, 1.0), 0.79 * RELOAD, 1.0)                     # snapped shut
    fx.place_at(out, fx.tick(9600, 2500, 0.012, 1.0), 0.88 * RELOAD)          # the hammer cocked: sear ...
    fx.place_at(out, fx.latch(9601, 240, 0.9), 0.91 * RELOAD)                 # ... and click
    return filt(out, low=8500)


SOUNDS = [ff_fire, ff_hit, ff_ignite, ff_land, ff_break, ff_snap, ff_toot, ff_equip, ff_reload]

VARIANTS = [(ff_fire, (0.95, 1.05)), (ff_hit, (0.93, 1.07)), (ff_ignite, (0.92, 1.08))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
