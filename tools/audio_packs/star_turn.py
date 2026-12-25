"""The Star Turn (primary): an orrery rifle that flings glass planets. A low
'thoom' with a rising slingshot whistle for the shot and one celesta note per
planet (a six-note phrase across a magazine); a soft 'whum' as a moon comes
round its host, a glass knock when it strikes, a zing when its host falls; a
glass-harmonica swell for the aim; a ratchet, rising chimes and a latch for
the reload; a music-box tick when it is dry; a gyroscope's whirr and the
hush and flash of an eclipse for the inspect. All names start with "stt_"
(audio/mix.d/star_turn.tres puts them in their categories).

    python tools/gen_audio.py star_turn
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx

## The phrase's tonic (D5) and the six planets' notes in firing order, in
## semitones above it: a rising triad, a step back, a leap and the octave
## (D F# A E B D: nothing above D6, so a note every half second stays round,
## not shrill). scripts/weapons/star_turn_moon.gd pitches each moon's sounds
## the same way.
TONIC = 587.33
PHRASE = (0, 4, 7, 2, 9, 12)


def _celesta(freq, d, gain=1.0):
    """A celesta bar: a soft felt strike, a pure fundamental with a faint
    octave and a short bright partial, ringing down over `d` seconds."""
    out = additive(freq, d, [(1.0, 1.0, d * 0.42), (2.0, 0.2, d * 0.2), (3.0, 0.05, d * 0.1), (4.16, 0.08, 0.05)]) \
        * adsr(d, 0.002, d, 1.0, min(0.04, d * 0.3))
    strike = band(noise(0.012), min(freq * 2.5, 6000.0), freq) * env(0.012, 0.0005, 0.012, power=2.0) * 0.35
    out[:len(strike)] += strike
    return out * gain


def _glass(freq, d, gain=1.0):
    """A struck glass ball: a pure partial with inharmonic shimmer, fast attack."""
    return additive(freq, d, [(1.0, 1.0, d * 0.5), (2.32, 0.3, d * 0.22), (4.25, 0.12, d * 0.1)]) \
        * adsr(d, 0.0008, d, 1.0, min(0.02, d * 0.3)) * gain


def _harmonica(freq, d, attack, gain=1.0):
    """A wetted glass rim: a slow pure swell with a faint slow shimmer."""
    t = t_axis(d)
    body = tone(freq, d, "sine", 0.0025, 4.2) + tone(freq * 2.0, d, "sine", 0.002, 4.6) * 0.12
    swell = np.clip(t / attack, 0.0, 1.0) ** 1.6 * (0.9 + 0.1 * np.sin(2 * np.pi * 3.1 * t))
    return body * swell * gain


def stt_fire():
    """The shot: a low round 'thoom' as the planet leaves the gate and the
    rising whistle of the slingshot down the rails; the collar clicks on."""
    d = 0.62
    out = _sub_thump(118, 44, d, 0.15) * 1.5
    place(out, filt(noise(0.05), high=300, low=2600) * env(0.05, 0.0006, 0.035, power=2.0) * 0.6, 0.0, 1.0)
    place(out, sweep(300, 120, 0.2, "tri", 0.8) * env(0.2, 0.003, 0.18, power=1.5) * 0.4, 0.0, 1.0)
    # The whistle: a pure rising glide with air round it.
    wd = 0.3
    whistle = sweep(520, 2350, wd, "sine", 0.55) + sweep(1040, 4700, wd, "sine", 0.55) * 0.12
    air = band(noise(wd), 2600, 1100) * 0.35
    place(out, (whistle * 0.3 + air * 0.2) * env(wd, 0.02, wd, power=1.3, release=0.08), 0.012, 1.0)
    fx.place_at(out, fx.tick(7301, 2300, gain=0.8), 0.19)
    return fx.fire(out, 7302, 2000, 0.45, (104, 42, 0.14, 1.15), 0.36, 0.055, 0.28, 1.25, 8200)


def _note(k):
    """Planet k's celesta note."""
    def make():
        d = 0.85
        out = _celesta(TONIC * 2.0 ** (PHRASE[k] / 12.0), d, 0.8)
        return filt(out, low=9000)
    make.__name__ = f"stt_note{k}"
    make.__doc__ = f"The celesta note of planet {k} (the phrase's {k + 1}th)."
    return make


stt_note0, stt_note1, stt_note2, stt_note3, stt_note4, stt_note5 = (_note(k) for k in range(6))


def stt_whum():
    """A moon passing: a soft low 'whum' that swells and goes (the game pitches it per moon)."""
    d = 0.36
    t = t_axis(d)
    swell = np.sin(np.pi * np.clip(t / d, 0.0, 1.0)) ** 1.6
    out = (sweep(150, 205, d, "sine", 1.0) + sweep(300, 410, d, "sine", 1.0) * 0.45 + sweep(600, 820, d, "sine", 1.0) * 0.16) * swell * 0.8
    out += band(noise(d), 700, 380) * swell * 0.6
    return filt(fade(out, 0.01, 0.03), low=3200)


def stt_knock():
    """A glass ball knocking something soft-shelled: a short woody knock under a struck glass."""
    d = 0.26
    out = silence(d)
    place(out, clunk(300, 0.06, 1.0), 0.0, 1.0)
    place(out, filt(noise(0.02), high=900, low=5000) * env(0.02, 0.0004, 0.02, power=2.0) * 0.35, 0.0, 1.0)
    place(out, _glass(TONIC * 2.0, 0.2, 0.42), 0.0, 1.0)
    place(out, _glass(TONIC * 3.37, 0.09, 0.16), 0.0, 1.0)
    return filt(fx.glue(out, 1.15, 9000), low=9000)


def stt_zing():
    """The host falls and its moon is let go: a quick rising glass zing with a ringing tail."""
    d = 0.5
    out = silence(d)
    place(out, sweep(500, 1900, 0.16, "sine", 1.7) * env(0.16, 0.004, 0.16, power=1.2, release=0.04) * 0.4, 0.0, 1.0)
    place(out, sweep(1000, 3800, 0.16, "sine", 1.7) * env(0.16, 0.004, 0.16, power=1.6, release=0.04) * 0.1, 0.0, 1.0)
    place(out, _glass(TONIC * 2.0, 0.4, 0.34), 0.11, 1.0)
    place(out, _glass(TONIC * 3.0, 0.3, 0.14), 0.11, 1.0)
    place(out, band(noise(0.22), 3600, 1500) * env(0.22, 0.01, 0.22, power=2.0) * 0.16, 0.02, 1.0)
    return filt(out, low=9000)


def stt_break():
    """A planet broken on scenery: a small crack and a few falling tinks of glass."""
    d = 0.42
    local = np.random.default_rng(7311)
    out = silence(d)
    place(out, filt(noise(0.04), high=1500, low=8000) * env(0.04, 0.0004, 0.03, power=2.2) * 0.7, 0.0, 1.0)
    place(out, clunk(260, 0.05, 0.5), 0.0, 1.0)
    for _ in range(7):
        at = (local.random() ** 1.6) * 0.28
        place(out, _glass(local.uniform(2200, 5200), local.uniform(0.05, 0.12), local.uniform(0.15, 0.35)), at, 1.0)
    return filt(out, low=9500)


def stt_aim():
    """Raised to the eye: a glass-harmonica note swells and two more join it, settling into a chord."""
    d = 1.25
    out = silence(d)
    for f, at, gain in ((TONIC * 0.5, 0.0, 0.5), (TONIC * 0.75, 0.16, 0.36), (TONIC * 1.25, 0.3, 0.26)):
        place(out, _harmonica(f, d - at, 0.3, gain), at, 1.0)
    t = t_axis(d)
    out *= np.clip((d - t) / 0.55, 0.0, 1.0) ** 1.3
    return filt(out, low=7000)


def stt_reload():
    """The reload begins: the clasp is thumbed open and the rings ratchet apart."""
    d = 0.5
    out = silence(d)
    fx.place_at(out, fx.latch(7321, 260, 0.9), 0.02)
    place(out, _glass(TONIC * 1.5, 0.2, 0.1), 0.03, 1.0)
    t = 0.12
    k = 0
    while t < d - 0.06:
        fx.place_at(out, fx.tick(7322 + k, 2700 + 260 * (k % 3), gain=0.8), t)
        t += 0.05 * (1.0 - 0.4 * (t - 0.12) / d)
        k += 1
    return filt(out, low=9000)


def stt_chime():
    """A planet turns to glass: one chime (the game plays it up the scale, a note per planet)."""
    d = 0.8
    out = _celesta(TONIC, d, 0.75)
    place(out, _glass(TONIC * 2.0, 0.5, 0.16), 0.0, 1.0)
    place(out, band(noise(0.25), 5200, 1800) * env(0.25, 0.02, 0.25, power=1.6) * 0.05, 0.0, 1.0)
    return filt(out, low=9000)


def stt_latch():
    """The rings shut: the clasp snaps home on the meridian with a small brass ring."""
    d = 0.32
    out = silence(d)
    fx.place_at(out, fx.latch(7331, 210, 1.1), 0.0)
    fx.place_at(out, fx.tick(7332, 3100, gain=0.9), 0.004)
    place(out, _glass(TONIC * 1.5, 0.28, 0.18), 0.01, 1.0)
    return filt(out, low=9000)


def stt_gate():
    """The next planet seats in the gate: a glass bead dropping into brass."""
    d = 0.16
    out = silence(d)
    fx.place_at(out, fx.tick(7341, 2100, gain=1.0), 0.0)
    place(out, clunk(420, 0.03, 0.3), 0.0, 1.0)
    place(out, _glass(TONIC * 2.0, 0.13, 0.22), 0.002, 1.0)
    return filt(out, low=9000)


def stt_dry():
    """No planets: a music-box comb plucked once on an empty drum."""
    d = 0.2
    out = silence(d)
    place(out, pluck(TONIC * 2.0, 0.18, harmonics=6, decay=0.07, tilt=1.4) * 0.6, 0.0, 1.0)
    fx.place_at(out, fx.tick(7351, 3300, gain=0.9), 0.0)
    return filt(out, low=9000)


def stt_equip():
    """Raised: a brass clack as the rings are let go and start turning, the sun's chord under it."""
    d = 0.6
    out = silence(d)
    place(out, clunk(220, 0.09, 0.7), 0.0, 1.0)
    fx.place_at(out, fx.tick(7361, 2500, gain=0.7), 0.0)
    place(out, _celesta(TONIC, 0.5, 0.3), 0.07, 1.0)
    place(out, _celesta(TONIC * 1.5, 0.45, 0.22), 0.13, 1.0)
    return filt(out, low=9500)


def stt_whirl():
    """The rings flicked: a gyroscope's whirr that sings down as it slows."""
    d = 2.1
    t = t_axis(d)
    hum = sweep(430, 235, d, "tri", 0.7) * 0.3 + sweep(860, 470, d, "sine", 0.7) * 0.2
    # The rings beat past each other, slower and slower.
    beat = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(26.0 - 15.0 * (t / d) ** 0.7) / SR)
    air = band(noise(d), 1900, 900) * 0.2
    out = (hum * beat + air * beat) * env(d, 0.03, d, power=1.1, release=0.5)
    fx.place_at(out, fx.tick(7371, 2800, gain=0.9), 0.0)
    return filt(out, low=7500)


def stt_still():
    """A fingertip stills the rings: a soft damped stop and one small ring."""
    d = 0.4
    out = silence(d)
    place(out, clunk(190, 0.07, 0.6), 0.0, 1.0)
    place(out, _celesta(TONIC * 1.5, 0.35, 0.3), 0.02, 1.0)
    return filt(out, low=8500)


def stt_eclipse():
    """The moon crosses the sun: the light goes out of the sound, a low hush falling away."""
    d = 1.9
    t = t_axis(d)
    swell = np.sin(np.pi * np.clip(t / d, 0.0, 1.0)) ** 0.8
    out = (sweep(196, 147, d, "sine", 0.8) * 0.6 + sweep(392, 294, d, "sine", 0.8) * 0.14) * swell
    out += band(noise(d), 700, 380) * swell * 0.3
    place(out, _harmonica(TONIC * 0.75, 1.2, 0.5, 0.12) * np.clip((1.2 - t_axis(1.2)) / 0.5, 0.0, 1.0), 0.5, 1.0)
    return filt(fade(out, 0.05, 0.2), low=5000)


def stt_diamond():
    """The diamond ring: the sun's edge flares and a bright chord rings out."""
    d = 1.2
    out = silence(d)
    for i, semis in enumerate((0, 4, 7, 12)):
        place(out, _celesta(TONIC * 2.0 ** (semis / 12.0), 0.9, 0.36), 0.03 * i, 1.0)
    place(out, band(noise(0.7), 5200, 2200) * env(0.7, 0.01, 0.7, power=1.8) * 0.12, 0.0, 1.0)
    return filt(out, low=10000)


SOUNDS = [stt_fire, stt_note0, stt_note1, stt_note2, stt_note3, stt_note4, stt_note5, stt_whum, stt_knock, stt_zing, stt_break,
          stt_aim, stt_reload, stt_chime, stt_latch, stt_gate, stt_dry, stt_equip, stt_whirl, stt_still, stt_eclipse, stt_diamond]

VARIANTS = [(stt_fire, (0.97, 1.03)), (stt_knock, (0.94, 1.06))]

LOOPS = {}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
