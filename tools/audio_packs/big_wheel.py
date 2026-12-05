"""The Big Wheel (update 25 primary): a three-round burst rifle whose
magazine is a little Ferris wheel. Each round is a tight, bright rifle crack
with a ratchet tick of the wheel turning a car and a small calliope ting, so
a burst reads as three quick notes. The wheel swap: a grab on the bearing,
the wheel unlatched off its port with a spring clack, a toss whoosh and a
rattle, a hologram shimmer, a heavy seat clunk with a bell, the riders
boarding as a quick run of chimes; then the flick, the whirr of the spin
with ratchet clicks slowing down, and the stop on its detent. The inspect
reuses the flick, spin and stop; Fireworks Night pops little rockets.
All names start with "bw_" (audio/mix.d/big_wheel.tres puts the shot on
"weapon", the firework pops on "impact", the rest on "handling").

    python tools/gen_audio.py big_wheel
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump
from weapon_punch import FAST, HANDLE, HIT, punched

C5 = 523.25
## The calliope's scale (a major pentatonic), for the per-shot ting and the boarding run.
PENTA = (0, 2, 4, 7, 9, 12, 14, 16)


def _ting(freq, d=0.18, gain=1.0):
    """A small calliope ting: a pipe-like tone with a glassy overtone."""
    t = t_axis(d)
    body = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t) + 0.12 * np.sin(2 * np.pi * freq * 3.01 * t)
    return body * env(d, 0.002, d, power=1.8) * 0.22 * gain


def _bell(freq, d=0.5, gain=1.0):
    """A fairground bell: inharmonic partials with a ring."""
    partials = [(1, 1.0), (2.0, 0.42), (2.76, 0.32), (4.07, 0.18)]
    out = sum(tone(freq * r, d) * a * env(d, 0.001, d * (0.95 - 0.15 * i), power=1.8) for i, (r, a) in enumerate(partials))
    return out * 0.3 * gain


def _ratchet(count, step, f=1900, gain=1.0, slow=0.0):
    """A run of pawl clicks; `slow` stretches each gap a little more than the last."""
    gaps = [step * (1.0 + slow * i) for i in range(count)]
    d = sum(gaps) + 0.06
    out = silence(d)
    at = 0.0
    for i in range(count):
        place(out, click(0.008, f + (i % 2) * 240, 0.4), at, 1.0)
        place(out, clunk(360 + (i % 3) * 25, 0.025, 0.16), at, 1.0)
        at += gaps[i]
    return out * gain


def _fire(seed):
    d = 0.2
    rnd = np.random.default_rng(seed)
    out = _sub_thump(160, 60, d, 0.03) * 1.0
    place(out, click(0.009, 2000 + rnd.uniform(-90, 90), 0.62), 0.0, 1.0)
    place(out, band(noise(0.045), 2200, 1700) * env(0.045, 0.0004, 0.026, power=2.2) * 0.72, 0.0, 1.0)
    # The wheel turns a car: a pawl tick just after the crack, and a calliope ting.
    place(out, click(0.006, 3100, 0.25), 0.03, 1.0)
    note = C5 * 2 * 2 ** (PENTA[seed % 3 + 2] / 12)
    place(out, _ting(note, 0.08, 0.22), 0.006, 1.0)
    return crush(filt(out, low=7600), 1.2)


@punched(FAST, thump_hz=(150.0, 58.0), thump_gain=0.4, thump_decay=0.035)
def bw_fire():
    """One round of the burst: a bright, tight crack, a pawl tick and a calliope ting."""
    return _fire(1)


@punched(FAST, thump_hz=(150.0, 58.0), thump_gain=0.4, thump_decay=0.035)
def bw_fire_b():
    """Variant: another seed and note."""
    return _fire(2)


@punched(FAST, thump_hz=(150.0, 58.0), thump_gain=0.4, thump_decay=0.035)
def bw_fire_c():
    """Variant: a third seed and note."""
    return _fire(3)


@punched(HANDLE)
def bw_reload():
    """The reload starts: the rifle rolls over, the cars rattle on their pins."""
    out = silence(0.3)
    place(out, clunk(250, 0.06, 0.5), 0.0, 1.0)
    place(out, _ratchet(3, 0.03, 2600, 0.35), 0.02, 1.0)
    return filt(out, low=7500)


@punched(HANDLE)
def bw_grab():
    """The hand takes the stand: a glove on steel."""
    out = silence(0.15)
    place(out, band(noise(0.04), 1200, 900) * env(0.04, 0.001, 0.03, power=2.0) * 0.5, 0.0, 1.0)
    place(out, clunk(420, 0.04, 0.35), 0.004, 1.0)
    return filt(out, low=6500)


@punched(HANDLE)
def bw_unlatch():
    """The wheel comes off its port: a spring-loaded clack and a short scrape."""
    out = silence(0.25)
    place(out, click(0.012, 2500, 0.8), 0.0, 1.0)
    place(out, clunk(290, 0.06, 0.6), 0.004, 1.0)
    place(out, band(noise(0.08), 3400, 2000) * env(0.08, 0.004, 0.07, power=1.5) * 0.25, 0.02, 1.0)
    return filt(out, low=7500)


def bw_toss():
    """The spent wheel thrown away: a whoosh and the cars rattling off."""
    d = 0.5
    out = band(noise(d), 1100, 900) * env(d, 0.04, 0.3, power=1.3) * 0.22
    place(out, _ratchet(6, 0.035, 2800, 0.35, slow=0.2), 0.05, 1.0)
    return filt(out, low=6500)


def bw_holo():
    """The fresh wheel prints in: a rising shimmer with a twinkle on top."""
    d = 0.45
    body = sweep(700, 2000, d, "tri", curve=0.6) * 0.045 + band(noise(d), 6000, 3000) * 0.035
    out = body * env(d, 0.07, d, power=1.0, release=0.1)
    for i, semi in enumerate((12, 16, 19)):
        place(out, _ting(C5 * 2 * 2 ** (semi / 12), 0.08, 0.12), 0.2 + i * 0.05, 1.0)
    return filt(out, low=9500)


@punched(HANDLE, thump_gain=0.3)
def bw_seat():
    """The wheel pushed home on the port: a palm smack, a heavy clunk and a bell."""
    out = silence(0.45)
    place(out, band(noise(0.04), 1500, 1200) * env(0.04, 0.0005, 0.03, power=2.0) * 0.75, 0.0, 1.0)
    place(out, clunk(190, 0.1, 0.9), 0.006, 1.0)
    place(out, _bell(1568, 0.35, 0.3), 0.012, 1.0)
    return filt(out, low=7500)


def bw_board():
    """The riders board: a quick rising run of calliope tings."""
    out = silence(0.5)
    for i, semi in enumerate(PENTA):
        place(out, _ting(C5 * 2 ** (semi / 12), 0.1, 0.22), i * 0.024, 1.0)
    return filt(out, low=9000)


@punched(HANDLE)
def bw_flick():
    """A finger flicks the rim: a sharp tap and a twang of the spokes."""
    out = silence(0.3)
    place(out, click(0.01, 2900, 0.7), 0.0, 1.0)
    twang = (tone(880, 0.25) * 0.6 + tone(1330, 0.25) * 0.3) * env(0.25, 0.001, 0.2, power=2.0) * 0.18
    place(out, twang, 0.003, 1.0)
    return filt(out, low=8000)


def bw_spin():
    """The wheel whirls: a whirr winding down under ratchet clicks that slow."""
    d = 0.9
    out = silence(d)
    whirr = sweep(1000, 380, 0.7, "saw", curve=0.6) * env(0.7, 0.01, 0.7, power=1.1, release=0.15) * 0.045
    place(out, filt(whirr, low=3000), 0.0, 1.0)
    place(out, _ratchet(14, 0.026, 2100, 0.5, slow=0.09), 0.01, 1.0)
    return filt(out, low=8000)


@punched(HANDLE)
def bw_stop():
    """The wheel stops on its detent: a last click, a soft clunk and a bell ting."""
    out = silence(0.5)
    place(out, click(0.01, 2000, 0.6), 0.0, 1.0)
    place(out, clunk(330, 0.05, 0.5), 0.003, 1.0)
    place(out, _bell(C5 * 2.24, 0.25, 0.18), 0.01, 1.0)
    return filt(out, low=8500)


@punched(HIT)
def bw_pop():
    """Fireworks Night: a small rocket's whistle cut by a crackling pop."""
    d = 0.6
    out = silence(d)
    whistle = sweep(1800, 2600, 0.18, "sine", curve=0.5) * env(0.18, 0.01, 0.18, power=1.0) * 0.12
    place(out, whistle, 0.0, 1.0)
    place(out, _sub_thump(200, 80, 0.15, 0.04) * 0.8, 0.18, 1.0)
    place(out, click(0.01, 2600, 0.7), 0.18, 1.0)
    rnd = np.random.default_rng(31)
    for _ in range(12):
        place(out, band(noise(0.015), rnd.uniform(2500, 5000), 1200) * env(0.015, 0.0004, 0.01, power=2.0) * rnd.uniform(0.1, 0.25),
              0.2 + rnd.uniform(0.0, 0.35), 1.0)
    return filt(out, low=9000)


@punched(HANDLE)
def bw_equip():
    """Raised: the wheel clicks round two cars, a bell ting and a tap on the stand."""
    out = silence(0.45)
    place(out, _ratchet(2, 0.05, 2100, 0.6), 0.0, 1.0)
    place(out, _bell(C5 * 2, 0.35, 0.35), 0.11, 1.0)
    place(out, click(0.01, 2400, 0.35), 0.22, 1.0)
    return filt(out, low=8000)


SOUNDS = [bw_fire, bw_fire_b, bw_fire_c, bw_reload, bw_grab, bw_unlatch, bw_toss, bw_holo, bw_seat, bw_board, bw_flick, bw_spin,
          bw_stop, bw_pop, bw_equip]

VARIANTS = [(bw_pop, (0.92, 1.1))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
