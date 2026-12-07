"""Kaleidoscope (kaleidoscope): one glass marble a pull (KaleidoscopeMarble,
scripts/weapons/kaleidoscope_marble.gd). The zombie it strikes takes damage
plus direct_hit_bonus (the bonus times headshot_multiplier on the head); the
nova splashes damage on every other zombie within splash_radius, falling off
to splash_edge_scale at the rim; six shards (KaleidoscopeShard) fan out round
the burst, each taking the nearest zombie in its slice, for its DAMAGE."""


def _shard(br):
    return br.gd_consts("scripts/weapons/kaleidoscope_shard.gd")


def pull(w, e, d, head, br):
    """The direct hit on one target (the nova and the shards spare it)."""
    bonus = w["direct_hit_bonus"] * (1.0 + head * (w["headshot_multiplier"] - 1.0))
    return w["damage"] + bonus, w["fire_interval"]


def crowd(w, d, br):
    """Into one of a pack of four: the direct hit, the other three in the nova
    half way to its rim, and one shard each for them."""
    edge = w["damage"] * (1.0 + w["splash_edge_scale"]) / 2.0
    return w["damage"] + w["direct_hit_bonus"] + 3 * (edge + _shard(br)["DAMAGE"])


def notes(w, br):
    s = _shard(br)
    edge = w["damage"] * (1.0 + w["splash_edge_scale"]) / 2.0
    direct = w["damage"] + w["direct_hit_bonus"]
    head = w["damage"] + w["direct_hit_bonus"] * w["headshot_multiplier"]
    return (f"a marble strikes for {direct:.0f} ({head:.0f} on the head); its nova splashes {w['damage']:.0f} "
            f"falling to {w['damage'] * w['splash_edge_scale']:.0f} at {w['splash_radius']:g} m ({edge:.0f} on average) and "
            f"throws 6 shards of {s['DAMAGE']:.0f} ({s['DAMAGE'] * (1 + s['RICOCHET_BONUS']):.0f} after a ricochet) at the zombies "
            f"round it; {int(w["magazine_size"])} marbles {w['fire_interval']:g} s apart, {w['reload_time']:g} s reload")
