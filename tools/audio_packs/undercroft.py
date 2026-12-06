"""The Undercroft (Bone Catacombs) sound pack: the catacombs music and
ambience, and the Mushroom Creeper, Bone Knight and Ossuary Lord voices and
tells.

    python tools/gen_audio.py undercroft

    audio/music/bone_catacombs_loop.ogg   ~35 s slow catacomb march (4/4, 96 BPM,
                                          E minor): a low drone, tolling bells, a
                                          plucked bass, a bone xylophone answering
                                          the bells and a muffled kettle drum
    audio/music/bone_catacombs_final.ogg  its final-wave variant (timpani on every
                                          beat, a rattle drive, a choir pad and a
                                          pipe organ on the tune); same tempo and length
    audio/music/under_ambience.ogg        16 s: a deep cave rumble, water drips
                                          echoing, the canal lapping, a far
                                          bell, bones settling
    audio/sfx/under_*.wav                 enemy voices, tells and hits
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403
from fright import choir, organ, pizz, rattle, timpani, xylo


# ---------------------------------------------------------------------------
# Instruments
# ---------------------------------------------------------------------------

def bell(freq, seconds=2.4):
    """A tolling iron bell: inharmonic partials (hum, prime, tierce, quint,
    nominal) that ring on, with a hard strike on top."""
    t = t_axis(seconds)
    x = sum(np.sin(2 * np.pi * freq * r * t) * a * np.exp(-t * dcy)
            for r, a, dcy in ((0.5, 0.6, 1.2), (1.0, 1.0, 1.8), (1.19, 0.5, 2.6), (1.5, 0.35, 3.2), (2.0, 0.45, 3.8), (2.74, 0.2, 6.0)))
    strike = band(noise(0.02), freq * 4, freq * 2) * env(0.02, 0.0005, power=2.0)
    out = x * env(seconds, 0.002, seconds, power=0.6)
    place(out, strike, 0.0, 0.6)
    return out


def drone(n, root_hz, shift=0.0):
    """A slowly beating low drone (two detuned saws through a dark filter)."""
    t = np.arange(n) / SR
    x = np.zeros(n)
    for det in (0.997, 1.003):
        x += 2.0 * ((root_hz * det * t + shift) % 1.0) - 1.0
    return filt(x, low=320, high=40) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 7.0 + shift))


def drip(freq=1400):
    """A water drop: a quick rising 'plip' with a little ring."""
    d = 0.18
    t = t_axis(d)
    f = freq * (1.0 + 0.9 * (t / d))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 32)


def echo(x, delay=0.21, feedback=0.42, taps=4):
    """A cave echo: decaying repeats of x."""
    out = silence(len(x) / SR + delay * taps)
    for k in range(taps + 1):
        place(out, x, k * delay, feedback ** k)
    return out


def bone_clack(seconds=0.09, pitch=1.0):
    """Two bones knocking together."""
    t = t_axis(seconds)
    knock = (np.sin(2 * np.pi * 1300 * pitch * t) + 0.5 * np.sin(2 * np.pi * 3100 * pitch * t)) * np.exp(-t * 60)
    return knock + band(noise(seconds), 2600 * pitch, 1500) * np.exp(-t * 80) * 0.5


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def catacombs_loop(intense=False):
    """96 BPM, 14 bars of 4/4 (35 s) in E minor: Em - C - Am - B, twice, then
    Em - G - C - B - Em - B. A drone on E under it all, a bell tolling on
    every bar, a plucked bass on 1 and 3, the bone xylophone answering the
    bells on the off-beats and a muffled drum. intense=True
    (bone_catacombs_final) adds timpani on every beat, a rattle drive, the
    organ on the tune and a choir pad: same tempo and length, so the game
    cross-fades in time."""
    bpm = 96.0
    beat = 60.0 / bpm
    bars = 14
    d = bars * 4 * beat
    n = int(SR * (d + 2.0))
    left, right = silence(d + 2.0), silence(d + 2.0)

    def both(x, at, gain, pan=0.5):
        place(left, x, at, gain * (1 - pan) * 2)
        place(right, x, at, gain * pan * 2)

    left += drone(n, note(-29), 0.0) * 0.09
    right += drone(n, note(-29), 0.37) * 0.09
    prog = [(-5, (0, 3, 7)), (-9, (0, 4, 7)), (-12, (0, 3, 7)), (-10, (0, 4, 7)),
            (-5, (0, 3, 7)), (-9, (0, 4, 7)), (-12, (0, 3, 7)), (-10, (0, 4, 7)),
            (-5, (0, 3, 7)), (-2, (0, 4, 7)), (-9, (0, 4, 7)), (-10, (0, 4, 7)), (-5, (0, 3, 7)), (-10, (0, 4, 7))]
    tune = [7, 10, 12, 14, 15, 14, 12, 10, 7, 5, 3, 2, 7, 6]
    drum = sweep(80, 38, 0.4, "sine", 0.5) * env(0.4, 0.002, power=2.0)
    for bar in range(bars):
        root, chord = prog[bar]
        t0 = bar * 4 * beat
        both(bell(note(root + 12), 3.2), t0, 0.16, 0.4)
        for b in (0, 2):
            both(pizz(note(root - 12), beat * 1.6), t0 + b * beat, 0.8, 0.5)
        both(drum, t0, 0.5)
        both(drum, t0 + 2.5 * beat, 0.25)
        both(rattle(0.1), t0 + 3 * beat, 0.09, 0.3)
        for k, b in enumerate((1.5, 3.5)):
            both(xylo(note(root + 24 + chord[1 + k])), t0 + b * beat, 0.09, 0.7)
        s = tune[bar]
        both(xylo(note(s + 12), 0.7), t0 + 1 * beat, 0.12, 0.62)
        if intense:
            for b in range(4):
                both(timpani(note(root - 24), 0.7), t0 + b * beat, 0.32 if b % 2 == 0 else 0.2, 0.45)
            for k in range(8):
                both(rattle(0.05), t0 + (k + 0.5) * beat * 0.5, 0.06, 0.35)
            both(organ(note(s), beat * 1.9, 0.8), t0 + beat, 0.12, 0.55)
            if bar % 2 == 0:
                both(choir([root + 12 + c for c in chord], 8 * beat * 0.98), t0, 0.06, 0.45)
            if bar == bars - 1:
                both(cymbal(1.4), t0 + 3 * beat, 0.07, 0.6)
        elif bar % 4 == 3:
            both(cymbal(1.2), t0 + 3 * beat, 0.03, 0.6)
    return fold_loop(left, right, d)


def under_ambience():
    """16 s seamless bed: a deep cave rumble, water drops echoing off the
    vaults, the canal lapping, a far bell and bones settling."""
    d = 16.0
    n = int(SR * (d + 1.0))
    t = np.arange(n) / SR
    left = filt(rng.uniform(-1, 1, n), low=140, high=25) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0)) * 0.9
    right = filt(rng.uniform(-1, 1, n), low=140, high=25) * (0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0 + 1.3)) * 0.9
    lap = filt(rng.uniform(-1, 1, n), low=700, high=150) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.31 * t)) ** 3
    left += lap * 0.12
    right += lap * 0.08
    for k, at in enumerate((0.8, 2.9, 3.4, 5.6, 8.1, 9.7, 12.2, 13.0, 14.6)):
        x = echo(drip(rng.uniform(1100, 1900)), delay=rng.uniform(0.17, 0.26))
        place(left if k % 2 else right, x, at, 0.05)
    place(left, filt(bell(note(-17), 4.0), low=900), 6.0, 0.04)
    place(right, filt(bell(note(-17), 4.0), low=900), 6.08, 0.03)
    for at in (10.5, 10.62, 10.7, 10.86):
        place(right, bone_clack(0.09, rng.uniform(0.8, 1.2)), at, 0.03)
    stereo = np.stack([left, right], axis=1)
    return loopable(stereo, 1.0)


# ---------------------------------------------------------------------------
# Mushroom Creeper
# ---------------------------------------------------------------------------

def under_creeper_hiss_1():
    """A wet, spore-choked hiss."""
    d = 0.6
    t = t_axis(d)
    out = band(noise(d), 3400, 2400) * env(d, 0.04, d, power=0.8) * (0.7 + 0.3 * np.sin(2 * np.pi * 19 * t))
    place(out, groan(180, d, glide=0.3, formants=((700, 160), (1500, 220)), rasp=0.6, wobble=0.05), 0.0, 0.4)
    return out


def under_creeper_hiss_2():
    d = 0.5
    t = t_axis(d)
    out = band(noise(d), 2900, 2000) * env(d, 0.02, d, power=1.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 27 * t))
    place(out, groan(200, d, glide=-0.3, formants=((760, 160), (1600, 220)), rasp=0.6, wobble=0.04), 0.0, 0.35)
    return out


def under_creeper_pounce():
    """The pounce telegraph: the caps flare with a rising, bubbling glow and
    a sharp hiss."""
    d = 0.7
    t = t_axis(d)
    f = 300 + 900 * (t / d) ** 1.5
    glow = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * t)) * env(d, 0.05, d, power=0.4, release=0.05)
    hiss = band(noise(d), 4200, 2600) * (t / d) ** 2
    return glow * 0.6 + hiss * 0.8


def under_creeper_launch():
    """Leaping: a puff of spores and a screech."""
    d = 0.45
    t = t_axis(d)
    out = filt(noise(d), low=1800, high=200) * np.exp(-t * 14)
    place(out, groan(260, 0.35, glide=0.5, formants=((800, 180), (1700, 240)), rasp=0.7, wobble=0.0), 0.0, 0.6)
    return out


def under_creeper_land():
    """Landing: a soft, squelchy thump."""
    d = 0.4
    t = t_axis(d)
    thump = sweep(120, 45, d, "sine", 0.5) * np.exp(-t * 12)
    squelch = np.sin(2 * np.pi * (260 + 120 * np.sin(2 * np.pi * 18 * t)) * t) * np.exp(-t * 16)
    return thump + filt(squelch, low=1200) * 0.4


def under_creeper_skitter():
    """Claws skittering over stone."""
    out = silence(0.35)
    for k in range(7):
        place(out, band(noise(0.02), 3000, 1800) * env(0.02, 0.001, power=1.8), k * 0.045, 0.8 - k * 0.06)
    return out


# ---------------------------------------------------------------------------
# Bone Knight
# ---------------------------------------------------------------------------

def under_knight_rattle_1():
    """A hollow skeletal groan through a helm, and the rattle of its bones."""
    out = silence(1.1)
    place(out, groan(84, 1.0, glide=-0.2, formants=((360, 90), (700, 140)), rasp=0.5, wobble=0.05), 0.0, 1.0)
    for k in range(4):
        place(out, bone_clack(0.08, 1.0 + 0.1 * k), 0.15 + k * 0.08, 0.25)
    return out


def under_knight_rattle_2():
    out = silence(1.2)
    place(out, groan(78, 1.1, glide=0.15, formants=((330, 90), (660, 130)), rasp=0.55, wobble=0.04), 0.0, 1.0)
    for k in range(3):
        place(out, bone_clack(0.08, 0.9 + 0.12 * k), 0.4 + k * 0.1, 0.25)
    return out


def under_knight_rap():
    """The charge telegraph: a sword rapped on the shield three times, each
    ring brighter, over a rising ghostly whine."""
    d = 1.1
    out = silence(d)
    for k in range(3):
        at = k * 0.33
        tt = t_axis(0.3)
        clang = sum(np.sin(2 * np.pi * f * (1 + 0.08 * k) * tt) * a for f, a in ((520, 1.0), (1370, 0.5), (2710, 0.3))) * np.exp(-tt * 14)
        place(out, clang + band(noise(0.3), 3000, 2000) * np.exp(-tt * 60) * 0.6, at, 0.6 + 0.15 * k)
    t = t_axis(d)
    whine = theremin_whine(d) * (t / d) ** 1.5
    place(out, whine, 0.0, 0.25)
    return out


def theremin_whine(seconds):
    """A ghostly whine that climbs (the Bone Knight's lantern)."""
    t = t_axis(seconds)
    f = 420 * (1.0 + 0.6 * t / seconds) * (1.0 + 0.015 * np.sin(2 * np.pi * 6 * t))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def under_knight_charge():
    """Charging: armour clatter and a howl."""
    d = 0.8
    out = silence(d)
    for k in range(6):
        place(out, bone_clack(0.07, 0.7 + 0.05 * k), k * 0.11, 0.5)
    place(out, groan(110, 0.7, glide=0.5, formants=((420, 110), (900, 160)), rasp=0.6, wobble=0.0), 0.0, 0.7)
    return out


def under_knight_bash():
    """The shield hits: a heavy iron clang and a thud."""
    d = 0.7
    t = t_axis(d)
    clang = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((310, 1.0), (790, 0.5), (1720, 0.3))) * np.exp(-t * 7)
    thud = sweep(110, 40, 0.3, "sine", 0.5) * env(0.3, 0.001, 0.25, power=2.0)
    out = clang * 0.6
    place(out, thud, 0.0, 1.0)
    place(out, filt(noise(0.05), low=4000, high=500) * env(0.05, 0.001, power=1.5), 0.0, 0.8)
    return out


def under_knight_block():
    """A shot glancing off the shield: a bright ping."""
    d = 0.35
    t = t_axis(d)
    ping = (np.sin(2 * np.pi * 1850 * t) + 0.4 * np.sin(2 * np.pi * 4300 * t)) * np.exp(-t * 16)
    return ping + band(noise(d), 5000, 2500) * np.exp(-t * 70) * 0.6


def under_knight_shield_break():
    """The shield splits: a crack, a clatter of pieces and the lantern going out."""
    d = 1.0
    out = silence(d)
    place(out, filt(noise(0.08), low=5000, high=400) * env(0.08, 0.001, power=1.2), 0.0, 1.2)
    place(out, sweep(260, 70, 0.4, "sine", 0.5) * env(0.4, 0.001, 0.35, power=1.8), 0.0, 0.8)
    for k in range(6):
        place(out, bone_clack(0.08, rng.uniform(0.6, 1.0)), 0.12 + k * 0.1 + rng.uniform(0, 0.04), 0.5 - k * 0.05)
    tt = t_axis(0.6)
    place(out, np.sin(2 * np.pi * np.cumsum(600 * (1.0 - tt / 0.6 * 0.7)) / SR) * env(0.6, 0.01, 0.6, power=1.0), 0.15, 0.25)
    return out


# ---------------------------------------------------------------------------
# The Ossuary Lord
# ---------------------------------------------------------------------------

def under_lord_laugh_1():
    """A deep, echoing 'heh-heh-heh'."""
    out = silence(1.0)
    for k, f in enumerate((74, 70, 66)):
        place(out, groan(f, 0.26, glide=-0.3, formants=((380, 100), (760, 150)), rasp=0.55, wobble=0.03), k * 0.25, 1.0 - k * 0.12)
    return echo(out, 0.23, 0.35, 2)


def under_lord_laugh_2():
    out = silence(1.2)
    for k, f in enumerate((64, 70, 76, 64)):
        place(out, groan(f, 0.22, glide=0.25, formants=((350, 90), (720, 140)), rasp=0.6, wobble=0.03), k * 0.21, 0.9)
    return echo(out, 0.23, 0.35, 2)


def under_lord_bones_rise():
    """The bone wall telegraph: stone grinding and a rush of rattling bones."""
    d = 1.0
    t = t_axis(d)
    grind = filt(noise(d), low=600, high=60) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t)) * env(d, 0.15, d, power=0.6, release=0.1)
    out = grind * 0.9
    for k in range(10):
        place(out, bone_clack(0.07, rng.uniform(0.7, 1.3)), 0.3 + k * 0.06, 0.25 + 0.03 * k)
    return out


def under_lord_bell():
    """The summon telegraph: the catacombs' great bell tolls twice."""
    d = 2.2
    out = silence(d)
    place(out, bell(note(-24), 2.2), 0.0, 0.8)
    place(out, bell(note(-24), 1.4), 0.75, 0.6)
    return out


SOUNDS = [
    under_creeper_hiss_1, under_creeper_hiss_2, under_creeper_pounce, under_creeper_launch, under_creeper_land, under_creeper_skitter,
    under_knight_rattle_1, under_knight_rattle_2, under_knight_rap, under_knight_charge, under_knight_bash, under_knight_block,
    under_knight_shield_break,
    under_lord_laugh_1, under_lord_laugh_2, under_lord_bones_rise, under_lord_bell,
]

MUSIC = {
    "bone_catacombs_loop": catacombs_loop,
    "bone_catacombs_final": lambda: catacombs_loop(intense=True),
    "under_ambience": under_ambience,
}
