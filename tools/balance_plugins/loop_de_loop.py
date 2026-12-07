"""Loop-de-Loop (loop_de_loop): a coaster SMG whose rate climbs while the
trigger is held (scripts/weapons/modes/loop_de_loop_mode.gd). Held from the
foot of the hill a magazine climbs from BASE_RATE to the data rate over
LIFT_TIME, then fires the rest at the crest; at the crest every LOOP_EVERY-th
round is a Loop Round, which hits its own target like any round and then
loops on into the nearest other zombie within LOOP_RANGE for LOOP_SCALE
times a round's damage (no headshot, no falloff)."""
import math


def _c(br):
    return br.gd_consts("scripts/weapons/modes/loop_de_loop_mode.gd")


def _mag(w, br):
    """Seconds a magazine held down lasts, and the rounds fired at the crest."""
    c = _c(br)
    crest = 1.0 / w["fire_interval"]
    climb = (c["BASE_RATE"] + crest) * 0.5 * c["LIFT_TIME"]
    rest = max(0.0, w["magazine_size"] - climb)
    return c["LIFT_TIME"] + rest / crest, rest


def pull(w, e, d, head, br):
    """One round on one target at the magazine's average rate (the climb, then the crest)."""
    head_mix = 1.0 + head * (w["headshot_multiplier"] - 1.0)
    t, _rest = _mag(w, br)
    return w["damage"] * br.falloff(w, d) * head_mix, t / w["magazine_size"]


def crowd(w, d, br):
    """Over a pack of four: the round on its target, plus the share of a Loop
    Round that dives into a second zombie (the crest rounds / LOOP_EVERY)."""
    c = _c(br)
    _t, rest = _mag(w, br)
    loops = math.floor(rest) // c["LOOP_EVERY"]
    return w["damage"] * br.falloff(w, d) + w["damage"] * c["LOOP_SCALE"] * loops / w["magazine_size"]


def notes(w, br):
    c = _c(br)
    t, rest = _mag(w, br)
    crest = 1.0 / w["fire_interval"]
    loops = math.floor(rest) // c["LOOP_EVERY"]
    peak = w["damage"] * crest
    return (f"Lift Hill: held, the rate climbs from {c['BASE_RATE']:.0f} to {crest:.0f} a second over "
            f"{c['LIFT_TIME']:.1f} s (a magazine of {int(w['magazine_size'])} lasts {t:.2f} s, {peak:.0f} DPS at the crest on one target "
            f"before reloads); at the crest every {int(c['LOOP_EVERY'])}th round is a Loop Round ({int(loops)} a magazine) that also dives "
            f"into the nearest other zombie within {c['LOOP_RANGE']:.0f} m for {w['damage'] * c['LOOP_SCALE']:.0f}")
