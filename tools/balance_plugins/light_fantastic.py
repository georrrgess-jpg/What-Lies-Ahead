"""Light Fantastic (light_fantastic): five show lasers whose fan closes when
you aim (scripts/weapons/modes/light_fantastic_mode.gd). The report's columns
are the aimed beam, the weapon's data: one white beam a tick, headshots,
through one zombie. From the hip the five beams of the fan each deal
FAN_DAMAGE a tick to the first zombie they meet (no headshots, their own
falloff), FAN_CAP of them at most counting on one zombie."""
import math

## A light zombie's and a heavy's hit radius (m): capsule radius x body scale.
LIGHT_RADIUS = 0.46
HEAVY_RADIUS = 0.76


def _c(br):
    return br.gd_consts("scripts/weapons/modes/light_fantastic_mode.gd")


def _fan_falloff(c, d):
    """The fan's own falloff at d metres."""
    if d <= c["FAN_FALLOFF_START"]:
        return 1.0
    t = min(1.0, (d - c["FAN_FALLOFF_START"]) / (c["FAN_FALLOFF_END"] - c["FAN_FALLOFF_START"]))
    return 1.0 + (c["FAN_FALLOFF_MIN"] - 1.0) * t


def _beams_on(c, radius, d):
    """Beams of the open fan that land on one zombie of this radius d metres down the middle beam."""
    step = math.radians(c["FAN_DEGREES"] / 4.0)
    return sum(1 for i in (-2, -1, 0, 1, 2) if d * math.sin(abs(i) * step) < radius)


def _reach(c, radius):
    """How close a zombie of this radius must be for a second beam of the fan to land on it (m)."""
    return radius / math.sin(math.radians(c["FAN_DEGREES"] / 4.0))


def pull(w, e, d, head, br):
    """One tick of the aimed beam on one target."""
    head_mix = 1.0 + head * (w["headshot_multiplier"] - 1.0)
    return w["damage"] * br.falloff(w, d) * head_mix, w["fire_interval"]


def crowd(w, d, br):
    """One tick of the open fan over a pack of four: four of its five beams each find a zombie."""
    c = _c(br)
    return 4.0 * c["FAN_DAMAGE"] * _fan_falloff(c, d)


def notes(w, br):
    c = _c(br)
    rate = 1.0 / w["fire_interval"]
    one = c["FAN_DAMAGE"] * rate
    cap = int(c["FAN_CAP"])
    held = w["magazine_size"] * w["fire_interval"]
    hip_sustained = one * held / (held + w["reload_time"])
    through = w["damage"] * (1.0 + w["pierce_falloff"])
    return (f"the columns are the aimed beam (the fan closed over {w['ads_time']:g} s): {w['damage']:g} a tick, {rate:g} ticks a second "
            f"({w['damage'] * rate:.0f} DPS before reloads, x{w['headshot_multiplier']:g} on the head), through one zombie at "
            f"x{w['pierce_falloff']:g} ({through:.1f} a tick over two in a line), full damage to {w['falloff_start']:g} m; x{w['heavy_damage_scale']:g} "
            f"on heavies, x{w['boss_damage_scale']:g} on bosses. From the hip: five beams across {c['FAN_DEGREES']:g} deg, "
            f"{c['FAN_DAMAGE']:g} a tick each ({one:.0f} DPS a beam, {hip_sustained:.0f} sustained; no headshots), {cap} at most counting on one "
            f"zombie ({cap * one:.0f} DPS), fading from {c['FAN_FALLOFF_START']:g} m to x{c['FAN_FALLOFF_MIN']:g} at {c['FAN_FALLOFF_END']:g} m; "
            f"a second beam lands on a light zombie inside {_reach(c, LIGHT_RADIUS):.1f} m and on a heavy inside {_reach(c, HEAVY_RADIUS):.1f} m "
            f"(at 8 m: {_beams_on(c, LIGHT_RADIUS, 8.0)} on a light zombie, {min(cap, _beams_on(c, HEAVY_RADIUS, 8.0))} on a heavy); "
            f"five zombies abreast take {5 * one:.0f} DPS between them. A ball is {int(w['magazine_size'])} ticks ({held:g} s held)")
