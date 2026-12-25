"""The Cold Reading (secondary): a fortune teller's card pistol. A plain card
is a paper 'fwip' with a snap and a faint shimmer of glass; The Sun is a warm
brass swell into a whoosh of fire, The Moon a reversed bell and three lullaby
notes, The Star a high crystal ping with a long tail. The crystal ball hums
like a quiet theremin (crd_hum, a loop; the game raises it a tone while a fated
card is next) and chimes when one comes up (crd_omen). The reload is a riffle
'brrrp', two taps of the deck, a velvet thud and a soft chime; the inspect has
card flicks and a small gong. All names start with "crd_"
(audio/mix.d/cold_reading.tres puts them in their categories).

    python tools/gen_audio.py cold_reading
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from gen_audio import _sub_thump

import _sidearm_fx as fx

## The lullaby's three falling notes (Hz): E5, C5, G4.
LULLABY = (659.3, 523.3, 392.0)
## The Sun's brass chord (Hz): D3, A3, D4, F#4.
BRASS = (146.8, 220.0, 293.7, 370.0)


def _ping(freq, d, gain=1.0):
    """Struck crystal: a pure partial with inharmonic shimmer, fast attack, long ring."""
    return additive(freq, d, [(1.0, 1.0, d * 0.4), (2.76, 0.3, d * 0.16), (5.4, 0.12, d * 0.07), (8.9, 0.05, d * 0.04)]) \
        * adsr(d, 0.0008, d, 1.0, 0.03) * gain


def _celesta(freq, d, gain=1.0):
    """A music-box note: soft, round, a little bell on top."""
    return additive(freq, d, [(1.0, 1.0, d * 0.35), (2.0, 0.22, d * 0.2), (4.07, 0.12, d * 0.08)]) * adsr(d, 0.004, d, 1.0, 0.05) * gain


def _paper(d, seed, low=1800.0, high=7500.0, gain=1.0):
    """A card through the air: a short dry hiss that opens and closes."""
    n = fx.hiss(d, seed)
    t = t_axis(d)
    shape = np.sin(np.pi * np.clip(t / d, 0.0, 1.0)) ** 0.7
    return filt(n, low=high, high=low) * shape * gain


def _flick(seed, gain=1.0):
    """One card snapped off a deck: a dry tick with a papery tail."""
    d = 0.06
    out = silence(d)
    fx.place_at(out, fx.tick(seed, 2300, 0.012, gain=0.8), 0.0)
    place(out, _paper(0.05, seed + 1, 1300, 5200, 0.35), 0.004, 1.0)
    place(out, clunk(420, 0.04, 0.3), 0.0, 1.0)
    return out * gain


def crd_fire():
    """A plain card: a paper 'fwip', the snap of it leaving the lips and a faint shimmer of glass."""
    d = 0.34
    out = silence(d)
    place(out, _paper(0.11, 9201, 900, 4800, 0.9), 0.0, 1.0)
    place(out, sweep(700, 1900, 0.07, "sine", 0.6) * env(0.07, 0.004, 0.06, power=1.5) * 0.16, 0.0, 1.0)
    place(out, clunk(230, 0.08, 0.75), 0.0, 1.0)
    place(out, _ping(1975.5, 0.3, 0.07), 0.014, 1.0)
    place(out, _ping(2637.0, 0.25, 0.04), 0.014, 1.0)
    return fx.fire(out, 9202, 2400, 0.6, (160, 75, 0.06, 0.7), 0.14, 0.035, 0.16, 1.15, 7000, 0.15)


def crd_sun_cast():
    """The Sun is dealt: a warm brass swell that opens into a whoosh of fire."""
    d = 0.75
    t = t_axis(d)
    brass = sum(tone(f, d, "saw") for f in BRASS) / len(BRASS)
    swell = np.clip(t / 0.22, 0.0, 1.0) ** 1.6 * np.exp(-np.maximum(t - 0.24, 0.0) / 0.2)
    out = filt(brass, low=1500, high=110) * swell * 0.75
    out = out + sum(tone(f * 2.0, d) for f in BRASS[1:]) / 3.0 * swell * 0.12
    whoosh = band(noise(d), 1500, 1100) * np.clip((t - 0.1) / 0.16, 0.0, 1.0) * np.exp(-np.maximum(t - 0.28, 0.0) / 0.16)
    out = out + whoosh * 0.5
    place(out, _paper(0.1, 9211, 1500, 8000, 0.5), 0.0, 1.0)
    return filt(fx.glue(out, 1.3, 9000), high=90)


def crd_sun_burst():
    """The Sun lands: a soft whoomp of flame, a roar that rolls off and a last warm brass bloom."""
    d = 1.0
    t = t_axis(d)
    out = _sub_thump(120, 50, d, 0.14) * 1.0
    roar = filt(noise(d), low=2200, high=160) * np.exp(-t / 0.2) * (1.0 + 0.25 * np.sin(2 * np.pi * 23 * t))
    out = out + roar * 0.7
    crackle = band(noise(d), 4200, 2200) * np.exp(-t / 0.11) * 0.22
    out = out + crackle
    bloom = sum(tone(f, d, "saw") for f in BRASS) / len(BRASS)
    out = out + filt(bloom, low=1300, high=120) * env(d, 0.012, 0.5, power=1.8) * 0.3
    return fx.fire(out, 9221, 2400, 0.45, (110, 46, 0.12, 0.8), 0.4, 0.06, 0.3, 1.25, 8500, 0.2)


def crd_moon_cast():
    """The Moon is dealt: a bell played backwards, swelling up to the card's snap."""
    d = 0.5
    bell = additive(659.3, d, [(1.0, 1.0, 0.22), (2.0, 0.5, 0.16), (2.99, 0.3, 0.1), (4.2, 0.2, 0.08), (5.43, 0.1, 0.05)]) * adsr(d, 0.001, d, 1.0, 0.04)
    out = bell[::-1].copy() * 0.6
    out *= np.clip((d - t_axis(d)) / 0.012, 0.0, 1.0)
    tail = silence(d + 0.3)
    place(tail, out, 0.0, 1.0)
    place(tail, _paper(0.09, 9231, 1700, 8000, 0.45), d - 0.03, 1.0)
    place(tail, _celesta(659.3, 0.3, 0.2), d - 0.005, 1.0)
    return filt(tail, low=9000, high=140)


def crd_moon_hush():
    """The Moon lands: three falling lullaby notes on a music box over a breath of soft air."""
    d = 1.5
    out = silence(d)
    for i, f in enumerate(LULLABY):
        place(out, _celesta(f, 0.9, 0.5 - 0.06 * i), 0.02 + 0.2 * i, 1.0)
        place(out, _celesta(f * 2.0, 0.7, 0.13), 0.02 + 0.2 * i, 1.0)
    t = t_axis(d)
    air = band(noise(d), 900, 500) * np.clip(t / 0.08, 0.0, 1.0) * np.exp(-t / 0.5) * 0.16
    return filt(out + air, low=8500, high=120)


def crd_star_cast():
    """The Star is dealt: a high crystal ping with a long glittering tail."""
    d = 1.3
    out = silence(d)
    place(out, _ping(987.8, 1.25, 0.4), 0.0, 1.0)
    place(out, _ping(1318.5, 1.25, 0.42), 0.004, 1.0)
    place(out, _ping(1975.5, 1.1, 0.38), 0.008, 1.0)
    place(out, _ping(2637.0, 0.8, 0.14), 0.012, 1.0)
    place(out, _paper(0.09, 9241, 1200, 5200, 0.5), 0.0, 1.0)
    place(out, clunk(240, 0.07, 0.4), 0.0, 1.0)
    rng_s = np.random.default_rng(9242)
    for k in range(7):
        place(out, _ping(rng_s.uniform(2600, 4400), 0.18, rng_s.uniform(0.03, 0.06)), 0.12 + 0.11 * k + rng_s.uniform(0.0, 0.04), 1.0)
    return filt(out, low=9000, high=300)


def crd_star_hit():
    """The Star goes through a zombie: a bright crystal chime and a small crack."""
    d = 0.55
    out = silence(d)
    place(out, _ping(1174.7, 0.5, 0.42), 0.0, 1.0)
    place(out, _ping(1760.0, 0.45, 0.36), 0.0, 1.0)
    place(out, _ping(2349.3, 0.4, 0.14), 0.0, 1.0)
    place(out, filt(noise(0.04), high=1200, low=6000) * env(0.04, 0.0004, 0.03, power=2.0) * 0.7, 0.0, 1.0)
    place(out, clunk(180, 0.09, 0.8), 0.0, 1.0)
    return filt(out, low=9000, high=120)


def crd_omen():
    """A fated card comes up next: two quiet glass notes a fourth apart (the game sets the pitch)."""
    d = 0.5
    out = silence(d)
    for at, f in ((0.0, 1046.5), (0.075, 1396.9)):
        place(out, _celesta(f, 0.42, 0.3), at, 1.0)
        place(out, _celesta(f * 0.5, 0.42, 0.38), at, 1.0)
    return filt(out, low=9000, high=200)


def crd_hum():
    """The crystal ball: a quiet theremin with a slow vibrato. Two seconds, a
    whole number of cycles of every part, so it loops without a seam."""
    d = 2.0
    t = t_axis(d)
    freq, depth, rate = 294.0, 0.011, 5.5
    # The phase of a tone whose pitch wavers `depth` at `rate` Hz, starting on a crest.
    phase = 2 * np.pi * freq * t + (freq * depth / rate) * (1.0 - np.cos(2 * np.pi * rate * t))
    out = np.cos(phase) + np.cos(2 * phase) * 0.16 + np.cos(3 * phase) * 0.05
    return out * (0.85 + 0.15 * np.cos(2 * np.pi * 0.5 * t))


def crd_reload():
    """The shuffle, timed for WeaponData.reload_time (1.9 s): the lid flips, the
    old deck flutters out, a new one prints in, the riffle 'brrrp', two taps
    on the frame, the velvet thud of the lid and a soft chime as the ball clears."""
    out = silence(2.3)
    fx.place_at(out, fx.latch(9251, 420, 0.6), 0.08)
    place(out, _paper(0.3, 9252, 1200, 6000, 0.3), 0.16, 1.0)
    fx.place_at(out, fx.holo(0.3, 900, 2100, 9253, 0.22), 0.36)
    # The riffle: the cards of two halves falling alternately, faster as they go.
    at = 0.68
    for k in range(18):
        place(out, _flick(9260 + k, 0.55 + 0.02 * k) * (1.0 if k % 2 else 0.85), at, 1.0)
        at += 0.03 - 0.0007 * k
    place(out, _paper(0.42, 9254, 2000, 7000, 0.16), 0.68, 1.0)
    for tap_at, gain in ((1.23, 0.75), (1.33, 0.9)):
        place(out, clunk(520, 0.05, 0.55 * gain), tap_at, 1.0)
        fx.place_at(out, fx.tick(9255, 2200, 0.012, gain=0.6 * gain), tap_at)
    place(out, _paper(0.12, 9256, 1400, 5000, 0.3), 1.44, 1.0)
    # The lid comes down on its velvet.
    place(out, _sub_thump(150, 70, 0.16, 0.06) * 0.7 + filt(noise(0.16), low=900) * env(0.16, 0.002, 0.08, power=2.0) * 0.5, 1.62, 1.0)
    place(out, _celesta(784.0, 0.5, 0.26) + _celesta(1174.7, 0.5, 0.2), 1.76, 1.0)
    return filt(out, low=8500, high=90)


def crd_equip():
    """Raised: a card thumbed off the deck and the ball's glass ringing awake."""
    out = silence(0.6)
    place(out, _flick(9271, 1.0), 0.0, 1.0)
    place(out, clunk(260, 0.08, 0.8), 0.02, 1.0)
    place(out, _paper(0.12, 9272, 900, 4200, 0.4), 0.0, 1.0)
    place(out, _ping(784.0, 0.5, 0.16), 0.06, 1.0)
    place(out, _ping(1174.7, 0.45, 0.12), 0.12, 1.0)
    return filt(out, low=8500, high=110)


def crd_flick():
    """The reading: one card turned over (the game sets the pitch)."""
    out = silence(0.14)
    place(out, _flick(9281, 1.0), 0.0, 1.0)
    place(out, _paper(0.1, 9282, 1000, 4600, 0.4), 0.02, 1.0)
    return filt(out, low=7500, high=200)


def crd_gong():
    """The ball gives its verdict: a small, dry gong."""
    d = 1.5
    out = additive(246.9, d, [(1.0, 0.7, 0.7), (1.51, 0.5, 0.55), (2.06, 0.45, 0.4), (2.74, 0.3, 0.3), (3.5, 0.22, 0.22), (4.4, 0.14, 0.15), (5.9, 0.08, 0.1)])
    t = t_axis(d)
    out *= adsr(d, 0.003, d, 1.0, 0.1) * (1.0 + 0.12 * np.sin(2 * np.pi * 3.1 * t))
    place(out, filt(noise(0.05), low=2600, high=300) * env(0.05, 0.001, 0.03, power=2.0) * 0.35, 0.0, 1.0)
    return filt(out, low=7500, high=110)


def crd_jester():
    """The Jester: a shake of little bells and a two-note 'nyah-nyah' on a reed."""
    d = 1.1
    out = silence(d)
    rng_j = np.random.default_rng(9291)
    for k in range(10):
        place(out, _ping(rng_j.uniform(3800, 6400), 0.12, rng_j.uniform(0.1, 0.2)), 0.02 + 0.035 * k + rng_j.uniform(0.0, 0.012), 1.0)
    for i, (f, at) in enumerate(((659.3, 0.42), (523.3, 0.6), (659.3, 0.78))):
        note_d = 0.2 if i < 2 else 0.28
        reed = tone(f, note_d, "square", 0.02, 7.0) * 0.5 + tone(f * 2.0, note_d, "saw") * 0.2
        place(out, filt(reed, low=2600, high=350) * adsr(note_d, 0.012, 0.08, 0.75, 0.05) * 0.4, at, 1.0)
    return filt(out, low=9500, high=250)


SOUNDS = [crd_fire, crd_sun_cast, crd_sun_burst, crd_moon_cast, crd_moon_hush, crd_star_cast, crd_star_hit, crd_omen, crd_reload,
          crd_equip, crd_flick, crd_gong, crd_jester]

VARIANTS = [(crd_fire, (0.95, 1.06))]

LOOPS = {
    "crd_hum": crd_hum,
}
# `from gen_audio import *` also imports gen_audio's MUSIC folder path; this pack has no music.
MUSIC = {}
