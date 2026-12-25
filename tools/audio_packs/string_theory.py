"""The String Theory (string_theory), the melee-slot festoon whip: a string
of fairground lights cracked like a bullwhip. A lash is a thin whistle of
cable through the air with the mains hum sliding past (a Doppler) and the
chaser's relays ticking faster and higher up to the crack; the crack is a
bullwhip's snap with a flashbulb's 'pof' and a tinkle of glass, and a tip
that lands on a zombie adds a bright bell. The cord landing is a rubbery
thwack, a slap a dull thwap with the lamps rattling. The heavy's wind-up is
the hum climbing as the whirl quickens, its release a long low whoosh and
its crack a bigger one with two more pops behind it. At rest it buzzes
faintly and clinks; the draw throws the knife switch, ticks the lamps on and
flicks a small test crack. All names start with "st_"
(audio/mix.d/string_theory.tres: the whooshes on "weapon", the cracks and
hits on "impact", the rest on "handling").

    python tools/gen_audio.py string_theory
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump
from weapon_punch import CUE, HANDLE, HEAVY, HIT, MID, punched


def _n(d, seed):
    """Seeded white noise (each sound draws its own, so edits never re-roll another)."""
    return np.random.default_rng(seed).uniform(-1.0, 1.0, int(SR * d))


def _whistle(d, f0, f1, width=0.5, seed=3, curve=1.0, peak=0.7):
    """Cable through the air: a narrow band of noise gliding f0 -> f1, swelling to `peak` of the way."""
    w = _n(d, seed)
    out = np.zeros_like(w)
    steps = 16
    seg = len(w) // steps
    for i in range(steps):
        c = f0 + (f1 - f0) * (i / (steps - 1)) ** curve
        part = band(w, c, c * width)
        a, b = i * seg, len(w) if i == steps - 1 else (i + 1) * seg
        out[a:b] = part[a:b]
    x = np.arange(len(w)) / len(w)
    shape = np.where(x < peak, (x / peak) ** 1.6, ((1.0 - x) / (1.0 - peak)) ** 1.2)
    return filt(out, low=7000) * shape


def _hum(d, f0, f1, curve=1.0, buzz=0.35):
    """Mains hum sliding f0 -> f1: a soft fundamental with the buzzy odd harmonics of a transformer."""
    low = sweep(f0, f1, d, "sine", curve) * 0.6 + sweep(f0 * 2, f1 * 2, d, "sine", curve) * 0.3
    edge = filt(sweep(f0, f1, d, "square", curve), low=1400, high=180) * buzz
    return low + edge


def _tick(f=2600.0, gain=1.0, seed=1):
    """One relay tick: a dry little click with a hint of pitch."""
    d = 0.022
    return (tone(f, d) * 0.45 + band(_n(d, seed), f, f * 0.6) * 0.8) * env(d, 0.0003, 0.007, power=2.5) * gain


def _ticks(d, count, seed, f0=1900.0, f1=3600.0, gain=1.0, ease=1.7):
    """The chaser's relays: `count` ticks over d, closing up and rising like a wheel coming to speed."""
    out = silence(d + 0.03)
    for i in range(count):
        k = i / max(1, count - 1)
        at = (d - 0.02) * (1.0 - (1.0 - k) ** ease)
        place(out, _tick(f0 + (f1 - f0) * k, 0.45 + 0.55 * k, seed + i), at, 1.0)
    return out * gain


def _snap(gain=1.0, seed=1, bright=1.0):
    """The bullwhip's crack: an instant, dry, wide-band snap with a tiny echo of itself."""
    d = 0.09
    w = _n(d, seed)
    hit = filt(w, low=5200 * bright, high=900) * env(d, 0.0002, 0.006, power=2.2)
    body = band(w, 1900 * bright, 1700) * env(d, 0.0003, 0.03, power=2.0) * 0.8
    out = silence(d + 0.02)
    place(out, hit + body, 0.0, 1.0)
    place(out, (hit + body) * 0.22, 0.011, 1.0)
    return out * gain


def _pof(gain=1.0, seed=2, pitch=1.0, d=0.16):
    """A flashbulb going: a soft, round puff of air and a filament's ping."""
    puff = filt(_n(d, seed), low=1500 * pitch, high=200) * env(d, 0.0015, d * 0.3, power=2.0)
    ping = tone(1150 * pitch, d) * env(d, 0.0005, 0.03, power=2.4) * 0.22
    return (puff + ping + _sub_thump(210 * pitch, 95 * pitch, d, 0.035) * 0.5) * gain


def _glass(d, count, seed, lo=2600, hi=5200, gain=1.0, spread=1.0):
    """A tinkle of thin glass: tiny bright pings scattered over the first `spread` of d."""
    r = np.random.default_rng(seed)
    out = silence(d)
    for _ in range(count):
        at = r.uniform(0.0, max(0.001, (d - 0.09) * spread))
        f = r.uniform(lo, hi)
        ping = (tone(f, 0.08) * 0.6 + tone(f * 1.52, 0.08) * 0.3) * env(0.08, 0.0004, 0.03, power=2.4)
        place(out, ping, at, r.uniform(0.25, 0.6))
    return out * gain


def _clinks(d, count, seed, gain=1.0):
    """Lamps knocking together: duller, lower clicks of glass on glass."""
    r = np.random.default_rng(seed)
    out = silence(d)
    for i in range(count):
        at = (i / count) * (d - 0.05) + r.uniform(0.0, 0.012)
        f = r.uniform(1700, 2900)
        knock = (tone(f, 0.05) * 0.5 + band(r.uniform(-1, 1, int(SR * 0.05)), f, 1200) * 0.5) * env(0.05, 0.0004, 0.016, power=2.4)
        place(out, knock, at, r.uniform(0.3, 0.7))
    return out * gain


def _ding(f, d=0.6, gain=1.0):
    """A bright little bell: a clear fundamental, a bell's high partials, a quick shimmer."""
    body = tone(f, d) * 0.6 + tone(f * 2.76, d) * 0.2 + tone(f * 5.4, d) * 0.07
    wob = 1.0 + 0.12 * np.sin(2 * np.pi * 9.0 * t_axis(d))
    return body * wob * env(d, 0.0008, d * 0.5, power=2.2) * gain


@punched(MID, thump_gain=0.12, snap_gain=0.0, room_gain=0.05)
def st_whoosh():
    """A lash: the cable whistles out, the hum slides past and the relays tick up to the crack."""
    d = 0.36
    out = _whistle(d, 500, 3000, width=0.45, seed=11, curve=1.5, peak=0.82)
    out += _hum(d, 96, 142, curve=1.4) * env(d, 0.05, d, power=0.8, release=0.03) * 0.3
    place(out, _ticks(0.3, 8, 12, gain=0.5), 0.02, 1.0)
    return filt(out, low=7500, high=80)


@punched(HEAVY, thump_gain=0.22, snap_gain=0.0)
def st_heavy():
    """The heavy let go: the whirl comes over the top in a long low whoosh."""
    d = 0.44
    out = _whistle(d, 240, 1500, width=0.6, seed=21, curve=1.3, peak=0.8) * 1.1
    out += _hum(d, 150, 92, curve=0.8) * env(d, 0.02, d, power=0.8, release=0.05) * 0.4
    place(out, _ticks(0.3, 6, 22, f0=2200, f1=3800, gain=0.35), 0.05, 1.0)
    return filt(out, low=6500, high=60)


@punched(HIT, thump_gain=0.35, snap_gain=0.25, snap_hz=2800.0, snap_ms=1.5, shelf_db=-5.0)
def st_crack():
    """The crack: a bullwhip's snap, a flashbulb's pof and a tinkle of glass."""
    d = 0.42
    out = silence(d)
    place(out, _snap(1.5, seed=31), 0.0, 1.0)
    place(out, _pof(1.1, seed=32), 0.004, 1.0)
    place(out, _glass(0.36, 7, 33, gain=0.4, spread=0.7), 0.03, 1.0)
    return filt(out, low=7000)


@punched(HEAVY, thump_gain=0.5, snap_gain=0.3, snap_hz=3800.0)
def st_heavy_crack():
    """The heavy's crack: longer and deeper, and pop, pop, two more lamps go behind it."""
    d = 0.8
    out = _sub_thump(150, 48, d, 0.13) * 0.9
    place(out, _snap(1.6, seed=41, bright=0.9), 0.0, 1.0)
    place(out, _pof(1.1, seed=42, pitch=0.8, d=0.24), 0.004, 1.0)
    for i, at in enumerate((0.075, 0.15)):
        place(out, _snap(0.55, seed=43 + i), at, 1.0)
        place(out, _pof(0.7, seed=45 + i, pitch=1.1 + 0.15 * i), at + 0.003, 1.0)
    place(out, _glass(0.7, 14, 47, gain=0.55, spread=0.6), 0.03, 1.0)
    return filt(out, low=8500)


@punched(CUE, thump_gain=0.0)
def st_bell():
    """The tip landed on a zombie: one bright bell on top of the crack."""
    d = 0.6
    out = _ding(1976, d, 0.8) + _ding(2637, d, 0.45) + _ding(1318, d, 0.4)
    place(out, band(_n(0.05, 49), 2400, 2600) * env(0.05, 0.0003, 0.012, power=2.2) * 0.9, 0.0, 1.0)
    return filt(out, low=8000, high=400)


@punched(HIT, thump_gain=0.4, snap_gain=0.1)
def st_thwack():
    """The cord lands across a body: a rubbery thwack and a couple of lamps knocking."""
    d = 0.3
    out = _sub_thump(190, 80, d, 0.05) * 0.7
    place(out, band(_n(0.1, 51), 900, 900) * env(0.1, 0.0005, 0.03, power=2.0) * 1.2, 0.0, 1.0)
    place(out, filt(_n(0.06, 52), low=4200, high=1300) * env(0.06, 0.0003, 0.014, power=2.2) * 1.1, 0.0, 1.0)
    place(out, _clinks(0.2, 4, 53, gain=0.5), 0.02, 1.0)
    return filt(out, low=6500)


@punched(HIT, thump_gain=0.3, snap_gain=0.0, shelf_db=-5.0)
def st_slap():
    """Too close: a dull thwap of slack cable and every lamp rattling."""
    d = 0.4
    out = _sub_thump(150, 70, d, 0.06) * 0.6
    place(out, filt(_n(0.12, 61), low=900, high=160) * env(0.12, 0.001, 0.05, power=2.0) * 1.1, 0.0, 1.0)
    place(out, _clinks(0.34, 9, 62, gain=0.55), 0.015, 1.0)
    return filt(out, low=6000)


@punched(HANDLE, room_gain=0.06)
def st_windup():
    """The wind-up: the hum climbs as the whirl quickens, the cable beating round overhead."""
    d = 1.15
    t = t_axis(d)
    rate = 1.2 + 1.4 * t / d
    beat = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(rate) / SR) ** 2
    air = _whistle(d, 300, 900, width=0.6, seed=71, peak=0.9) * beat
    hum = _hum(d, 100, 196, curve=1.2, buzz=0.45) * env(d, 0.2, d, power=0.6, release=0.12) * 0.42
    out = air * 1.1 + hum * 0.7
    place(out, _ticks(1.0, 16, 72, f0=1700, f1=3300, gain=0.5, ease=1.0), 0.04, 1.0)
    return filt(out, low=6000, high=70)


@punched(HANDLE)
def st_equip():
    """Drawn: the knife switch is thrown, the lamps tick on one by one and a small test crack is flicked out."""
    d = 0.95
    out = silence(d)
    place(out, clunk(260, 0.06, 0.7), 0.1, 1.0)
    place(out, _tick(3100, 1.0, 81), 0.115, 1.0)
    place(out, _hum(0.7, 100, 104, buzz=0.5) * env(0.7, 0.12, 0.7, power=0.7, release=0.2) * 0.22, 0.13, 1.0)
    place(out, _ticks(0.36, 14, 82, f0=2000, f1=3400, gain=0.5, ease=1.0), 0.16, 1.0)
    place(out, _whistle(0.2, 700, 2600, width=0.45, seed=83, peak=0.85) * 0.5, 0.55, 1.0)
    place(out, _snap(0.7, seed=84), 0.75, 1.0)
    place(out, _pof(0.35, seed=85), 0.753, 1.0)
    return filt(out, low=7000, high=100)


@punched(HANDLE, room_gain=0.05)
def st_idle():
    """At rest: a faint flicker of buzz and two lamps touching."""
    d = 0.6
    t = t_axis(d)
    flick = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 13.0 * t + 0.4))
    out = _hum(d, 100, 100, buzz=0.6) * flick * env(d, 0.05, d, power=0.8, release=0.15) * 0.35
    place(out, _clinks(0.3, 3, 91, gain=1.0), 0.2, 1.0)
    return filt(out, low=5000, high=90)


@punched(HANDLE)
def st_tap():
    """The inspect: a fingernail taps the dead lamp, it buzzes and comes on with a ding."""
    d = 0.7
    out = silence(d)
    place(out, _clinks(0.08, 1, 101, gain=0.9), 0.0, 1.0)
    place(out, _clinks(0.08, 1, 102, gain=1.0), 0.14, 1.0)
    place(out, _hum(0.16, 100, 100, buzz=0.8) * env(0.16, 0.01, 0.16, power=0.8, release=0.03) * 0.4, 0.2, 1.0)
    place(out, _ding(1568, 0.34, 0.28) + _ding(2093, 0.34, 0.14), 0.33, 1.0)
    place(out, _tick(2900, 0.8, 103), 0.33, 1.0)
    return filt(out, low=7000, high=150)


@punched(CUE)
def st_skip():
    """The rare inspect: the cable skipped twice round, every lamp gold, a carousel's bright three-note call."""
    d = 2.2
    out = silence(d)
    for at in (0.25, 0.95):
        place(out, _whistle(0.6, 320, 1300, width=0.6, seed=111, peak=0.6) * 0.6, at, 1.0)
        place(out, clunk(170, 0.07, 0.45), at + 0.42, 1.0)
    # E major, climbing: B, E, G sharp, and the octave to finish.
    for at, f in ((0.3, 988.0), (0.65, 1319.0), (1.0, 1661.0), (1.45, 1976.0)):
        place(out, _ding(f, 0.6, 0.6), at, 1.0)
    place(out, _glass(0.6, 9, 112, lo=4000, hi=7000, gain=0.3), 1.45, 1.0)
    return filt(out, low=8000, high=110)


SOUNDS = [st_whoosh, st_heavy, st_crack, st_heavy_crack, st_bell, st_thwack, st_slap, st_windup,
          st_equip, st_idle, st_tap, st_skip]

VARIANTS = [(st_whoosh, (0.93, 1.07)), (st_crack, (0.94, 1.06)), (st_thwack, (0.92, 1.08)), (st_slap, (0.93, 1.07))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
