"""Clockwork Tower (World 17) sound pack: The Gearworks music and ambience,
the Tin Automaton, Cuckoo and Timekeeper voices, the pendulums and the chime.

    python tools/gen_audio.py clock

    audio/music/gearworks_loop.ogg    32 s clockwork waltz-march (6/8 feel, 120 BPM,
                                      D minor): a celesta tune over a tick-tock
                                      woodblock, a pizzicato bass, a ratchet and low
                                      tower bells on the bar
    audio/music/gearworks_final.ogg   its final-wave variant (same tempo and length:
                                      timpani, anvil hits, brass stabs, the tune an
                                      octave up)
    audio/music/clock_ambience.ogg    12 s: inside the works (a slow heavy tick, gear
                                      grind, a far chain rattle, the tower's hum)
    audio/sfx/clock_*.wav             automaton, cuckoo, Timekeeper, pendulum and bell
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403


# ---------------------------------------------------------------------------
# Instruments
# ---------------------------------------------------------------------------

def celesta(freq, seconds=1.2):
    """Celesta: a struck steel bar in a wooden box, bright and short."""
    return additive(freq, seconds, [(1.0, 1.0, 0.9), (2.0, 0.3, 0.25), (3.0, 0.12, 0.1), (5.3, 0.1, 0.04)]) \
        * adsr(seconds, 0.001, seconds, 1.0, 0.05)


def tower_bell(freq, seconds=3.0):
    """A big cast bell: the hum, the strike tone and the minor-third ring."""
    return additive(freq, seconds, [(0.5, 0.6, seconds * 0.9), (1.0, 1.0, seconds * 0.6), (1.19, 0.5, seconds * 0.45),
                                    (1.5, 0.35, seconds * 0.3), (2.0, 0.4, seconds * 0.25), (2.67, 0.2, 0.3),
                                    (3.98, 0.1, 0.12)]) * adsr(seconds, 0.002, seconds, 1.0, 0.1)


def tick(freq=1600, seconds=0.06):
    """An escapement tick: a short, dry, metallic woodblock."""
    t = t_axis(seconds)
    body = np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2.31 * t) + 0.3 * np.sin(2 * np.pi * freq * 3.7 * t)
    return (body * 0.6 + band(noise(seconds), freq * 2, freq) * 0.5) * np.exp(-t * 70)


def pizz(freq, seconds=0.45):
    return audible_bass(pluck(freq, seconds, harmonics=10, decay=0.35, tilt=1.3), 0.35)


def anvil(freq=900, seconds=0.5):
    t = t_axis(seconds)
    ring = sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d) for r, a, d in
               ((1.0, 1.0, 9), (2.76, 0.6, 14), (5.4, 0.4, 20), (8.9, 0.2, 30)))
    return ring * 0.5 + filt(noise(seconds), high=2000) * np.exp(-t * 60) * 0.4


def timpani(freq, seconds=0.9):
    t = t_axis(seconds)
    body = np.sin(2 * np.pi * freq * t * (1.0 + 0.04 * np.exp(-t * 20))) + 0.3 * np.sin(2 * np.pi * freq * 1.5 * t)
    return (body + filt(noise(seconds), low=500) * 0.4 * np.exp(-t * 30)) * env(seconds, 0.002, seconds * 0.8, power=1.6)


def brass_stab(semis, seconds=0.3):
    out = silence(seconds)
    t = t_axis(seconds)
    for s in semis:
        ph = 2 * np.pi * note(s) * t
        out += filt(np.tanh(2.0 * (np.sin(ph) + 0.5 * np.sin(2 * ph))), low=3000) * 0.3
    return out * env(seconds, 0.01, seconds * 0.8, power=1.2)


def ratchet(count, span, pitch=2400, accel=1.0):
    out = silence(span + 0.1)
    for k in range(count):
        at = span * ((k / max(1, count - 1)) ** accel)
        place(out, click(0.025, pitch * (0.95 + 0.1 * (k % 2))), at, 0.9)
        place(out, clunk(380 + 40 * (k % 3), 0.04), at, 0.5)
    return out


def grind(seconds, pitch=90, rough=0.6):
    """Big gears meshing: a low toothed buzz with metal scrape on top."""
    t = t_axis(seconds)
    teeth = np.sign(np.sin(2 * np.pi * pitch * t)) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * t) ** 2)
    scrape = band(noise(seconds), 2400, 1800) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * pitch / 6 * t))) * rough
    return filt(teeth, low=900, high=50) * 0.5 + scrape * 0.25


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def gearworks_loop(intense=False):
    """120 BPM, 16 bars of 4/4 (32 s) in D minor: Dm - Gm - A7 - Dm,
    Bb - Gm - A - A7, twice (the tune an octave up the second time). A
    celesta tune in triplet runs, a tick-tock on the eighths, a pizzicato
    bass, a ratchet into every fourth bar and a low tower bell on the one.
    intense=True (gearworks_final) adds timpani, anvils and brass stabs:
    same tempo and length, so the game cross-fades in time."""
    beat = 60.0 / 120.0
    bars = 16
    bus = Bus(bars * 4 * beat)
    prog = [(-7, (0, 3, 7)), (-14, (0, 3, 7)), (-12, (0, 4, 7, 10)), (-7, (0, 3, 7)),
            (-11, (0, 4, 7)), (-14, (0, 3, 7)), (-12, (0, 4, 7)), (-12, (0, 4, 7, 10))]
    # Tune per bar: (semitones from A4, beat, length in beats). D5 = 5.
    tune = [
        [(5, 0, 1), (8, 1, 0.5), (12, 1.5, 0.5), (10, 2, 1), (8, 3, 1)],
        [(10, 0, 1.5), (13, 1.5, 0.5), (12, 2, 1), (10, 3, 1)],
        [(7, 0, 0.667), (8, 0.667, 0.667), (10, 1.333, 0.667), (12, 2, 1), (4, 3, 1)],
        [(5, 0, 3), (0, 3, 1)],
        [(1, 0, 1), (5, 1, 1), (8, 2, 1), (13, 3, 1)],
        [(12, 0, 1.5), (10, 1.5, 0.5), (8, 2, 2)],
        [(7, 0, 0.667), (8, 0.667, 0.667), (7, 1.333, 0.667), (4, 2, 1), (1, 3, 1)],
        [(4, 0, 2), (7, 2, 1), (11, 3, 1)],
    ]
    kick = sweep(110, 42, 0.25, "sine", 0.45) * env(0.25, 0.001, power=2.2)
    for bar in range(bars):
        root, chord = prog[bar % 8]
        t0 = bar * 4 * beat
        bus.add(tower_bell(note(root - 12), 2.4), t0, 0.12, 0.5)
        for b in (0, 2):
            bus.add(pizz(note(root - 12), beat * 0.9), t0 + b * beat, 0.8, 0.45)
            bus.add(kick, t0 + b * beat, 0.35)
            bus.add(kick_click(0.5), t0 + b * beat, 0.08)
        bus.add(pizz(note(root - 5), beat * 0.6), t0 + 3 * beat, 0.35, 0.45)
        for b in (1, 3):
            for c in chord[:3]:
                bus.add(celesta(note(root + 12 + c), beat * 0.7), t0 + b * beat, 0.05, 0.62)
        for h in range(8):
            bus.add(tick(1700 if h % 2 else 1250), t0 + h * beat / 2, 0.08 if h % 2 else 0.12, 0.3 if h % 2 else 0.7)
        if bar % 4 == 3:
            bus.add(ratchet(8, beat * 0.9, 2300, accel=0.8), t0 + 3 * beat, 0.12, 0.5)
        octave = 12 if bar >= 8 else 0
        for semis, at, length in tune[bar % 8]:
            bus.add(celesta(note(semis + octave), max(0.8, length * beat * 1.5)), t0 + at * beat, 0.28, 0.55)
        if intense:
            bus.add(timpani(note(root - 24)), t0, 0.4, 0.45)
            bus.add(timpani(note(root - 17)), t0 + 2 * beat, 0.28, 0.45)
            bus.add(anvil(1100), t0 + 1 * beat, 0.1, 0.35)
            bus.add(anvil(1100), t0 + 3 * beat, 0.1, 0.65)
            if bar % 2 == 1:
                bus.add(brass_stab([root + c for c in chord[:3]]), t0 + 3.5 * beat, 0.22, 0.5)
            if bar % 4 == 3:
                bus.add(cymbal(1.4), t0 + 4 * beat, 0.07, 0.6)
        elif bar % 8 == 7:
            bus.add(cymbal(1.2), t0 + 4 * beat, 0.035, 0.6)
    return bus.loop()


def clock_ambience():
    """12 s seamless bed inside the works: a slow, heavy tick-tock, gears
    grinding, a far chain rattle and the tower's low hum."""
    d = 12.0
    n = int(SR * (d + 1.0))
    t = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * 49 * t) + 0.4 * np.sin(2 * np.pi * 98 * t)) * 0.04
    left = filt(rng.uniform(-1, 1, n), low=300, high=40) * 0.3 + hum
    right = filt(rng.uniform(-1, 1, n), low=300, high=40) * 0.3 + hum * 0.8
    for k in range(12):
        place(left if k % 2 else right, tick(900 if k % 2 else 760, 0.12), k * 1.0, 0.3)
        place(left if k % 2 else right, clunk(120, 0.15), k * 1.0, 0.25)
    g = grind(d + 1.0, 70, 0.4) * (0.5 + 0.5 * np.sin(2 * np.pi * t / (d + 1.0)) ** 2)
    left += g * 0.12
    right += np.roll(g, SR // 3) * 0.1
    for k in range(8):
        place(right, filt(clunk(500 + 60 * (k % 3), 0.05), low=2400), 6.0 + k * 0.11, 0.06)
    stereo = np.stack([left, right], axis=1)
    return loopable(stereo, 1.0)


# ---------------------------------------------------------------------------
# The works: pendulums and the great bell
# ---------------------------------------------------------------------------

def clock_tick():
    """A pendulum's escapement tick as it passes the bottom of its swing."""
    out = silence(0.25)
    place(out, tick(1300, 0.08), 0.0, 1.0)
    place(out, clunk(160, 0.12), 0.0, 0.6)
    return out


def clock_pendulum_whoosh():
    """The bob sweeping past: a heavy air rush with a Doppler sag."""
    d = 0.9
    t = t_axis(d)
    centre = 900 - 500 * t / d
    out = silence(d)
    for k in range(9):
        seg = int(SR * d / 9)
        piece = band(noise(d / 9 + 0.05), centre[min(len(centre) - 1, k * seg)], 600)
        place(out, piece, k * d / 9, 1.0)
    return filt(out * np.sin(np.pi * t / d) ** 1.5 * 0.8 + sweep(160, 110, d, "sine", 1.0) * np.sin(np.pi * t / d) * 0.12, high=140)


def clock_pendulum_hit():
    """The bob strikes: a heavy brass clang and a thump."""
    out = silence(0.9)
    place(out, sweep(120, 40, 0.3, "sine", 0.5) * env(0.3, 0.002, 0.25, power=2.0), 0.0, 1.2)
    place(out, anvil(520, 0.8), 0.0, 0.9)
    place(out, band(noise(0.25), 2600, 1800) * env(0.25, 0.002, power=1.4), 0.0, 0.35)
    return filt(out, high=90)


def clock_bell_toll():
    """The great bell tolls the hour."""
    out = silence(4.5)
    place(out, tower_bell(note(-19), 4.2), 0.0, 0.8)
    place(out, clunk(90, 0.2), 0.0, 0.5)
    return out


# ---------------------------------------------------------------------------
# The Tin Automaton
# ---------------------------------------------------------------------------

def clock_automaton_grind_1():
    """Its voice: a gearbox groan through a tin chest."""
    v = groan(105, 0.7, glide=-0.2, formants=((600, 120), (1400, 200)), rasp=0.3, wobble=0.03)
    return crush(v * 0.8 + grind(0.7, 60, 0.5) * 0.4, 2.0)


def clock_automaton_grind_2():
    v = groan(95, 0.8, glide=0.15, formants=((560, 110), (1300, 190)), rasp=0.35, wobble=0.04)
    return crush(v * 0.8 + grind(0.8, 55, 0.5) * 0.4, 2.0)


def clock_automaton_clang():
    """A shot glancing off its plated front: a hard ping and a ricochet."""
    out = silence(0.5)
    place(out, anvil(1600, 0.4), 0.0, 0.45)
    place(out, band(noise(0.3), 3200, 2400) * env(0.3, 0.002, power=1.6), 0.0, 0.6)
    place(out, sweep(3200, 1400, 0.18, "sine", 0.6) * env(0.18, 0.002, power=1.5), 0.03, 0.25)
    return out


def clock_automaton_key():
    """A hit on the wind-up key: springs twanging and a ratchet slipping."""
    d = 0.6
    t = t_axis(d)
    twang = np.sin(2 * np.pi * (340 + 120 * np.exp(-t * 8)) * t + 2.5 * np.sin(2 * np.pi * 22 * t)) * np.exp(-t * 6)
    out = twang * 0.5
    place(out, ratchet(5, 0.25, 2600, accel=1.4), 0.04, 0.5)
    return out


# ---------------------------------------------------------------------------
# The Cuckoo
# ---------------------------------------------------------------------------

def _cuckoo(f_hi, f_lo, gain=1.0):
    """The two-note call: a breathy whistle a major third apart."""
    out = silence(0.7)
    for at, f, ln in ((0.0, f_hi, 0.2), (0.28, f_lo, 0.3)):
        tt = t_axis(ln)
        whistle = np.sin(2 * np.pi * f * tt) + 0.25 * np.sin(2 * np.pi * f * 2 * tt)
        breath = band(noise(ln), f * 2, 500) * 0.25
        place(out, (whistle + breath) * env(ln, 0.015, ln, power=0.6, release=0.05), at, 0.7 * gain)
    return out


def clock_cuckoo_call():
    """A hatch bursts open and the bird calls."""
    out = silence(0.9)
    place(out, ratchet(4, 0.08, 2800), 0.0, 0.4)
    place(out, clunk(300, 0.08), 0.1, 0.6)
    place(out, _cuckoo(880, 698), 0.15, 1.0)
    return out


def clock_cuckoo_dart():
    """The dart telegraph: a shrill, rising, broken call and a spring release."""
    d = 0.6
    out = silence(d)
    place(out, _cuckoo(1175, 988), 0.0, 0.8)
    t = t_axis(0.3)
    place(out, np.sin(2 * np.pi * (400 + 900 * t / 0.3) * t) * np.exp(-t * 6) * 0.4, 0.3, 1.0)
    return crush(out, 1.8)


def clock_cuckoo_chirp_1():
    return crush(_cuckoo(820, 650, 0.8), 2.2)


def clock_cuckoo_chirp_2():
    out = silence(0.7)
    for k in range(3):
        tt = t_axis(0.09)
        place(out, np.sin(2 * np.pi * (1300 - 300 * tt / 0.09) * tt) * env(0.09, 0.005, power=1.0), k * 0.12, 0.5)
    return crush(out, 2.2)


# ---------------------------------------------------------------------------
# The Timekeeper
# ---------------------------------------------------------------------------

def clock_timekeeper_toll_1():
    """Its voice: a deep groan with a bell ringing inside it."""
    out = silence(1.6)
    place(out, groan(70, 1.1, glide=-0.25, formants=((380, 100), (800, 150)), rasp=0.45, wobble=0.04), 0.0, 0.9)
    place(out, tower_bell(note(-26), 1.5), 0.05, 0.35)
    return out


def clock_timekeeper_toll_2():
    out = silence(1.5)
    for k in range(3):
        place(out, groan(80 - 6 * k, 0.32, glide=-0.3, formants=((420, 110), (850, 160)), rasp=0.5, wobble=0.04), k * 0.36, 0.8)
    place(out, tower_bell(note(-24), 1.2), 0.0, 0.25)
    return out


def clock_time_slow():
    """A time pulse catches the player: everything stretches and drags down."""
    d = 1.6
    t = t_axis(d)
    f = 700 * np.exp(-t * 1.6) + 60
    sag = np.sin(2 * np.pi * np.cumsum(f) / SR)
    tick_slow = silence(d)
    for k, at in enumerate((0.0, 0.25, 0.6, 1.1)):
        place(tick_slow, tick(1400 - 200 * k, 0.1), at, 0.5)
    return sag * env(d, 0.01, d, power=1.0) * 0.35 + tick_slow + filt(noise(d), low=600) * env(d, 0.01, d * 0.6) * 0.2


def clock_gear_throw():
    """A gear blade spun off its arm: a whirring saw rising, a metal scrape."""
    d = 0.7
    t = t_axis(d)
    whirr = np.sin(2 * np.pi * np.cumsum(200 + 900 * t / d) / SR) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 40 * t)))
    out = filt(whirr, low=3000) * env(d, 0.02, d, power=0.8) * 0.4
    place(out, band(noise(0.3), 3500, 2000) * env(0.3, 0.005, power=1.2), 0.0, 0.4)
    return out


SOUNDS = [
    clock_tick, clock_pendulum_whoosh, clock_pendulum_hit, clock_bell_toll,
    clock_automaton_grind_1, clock_automaton_grind_2, clock_automaton_clang, clock_automaton_key,
    clock_cuckoo_call, clock_cuckoo_dart, clock_cuckoo_chirp_1, clock_cuckoo_chirp_2,
    clock_timekeeper_toll_1, clock_timekeeper_toll_2, clock_time_slow, clock_gear_throw,
]

VARIANTS = []

LOOPS = {}

MUSIC = {
    "gearworks_loop": gearworks_loop,
    "gearworks_final": lambda: gearworks_loop(intense=True),
    "clock_ambience": clock_ambience,
}
