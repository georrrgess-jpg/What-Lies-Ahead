"""Star Turn (star_turn): one glass planet a pull (StarTurnPlanet,
scripts/weapons/star_turn_planet.gd). The zombie it strikes takes the
weapon's damage (headshot_multiplier on the head) and keeps the planet as a
moon (StarTurnMoon, scripts/weapons/star_turn_moon.gd): ORBIT_TIME seconds
round that host, a lap every LAP_TIME, striking every OTHER zombie in its
path for STRIKE_DAMAGE (HEAVY_SCALE of it on heavies and bosses). All the
moons on one host together strike any one zombie at most once per
SHARED_COOLDOWN, so stacking moons on one host widens the reach (rings 2,
2.5 and 3 m out) but does not multiply the damage on a bystander.

The moons never strike their host, so on one target the weapon is its direct
hits and nothing else: the default model. The crowd model below states its
assumption in IN_PATH."""

## The crowd assumption: of a pack of four (the zombie being shot and three
## round it), this many bystanders stand in the moons' path at any time. The
## first ring is 2 m out and about a body wide, so zombies shoulder to
## shoulder with the host stand inside it; one in three is the middle case.
IN_PATH = 1.0
## The pack's other end: all three bystanders in the rings.
PACKED = 3.0


def _c(br):
    return br.gd_consts("scripts/weapons/star_turn_moon.gd")


def _cycle(w):
    """Seconds one pull stands for in sustained fire (its share of the reload)."""
    return (w["magazine_size"] * w["fire_interval"] + w["reload_time"]) / w["magazine_size"]


def _orbit_dps(br, bystanders):
    """Damage a second the moons on one host deal to `bystanders` zombies in their path."""
    c = _c(br)
    return bystanders * c["STRIKE_DAMAGE"] / max(c["LAP_TIME"], c["SHARED_COOLDOWN"])


def pull(w, e, d, head, br):
    """One planet on one target: the direct hit, which can strike the head."""
    return w["damage"] * br.falloff(w, d) * (1.0 + head * (w["headshot_multiplier"] - 1.0)), w["fire_interval"]


def crowd(w, d, br):
    """Over a pack of four: the direct hit, plus what the host's moons deal to
    IN_PATH bystanders in the time one pull stands for."""
    return w["damage"] * br.falloff(w, d) + _orbit_dps(br, IN_PATH) * _cycle(w)


def notes(w, br):
    c = _c(br)
    direct = br.sustained_dps(w, 0.3)
    head = w["damage"] * w["headshot_multiplier"]
    return (f"a planet strikes for {w['damage']:.0f} ({head:.0f} on the head) and stays as its target's moon for {c['ORBIT_TIME']:g} s, "
            f"a lap every {c['LAP_TIME']:g} s, striking every other zombie in its path for {c['STRIKE_DAMAGE']:.0f} "
            f"({c['STRIKE_DAMAGE'] * c['HEAVY_SCALE']:.0f} on heavies and bosses), any one zombie at most once per {c['SHARED_COOLDOWN']:g} s "
            f"from one host's moons (up to {int(c['MAX_PER_HOST'])} a host, {int(c['MAX_MOONS'])} out); on one target the moons add nothing: "
            f"{direct:.0f} DPS sustained with 30 % on the head. Crowd assumption: of a pack of four, {IN_PATH:g} bystander stands in "
            f"the rings: +{_orbit_dps(br, IN_PATH):.0f} DPS = {direct + _orbit_dps(br, IN_PATH):.0f} effective; all {PACKED:g} in the rings: "
            f"+{_orbit_dps(br, PACKED):.0f} = {direct + _orbit_dps(br, PACKED):.0f}. When the host falls a moon swings to the nearest zombie "
            f"within {c['HOP_RANGE']:g} m for {c['HOP_ORBIT_TIME']:g} s ({int(c['MAX_HOPS'])} hops at most) or flies off as a piercing shot of "
            f"{c['FLY_DAMAGE']:.0f}; {int(w['magazine_size'])} planets {w['fire_interval']:g} s apart, {w['reload_time']:g} s reload "
            f"(0.4 s a planet when topping up)")
