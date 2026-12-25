"""Ascension sounds (docs/ASCENSION.md): the "ready" chime in a run and the
ceremony in the Arsenal: the drum roll under the lights, the ten pips counted
up a scale, the forge, the star, the marquee's fanfare and the reward cards.
Their names start with prog_, so they play on the ui bus like the rest of the
progression sounds.

    python tools/gen_audio.py ascension
"""
from gen_audio import *  # noqa: F401,F403  (tone, blip, env, place, silence, note, ...)


def _bell(freq, seconds, gain=1.0, bright=1.0):
    """Struck bell: inharmonic partials with their own decays."""
    out = silence(seconds)
    for ratio, g, decay in ((1.0, 1.0, 0.9), (2.0, 0.5, 0.5), (2.76, 0.35 * bright, 0.35), (5.4, 0.2 * bright, 0.18)):
        place(out, tone(freq * ratio, seconds, "sine") * env(seconds, 0.002, seconds * decay, power=1.8) * g, 0.0)
    return out * gain


def _brass(freq, seconds, gain=1.0):
    """Bright synth-brass stab: detuned saws through a closing filter."""
    body = (tone(freq, seconds, "saw") + tone(freq * 1.006, seconds, "saw") * 0.8 + tone(freq * 0.5, seconds, "square") * 0.3)
    body = filt(body, low=3200)
    return body * env(seconds, 0.012, seconds, sustain=0.35, power=1.2, release=0.08) * gain


def _snare_hit(seconds=0.09, gain=1.0):
    """One stroke of the snare: a short band of noise over a low thump."""
    hit = band(noise(seconds), 2600, 2200) * env(seconds, 0.001, seconds, power=2.2)
    place(hit, tone(190, seconds, "sine") * env(seconds, 0.001, seconds * 0.6, power=2.0), 0.0, 0.5)
    return hit * gain


def prog_ascend_ready():
    """In a run, the weapon's lap is mastered: three rising bells and a held glow."""
    out = silence(1.5)
    for i, n in enumerate((12, 16, 19)):
        place(out, _bell(note(n), 0.8, 0.5), i * 0.11)
    place(out, _bell(note(24), 1.1, 0.55, bright=1.3), 0.33)
    place(out, tone(note(0), 1.0, "sine") * env(1.0, 0.2, 1.0, power=1.0), 0.33, 0.12)
    return out


def prog_ascend_roll():
    """The drum roll under the lights: strokes that crowd together and swell."""
    length = 2.6
    out = silence(length)
    t = 0.0
    gap = 0.085
    while t < length - 0.12:
        swell = 0.25 + 0.75 * (t / length) ** 1.5
        place(out, _snare_hit(0.08, swell), t, 0.55)
        gap = max(0.032, gap * 0.965)
        t += gap
    place(out, filt(noise(length), high=5000) * env(length, length * 0.9, length, power=0.6, release=0.05), 0.0, 0.05)
    return out


def prog_ascend_pip():
    """One pip counted (the game raises the pitch for each of the ten)."""
    out = blip(note(7), 0.11, "square", 0.08)
    place(out, _bell(note(19), 0.22, 0.45), 0.0)
    return place(out, click(0.012, 3600), 0.0, 0.3)


def prog_ascend_forge():
    """The ten pips rush together: a rising whoosh that tightens to a point."""
    length = 0.85
    out = silence(length)
    rise = sweep(180, 2200, length, "saw", 2.2) * env(length, length * 0.85, length, power=0.5, release=0.04)
    place(out, filt(rise, low=5200), 0.0, 0.22)
    place(out, band(noise(length), 3200, 2600) * env(length, length * 0.9, length, power=0.5, release=0.03), 0.0, 0.28)
    place(out, sweep(90, 320, length, "sine", 1.6) * env(length, length * 0.8, length, power=0.7, release=0.05), 0.0, 0.35)
    return out


def prog_ascend_star():
    """The star is struck: a deep hit, a cymbal wash and a bright bell chord."""
    out = silence(2.4)
    place(out, sweep(170, 42, 0.7, "sine") * env(0.7, 0.003, power=1.5), 0.0, 0.9)
    place(out, filt(noise(1.8), high=4200) * env(1.8, 0.004, 1.8, power=1.4), 0.0, 0.22)
    for n in (0, 7, 12, 16):
        place(out, _brass(note(n - 12), 1.4), 0.0, 0.2)
    for i, n in enumerate((24, 28, 31, 36)):
        place(out, _bell(note(n), 1.7, 0.3, bright=1.3), i * 0.05)
    for i in range(12):
        place(out, blip(note(36 + (i * 5) % 12), 0.16, "sine", 0.1), 0.25 + i * 0.06, 0.12)
    return out


def prog_ascend_marquee():
    """The billing lights up: a short showtime fanfare, four notes up to a held chord."""
    out = silence(1.9)
    for i, n in enumerate((0, 4, 7, 12)):
        place(out, _brass(note(n - 5), 0.2), i * 0.1, 0.42)
    for n in (0, 4, 7, 12, 16):
        place(out, _brass(note(n - 5), 1.1), 0.42, 0.24)
    place(out, _bell(note(31), 1.3, 0.4), 0.42)
    place(out, _snare_hit(0.1, 1.0), 0.42, 0.35)
    return out


def prog_ascend_card():
    """A reward card lands: a soft thump and a coin-bright chime."""
    out = silence(0.45)
    place(out, clunk(170, 0.1, 0.5), 0.0)
    place(out, _bell(note(26), 0.4, 0.5), 0.02)
    return place(out, blip(note(33), 0.1, "square", 0.05), 0.04, 0.14)


def prog_ascend_final():
    """The calm ceremony (Reduce motion): one warm chord of bells, no build-up."""
    out = silence(1.8)
    for i, n in enumerate((12, 19, 24, 28)):
        place(out, _bell(note(n), 1.6, 0.4), i * 0.03)
    place(out, tone(note(0), 1.4, "sine") * env(1.4, 0.05, 1.4, power=1.2), 0.0, 0.15)
    return out


SOUNDS = [prog_ascend_ready, prog_ascend_roll, prog_ascend_pip, prog_ascend_forge, prog_ascend_star,
          prog_ascend_marquee, prog_ascend_card, prog_ascend_final]
# Defined here so the names imported from gen_audio (MUSIC is its folder path,
# VARIANTS its core list) are not mistaken for this pack's.
VARIANTS = []
LOOPS = {}
MUSIC = {}
