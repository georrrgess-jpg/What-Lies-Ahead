"""The Light Fantastic (update 30 primary): a roller-disco light rig that plays
a held synth chord instead of gunfire. While its fan of five beams is open
the chord is five notes (A major ninth: one note a lamp); aiming closes the
fan and the chord glides up a fifth into one bright unison over a sub hum.
The beams start with a relay clack and a lamp striking, and stop on a
filter-sweep tail. The mirror ball under the barrel whirrs like glass, rising
with its spin; a kill is a mirror 'tink'; the moving heads chirp as they
swing. The ball swap: the lamps wind down, the cage unlatches, the dull ball
drops away, a hologram ball shimmers together tile by tile, seats with a
clunk, the cage latches, the ball spins up and the five lamps strike one
after another up the chord. The inspect flicks the ball; the rare Last Dance
plays the chord slow and warm.

The three loops are built from partials that all complete whole cycles in
LOOP seconds, so they loop without a seam. All names start with "lf_"
(audio/mix.d/light_fantastic.tres: the chord, its strike and tail on "weapon",
the kill tink on "impact", the rest on "handling").

    python tools/gen_audio.py light_fantastic
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from weapon_punch import HANDLE, punched

## The chord: A major ninth from A3 (one note a lamp, left to right).
A3 = 220.0
CHORD = (0, 4, 7, 11, 14)
## The loops' length (s): every partial is a whole multiple of 1 / LOOP Hz.
LOOP = 2.0


def _grid(freq):
    """`freq` moved to the nearest frequency that loops in LOOP seconds."""
    return round(freq * LOOP) / LOOP


def _pad(freqs, d, cutoff, detune=0.5, gains=None, grid=True):
    """A soft supersaw pad: each note is three slightly detuned saws built
    from sine partials, rolled off above `cutoff` Hz (a number, or an array
    along the sound for a filter sweep). On the loop grid the detune beats
    slowly and the whole pad loops."""
    t = t_axis(d)
    out = np.zeros(len(t))
    cut = np.asarray(cutoff, dtype=np.float64)
    for k, base in enumerate(freqs):
        gain = 1.0 if gains is None else gains[k]
        for j, shift in enumerate((0.0, detune, -detune)):
            f0 = (_grid(base) if grid else base) + shift
            n = 1
            while f0 * n < 9000.0:
                roll = 1.0 / (1.0 + (f0 * n / cut) ** 4)
                out += np.sin(2 * np.pi * f0 * n * t + 1.7 * k + 2.3 * j) * (gain / n) * roll
                n += 1
    return out / (3.0 * len(freqs))


def _glass(freq, d, gain=1.0):
    """A small pane of mirror struck: inharmonic partials, the low one longest."""
    partials = [(1.0, 1.0, 1.0), (2.32, 0.5, 0.6), (3.86, 0.3, 0.4), (5.41, 0.14, 0.25)]
    out = sum(tone(freq * r, d) * a * env(d, 0.0008, d * life, power=2.2) for r, a, life in partials)
    return out * 0.3 * gain


def _buzz(d, gain=1.0):
    """A lamp trying to strike: a short mains buzz with a fizz on top."""
    body = tone(100, d, "square") * 0.5 + tone(200, d, "saw") * 0.25 + band(noise(d), 2600, 1500) * 0.5
    return filt(body, low=5200, high=70) * env(d, 0.002, d, power=0.6, release=0.006) * 0.35 * gain


def _relay(gain=1.0):
    """A relay pulling in: a hard click and a small knock in its can."""
    out = silence(0.06)
    place(out, click(0.01, 2300, 0.8), 0.0, 1.0)
    place(out, clunk(330, 0.04, 0.5), 0.003, 1.0)
    return out * gain


def _notes(semis, octave=1.0):
    return [A3 * octave * 2 ** (s / 12) for s in semis]


def _falling(top, bottom, d):
    """A filter cutoff falling from `top` to `bottom` Hz over `d` seconds."""
    return top * (bottom / top) ** np.linspace(0.0, 1.0, len(t_axis(d)))


# --- the loops ---------------------------------------------------------------------

def lf_chord():
    """The open fan: the five-note chord held, warm, with a slow shimmer."""
    return _pad(_notes(CHORD), LOOP, 2300.0, gains=(1.0, 0.85, 0.9, 0.8, 0.85))


def lf_unison():
    """The closed fan: one bright note a fifth up (E) in octaves over a sub hum."""
    e4 = A3 * 2 ** (7 / 12)
    t = t_axis(LOOP)
    lead = _pad((e4, e4 * 2.0, e4 * 0.5), LOOP, 4600.0, detune=1.0, gains=(1.0, 0.6, 0.7))
    sub = np.sin(2 * np.pi * _grid(e4 / 4.0) * t) * 0.3 + np.sin(2 * np.pi * _grid(e4 / 2.0) * t) * 0.12
    return lead + sub


def lf_whirr():
    """The mirror ball turning: a glassy whirr with the tiles fluttering past."""
    t = t_axis(LOOP)
    air = band(noise(LOOP), 2400, 900) * 0.5 + band(noise(LOOP), 5200, 1200) * 0.16
    ring = sum(np.sin(2 * np.pi * _grid(f) * t + i) * a for i, (f, a) in enumerate(((1480.0, 0.1), (2217.0, 0.07), (3322.0, 0.04))))
    flutter = 0.72 + 0.28 * np.sin(2 * np.pi * 22.0 * t) * np.sin(2 * np.pi * 1.5 * t)
    hum = np.sin(2 * np.pi * _grid(180.0) * t) * 0.12
    return (air + ring) * flutter + hum


# --- the beams ----------------------------------------------------------------------

def lf_strike():
    """The beams come on: a relay clack and a lamp striking up into the chord."""
    d = 0.3
    out = silence(d)
    place(out, _relay(0.9), 0.0, 1.0)
    place(out, _buzz(0.035, 0.7), 0.012, 1.0)
    rise = _pad(_notes(CHORD), 0.24, np.linspace(500.0, 3200.0, len(t_axis(0.24))), grid=False)
    place(out, rise * env(0.24, 0.012, 0.24, power=1.4) * 0.9, 0.03, 1.0)
    return filt(out, low=7500)


def lf_tail():
    """The beams go off: the chord closing down under a falling filter."""
    d = 0.55
    out = _pad(_notes(CHORD), d, _falling(2600.0, 120.0, d), grid=False) * env(d, 0.004, d, power=1.3, release=0.08)
    place(out, click(0.006, 1500, 0.12), 0.0, 1.0)
    return filt(out, low=6500)


def lf_servo():
    """A moving head swings: a small servo's rising chirp."""
    d = 0.16
    t = t_axis(d)
    freq = 620.0 + 520.0 * (t / d) ** 0.7
    whine = np.sin(2 * np.pi * np.cumsum(freq) / SR + 1.4 * np.sin(2 * np.pi * 86.0 * t))
    out = whine * env(d, 0.012, d, power=0.9, release=0.03) * 0.3
    place(out, click(0.004, 2600, 0.12), 0.0, 1.0)
    place(out, click(0.005, 2100, 0.16), d - 0.02, 1.0)
    return filt(out, low=4200, high=250)


def lf_tink():
    """A kill: one mirror tile ringing."""
    d = 0.32
    out = _glass(1046.5, d, 0.9)
    place(out, _glass(1568.0, 0.22, 0.4), 0.004, 1.0)
    place(out, click(0.004, 3200, 0.3), 0.0, 1.0)
    return filt(out, low=7000)


# --- the ball swap -------------------------------------------------------------------

@punched(HANDLE)
def lf_reload():
    """The reload starts: the lamps wind down as the rifle rolls over."""
    d = 0.36
    out = _pad(_notes((0, 7), 0.5), d, _falling(2200.0, 140.0, d), grid=False) * env(d, 0.006, d, power=1.2, release=0.06) * 0.8
    wind = sweep(500, 170, 0.3, "tri", curve=0.6) * env(0.3, 0.01, 0.3, power=1.2) * 0.14
    place(out, wind, 0.0, 1.0)
    place(out, clunk(240, 0.05, 0.4), 0.02, 1.0)
    return filt(out, low=6500)


@punched(HANDLE)
def lf_unlatch():
    """The cage unlatches: a spring clack and the half-ring swinging down on its hinge."""
    out = silence(0.3)
    place(out, click(0.012, 2500, 0.8), 0.0, 1.0)
    place(out, clunk(300, 0.05, 0.55), 0.004, 1.0)
    squeak = sweep(900, 620, 0.1, "tri", curve=0.8) * env(0.1, 0.02, 0.1, power=1.0) * 0.07
    place(out, squeak, 0.03, 1.0)
    place(out, clunk(420, 0.03, 0.3), 0.15, 1.0)
    return filt(out, low=7200)


def lf_drop():
    """The dull ball drops away: a soft whoosh and a dead, hollow knock."""
    d = 0.42
    out = band(noise(d), 700, 500) * env(d, 0.05, 0.3, power=1.3) * 0.2
    place(out, clunk(150, 0.09, 0.5), 0.22, 1.0)
    place(out, _glass(700.0, 0.08, 0.12), 0.225, 1.0)
    return filt(out, low=5000)


def lf_holo():
    """The fresh ball builds: a rising shimmer with tiles ticking in faster and faster."""
    d = 0.6
    body = sweep(520, 1500, d, "tri", curve=0.7) * 0.045 + band(noise(d), 4600, 2200) * 0.03
    out = body * env(d, 0.08, d, power=0.9, release=0.1)
    at = 0.03
    gap = 0.06
    i = 0
    while at < d - 0.06:
        place(out, _glass(1320.0 * 2 ** ((i % 5) * 2 / 12), 0.05, 0.16 + 0.012 * i), at, 1.0)
        at += gap
        gap = max(0.018, gap * 0.9)
        i += 1
    return filt(out, low=8000)


@punched(HANDLE, thump_gain=0.3)
def lf_seat():
    """The ball goes home: a solid clunk on the spindle and the mirror ringing."""
    out = silence(0.5)
    place(out, band(noise(0.04), 1400, 1100) * env(0.04, 0.0005, 0.03, power=2.0) * 0.6, 0.0, 1.0)
    place(out, clunk(180, 0.1, 0.95), 0.005, 1.0)
    place(out, _glass(880.0, 0.4, 0.5), 0.01, 1.0)
    return filt(out, low=7200)


@punched(HANDLE)
def lf_latch():
    """The cage snaps shut: a sharp latch and a ring of the chrome hoop."""
    out = silence(0.35)
    place(out, click(0.01, 2900, 0.9), 0.0, 1.0)
    place(out, clunk(360, 0.045, 0.7), 0.003, 1.0)
    hoop = (tone(1175, 0.3) * 0.5 + tone(1790, 0.3) * 0.28 + tone(2610, 0.3) * 0.12) * env(0.3, 0.001, 0.26, power=2.2) * 0.2
    place(out, hoop, 0.006, 1.0)
    return filt(out, low=7800)


def lf_spinup():
    """The ball spins up: the glassy whirr winding up to speed."""
    d = 0.6
    t = t_axis(d)
    k = (t / d) ** 0.6
    whine = np.sin(2 * np.pi * np.cumsum(260.0 + 620.0 * k) / SR) * 0.12
    air = band(noise(d), 2600, 1100) * (0.2 + 0.5 * k)
    flutter = 0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(8.0 + 22.0 * k) / SR)
    return filt((whine + air) * flutter * env(d, 0.05, d, power=0.5, release=0.16) * 0.5, low=6500)


def lf_note():
    """One lamp strikes on its note (the reload plays five, up the chord): a buzz and a bright pluck."""
    d = 0.42
    out = silence(d)
    place(out, _buzz(0.03, 0.5), 0.0, 1.0)
    pluck = _pad((A3 * 2.0, A3 * 4.0), 0.4, _falling(2800.0, 700.0, 0.4), detune=1.5, gains=(1.0, 0.45), grid=False)
    place(out, pluck * env(0.4, 0.004, 0.4, power=1.6) * 1.2, 0.012, 1.0)
    return filt(out, low=7000)


@punched(HANDLE)
def lf_equip():
    """Raised: a relay clack, then a lamp's two false starts and the chord coming up."""
    d = 0.95
    out = silence(d)
    place(out, _relay(1.0), 0.0, 1.0)
    place(out, clunk(260, 0.05, 0.3), 0.07, 1.0)
    place(out, _buzz(0.045, 0.8), 0.3, 1.0)
    place(out, _buzz(0.045, 0.9), 0.42, 1.0)
    swell = _pad(_notes(CHORD), 0.38, np.linspace(600.0, 2600.0, len(t_axis(0.38))), grid=False)
    place(out, swell * env(0.38, 0.03, 0.38, power=1.3, release=0.1) * 0.8, 0.56, 1.0)
    return filt(out, low=7200)


# --- the inspect ----------------------------------------------------------------------

@punched(HANDLE)
def lf_flick():
    """A finger flicks the ball: a tap on glass and the spin singing off."""
    d = 0.7
    out = silence(d)
    place(out, click(0.008, 2700, 0.7), 0.0, 1.0)
    place(out, clunk(420, 0.03, 0.35), 0.001, 1.0)
    place(out, _glass(784.0, 0.2, 0.28), 0.002, 1.0)
    place(out, _glass(1108.7, 0.16, 0.16), 0.004, 1.0)
    t = t_axis(0.6)
    sing = band(noise(0.6), 2100, 1300) * (0.72 + 0.28 * np.sin(2 * np.pi * np.cumsum(30.0 - 22.0 * t / 0.6) / SR))
    place(out, sing * env(0.6, 0.02, 0.6, power=1.5) * 0.55, 0.02, 1.0)
    return filt(out, low=7200)


def lf_last_dance():
    """The Last Dance: the chord played slow and warm, swelling and letting go."""
    d = 2.6
    t = t_axis(d)
    swell = np.clip(t / 0.9, 0.0, 1.0) ** 1.5 * np.clip((d - t) / 1.1, 0.0, 1.0) ** 1.3
    pad = _pad(_notes(CHORD), d, 1100.0 + 1900.0 * swell, detune=0.7, grid=False)
    out = pad * swell * (1.0 + 0.05 * np.sin(2 * np.pi * 4.2 * t))
    place(out, _glass(880.0, 0.5, 0.16), 0.9, 1.0)
    place(out, _glass(1318.5, 0.5, 0.14), 1.25, 1.0)
    return filt(out, low=6000)


SOUNDS = [lf_strike, lf_tail, lf_servo, lf_tink, lf_reload, lf_unlatch, lf_drop, lf_holo, lf_seat, lf_latch, lf_spinup, lf_note,
          lf_equip, lf_flick, lf_last_dance]

VARIANTS = []

LOOPS = {
    "lf_chord": lf_chord,
    "lf_unison": lf_unison,
    "lf_whirr": lf_whirr,
}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
