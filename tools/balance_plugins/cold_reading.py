"""Cold Reading (cold_reading): one card a pull from a nine-card deck
(ColdReadingMode, scripts/weapons/modes/cold_reading_mode.gd). Six cards of
every deck are plain hits (headshots count), and so is the Moon's card (its
gift is the hush, not damage). The Sun bursts for SUN_DAMAGE on the zombie it
strikes, falling to SUN_EDGE of that at SUN_RADIUS on the others, and leaves
each one burning SUN_BURN_DPS for SUN_BURN_TIME. The Star hits for STAR_DAMAGE
(STAR_HEAD times on the head) and flies through STAR_PIERCE zombies. Cards do
not lose damage with range. The rows here are the average card of a deck."""


def _mode(br):
    return br.gd_consts("scripts/weapons/modes/cold_reading_mode.gd")


def _sun(c):
    """The Sun on the zombie it strikes: the flare and the whole burn."""
    return c["SUN_DAMAGE"] + c["SUN_BURN_DPS"] * c["SUN_BURN_TIME"]


def pull(w, e, d, head, br):
    """The average card of a whole deck dealt at one target."""
    c = _mode(br)
    cards = int(w["magazine_size"])
    plain = w["damage"] * (1.0 + head * (w["headshot_multiplier"] - 1.0))
    star = c["STAR_DAMAGE"] * (1.0 + head * (c["STAR_HEAD"] - 1.0))
    return (plain * (cards - 2) + _sun(c) + star) / cards, w["fire_interval"]


def crowd(w, d, br):
    """The average card into a pack of four: a plain card hits one; the Sun
    catches all four (three of them half way to its rim) and burns them; the
    Star passes through STAR_PIERCE."""
    c = _mode(br)
    cards = int(w["magazine_size"])
    rim = c["SUN_DAMAGE"] * (1.0 + c["SUN_EDGE"]) / 2.0
    sun = c["SUN_DAMAGE"] + 3 * rim + 4 * c["SUN_BURN_DPS"] * c["SUN_BURN_TIME"]
    star = c["STAR_DAMAGE"] * min(4, int(c["STAR_PIERCE"]))
    return (w["damage"] * (cards - 2) + sun + star) / cards


def notes(w, br):
    c = _mode(br)
    cards = int(w["magazine_size"])
    return (f"a deck is {cards - 3} plain cards of {w['damage']:.0f} (x{w['headshot_multiplier']:g} head) and three fated ones, shuffled: "
            f"the Sun bursts for {c['SUN_DAMAGE']:.0f} within {c['SUN_RADIUS']:g} m ({c['SUN_EDGE'] * 100:.0f}% at the rim) and burns "
            f"{c['SUN_BURN_DPS']:.0f}/s for {c['SUN_BURN_TIME']:g} s; the Moon hits like a plain card and leaves zombies within "
            f"{c['MOON_RADIUS']:g} m moonstruck for {c['MOON_TIME']:g} s (heavies slowed to {c['MOON_HEAVY_SLOW'] * 100:.0f}%, bosses not at all; "
            f"{c['MOON_IMMUNE']:g} s before a zombie can be struck again); the Star hits for {c['STAR_DAMAGE']:.0f} (x{c['STAR_HEAD']:g} head) "
            f"through {c['STAR_PIERCE']:.0f} zombies. The rows above are the average card of a deck; a reload reshuffles")
