"""String Theory (string_theory): the festoon whip (StringTheoryMode,
scripts/weapons/modes/string_theory_mode.gd). A lash strikes up to
melee_max_targets zombies: the one its tip cracks on (standing in the last
CRACK_BAND metres of the reach) takes damage x TIP_SCALE, one closer than
SLAP_RANGE takes damage x SLAP_SCALE, the rest take damage. The heavy (the
overhead crack) deals melee_heavy_damage at the tip and HEAVY_CORD along the
cord. The rows model the whip used as meant: every lash a tip crack on the
target. Like the other melee rows they leave out melee_heavy_target_scale
(what heavies, alphas and bosses take); the note states it."""

MODE = "scripts/weapons/modes/string_theory_mode.gd"


def _cycle(w):
    return w["fire_interval"] + (w["burst_count"] - 1) * w["burst_interval"]


def pull(w, e, d, head, br):
    """One lash from the crack band: the tip crack (no headshots)."""
    c = br.gd_consts(MODE)
    return w["damage"] * c["TIP_SCALE"], _cycle(w)


def notes(w, br):
    c = br.gd_consts(MODE)
    # Seconds a lash in the tables above (the report's pace for a melee weapon).
    pulls = max(1, int(w["magazine_size"] // w["burst_count"]))
    cycle = (pulls * _cycle(w) + w["reload_time"]) / pulls
    tip = w["damage"] * c["TIP_SCALE"]
    slap = w["damage"] * c["SLAP_SCALE"]
    band = w["max_range"] - c["CRACK_BAND"]
    tough = w["melee_heavy_target_scale"]
    return (f"a lash every {w['fire_interval']:g} s reaches {w['max_range']:g} m: {tip:.1f} on the zombie its tip cracks on "
            f"({band:g} to {w['max_range']:g} m away: {tip / cycle:.0f} DPS), {w['damage']:.0f} along the cord ({w['damage'] / cycle:.0f} DPS), "
            f"{slap:.0f} inside {c['SLAP_RANGE']:g} m ({slap / cycle:.0f} DPS); up to {int(w['melee_max_targets'])} zombies a lash, one of them "
            f"at the tip ({tip + (w['melee_max_targets'] - 1) * w['damage']:.0f} at most). Heavy (hold {w['melee_charge_time']:g} s): "
            f"{w['melee_heavy_damage']:.0f} at the tip, {c['HEAVY_CORD']:.0f} to up to {int(c['HEAVY_TARGETS']) - 1} more down the lane. "
            f"Heavies, alphas and bosses take {tough * 100:.0f}% ({tip * tough:.0f} a crack, {w['melee_heavy_damage'] * tough:.0f} a heavy). "
            f"Beside it: High Striker 98 a swing (1.0 s, 2.9 m, 89 DPS, heavy 225), Jinglestar 60 (0.68 s, 2.85 m, 77 DPS, heavy 160)")
