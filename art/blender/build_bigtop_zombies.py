"""Big Top zombies (World 16, The Grand Ring): the shared rig (build_zombie.py)
and three outfits.

    Outfit_Stilts    Stilt Walker: a gaunt ringside barker on tall wooden stilts
                     (drawn at body_scale ~1.5, so it towers near 3 m): a
                     tintable tailcoat ("Shirt") with tails, a narrow waistcoat,
                     harlequin-striped trousers to mid-shin and bare wooden stilt
                     poles with rubber feet below; a tall striped top hat
                     (Acc_Stilts_Hat) and a pleated neck ruff (Acc_Stilts_Ruff)
    Outfit_Clown     Cannon Clown: a round clown in a tintable baggy suit
                     ("Shirt") with polka dots and pompom buttons, a ruff, big
                     flapping shoes, a red nose and a white muzzle; frizzy hair
                     tufts (Acc_Clown_Hair), a tiny bowler (Acc_Clown_Hat) and the
                     mortar cannon strapped to its back, barrel up over the right
                     shoulder (Acc_Clown_Cannon)
    Outfit_Strongman The Strongman (the alpha): a colossal bald strongman in a
                     tintable one-shoulder leotard ("Shirt") with dark spots, a
                     handlebar moustache, trunks and laced boots; a championship
                     belt (Acc_Strongman_Belt), leather wrist cuffs
                     (Acc_Strongman_Cuffs) and the dumbbell he carries in his right
                     hand (Acc_Strongman_Dumbbell)

Faces: two presets per outfit (Face_<Outfit>_<Preset>).

Clips (bigtop_clips below): the shared set; the Stilt Walker's long, loping
stilt stride ("Walk_Stilt", "Run_Stilt") and its swaying "Idle_Stilt"; the
Clown's rocking waddle ("Walk_Clown") and the mortar tell ("Crouch"); the
Strongman's stomp and charge ("_Heavy", "Run"), slam, roar and throw.

    python art/blender/build_bigtop_zombies.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_zombie as bz  # noqa: E402
import zombie_anim  # noqa: E402
import zombie_anim as za  # noqa: E402
from zombie_kit import (HEAD_Y, arm, band, base_materials, blob, decal, face_y, faces, hair, head, hips,  # noqa: E402
                        leg, neck, patch, torso)


def materials():
    m = base_materials("top", skin="#b9d27c", skin_dark="#7f9a4c", dark="#1d1a2c", white="#fbf5e8", eye=("#fff2b8", 2.8))
    m.update(
        shirt=mat("Shirt", "#c8283a", rough=0.5),
        cream=mat("TopCream", "#f6ecd2", rough=0.6),
        red=mat("TopRed", "#d62f3f", rough=0.5),
        navy=mat("TopNavy", "#1f2450", rough=0.55),
        gold=mat("TopGold", "#e8b13a", rough=0.35, metal=0.45),
        black=mat("TopBlack", "#191726", rough=0.45),
        wood=mat("TopWood", "#b98450", rough=0.7),
        rubber=mat("TopRubber", "#2a2830", rough=0.8),
        teal=mat("TopTeal", "#2aa39a", rough=0.5),
        purple=mat("TopPurple", "#6a3fa0", rough=0.5),
        orange=mat("TopOrange", "#f2762e", rough=0.85),
        paint=mat("TopPaint", "#f8f6f0", rough=0.5),
        nose=mat("TopNose", "#e3222e", rough=0.25),
        iron=mat("TopIron", "#3a3a44", rough=0.4, metal=0.55),
        brass=mat("TopBrass", "#d9a640", rough=0.3, metal=0.6),
        leather=mat("TopLeather", "#6b3d22", rough=0.7),
        spot=mat("TopSpot", "#2a1c18", rough=0.6),
        stache=mat("TopStache", "#2a1e1a", rough=0.85),
    )
    return m


# ---------------------------------------------------------------------------
# Stilt Walker
# ---------------------------------------------------------------------------

def stilt_leg(p, side, m, w=0.15):
    """A long striped trouser leg down to mid-shin, then the bare stilt pole."""
    s = "L" if side > 0 else "R"
    x = side * 0.16
    hw = w * 0.5
    thigh = [blob(f"{p}Thigh{s}", (x, 0, 0.8), (x, 0, 0.46), [(0, hw * 1.25, hw * 1.25), (0.5, hw * 1.15, hw * 1.15), (1, hw * 1.0, hw * 1.0)],
                  m["cream"], n=2.6, r0=0.0, r1=0.0, segs=16, mid=4)]
    for k, z in enumerate((0.74, 0.62, 0.5)):
        thigh.append(band(f"{p}ThighStripe{s}{k}", (x, 0, z + 0.03), (x, 0, z - 0.03), hw * 1.22 + 0.006, hw * 1.22 + 0.006,
                          m["red"] if k % 2 == 0 else m["navy"], n=2.6, thick=0.012, segs=16))
    # Below the knee: a wide striped cuff, then the bare stilt (a long wooden
    # pole with iron straps and a rubber foot), so the legs read as poles.
    shin = [sphere(f"{p}Knee{s}", hw * 1.08, (x, -0.01, 0.46), m=m["cream"], segs=12, rings=8),
            band(f"{p}Cuff{s}", (x, 0, 0.47), (x, 0, 0.41), hw * 1.45, hw * 1.45, m["red"], n=2.6, thick=0.025, flare=0.03, segs=16),
            band(f"{p}CuffStripe{s}", (x, 0, 0.445), (x, 0, 0.425), hw * 1.5, hw * 1.5, m["cream"], n=2.6, thick=0.012, segs=16),
            cyl(f"{p}Block{s}", 0.06, 0.07, (x, 0, 0.39), segs=10, bevel=0.01, m=m["wood"]),
            cyl(f"{p}Pole{s}", 0.026, 0.37, (x, 0, 0.2), segs=10, bevel=0.0, m=m["wood"], radius_top=0.036),
            cyl(f"{p}Strap{s}", 0.042, 0.02, (x, 0, 0.33), segs=10, bevel=0.0, m=m["iron"]),
            cyl(f"{p}Strap2{s}", 0.036, 0.02, (x, 0, 0.2), segs=10, bevel=0.0, m=m["iron"]),
            cyl(f"{p}Foot{s}", 0.045, 0.04, (x, 0, 0.02), segs=12, bevel=0.01, m=m["rubber"])]
    return bz.bind(f"Thigh.{s}", thigh) + bz.bind(f"Shin.{s}", shin)


def stilts(m):
    p = "W_"
    w = 0.5
    parts = head(p, m, w)
    parts += hair(p, w, m["black"], "flat", 23)
    # White greasepaint diamonds over the eyes.
    parts += bz.bind("Head", [prism(f"{p}Diamond{s}", [(0, 0.08), (0.04, 0), (0, -0.1), (-0.04, 0)], 0.01,
                                    (s * 0.115, face_y(w, 1.64) - 0.012, 1.64), m=m["dark"])
                              for s in (1, -1)])
    tor, body = torso(p, m["shirt"], w=0.48, d=0.34, z0=0.9, hunch=0.06, n=3.2, hem=m["shirt"])
    parts += tor
    parts += neck(p, m["skin"], 0.19)
    t = tor[0]
    coat = [patch(p + "Waistcoat", t, (0, body.front(0, 1.17), 1.17), (0.2, 0.03, 0.42), m["gold"], bevel=0.01)]
    coat += [sphere(f"{p}Button{i}", 0.02, (0, body.front(0, 1.3 - i * 0.1) - 0.02, 1.3 - i * 0.1), m=m["black"], segs=8, rings=5) for i in range(3)]
    for s in (1, -1):
        coat.append(patch(f"{p}Lapel{s}", t, (s * 0.12, body.front(s * 0.12, 1.3), 1.3), (0.08, 0.03, 0.22), m["black"], rot=(0, s * 0.35, 0),
                          bevel=0.01))
    parts += bz.bind("Spine", coat)
    parts += hips(p, m["cream"], w=0.44, d=0.34, belt=m["black"], buckle=m["gold"])
    # Coat tails hanging down the back of the thighs.
    tails = [blob(f"{p}Tail{s}", (s * 0.1, 0.16, 0.95), (s * 0.12, 0.2, 0.42), [(0, 0.1, 0.03), (0.6, 0.11, 0.025), (1, 0.06, 0.02)], m["shirt"],
                  n=2.4, r0=0.02, r1=0.02, segs=12, mid=3) for s in (1, -1)]
    parts += bz.bind("Hips", tails)
    for side in (1, -1):
        parts += arm(p, side, m, w=0.13, sleeve=m["shirt"], sleeve_len="long", cuff=m["cream"], seed=29)
        parts += stilt_leg(p, side, m)
    return parts


def stilts_accessories(m):
    p = "WA_"
    w = 0.5
    hat = [cyl(p + "Brim", 0.33, 0.03, (0, HEAD_Y, 1.83), segs=24, bevel=0.01, m=m["black"]),
           cyl(p + "Crown", 0.22, 0.62, (0, HEAD_Y, 2.15), segs=22, bevel=0.02, m=m["black"], radius_top=0.24)]
    for k in range(3):
        hat.append(cyl(f"{p}Stripe{k}", 0.226 + k * 0.006, 0.07, (0, HEAD_Y, 1.93 + k * 0.17), segs=22, bevel=0.0,
                       m=m["red"] if k != 1 else m["gold"]))
    hat.append(star(p + "Star", 0.07, 0.02, (0, HEAD_Y - 0.235, 2.18), m=m["gold"]))
    ruff = []
    for k in range(14):
        a = math.tau * k / 14
        ruff.append(sphere(f"{p}Pleat{k}", 0.07, (math.cos(a) * 0.17, HEAD_Y * 0.6 + math.sin(a) * 0.15, 1.43), scale=(1.0, 1.0, 0.55),
                           m=m["paint"], segs=10, rings=6))
    acc = {
        "Acc_Stilts_Hat": bz.bind("Head", hat),
        "Acc_Stilts_Ruff": bz.bind("Spine", ruff),
    }
    acc.update(faces("Stilts", m, w, ("Grin", "Snarl"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# Cannon Clown
# ---------------------------------------------------------------------------

def clown_shoe(name, x, m):
    return [sphere(name + "Shoe", 0.13, (x, -0.14, 0.09), scale=(1.0, 2.1, 0.7), m=m["red"], segs=16, rings=9),
            sphere(name + "Toe", 0.1, (x, -0.33, 0.1), scale=(1.15, 1.0, 0.85), m=m["red"], segs=12, rings=8),
            cyl(name + "Sole", 0.13, 0.03, (x, -0.14, 0.018), segs=16, bevel=0.0, m=m["black"])]


def clown(m):
    p = "C_"
    w = 0.64
    parts = head(p, m, w, nose=False)
    # White muzzle round the mouth, the red nose, blue eyebrows of paint.
    parts += bz.bind("Head", [sphere(p + "Muzzle", 0.2, (0, face_y(w, 1.47) + 0.05, 1.47), scale=(1.15, 0.5, 0.7), m=m["paint"], segs=16, rings=8),
                              sphere(p + "Nose", 0.075, (0, face_y(w, 1.55) - 0.06, 1.55), m=m["nose"], segs=14, rings=9)])
    tor, body = torso(p, m["shirt"], w=0.84, d=0.66, z0=0.84, z1=1.44, waist=0.95, belly=0.18, hunch=0.04, chest=0.98, n=2.6)
    parts += tor
    parts += neck(p, m["skin"], 0.3)
    t = tor[0]
    suit = []
    for i, (x, z) in enumerate(((-0.24, 1.3), (0.2, 1.22), (-0.06, 1.05), (0.3, 1.02), (-0.32, 0.98), (0.1, 1.34), (-0.2, 1.17))):
        suit.append(decal(f"{p}Dot{i}", t, (x, body.front(x, z), z), 0.045, m["cream"] if i % 2 else m["gold"]))
    for i in range(3):
        z = 1.28 - i * 0.14
        suit.append(sphere(f"{p}Pompom{i}", 0.05, (0, body.front(0, z) - 0.03, z), m=m["cream"], segs=10, rings=7))
    parts += bz.bind("Spine", suit)
    parts += hips(p, m["shirt"], w=0.8, d=0.62, z0=0.7, belt=None)
    for side in (1, -1):
        parts += arm(p, side, m, w=0.2, sleeve=m["shirt"], sleeve_len="long", cuff=m["cream"], glove=m["paint"], hand=0.03, seed=37)
        s = "L" if side > 0 else "R"
        lp = leg(p, side, m, w=0.24, pants=m["shirt"], pants_len="long", hem=m["cream"], foot="none", tear=0)
        parts += lp
        parts += bz.bind(f"Shin.{s}", clown_shoe(f"{p}{s}", side * 0.16, m))
    return parts


def clown_accessories(m):
    p = "CA_"
    w = 0.64
    tufts = []
    for s in (1, -1):
        for k, (dy, dz, r) in enumerate(((0.06, 1.72, 0.12), (0.12, 1.6, 0.11), (-0.02, 1.83, 0.1), (0.16, 1.74, 0.1))):
            tufts.append(sphere(f"{p}Tuft{s}{k}", r, (s * (w * 0.5 + 0.03), HEAD_Y + dy, dz), scale=(0.9, 1.0, 0.9), m=m["orange"], segs=10, rings=7))
    hat = [cyl(p + "Bowler", 0.13, 0.12, (0.06, HEAD_Y + 0.02, 1.95), rot=(0, math.radians(14), 0), segs=18, bevel=0.03, m=m["black"]),
           cyl(p + "BowlerBrim", 0.18, 0.02, (0.05, HEAD_Y + 0.02, 1.885), rot=(0, math.radians(14), 0), segs=18, bevel=0.005, m=m["black"]),
           sphere(p + "Flower", 0.04, (0.18, HEAD_Y - 0.08, 1.95), m=m["teal"], segs=8, rings=5)]
    # The mortar on its back: a harness, a short stubby barrel angled up over
    # the right shoulder (its muzzle ~(-0.42, 0.1, 2.16)), striped, brass-banded.
    base = Vector((-0.14, 0.44, 1.12))
    muzzle = Vector((-0.42, 0.1, 2.16))
    axis = (muzzle - base).normalized()
    length = (muzzle - base).length
    mid = (base + muzzle) * 0.5
    rot = axis.to_track_quat("Z", "Y").to_euler()
    cannon = [cyl(p + "Barrel", 0.2, length, tuple(mid), rot=tuple(rot), segs=20, bevel=0.02, m=m["navy"], radius_top=0.17)]
    for k in range(3):
        c = base + axis * (length * (0.2 + 0.3 * k))
        cannon.append(cyl(f"{p}Band{k}", 0.215 - 0.016 * k, 0.07, tuple(c), rot=tuple(rot), segs=20, bevel=0.0, m=m["gold"] if k != 1 else m["red"]))
    cannon.append(torus(p + "Lip", 0.17, 0.04, tuple(muzzle), rot=tuple(rot), m=m["brass"], major_segs=20, minor_segs=6))
    cannon.append(sphere(p + "Breech", 0.22, tuple(base), m=m["navy"], segs=16, rings=10))
    cannon.append(star(p + "Star", 0.08, 0.02, tuple(base + axis * length * 0.5 + Vector((0.0, 0.14, 0.0))), rot=(0, 0, math.pi),
                       m=m["gold"]))
    cannon.append(box(p + "Plate", (0.36, 0.06, 0.4), (0, 0.32, 1.16), bevel=0.02, m=m["leather"]))
    for s in (1, -1):
        cannon.append(tube(f"{p}Strap{s}", [(s * 0.16, 0.3, 1.36), (s * 0.2, 0.0, 1.44), (s * 0.2, -0.3, 1.2)], 0.025, m=m["leather"], segs=6))
    acc = {
        "Acc_Clown_Hair": bz.bind("Head", tufts),
        "Acc_Clown_Hat": bz.bind("Head", hat),
        "Acc_Clown_Cannon": bz.bind("Spine", cannon),
    }
    acc.update(faces("Clown", m, w, ("Grin", "Gape"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# The Strongman (the alpha)
# ---------------------------------------------------------------------------

def strongman(m):
    p = "S_"
    w = 0.62
    parts = head(p, m, w)
    tor, body = torso(p, m["skin"], w=1.08, d=0.7, z0=0.84, z1=1.5, waist=0.82, belly=0.06, hunch=0.12, chest=1.08, n=2.8)
    parts += tor
    parts += neck(p, m["skin"], 0.44, z1=1.5)
    t = tor[0]
    # One-shoulder leotard: a band over the left shoulder and a wrap round the belly.
    suit = [patch(p + "Leotard", t, (0.04, body.front(0.04, 1.06), 1.06), (0.84, 0.04, 0.34), m["shirt"], bevel=0.03),
            patch(p + "LeotardStrap", t, (0.2, body.front(0.2, 1.32), 1.32), (0.18, 0.04, 0.34), m["shirt"], rot=(0, -0.35, 0), bevel=0.02)]
    for i, (x, z) in enumerate(((-0.2, 1.08), (0.16, 1.0), (0.3, 1.14), (-0.05, 1.18), (0.22, 1.3), (-0.3, 0.98))):
        suit.append(decal(f"{p}Spot{i}", t, (x, body.front(x, z) - 0.04, z), 0.035, m["spot"], squash=0.7))
    parts += bz.bind("Spine", suit)
    # The handlebar moustache, curled up at both ends, and a kiss curl.
    stache = []
    for s in (1, -1):
        stache.append(tube(f"{p}Stache{s}", [(0, face_y(w, 1.5) - 0.04, 1.5), (s * 0.12, face_y(w, 1.5) - 0.02, 1.49),
                                              (s * 0.2, face_y(w, 1.5) + 0.04, 1.53), (s * 0.2, face_y(w, 1.5) + 0.03, 1.6)],
                            0.035, m=m["stache"], segs=8, radius_end=0.012))
    stache.append(tube(p + "Curl", [(0.02, HEAD_Y - 0.25, 1.84), (0.05, HEAD_Y - 0.3, 1.8), (0.0, HEAD_Y - 0.31, 1.76), (-0.02, HEAD_Y - 0.28, 1.79)],
                       0.02, m=m["stache"], segs=6))
    parts += bz.bind("Head", stache)
    parts += hips(p, m["navy"], w=0.92, d=0.64, z0=0.7, belt=None)
    for side in (1, -1):
        parts += arm(p, side, m, w=0.33, sleeve=None, sleeve_len="none", hand=0.11, out=0.16, curl=0.85, seed=43)
        parts += leg(p, side, m, w=0.32, pants=m["navy"], pants_len="shorts", foot="boot", shoe=m["leather"], sole=m["black"], tear=0,
                     boot_h=0.42)
    return parts


def strongman_accessories(m):
    p = "SA_"
    w = 0.62
    belt = [band(p + "Belt", (0, 0, 1.0), (0, 0, 0.86), 0.92 * 0.5 + 0.03, 0.64 * 0.5 + 0.03, m["leather"], n=3.0, thick=0.03, segs=26),
            cyl(p + "Plate", 0.15, 0.04, (0, -0.37, 0.93), rot=(math.radians(90), 0, 0), segs=22, bevel=0.01, m=m["gold"]),
            star(p + "PlateStar", 0.09, 0.02, (0, -0.395, 0.93), m=m["red"])]
    cuffs = []
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        x = side * (0.43 + 0.16)
        cuffs.append(bz.bind(f"ForeArm.{s}", [cyl(f"{p}Cuff{s}", 0.11, 0.14, (x, 0, 0.74), segs=16, bevel=0.02, m=m["leather"]),
                                              cyl(f"{p}Stud{s}", 0.115, 0.03, (x, 0, 0.74), segs=16, bevel=0.0, m=m["brass"])]))
    # The dumbbell in his right fist: a short bar front to back, a black iron
    # globe at each end.
    hx = -(0.435 + 0.16)
    bell = [cyl(p + "Bar", 0.04, 0.8, (hx, -0.02, 0.56), rot=(math.radians(90), 0, 0), segs=10, bevel=0.0, m=m["iron"])]
    for s in (1, -1):
        bell.append(sphere(f"{p}Globe{s}", 0.2, (hx, -0.02 + s * 0.42, 0.56), m=m["black"], segs=16, rings=10))
        bell.append(cyl(f"{p}Collar{s}", 0.07, 0.06, (hx, -0.02 + s * 0.24, 0.56), rot=(math.radians(90), 0, 0), segs=12, bevel=0.01, m=m["brass"]))
    acc = {
        "Acc_Strongman_Belt": bz.bind("Hips", belt),
        "Acc_Strongman_Cuffs": cuffs[0] + cuffs[1],
        "Acc_Strongman_Dumbbell": bz.bind("ForeArm.R", bell),
    }
    acc.update(faces("Strongman", m, w, ("Snarl", "Grin"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def stilt_stride(period, stance, lift):
    """The stilt walker's loping stride: upright, long stiff steps, the arms
    swinging wide for balance."""
    d = 0.56

    def arms_fn(ph):
        c, s = za._cs(ph)
        return za.arms(-20 + 30 * c, -18, -20 - 30 * c, -18, spread=22)
    return za.Gait(period, d, stance, lift, za.walker(d, lean=6, hips_pitch=3, yaw=8, roll=5, sway=0.05, twist=1.2, head=-4, loll=7,
                                                      arms_fn=arms_fn), front=0.5, bob=0.05)


def stilt_idle(rig):
    """Balancing on stilts: a slow, wide sway with small corrective steps of the arms."""
    def arms_fn(ph):
        c, s = za._cs(ph)
        return za.arms(-24 + 12 * s, -14, -24 - 12 * s, -14, spread=30 + 6 * c)
    return za.idle(rig, "Idle_Stilt", arms_fn=arms_fn)


def clown_waddle():
    """The Cannon Clown's flat-footed waddle in its huge shoes, rocking side to side."""
    d = 0.56

    def arms_fn(ph):
        c, s = za._cs(ph)
        return za.arms(-24 + 16 * c, -36, -24 - 16 * c, -36, spread=26)
    return za.Gait(0.56, d, 0.6, 0.12, za.walker(d, lean=6, yaw=6, roll=10, sway=0.07, loll=6, head=-6, arms_fn=arms_fn),
                   front=0.6, width=0.06, bob=0.04, foot=(0.13, 0.5, 0.05))


def bigtop_clips(rig):
    """bigtop_zombies.glb: Stilt Walker (style "Stilt"), Cannon Clown (style
    "Clown": Walk_Clown, Crouch), Strongman (style "Heavy": stomp, slam, roar,
    throw; Run charge)."""
    return [za.idle(rig), stilt_idle(rig), za.gait(rig, "Walk_Stilt", stilt_stride(0.9, 1.15, 0.2)),
            za.gait(rig, "Run_Stilt", stilt_stride(0.66, 1.3, 0.24)), za.gait(rig, "Walk_Clown", clown_waddle()),
            za.crouch(rig), za.idle(rig, "Idle_Heavy", heavy=True), za.gait(rig, "Walk_Heavy", za.stomp()), za.gait(rig, "Run", za.charge()),
            za.attack(rig), za.attack_heavy(rig), za.throw(rig), za.roar(rig), *za._common(rig, heavy=True)]


def build():
    scene = reset_scene()
    scene.render.fps = bz.FPS
    m = materials()
    armature = bz.build_armature()
    meshes = [
        bz.skin("Outfit_Stilts", stilts(m), armature),
        bz.skin("Outfit_Clown", clown(m), armature),
        bz.skin("Outfit_Strongman", strongman(m), armature),
    ]
    accessories = {}
    accessories.update(stilts_accessories(m))
    accessories.update(clown_accessories(m))
    accessories.update(strongman_accessories(m))
    for name, parts in accessories.items():
        meshes.append(bz.skin(name, parts, armature))
    zombie_anim.bake(armature, bigtop_clips, "bigtop_zombies")
    bz.save_zombie("bigtop_zombies", [armature] + meshes)


if __name__ == "__main__":
    build()
