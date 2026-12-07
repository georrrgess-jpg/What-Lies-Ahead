"""The level-50 coaster SMG primary, the Loop-de-Loop (loop_de_loop): a roller
coaster that fires. Each shot is a tight, bright metallic clack with a punchy
"tk", soft enough to sit under the big single shots at up to 20 a second;
the lift hill is a ratcheting chain clack whose pitch rises with the climb,
the crest a whoosh up to a bell; a Loop Round zips off with a rising
whistle and lands with a neon zap. The reload is the station: brakes, the
track unlatching and latching, a coupler hooking on, the train's rushing
whoosh and a braking hiss. All names start with "ld_" (audio/mix.d/
loop_de_loop.tres puts the shot on "weapon", the hits on "impact").

    python tools/gen_audio.py loop_de_loop
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump
from weapon_punch import CUE, FAST, HANDLE, HIT, MID, punched


def _rush(d, centre=1100, width=900, gain=1.0, seed=2, rise=0.5):
    """Air rushing past: band-passed noise that swells and falls away."""
    rnd = np.random.default_rng(seed)
    w = rnd.standard_normal(int(SR * d))
    return band(w, centre, width) * env(d, d * rise, d, power=1.1, release=d * 0.25) * gain


def _rattle(count, step, f=1400, gain=1.0, seed=3):
    """Track wheels rattling over rail joins: a run of small clicks and knocks."""
    rnd = np.random.default_rng(seed)
    d = count * step + 0.06
    out = silence(d)
    for i in range(count):
        place(out, click(0.008, f + rnd.uniform(-200, 200), 0.35), i * step, 1.0)
        place(out, clunk(260 + rnd.uniform(-30, 30), 0.03, 0.2), i * step + 0.004, 1.0)
    return out * gain


def _bell(freqs, step, d, gain=1.0):
    """A bright station bell for each note."""
    out = silence(d)
    for i, f in enumerate(freqs):
        ring = (tone(f, 0.4, "tri") + tone(f * 2.0, 0.4) * 0.2 + tone(f * 2.76, 0.4) * 0.08) * env(0.4, 0.002, 0.4, power=1.8)
        place(out, ring * 0.35, i * step, 1.0)
    return out * gain


@punched(FAST, thump_hz=(165.0, 70.0), thump_gain=0.32)
def ld_fire():
    """One round: a bright metallic clack, a short neon zip and a punchy "tk"."""
    d = 0.13
    out = _sub_thump(175, 75, d, 0.028) * 0.8
    place(out, click(0.01, 2100, 0.55), 0.0, 1.0)
    place(out, clunk(420, 0.03, 0.35), 0.001, 1.0)
    place(out, sweep(1800, 600, 0.045, "saw", curve=0.6) * env(0.045, 0.001, 0.04, power=1.8) * 0.12, 0.0, 1.0)
    return filt(out, low=7000)


@punched(HANDLE)
def ld_clack():
    """One link of the lift chain catching its dog: a dry ratchet clack."""
    d = 0.07
    out = silence(d)
    place(out, click(0.008, 1500, 0.7), 0.0, 1.0)
    place(out, clunk(330, 0.04, 0.5), 0.002, 1.0)
    return filt(out, low=6000)


@punched(CUE)
def ld_crest():
    """The crest: a quick rush up to a bright two-note bell."""
    d = 0.55
    out = silence(d)
    place(out, _rush(0.22, 1500, 1200, 0.5, seed=5, rise=0.8), 0.0, 1.0)
    place(out, _bell((1319, 1760), 0.06, 0.45, 0.8), 0.14, 1.0)
    return filt(out, low=8500)


@punched(MID, thump_hz=(150.0, 60.0), thump_gain=0.35)
def ld_loop():
    """A Loop Round leaves: a fatter shot and a whistle that climbs and swoops round."""
    d = 0.5
    out = _sub_thump(150, 60, d, 0.05)
    place(out, click(0.012, 1900, 0.6), 0.0, 1.0)
    t = t_axis(0.42)
    f = 900 + 700 * np.sin(np.pi * t / 0.42) + 300 * t / 0.42
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(0.42, 0.03, 0.42, power=1.2) * 0.22
    place(out, whistle, 0.03, 1.0)
    place(out, _rush(0.4, 1400, 900, 0.25, seed=9), 0.03, 1.0)
    return filt(out, low=8000)


@punched(HIT)
def ld_loop_hit():
    """A Loop Round lands: a neon zap and a snap."""
    d = 0.35
    out = _sub_thump(170, 65, d, 0.05)
    place(out, sweep(2400, 500, 0.12, "saw", curve=0.5) * env(0.12, 0.001, 0.12, power=1.6) * 0.25, 0.0, 1.0)
    place(out, click(0.012, 2600, 0.6), 0.0, 1.0)
    place(out, band(noise(0.18), 3000, 2000) * env(0.18, 0.001, 0.15, power=2.0) * 0.25, 0.0, 1.0)
    return filt(out, low=9000)


def ld_fizzle():
    """A Loop Round with nothing to dive into: a soft spark fizz."""
    d = 0.3
    out = band(noise(d), 3500, 2500) * env(d, 0.005, d, power=1.6) * 0.3
    place(out, sweep(1600, 700, 0.15, "tri") * env(0.15, 0.002, 0.15, power=1.4) * 0.12, 0.0, 1.0)
    return filt(out, low=8000)


@punched(HANDLE)
def ld_reload():
    """The reload starts: the brakes catch with a short hiss."""
    d = 0.3
    out = silence(d)
    place(out, clunk(240, 0.06, 0.6), 0.0, 1.0)
    place(out, band(noise(0.22), 4200, 2600) * env(0.22, 0.01, 0.22, power=1.4) * 0.3, 0.02, 1.0)
    return filt(out, low=8000)


@punched(HANDLE)
def ld_whoosh():
    """The train rushes round the loop: wheels rattling under a swell of air."""
    d = 0.7
    out = _rush(d, 1000, 800, 0.6, seed=4, rise=0.35)
    place(out, _rattle(12, 0.045, 1300, 0.5), 0.05, 1.0)
    return filt(out, low=7000)


@punched(HANDLE)
def ld_unlatch():
    """The track unlatches and swings out: a latch clack and a hinge creak."""
    d = 0.3
    out = silence(d)
    place(out, clunk(280, 0.07, 0.8), 0.0, 1.0)
    place(out, click(0.012, 2000, 0.5), 0.0, 1.0)
    creak = tone(540, 0.16, "tri", vibrato=0.05, vib_rate=24) * env(0.16, 0.03, 0.16, power=1.0) * 0.07
    place(out, creak, 0.04, 1.0)
    return filt(out, low=6000)


@punched(HANDLE)
def ld_hook():
    """A new train is coupled on: a metal coupler clunk and a chain jingle."""
    d = 0.3
    out = silence(d)
    place(out, clunk(200, 0.09, 0.9), 0.0, 1.0)
    place(out, _rattle(3, 0.025, 2200, 0.5, seed=6), 0.03, 1.0)
    return filt(out, low=7000)


@punched(CUE)
def ld_latch():
    """The track latches home: a solid clank."""
    d = 0.35
    out = _sub_thump(190, 80, d, 0.06)
    place(out, clunk(230, 0.1, 1.0), 0.0, 1.0)
    place(out, click(0.01, 1800, 0.5), 0.0, 1.0)
    return filt(out, low=7000)


@punched(CUE)
def ld_brake():
    """The train brakes into place: a squeal, a clack and the station bell."""
    d = 0.6
    out = silence(d)
    squeal = sweep(2300, 1700, 0.18, "tri") * env(0.18, 0.01, 0.18, power=1.2) * 0.08
    place(out, squeal, 0.0, 1.0)
    place(out, clunk(260, 0.08, 0.8), 0.16, 1.0)
    place(out, _bell((1175,), 0.0, 0.4, 0.45), 0.18, 1.0)
    return filt(out, low=8000)


def ld_ride():
    """The rare inspect: a tiny rider's ride, a little rushing whoosh and a chime."""
    d = 1.0
    out = _rush(0.9, 1400, 1000, 0.35, seed=12, rise=0.4)
    place(out, _bell((1568, 1976, 2349), 0.09, 0.45, 0.35), 0.45, 1.0)
    return filt(out, low=8000)


@punched(HANDLE)
def ld_equip():
    """Raised: a rail clack, a short rattle and a station ding."""
    d = 0.45
    out = silence(d)
    place(out, clunk(300, 0.05, 0.7), 0.0, 1.0)
    place(out, _rattle(3, 0.03, 1500, 0.5), 0.05, 1.0)
    place(out, _bell((1319,), 0.0, 0.35, 0.35), 0.16, 1.0)
    return filt(out, low=7000)


SOUNDS = [ld_fire, ld_clack, ld_crest, ld_loop, ld_loop_hit, ld_fizzle, ld_reload, ld_whoosh, ld_unlatch, ld_hook,
          ld_latch, ld_brake, ld_ride, ld_equip]

VARIANTS = [(ld_fire, (0.94, 1.06)), (ld_loop_hit, (0.92, 1.08))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
