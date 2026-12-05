"""Flare Fun (flare_fun): one flare a pull (magazine of one, so every pull
waits for the break-open reload). The flare hits like a ray shot (headshots
count) and sets the target alight: FlareFunBurn burns BURN_DPS for BURN_TIME,
longer than a pull, so a target kept under fire burns the whole time. The fire
catches on one neighbour every SPREAD_TICK (SPREAD_SCALE of the burn for
SPREAD_TIME) and the flare burns on the floor for GROUND_TIME, lighting any
zombie that walks through it (scripts/weapons/flare_fun_burn.gd,
scripts/weapons/flare_fun_flare.gd)."""


def _burn(br):
    return br.gd_consts("scripts/weapons/flare_fun_burn.gd")


def pull(w, e, d, head, br):
    """The flare's hit plus the burn over one pull and its reload."""
    b = _burn(br)
    head_mix = 1.0 + head * (w["headshot_multiplier"] - 1.0)
    cycle = w["fire_interval"] + w["reload_time"] / max(1, w["magazine_size"])
    return w["damage"] * head_mix + b["BURN_DPS"] * min(b["BURN_TIME"], cycle), w["fire_interval"]


def crowd(w, d, br):
    """Over a pack of four: the hit, the target's whole burn and the fire it
    passes to the other three."""
    b = _burn(br)
    spread = 3 * b["BURN_DPS"] * b["SPREAD_SCALE"] * b["SPREAD_TIME"]
    return w["damage"] + b["BURN_DPS"] * b["BURN_TIME"] + spread


def notes(w, br):
    b = _burn(br)
    f = br.gd_consts("scripts/weapons/flare_fun_flare.gd")
    return (f"burn {b['BURN_DPS']:.0f}/s for {b['BURN_TIME']:.0f} s, catching on one neighbour every "
            f"{b['SPREAD_TICK']} s ({b['SPREAD_SCALE'] * 100:.0f}% for {b['SPREAD_TIME']} s); the flare burns "
            f"{f.get('GROUND_TIME', 0):.0f} s on the floor, lighting {f.get('LIGHT_RANGE', 0):.0f} m round it")
