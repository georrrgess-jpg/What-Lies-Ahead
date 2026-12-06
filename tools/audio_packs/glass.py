"""Glasshouse (World 16) sound pack: Night Conservatory music and ambience, the
Thorn Shambler, Spore Bloat and Venus Queen, the flytraps and the root snare.

    python tools/gen_audio.py glass

    audio/music/night_conservatory_loop.ogg   45 s nocturne (3/4, 96 BPM, D minor,
                                              24 bars): a celesta tune
                                              over harp arpeggios, a low string pad, a
                                              glass-harmonica drone and a slow heartbeat
    audio/music/night_conservatory_final.ogg  its final-wave variant (same tempo and
                                              length: timpani, driving low strings, a
                                              bell answer, a heavier pulse)
    audio/music/glass_ambience.ogg            12 s: the glasshouse at night (dripping
                                              water, the pond, crickets, creaking iron,
                                              wind on the panes, a far frog)
    audio/sfx/glass_*.wav                     monsters, flytraps and the root snare
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403


# ---------------------------------------------------------------------------
# Instruments
# ---------------------------------------------------------------------------

def celesta(freq, seconds=1.2):
    """Celesta: a struck bar, pure with a quick bright ping."""
    return additive(freq, seconds, [(1.0, 1.0, 0.9), (2.0, 0.3, 0.3), (3.0, 0.12, 0.12), (4.1, 0.2, 0.05)]) \
        * adsr(seconds, 0.001, seconds, 1.0, 0.05)


def harp(freq, seconds=1.0):
    return pluck(freq, seconds, harmonics=10, decay=0.7, tilt=1.4)


def glass_harmonica(freq, seconds):
    """A wet finger on a glass rim: a pure tone swelling in, a faint beating."""
    a = additive(freq, seconds, [(1.0, 1.0, None), (2.0, 0.12, None), (3.0, 0.05, None)])
    b = additive(freq * 1.003, seconds, [(1.0, 0.5, None)])
    return (a + b) * adsr(seconds, seconds * 0.35, 0.1, 1.0, seconds * 0.35)


def string_pad(semis, seconds, bright=900.0):
    out = silence(seconds)
    for s in semis:
        out = out + filt(supersaw(note(s), seconds, voices=3, detune=0.1), low=bright) * 0.25
    return out * adsr(seconds, 0.6, 0.2, 0.9, 0.8)


def heartbeat(gain=1.0):
    """A soft low double thump."""
    d = 0.6
    out = silence(d)
    k = sweep(80, 42, 0.18, "sine", 0.5) * env(0.18, 0.003, power=2.0)
    place(out, k, 0.0, 1.0 * gain)
    place(out, k, 0.22, 0.65 * gain)
    return out


def timpani(freq, seconds=0.9):
    t = t_axis(seconds)
    body = np.sin(2 * np.pi * freq * t * (1.0 + 0.04 * np.exp(-t * 20))) + 0.3 * np.sin(2 * np.pi * freq * 1.5 * t)
    return (body + filt(noise(seconds), low=500) * 0.4 * np.exp(-t * 30)) * env(seconds, 0.002, seconds * 0.8, power=1.6)


def bell(freq, seconds=2.0):
    return additive(freq, seconds, [(1.0, 1.0, 1.6), (2.76, 0.4, 0.6), (5.4, 0.25, 0.25), (8.9, 0.1, 0.1)]) * adsr(seconds, 0.001, seconds, 1.0, 0.1)


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def night_conservatory_loop(intense=False):
    """96 BPM in 3/4, 24 bars (45 s) in D minor: Dm - Bb - Gm - A, Dm - F - C - A7,
    three times (the third with the tune an octave up). A celesta tune over
    harp arpeggios, a low string pad, a glass-harmonica drone on D and a slow
    heartbeat on the downbeat. intense=True (night_conservatory_final) adds
    timpani, driving low strings in eighths, a bell answering the tune and a
    doubled pulse: same tempo and length, so the game cross-fades in time."""
    bpm = 96.0
    beat = 60.0 / bpm
    bars = 24
    d = bars * 3 * beat
    bus, hall = Bus(d), Bus(d)
    # Roots as semitones from A4.
    prog = [(-7, (0, 3, 7)), (-11, (0, 4, 7)), (-14, (0, 3, 7)), (-12, (0, 4, 7)),
            (-7, (0, 3, 7)), (-16, (0, 4, 7)), (-9, (0, 4, 7)), (-12, (0, 4, 7, 10))]
    # Tune per bar: (semitones from A4, beat, length in beats). D5 = 5.
    tune = [
        [(5, 0, 2), (8, 2, 1)],
        [(10, 0, 1.5), (8, 1.5, 0.5), (5, 2, 1)],
        [(3, 0, 2), (5, 2, 0.5), (3, 2.5, 0.5)],
        [(1, 0, 3)],
        [(5, 0, 1), (8, 1, 1), (12, 2, 1)],
        [(13, 0, 2), (12, 2, 1)],
        [(10, 0, 1), (8, 1, 1), (7, 2, 1)],
        [(4, 0, 2), (0, 2, 1)],
    ]
    for bar in range(bars):
        root, chord = prog[bar % 8]
        t0 = bar * 3 * beat
        hall.add(string_pad([root - 12 + c for c in chord[:3]], 3 * beat + 0.8, bright=700 if not intense else 1100), t0, 0.22, 0.5)
        # Harp: an arpeggio up the chord in eighths.
        arp = [root + c for c in (chord[0], chord[1], chord[2], chord[0] + 12, chord[2], chord[1])]
        for k, s in enumerate(arp):
            hall.add(harp(note(s), 1.2), t0 + k * beat / 2, 0.16, 0.3 + 0.07 * k)
        bus.add(heartbeat(1.0 if not intense else 1.3), t0, 0.5)
        bus.add(audible_bass(pluck(note(root - 12), 3 * beat, harmonics=8, decay=0.9, tilt=1.4), 0.3), t0, 0.35)
        octave = 12 if bar >= 16 else 0
        for semis, at, length in tune[bar % 8]:
            hall.add(celesta(note(semis + octave), max(1.0, length * beat * 1.8)), t0 + at * beat, 0.3, 0.6)
            if intense:
                hall.add(bell(note(semis - 12), 2.0), t0 + at * beat + beat * 0.5, 0.08, 0.35)
        if intense:
            bus.add(timpani(note(root - 24)), t0, 0.45, 0.45)
            bus.add(timpani(note(root - 17), 0.5), t0 + 2 * beat, 0.25, 0.55)
            for e in range(6):
                s = note(root - 12 + (0 if e % 2 == 0 else 7))
                bus.add(filt(bl_osc(s, beat / 2 * 0.9, "saw"), low=900) * adsr(beat / 2 * 0.9, 0.005, 0.1, 0.6, 0.03),
                        t0 + e * beat / 2, 0.12, 0.45)
            bus.add(heartbeat(0.8), t0 + 1.5 * beat, 0.3)
            if bar % 4 == 3:
                bus.add(cymbal(1.6), t0 + 3 * beat, 0.05, 0.6)
        elif bar % 8 == 7:
            bus.add(riser(2 * beat) * 0.6, t0 + beat, 0.08, 0.5)
    # A glass-harmonica drone on D, breathing every four bars.
    for k in range(bars // 4):
        hall.add(glass_harmonica(note(-7), 4 * 3 * beat), k * 12 * beat, 0.09, 0.5)
        hall.add(glass_harmonica(note(0), 4 * 3 * beat), k * 12 * beat + 6 * beat, 0.05, 0.5)
    dry = bus.loop()
    wet = hall.loop()
    room = reverb(wet[:, 0], wet[:, 1], seconds=3.2, dark=3000)
    return dry + wet * 0.8 + room * 0.6


def glass_ambience():
    """12 s seamless bed: the glasshouse at night. A soft room tone, wind
    brushing the panes, crickets, water dripping into the pond, iron creaking
    as it cools, and a far frog."""
    d = 12.0
    n = int(SR * (d + 1.0))
    t = np.arange(n) / SR
    left = filt(rng.uniform(-1, 1, n), low=300, high=40) * 0.3
    right = filt(rng.uniform(-1, 1, n), low=300, high=40) * 0.3
    wind = band(rng.uniform(-1, 1, n), 900, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 6.5 + 1.0)) * 0.08
    left += wind
    right += np.roll(wind, SR // 3)
    # Crickets: chirps of three pulses, a little apart on each side.
    for side, buf in enumerate((left, right)):
        at = 0.3 + side * 0.17
        while at < d:
            for p in range(3):
                tt = t_axis(0.025)
                chirp = np.sin(2 * np.pi * (4300 + 200 * side) * tt) * env(0.025, 0.003, 0.02, power=1.2)
                place(buf, chirp, at + p * 0.045, 0.035)
            at += 0.62 + 0.08 * ((int(at * 10) % 3))
    # Drips into the pond: a falling plink with a soft ripple.
    for at, f, side in ((1.1, 1500, 0), (3.4, 1320, 1), (4.0, 1700, 0), (6.6, 1400, 1), (8.3, 1600, 0), (10.2, 1250, 1)):
        tt = t_axis(0.18)
        plink = np.sin(2 * np.pi * (f + 900 * np.exp(-tt * 40)) * tt) * env(0.18, 0.001, 0.15, power=2.0)
        place(left if side == 0 else right, plink, at, 0.12)
    # Iron creaking as it cools.
    creak = filt(sweep(140, 210, 0.7, "saw", 0.7), low=1300, high=100) * env(0.7, 0.2, 0.6, power=1.0)
    place(left, creak, 5.0, 0.06)
    place(right, creak * 0.8, 9.2, 0.05)
    # A far frog: two low croaks.
    for at in (7.4, 7.75):
        croak = groan(95, 0.22, glide=0.1, formants=((400, 120), (900, 160)), rasp=0.6, wobble=0.08)
        place(right, filt(croak, low=1200), at, 0.08)
    stereo = np.stack([left, right], axis=1)
    return loopable(stereo, 1.0)


# ---------------------------------------------------------------------------
# The Thorn Shambler
# ---------------------------------------------------------------------------

def _rustle(seconds, centre=2600):
    """Dry leaves and twigs scraping."""
    n = noise(seconds)
    grains = (rng.uniform(0, 1, len(n)) > 0.985).astype(float)
    return band(n * (0.3 + grains * 3.0), centre, centre * 0.7) * env(seconds, 0.02, seconds, power=0.8)


def glass_thorn_groan_1():
    return groan(150, 0.7, glide=-0.3, formants=((560, 130), (1300, 220)), rasp=0.45, wobble=0.06) + _rustle(0.7) * 0.25


def glass_thorn_groan_2():
    return groan(135, 0.8, glide=0.2, formants=((520, 120), (1200, 200)), rasp=0.5, wobble=0.07) + _rustle(0.8, 3000) * 0.25


def glass_thorn_snip():
    """The claw: a rake of thorns and the snap of shears closing."""
    d = 0.4
    out = silence(d)
    place(out, _rustle(0.18, 3400), 0.0, 0.8)
    tt = t_axis(0.06)
    snap = (band(noise(0.06), 4200, 2000) + np.sin(2 * np.pi * 2900 * tt) * 0.5) * env(0.06, 0.0005, 0.05, power=2.0)
    place(out, snap, 0.13, 0.9)
    place(out, click(0.02, 5200), 0.15, 0.5)
    return out


def glass_root_snare():
    """The player is rooted: roots cracking up out of the tiles and wrapping tight."""
    d = 0.7
    out = silence(d)
    for k in range(6):
        place(out, filt(clunk(160 + 30 * k, 0.07), low=2500), k * 0.04, 0.45)
        place(out, band(noise(0.05), 2200 + 300 * k, 1500) * env(0.05, 0.001, power=1.8), k * 0.04, 0.35)
    tt = t_axis(0.5)
    squeeze = filt(sweep(220, 120, 0.5, "saw", 0.8), low=1100, high=90) * env(0.5, 0.05, 0.45, power=1.2)
    place(out, squeeze, 0.18, 0.35)
    place(out, _rustle(0.5, 2000), 0.12, 0.4)
    return out


# ---------------------------------------------------------------------------
# The Spore Bloat
# ---------------------------------------------------------------------------

def _gurgle(seconds, base=70):
    """Wet bubbling: a low groan through a quickly wobbling band."""
    t = t_axis(seconds)
    g = groan(base, seconds, glide=0.05, formants=((300, 90), (700, 140)), rasp=0.2, wobble=0.12)
    bubbles = np.zeros_like(t)
    for k in range(int(seconds * 9)):
        at = (k + 0.3 * np.sin(k * 7.1)) / 9
        tt = t_axis(0.05)
        place(bubbles, np.sin(2 * np.pi * (300 + 500 * tt / 0.05 + 60 * (k % 3)) * tt) * env(0.05, 0.002, power=1.6), at, 0.4)
    return g + bubbles


def glass_bloat_gurgle_1():
    return filt(_gurgle(0.8, 72), low=2200)


def glass_bloat_gurgle_2():
    return filt(_gurgle(1.0, 64), low=2200)


def glass_bloat_swell():
    """The burst telegraph: skin stretching, a rising hiss and quickening bubbles."""
    d = 1.0
    t = t_axis(d)
    hiss = band(noise(d), 3000, 2200) * (t / d) ** 1.6 * 0.6
    stretch = filt(sweep(90, 260, d, "saw", 1.4), low=900, high=60) * env(d, 0.3, d, power=0.6) * 0.45
    out = hiss + stretch + filt(_gurgle(d, 80), low=1800) * 0.5
    return out * np.clip((d - t) / 0.02, 0.0, 1.0)


def glass_spore_burst():
    """A wet pop, a whoosh of spores spreading out and a fizz."""
    d = 1.3
    out = silence(d)
    place(out, sweep(160, 40, 0.25, "sine", 0.6) * env(0.25, 0.001, 0.22, power=2.0), 0.0, 1.2)
    place(out, filt(noise(0.12), low=2500) * env(0.12, 0.0005, 0.1, power=2.0), 0.0, 0.9)
    whoosh = band(noise(1.1), 1400, 1200) * env(1.1, 0.04, 1.0, power=1.4)
    place(out, whoosh, 0.05, 0.6)
    fizz = filt(noise(1.0), high=4500) * env(1.0, 0.1, 0.9, power=1.6)
    place(out, fizz, 0.2, 0.2)
    return out


# ---------------------------------------------------------------------------
# The Venus Queen
# ---------------------------------------------------------------------------

def glass_queen_hiss_1():
    """A huge plant breathing out: a throaty hiss with a low growl under it."""
    d = 1.2
    growl = groan(58, d, glide=-0.15, formants=((380, 100), (800, 150)), rasp=0.6, wobble=0.05)
    hiss = band(noise(d), 2800, 2400) * env(d, 0.15, d, power=1.0) * 0.6
    return filt(growl, low=1800) + hiss + _rustle(d, 1800) * 0.3


def glass_queen_hiss_2():
    d = 1.4
    growl = groan(52, d, glide=0.2, formants=((340, 90), (760, 140)), rasp=0.7, wobble=0.07)
    hiss = band(noise(d), 3200, 2600) * env(d, 0.3, d, power=0.8) * 0.5
    return filt(growl, low=1700) + hiss


def glass_queen_bite():
    """The maw slamming shut: a woody clack, a wet crunch."""
    d = 0.5
    out = silence(d)
    place(out, clunk(110, 0.15), 0.0, 1.2)
    place(out, filt(noise(0.1), low=1800) * env(0.1, 0.001, 0.08, power=1.8), 0.0, 0.8)
    place(out, _rustle(0.3, 1500), 0.02, 0.6)
    place(out, sweep(120, 50, 0.3, "sine", 0.6) * env(0.3, 0.001, 0.25, power=2.0), 0.0, 0.7)
    return out


def glass_queen_plant():
    """She takes root: a deep rumble and the floor cracking as roots dive in."""
    d = 1.6
    out = silence(d)
    place(out, filt(noise(1.4), low=180) * env(1.4, 0.05, 1.3, power=1.2), 0.0, 1.4)
    place(out, sweep(70, 34, 1.2, "sine", 0.7) * env(1.2, 0.02, 1.1, power=1.4), 0.0, 1.0)
    for k in range(8):
        place(out, filt(clunk(120 + 25 * (k % 4), 0.1), low=2200), 0.1 + k * 0.09, 0.5)
    place(out, _rustle(1.0, 1600), 0.15, 0.4)
    return out


def glass_queen_uproot():
    """She tears free: roots snapping one after another, soil spraying, a roar."""
    d = 1.9
    out = silence(d)
    for k in range(10):
        tt = t_axis(0.08)
        snap = (band(noise(0.08), 1800 + 200 * (k % 3), 1400) + np.sin(2 * np.pi * (380 - 20 * k) * tt) * 0.6) \
            * env(0.08, 0.0005, 0.07, power=1.8)
        place(out, snap, k * 0.07, 0.7)
    place(out, filt(noise(1.2), low=600, high=60) * env(1.2, 0.02, 1.0, power=1.5), 0.05, 0.6)
    place(out, filt(groan(64, 1.2, glide=0.35, formants=((420, 110), (900, 170)), rasp=0.7, wobble=0.05), low=2000), 0.55, 1.0)
    return out


# ---------------------------------------------------------------------------
# The flytraps
# ---------------------------------------------------------------------------

def glass_trap_tell():
    """A flytrap opening wide: a creaking stretch and a sticky, rising hum."""
    d = 0.8
    t = t_axis(d)
    creak = filt(sweep(160, 320, d, "saw", 1.2), low=1500, high=120) * env(d, 0.15, d, power=0.8) * 0.4
    hum = np.sin(2 * np.pi * (300 + 260 * (t / d) ** 2) * t + 2 * np.sin(2 * np.pi * 11 * t)) * (t / d) * 0.25
    sticky = band(noise(d), 1200, 800) * env(d, 0.3, d, power=0.8) * 0.2
    return (creak + hum + sticky) * np.clip((d - t) / 0.02, 0.0, 1.0)


def glass_trap_snap():
    """The jaws slamming shut: a hard woody clap and a wet slap."""
    d = 0.45
    out = silence(d)
    tt = t_axis(0.05)
    clap = (band(noise(0.05), 1500, 1300) * 1.2 + np.sin(2 * np.pi * 520 * tt) * 0.6) * env(0.05, 0.0005, 0.04, power=2.0)
    place(out, clap, 0.0, 1.0)
    place(out, clunk(140, 0.12), 0.0, 0.8)
    place(out, filt(noise(0.2), low=900) * env(0.2, 0.002, 0.18, power=1.6), 0.02, 0.4)
    return out


SOUNDS = [
    glass_thorn_groan_1, glass_thorn_groan_2, glass_thorn_snip, glass_root_snare,
    glass_bloat_gurgle_1, glass_bloat_gurgle_2, glass_bloat_swell, glass_spore_burst,
    glass_queen_hiss_1, glass_queen_hiss_2, glass_queen_bite, glass_queen_plant, glass_queen_uproot,
    glass_trap_tell, glass_trap_snap,
]

VARIANTS = [(glass_thorn_snip, (0.93, 1.07)), (glass_trap_snap, (0.92, 1.08))]

LOOPS = {}

MUSIC = {
    "night_conservatory_loop": night_conservatory_loop,
    "night_conservatory_final": lambda: night_conservatory_loop(intense=True),
    "glass_ambience": glass_ambience,
}
