"""Thunder Speedway (World 20) sound pack: Demolition Derby music and ambience,
the Pit Crew, Grease Monkey and Derby King voices, the thrown junk and the
King's kart.

    python tools/gen_audio.py speedway

    audio/music/speedway_derby_loop.ogg   32 s night-race rock (4/4, 120 BPM, E minor):
                                          driven power chords, a pumping eighth-note
                                          bass, a rock kit and an engine-rev fill
    audio/music/speedway_derby_final.ogg  its final-wave variant (same tempo and length:
                                          double-time hats, crash accents, a screaming
                                          lead and tom fills)
    audio/music/speedway_ambience.ogg     12 s: the ruined track at night (floodlight
                                          buzz, crackling wreck fires, a far crowd murmur,
                                          wind through the fences, an engine passing)
    audio/sfx/speedway_*.wav              crew, grease monkey, King, junk and kart sounds
"""
import numpy as np

from gen_audio import *  # noqa: F401,F403


# ---------------------------------------------------------------------------
# Instruments
# ---------------------------------------------------------------------------

def power_chord(root, seconds, drive=4.0, palm=False):
    """A distorted guitar power chord (root, fifth, octave) through a cabinet
    low-pass; `palm` mutes it into a short chug."""
    d = seconds
    out = silence(d)
    for semis, gain in ((0, 1.0), (7, 0.8), (12, 0.5)):
        f = note(root + semis)
        out[:len(out)] += (bl_osc(f * 1.003, d, "saw") + bl_osc(f * 0.997, d, "saw")) * 0.5 * gain
    out = np.tanh(out * drive)
    out = filt(out, low=1600 if palm else 3200, high=90)
    return out * (env(d, 0.003, d * 0.5, power=2.0) if palm else adsr(d, 0.004, 0.25, 0.75, 0.05))


def rock_bass(semis, seconds):
    f = note(semis)
    x = bl_osc(f, seconds, "saw") * 0.6 + np.sin(2 * np.pi * f * t_axis(seconds)) * 0.6
    return audible_bass(filt(np.tanh(x * 1.5), low=900), 0.3) * adsr(seconds, 0.004, 0.1, 0.8, 0.03)


def rock_kick():
    d = 0.32
    out = sweep(150, 45, d, "sine", 0.35) * env(d, 0.001, power=2.4)
    return place(out, kick_click(0.35), 0.0, 1.0)


def rock_snare(gain=1.0):
    d = 0.24
    t = t_axis(d)
    crack = band(noise(d), 2600, 1800) * np.exp(-t * 18)
    body = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30)
    return (crack + body * 0.6) * gain


def hat(seconds=0.06, gain=1.0):
    return filt(noise(seconds), high=7000) * env(seconds, 0.001, seconds, power=2.5) * gain


def tom(freq, seconds=0.35):
    t = t_axis(seconds)
    return np.sin(2 * np.pi * freq * t * (1.0 + 0.3 * np.exp(-t * 15))) * env(seconds, 0.002, seconds, power=1.8)


def lead(semis, seconds):
    """A screaming overdriven lead with vibrato that blooms on long notes."""
    t = t_axis(seconds)
    vib = 1.0 + 0.006 * np.clip(t / 0.25, 0, 1) * np.sin(2 * np.pi * 5.8 * t)
    x = bl_osc(note(semis) * vib, None, "saw")
    return filt(np.tanh(x * 3.0), low=3800, high=200) * adsr(seconds, 0.01, 0.2, 0.8, 0.06)


def engine(f0, f1, seconds, rough=0.3, curve=1.0):
    """A big V8 note: a firing-pulse train whose rate glides from f0 to f1
    (Hz), with uneven cylinders, a growly overdrive and an exhaust rumble."""
    t = t_axis(seconds)
    k = (t / max(seconds, 1e-9)) ** curve
    f = f0 + (f1 - f0) * k
    phase = np.cumsum(f) / SR
    frac = phase % 1.0
    pulses = np.exp(-frac * 9.0) * (1.0 + rough * np.sin(2 * np.pi * phase / 4.0))
    x = filt(pulses - np.mean(pulses), low=1400, high=40)
    x = np.tanh(x * 3.0) + filt(noise(seconds), low=500) * rough * 0.3
    return x


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def speedway_derby_loop(intense=False):
    """120 BPM, 16 bars of 4/4 (32 s) in E minor: E5 - C5 - D5 - B5 riffing on
    palm-muted eighths, chord hits on the bar, the bass doubling the chugs.
    Bar 8 and 16 end on an engine-rev fill. intense=True (the final wave)
    adds double-time hats, crash accents, tom fills and a lead line on top:
    same tempo and length, so the game cross-fades in time."""
    bpm = 120.0
    beat = 60.0 / bpm
    bars = 16
    d = bars * 4 * beat
    bus = Bus(d)
    # Roots as semitones from A4 (E2 = -29); per bar.
    roots = [-29, -29, -25, -27, -29, -29, -32, -30]
    kick = rock_kick()
    melody = [
        [(7, 0, 1.5), (10, 1.5, 0.5), (12, 2, 2)],
        [(14, 0, 1), (12, 1, 1), (10, 2, 2)],
        [(10, 0, 1.5), (7, 1.5, 0.5), (5, 2, 2)],
        [(7, 0, 3), (2, 3, 1)],
        [(7, 0, 1.5), (10, 1.5, 0.5), (14, 2, 2)],
        [(15, 0, 1), (14, 1, 1), (12, 2, 2)],
        [(10, 0, 1), (12, 1, 1), (14, 2, 1), (10, 3, 1)],
        [(7, 0, 4)],
    ]
    for bar in range(bars):
        root = roots[bar % 8]
        t0 = bar * 4 * beat
        fill = bar % 8 == 7
        # Guitar: a chord hit on 1, palm-muted chugs on the eighths after it.
        bus.add(power_chord(root + 12, beat * 1.5), t0, 0.22, 0.35)
        bus.add(power_chord(root + 12, beat * 1.5), t0, 0.22, 0.65)
        for e in range(3, 8 if not fill else 5):
            bus.add(power_chord(root + 12, beat * 0.45, palm=True), t0 + e * beat / 2, 0.16, 0.3 if e % 2 else 0.7)
        for e in range(8 if not fill else 5):
            bus.add(rock_bass(root, beat * 0.45), t0 + e * beat / 2, 0.45, 0.5)
        # Drums: kick on 1 and 3 (and the "and" of 3), snare on 2 and 4.
        for b in (0.0, 2.0, 2.5):
            bus.add(kick, t0 + b * beat, 0.55)
        for b in (1, 3):
            if fill and b == 3:
                continue
            bus.add(rock_snare(), t0 + b * beat, 0.3, 0.48)
        hats = 16 if intense else 8
        for h in range(hats):
            bus.add(hat(gain=0.9 if h % 2 == 0 else 0.6), t0 + h * 4 * beat / hats, 0.05, 0.62)
        if fill:
            # The engine-rev fill over beats 3-4.
            rev = engine(30, 110, beat * 2, rough=0.4, curve=1.6) * env(beat * 2, 0.15, beat * 2.2, power=0.5)
            bus.add(rev, t0 + 2.5 * beat, 0.18, 0.5)
            if intense:
                for s, f in enumerate((180, 150, 120, 95)):
                    bus.add(tom(f), t0 + 3 * beat + s * beat / 4, 0.3, 0.3 + 0.13 * s)
            bus.add(cymbal(1.4), t0 + 4 * beat, 0.05 if not intense else 0.09, 0.55)
        if intense:
            if bar % 2 == 0:
                bus.add(cymbal(1.2), t0, 0.06, 0.4)
            for semis, at, length in melody[bar % 8]:
                bus.add(lead(semis + (12 if bar >= 8 else 0) - 12, length * beat), t0 + at * beat, 0.11, 0.55)
    return bus.loop()


def speedway_ambience():
    """12 s seamless bed: the ruined track at night. A floodlight's mains buzz,
    wreck fires crackling, a far crowd that never left, wind in the catch
    fences, a lone engine passing on the far side."""
    d = 12.0
    n = int(SR * (d + 1.0))
    t = np.arange(n) / SR
    wind_l = filt(rng.uniform(-1, 1, n), low=600, high=80) * (0.25 + 0.1 * np.sin(2 * np.pi * t / 6.5))
    wind_r = filt(rng.uniform(-1, 1, n), low=600, high=80) * (0.25 + 0.1 * np.sin(2 * np.pi * t / 6.5 + 1.7))
    buzz = (np.sin(2 * np.pi * 100 * t) + 0.5 * np.sign(np.sin(2 * np.pi * 100 * t)) * 0.2
            + 0.3 * np.sin(2 * np.pi * 200 * t)) * 0.02
    crowd = band(rng.uniform(-1, 1, n), 650, 350) * (0.06 + 0.03 * np.sin(2 * np.pi * t / 4.0)) * 1.4
    left = wind_l + buzz + crowd
    right = wind_r + buzz * 0.7 + crowd * 0.9
    # Fire crackle: sparse pops, mostly on one side.
    for k in range(70):
        at = rng.uniform(0, d)
        pop = filt(noise(0.012), high=1800) * env(0.012, 0.0005, 0.012, power=2.0)
        place(left if k % 3 else right, pop, at, rng.uniform(0.05, 0.16))
    # An engine passing far away, panned across.
    pass_len = 4.0
    car = engine(38, 52, pass_len, rough=0.2) * np.sin(np.pi * np.arange(int(SR * pass_len)) / (SR * pass_len)) ** 2
    car = filt(car, low=900)
    place(left, car, 5.0, 0.09)
    place(right, car, 5.5, 0.07)
    stereo = np.stack([left, right], axis=1)
    return loopable(stereo, 1.0)


# ---------------------------------------------------------------------------
# Pit Crew
# ---------------------------------------------------------------------------

def speedway_crew_holler_1():
    return groan(260, 0.4, glide=0.35, formants=((800, 180), (1800, 300)), rasp=0.4, wobble=0.07)


def speedway_crew_holler_2():
    return groan(300, 0.35, glide=-0.3, formants=((850, 190), (1900, 320)), rasp=0.45, wobble=0.09)


def speedway_crew_ready():
    """The lunge telegraph: an impact wrench brrrt from the wheel gun, then a
    sharp intake of breath."""
    d = 0.6
    out = silence(d)
    for k in range(14):
        rattle = band(noise(0.025), 3000, 1200) * env(0.025, 0.001, 0.025, power=1.5)
        rattle += np.sin(2 * np.pi * 520 * t_axis(0.025)) * env(0.025, 0.001, 0.02) * 0.6
        place(out, rattle, k * 0.028, 0.8)
    breath = band(noise(0.18), 1800, 900) * env(0.18, 0.12, 0.2, power=0.6, release=0.04)
    place(out, breath, 0.42, 0.5)
    return out


def speedway_crew_go():
    """The dash: a tyre squeal under a rush of air."""
    d = 0.55
    squeal = sweep(2300, 1900, d, "sine", 0.7) * (1.0 + 0.3 * np.sin(2 * np.pi * 37 * t_axis(d)))
    rush = band(noise(d), 900, 500)
    return (squeal * 0.35 + rush) * env(d, 0.01, d, power=1.0, release=0.1)


# ---------------------------------------------------------------------------
# Grease Monkey and the junk it throws
# ---------------------------------------------------------------------------

def speedway_grease_grunt_1():
    return groan(120, 0.6, glide=-0.2, formants=((480, 110), (1000, 170)), rasp=0.45, wobble=0.04)


def speedway_grease_grunt_2():
    return groan(105, 0.7, glide=0.15, formants=((450, 100), (950, 160)), rasp=0.5, wobble=0.05)


def speedway_grease_heave():
    """The throw telegraph: a straining grunt and the jangle of a tool belt."""
    d = 0.8
    out = silence(d)
    place(out, groan(130, 0.65, glide=0.5, formants=((520, 120), (1150, 190)), rasp=0.55), 0.0, 1.0)
    for k in range(4):
        place(out, speedway_junk_clank(0.12) * 0.5, 0.05 + k * 0.09, 0.35)
    return out


def speedway_junk_throw():
    d = 0.4
    t = t_axis(d)
    whirl = band(noise(d), 700, 280) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t))
    return whirl * env(d, 0.02, d, power=0.8, release=0.1)


def speedway_junk_clank(seconds=0.45):
    """Steel on tarmac: inharmonic partials ringing out over a thud."""
    t = t_axis(seconds)
    ring = sum(np.sin(2 * np.pi * f * t) * g * np.exp(-t * dcy) for f, g, dcy in
               ((620, 0.5, 9), (1530, 0.4, 12), (2710, 0.3, 16), (3980, 0.2, 22)))
    thud = np.sin(2 * np.pi * 110 * t) * np.exp(-t * 30)
    return (ring + thud * 0.8 + filt(noise(seconds), high=2500) * np.exp(-t * 60) * 0.5)


# ---------------------------------------------------------------------------
# The Derby King and his kart
# ---------------------------------------------------------------------------

def _laugh(base, count, step):
    d = count * step + 0.4
    out = silence(d)
    for k in range(count):
        place(out, groan(base * (1.0 - 0.04 * k), step * 0.9, glide=-0.3, formants=((550, 130), (1150, 200)),
                         rasp=0.35, wobble=0.03), k * step, 1.0 - 0.1 * k)
    return out


def speedway_king_laugh_1():
    return _laugh(88, 4, 0.17)


def speedway_king_laugh_2():
    return _laugh(78, 3, 0.22)


def speedway_king_horn():
    """The summon cue: a two-tone air horn, twice."""
    d = 0.9
    out = silence(d)
    for at in (0.0, 0.45):
        blast = (bl_osc(350, 0.36, "square", 0.4) + bl_osc(440, 0.36, "square", 0.4)) * 0.5
        blast = filt(np.tanh(blast * 2.0), low=2600, high=180) * adsr(0.36, 0.01, 0.1, 0.85, 0.05)
        place(out, blast, at, 0.8)
    return out


def speedway_kart_rev():
    """The ram telegraph (1.4 s): the engine revs up in three blips, the last
    one held at the top."""
    d = 1.4
    out = silence(d)
    for at, top, length in ((0.0, 70, 0.3), (0.32, 85, 0.3), (0.66, 120, 0.7)):
        rev = engine(32, top, length, rough=0.35, curve=0.5) * env(length, 0.04, length * 1.3, power=0.5, release=0.08)
        place(out, rev, at, 0.8)
    return out


def speedway_kart_launch():
    """The ram: wheelspin and a full-throttle roar."""
    d = 1.1
    roar = engine(110, 80, d, rough=0.3) * env(d, 0.01, d, power=0.9, release=0.2)
    squeal = sweep(2100, 1700, d, "sine", 0.6) * env(d, 0.01, d * 0.7, power=1.2) * 0.25
    return roar + squeal


def speedway_kart_engine():
    """The kart idling along under the King (played every second or so)."""
    d = 1.25
    return engine(38, 44, d, rough=0.45) * env(d, 0.1, d * 1.6, power=0.5, release=0.25)


def speedway_kart_crunch():
    """The kart clips someone: a bodywork crunch."""
    d = 0.5
    t = t_axis(d)
    crunch = band(noise(d), 1500, 900) * np.exp(-t * 14)
    thump = sweep(140, 50, d, "sine", 0.4) * np.exp(-t * 12)
    return crunch * 0.8 + thump + speedway_junk_clank(d) * 0.3


def speedway_kart_wreck():
    """The kart blows apart: a low boom, a fireball whoosh, debris clatter."""
    d = 2.2
    t = t_axis(d)
    boom = sweep(90, 30, d, "sine", 0.3) * np.exp(-t * 2.5)
    blast = filt(noise(d), low=1200) * np.exp(-t * 3.5)
    whoosh = band(noise(d), 500, 300) * np.clip(t / 0.3, 0, 1) * np.exp(-t * 1.5)
    out = boom * 1.2 + blast * 0.9 + whoosh * 0.6
    for k in range(9):
        place(out, speedway_junk_clank(0.3), 0.35 + k * 0.13 + rng.uniform(0, 0.06), 0.25 - 0.02 * k)
    return out


SOUNDS = [
    speedway_crew_holler_1, speedway_crew_holler_2, speedway_crew_ready, speedway_crew_go,
    speedway_grease_grunt_1, speedway_grease_grunt_2, speedway_grease_heave,
    speedway_junk_throw, speedway_junk_clank,
    speedway_king_laugh_1, speedway_king_laugh_2, speedway_king_horn,
    speedway_kart_rev, speedway_kart_launch, speedway_kart_engine, speedway_kart_crunch, speedway_kart_wreck,
]

VARIANTS = []

MUSIC = {
    "speedway_derby_loop": speedway_derby_loop,
    "speedway_derby_final": lambda: speedway_derby_loop(intense=True),
    "speedway_ambience": speedway_ambience,
}
