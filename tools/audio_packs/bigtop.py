"""Big Top (World 16) sound pack: Grand Ring music and ambience, the Stilt
Walker, Cannon Clown and Strongman voices and tells, the Cannonade call.

    python tools/gen_audio.py bigtop

    audio/music/grand_ring_loop.ogg   29 s storm-night circus march (132 BPM, D minor):
                                      a wheezing calliope tune over an oom-pah tuba,
                                      off-beat brass chords, a parade snare and a
                                      bass drum
    audio/music/grand_ring_final.ogg  its final-wave variant (same tempo and length:
                                      timpani, snare rolls, brass stabs, the tune
                                      doubled an octave up on glockenspiel)
    audio/music/top_ambience.ogg      12 s: rain drumming on canvas, wind tugging the
                                      tent, a guy rope creaking, far thunder
    audio/sfx/top_*.wav               stilt, clown, cannon and Strongman sounds
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403


# ---------------------------------------------------------------------------
# Instruments
# ---------------------------------------------------------------------------

def calliope(freq, seconds=0.5):
    """Steam calliope: a breathy pipe with a fast, wide wobble."""
    t = t_axis(seconds)
    wob = 1.0 + 0.008 * np.sin(2 * np.pi * 6.5 * t)
    ph = 2 * np.pi * freq * np.cumsum(wob) / SR
    pipe = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph) + 0.08 * np.sin(4 * ph)
    breath = band(noise(seconds), freq * 2.0, freq) * 0.12
    return (pipe + breath) * adsr(seconds, 0.02, 0.05, 0.85, 0.06)


def tuba(freq, seconds=0.4):
    """Oom: a round brass bass with a soft attack, audible on small speakers."""
    t = t_axis(seconds)
    ph = 2 * np.pi * freq * t
    body = np.tanh(1.6 * (np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)))
    return audible_bass(body * adsr(seconds, 0.015, 0.1, 0.7, 0.08), 0.4)


def brass(semis, seconds=0.22):
    """Pah: a short off-beat brass chord."""
    out = silence(seconds)
    t = t_axis(seconds)
    for s in semis:
        ph = 2 * np.pi * note(s) * t
        out += filt(np.tanh(2.2 * (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph))), low=2600) * 0.28
    return out * adsr(seconds, 0.008, 0.06, 0.6, 0.05)


def glock(freq, seconds=0.6):
    return additive(freq, seconds, [(1.0, 1.0, 0.5), (2.76, 0.4, 0.12), (5.4, 0.2, 0.05)]) * adsr(seconds, 0.001, seconds, 1.0, 0.03)


def snare(seconds=0.14, gain=1.0):
    t = t_axis(seconds)
    rattle = band(noise(seconds), 3400, 2800) * np.exp(-t * 24)
    skin = np.sin(2 * np.pi * 200 * t) * np.exp(-t * 34)
    return (rattle * 0.85 + skin * 0.55) * gain


def bass_drum(seconds=0.35):
    return sweep(95, 42, seconds, "sine", 0.5) * env(seconds, 0.001, power=2.0)


def timpani(freq, seconds=0.9):
    t = t_axis(seconds)
    body = np.sin(2 * np.pi * freq * t * (1.0 + 0.04 * np.exp(-t * 20))) + 0.3 * np.sin(2 * np.pi * freq * 1.5 * t)
    return (body + filt(noise(seconds), low=500) * 0.4 * np.exp(-t * 30)) * env(seconds, 0.002, seconds * 0.8, power=1.6)


def wood_crack(seconds=0.25, pitch=1.0):
    """Splintering wood: a sharp snap with a dry, grainy tail."""
    t = t_axis(seconds)
    snap = filt(noise(seconds), high=900 * pitch) * np.exp(-t * 60)
    grain = band(noise(seconds), 1800 * pitch, 1400) * np.exp(-t * 14) * (0.5 + 0.5 * (rng.uniform(0, 1, len(t)) > 0.93))
    knock = clunk(int(260 * pitch), 0.1)
    out = snap * 1.1 + grain * 0.7
    place(out, knock, 0.0, 0.6)
    return out


def boom(seconds=1.2, pitch=1.0):
    """A cannon report: a hard transient, a low thump and a rolling tail."""
    t = t_axis(seconds)
    crack = filt(noise(0.05), high=600) * env(0.05, 0.0005, power=1.5)
    thump = sweep(110 * pitch, 32 * pitch, seconds * 0.6, "sine", 0.4) * env(seconds * 0.6, 0.001, power=1.6)
    tail = filt(noise(seconds), low=400) * env(seconds, 0.01, seconds, power=1.4)
    out = silence(seconds)
    place(out, crack, 0.0, 1.3)
    place(out, thump, 0.0, 1.4)
    place(out, tail, 0.01, 0.9)
    return np.tanh(out * 1.4)


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def grand_ring_loop(intense=False):
    """132 BPM, 16 bars of 4/4 in D minor: Dm - A7 - Dm - Gm - Dm - Bb - A7 -
    Dm, twice (the tune an octave up the second time round). A calliope tune,
    an oom-pah tuba on 1 and 3, brass chords on 2 and 4, a parade snare and a
    bass drum. intense=True (grand_ring_final) adds timpani, snare rolls, brass
    stabs and a glockenspiel doubling: same tempo and length, so the game
    cross-fades in time."""
    bpm = 132.0
    beat = 60.0 / bpm
    bars = 16
    d = bars * 4 * beat
    bus = Bus(d)
    # Chord roots in semitones from A4 (D4 = -7), chord tones above the root.
    prog = [(-7, (0, 3, 7)), (0, (0, 4, 7, 10)), (-7, (0, 3, 7)), (-2, (0, 3, 7)),
            (-7, (0, 3, 7)), (-11, (0, 4, 7)), (0, (0, 4, 7, 10)), (-7, (0, 3, 7))]
    # Tune per bar: (semitones from A4, beat, length in beats).
    tune = [
        [(5, 0, 0.5), (4, 0.5, 0.5), (5, 1, 0.5), (8, 1.5, 0.5), (12, 2, 1.5), (10, 3.5, 0.5)],
        [(9, 0, 1), (7, 1, 0.5), (4, 1.5, 0.5), (0, 2, 2)],
        [(5, 0, 0.5), (4, 0.5, 0.5), (5, 1, 0.5), (8, 1.5, 0.5), (12, 2, 1), (17, 3, 1)],
        [(15, 0, 1.5), (13, 1.5, 0.5), (10, 2, 2)],
        [(12, 0, 0.5), (13, 0.5, 0.5), (12, 1, 0.5), (8, 1.5, 0.5), (5, 2, 1), (8, 3, 1)],
        [(13, 0, 1.5), (10, 1.5, 0.5), (5, 2, 2)],
        [(9, 0, 0.5), (10, 0.5, 0.5), (9, 1, 0.5), (7, 1.5, 0.5), (4, 2, 1), (1, 3, 1)],
        [(5, 0, 2.5), (-3, 3, 1)],
    ]
    for bar in range(bars):
        root, chord = prog[bar % 8]
        t0 = bar * 4 * beat
        for b in (0, 2):
            bass = root - 24 if b == 0 else root - 17
            bus.add(tuba(note(bass), beat * 0.85), t0 + b * beat, 0.75, 0.48)
            bus.add(bass_drum(), t0 + b * beat, 0.4)
            bus.add(kick_click(0.4), t0 + b * beat, 0.06)
        for b in (1, 3):
            bus.add(brass([root + c for c in chord[:3]]), t0 + b * beat, 0.32, 0.58)
            bus.add(snare(), t0 + b * beat, 0.3, 0.42)
        for h in range(8):
            if h % 2 == 1:
                bus.add(snare(0.06, 0.5), t0 + h * beat / 2, 0.08, 0.4)
        octave = 12 if bar >= 8 else 0
        for semis, at, length in tune[bar % 8]:
            bus.add(calliope(note(semis + octave - 12), length * beat * 0.95), t0 + at * beat, 0.3, 0.52)
            if intense:
                bus.add(glock(note(semis + 12)), t0 + at * beat, 0.12, 0.35)
        if intense:
            bus.add(timpani(note(root - 24)), t0, 0.42, 0.45)
            bus.add(timpani(note(root - 17)), t0 + 2 * beat, 0.3, 0.45)
            for s in range(8):
                bus.add(snare(0.06), t0 + 3 * beat + s * beat / 8, 0.08 + 0.025 * s, 0.4)
            if bar % 2 == 1:
                bus.add(brass([root + 12 + c for c in chord[:3]], 0.3), t0 + 3.5 * beat, 0.3, 0.6)
            if bar % 4 == 3:
                bus.add(cymbal(1.4), t0 + 4 * beat, 0.08, 0.6)
        elif bar % 8 == 7:
            bus.add(cymbal(1.2), t0 + 4 * beat, 0.04, 0.6)
    return bus.loop()


def top_ambience():
    """12 s seamless bed: a storm outside a big top. Rain drumming on canvas,
    gusts that make the tent breathe, a guy rope creaking and far thunder."""
    d = 12.0
    n = int(SR * (d + 1.0))
    t = np.arange(n) / SR
    gust = 0.6 + 0.4 * np.sin(2 * np.pi * t / 6.5) ** 2
    rain_l = filt(rng.uniform(-1, 1, n), low=5200, high=500) * 0.22 * gust
    rain_r = filt(rng.uniform(-1, 1, n), low=5200, high=500) * 0.22 * gust
    wind = filt(rng.uniform(-1, 1, n), low=420, high=60) * 0.5 * gust
    left = rain_l + wind
    right = rain_r + wind * 0.9
    # Big drops off the canvas: soft taps.
    for k in range(70):
        at = rng.uniform(0, d)
        tap = filt(click(0.03, rng.uniform(700, 1400)), low=2500) * 0.5
        place(left if k % 2 else right, tap, at, rng.uniform(0.05, 0.14))
    # The tent breathing: a slow canvas flap.
    for at in (2.4, 8.1):
        flap = band(rng.uniform(-1, 1, int(SR * 0.6)), 180, 160) * np.sin(np.pi * np.arange(int(SR * 0.6)) / (SR * 0.6)) ** 2
        place(left, flap, at, 0.5)
        place(right, flap, at + 0.05, 0.4)
    # A guy rope creaking under the strain.
    creak_d = 0.9
    ct = t_axis(creak_d)
    creak = np.sign(np.sin(2 * np.pi * (95 + 25 * np.sin(2 * np.pi * 1.4 * ct)) * ct)) * env(creak_d, 0.2, creak_d, power=1.0) * 0.05
    place(right, filt(creak, low=1600), 5.0, 1.0)
    # Far thunder.
    rumble_d = 3.5
    rumble = filt(rng.uniform(-1, 1, int(SR * rumble_d)), low=160) * env(rumble_d, 0.3, rumble_d, power=1.2)
    place(left, rumble, 6.2, 0.7)
    place(right, rumble, 6.35, 0.6)
    stereo = np.stack([left, right], axis=1)
    return loopable(stereo, 1.0)


# ---------------------------------------------------------------------------
# The Stilt Walker
# ---------------------------------------------------------------------------

def top_stilt_hoot_1():
    """A hollow, high hoot from up on the stilts."""
    return groan(320, 0.5, glide=0.35, formants=((420, 110), (900, 160)), rasp=0.2, wobble=0.08)


def top_stilt_hoot_2():
    return groan(290, 0.6, glide=-0.3, formants=((400, 100), (860, 150)), rasp=0.25, wobble=0.1)


def top_stilt_crack():
    """A stilt splintering under a hit."""
    return wood_crack(0.25, 1.0)


def top_stilt_snap():
    """The stilts give way: a big crack, a second snap and the crash down."""
    d = 1.0
    out = silence(d)
    place(out, wood_crack(0.35, 0.8), 0.0, 1.2)
    place(out, wood_crack(0.3, 1.1), 0.12, 0.9)
    thud = sweep(90, 40, 0.4, "sine", 0.5) * env(0.4, 0.002, power=1.8)
    place(out, thud, 0.42, 1.2)
    place(out, filt(noise(0.3), low=900) * env(0.3, 0.002, power=1.5), 0.42, 0.6)
    return out


# ---------------------------------------------------------------------------
# The Cannon Clown
# ---------------------------------------------------------------------------

def _honk(f, seconds):
    """A rubber bulb horn: a buzzy reed through a short brass bell."""
    t = t_axis(seconds)
    ph = 2 * np.pi * f * t * (1.0 + 0.04 * np.sin(2 * np.pi * 9 * t))
    reed = np.sign(np.sin(ph)) * 0.6 + np.sin(2 * ph) * 0.3
    return band(reed, 1400, 1600) * adsr(seconds, 0.01, 0.05, 0.8, 0.05)


def top_clown_honk_1():
    d = 0.6
    out = silence(d)
    place(out, _honk(360, 0.2), 0.0, 0.8)
    place(out, groan(230, 0.4, glide=-0.2, formants=((650, 150), (1500, 240)), rasp=0.35, wobble=0.06), 0.18, 0.8)
    return out


def top_clown_honk_2():
    d = 0.7
    out = silence(d)
    place(out, _honk(330, 0.15), 0.0, 0.7)
    place(out, _honk(330, 0.15), 0.2, 0.7)
    place(out, groan(210, 0.35, glide=0.3, formants=((600, 140), (1400, 220)), rasp=0.4, wobble=0.05), 0.33, 0.7)
    return out


def top_cannon_fuse():
    """The tell: a match strike and a fuse fizzing, louder toward the shot."""
    d = 1.1
    t = t_axis(d)
    out = silence(d)
    place(out, filt(noise(0.08), high=2500) * env(0.08, 0.001, power=1.5), 0.0, 0.8)
    fizz = band(noise(d), 5200, 3000) * (0.25 + 0.75 * t / d)
    sputter = 0.6 + 0.4 * (rng.uniform(0, 1, len(t)) > 0.6)
    out += fizz * sputter * 0.5
    return out


def top_cannon_boom():
    """The mortar fires: a boom with a hollow tube ring and a whistle away."""
    d = 1.4
    out = silence(d)
    place(out, boom(1.2, 1.1), 0.0, 1.0)
    ring = additive(240, 0.6, [(1.0, 1.0, 0.2), (2.3, 0.4, 0.1)]) * 0.25
    place(out, ring, 0.0, 1.0)
    whistle = sweep(1600, 900, 0.8, "sine", 1.0) * env(0.8, 0.05, 0.8, power=1.0) * 0.12
    place(out, whistle, 0.25, 1.0)
    return out


def top_shell_burst():
    """A shell landing: a pop, a bang and a scatter of confetti and grit."""
    d = 0.9
    out = silence(d)
    place(out, boom(0.7, 1.6), 0.0, 0.9)
    for k in range(10):
        place(out, click(0.015, rng.uniform(2500, 5000)), 0.05 + k * 0.045 + rng.uniform(0, 0.02), 0.25)
    return out


def top_cannonade_call():
    """The Cannonade starts: a fanfare on the brass and a drum roll."""
    d = 2.2
    out = silence(d)
    for k in range(16):
        place(out, snare(0.06), k * 0.05, 0.25 + 0.03 * k)
    for at, chord in ((0.85, (-7, -3, 0)), (1.1, (-7, -3, 0)), (1.35, (-2, 2, 5))):
        place(out, brass(list(chord), 0.4 if at < 1.3 else 0.8), at, 0.9)
    place(out, cymbal(0.9), 1.35, 0.25)
    return out


# ---------------------------------------------------------------------------
# The Strongman
# ---------------------------------------------------------------------------

def top_strongman_grunt_1():
    return groan(120, 0.55, glide=-0.2, formants=((480, 120), (1000, 180)), rasp=0.45, wobble=0.03)


def top_strongman_grunt_2():
    return groan(105, 0.7, glide=0.25, formants=((450, 110), (950, 170)), rasp=0.5, wobble=0.04)


SOUNDS = [
    top_stilt_hoot_1, top_stilt_hoot_2, top_stilt_crack, top_stilt_snap,
    top_clown_honk_1, top_clown_honk_2, top_cannon_fuse, top_cannon_boom, top_shell_burst,
    top_cannonade_call, top_strongman_grunt_1, top_strongman_grunt_2,
]

VARIANTS = []

MUSIC = {
    "grand_ring_loop": grand_ring_loop,
    "grand_ring_final": lambda: grand_ring_loop(intense=True),
    "top_ambience": top_ambience,
}
