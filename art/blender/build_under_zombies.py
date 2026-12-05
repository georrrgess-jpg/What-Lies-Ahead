"""The Undercroft zombies (World 16, Bone Catacombs): the shared rig
(build_zombie.py) and three outfits in one model, under_zombies.glb.

    Outfit_Creeper   Mushroom Creeper: a starved, long-limbed thing that crawls
                     on all fours, its pale fungal skin blotched with mould, a
                     torn tintable rag ("Shirt") round its hips and chest; a
                     cluster of glowing mushroom caps grows out of its back and
                     reads from far off as it scuttles low (Acc_Creeper_Caps),
                     smaller glowing shelf fungus on its shoulders and skull
                     (Acc_Creeper_Shelf)
    Outfit_Knight    Bone Knight: a skeletal knight in a rusted breastplate over a
                     tintable surcoat ("Shirt"), iron pauldrons, greaves and
                     sabatons, ribs showing at the waist; a tall bone-and-iron
                     tower shield held in front with a ghost-green lantern on its
                     rim (Acc_Knight_Shield, the head guard), a crested great
                     helm (Acc_Knight_Helm) and a notched sword (Acc_Knight_Sword)
    Outfit_Ossuary   The Ossuary Lord (the alpha): a hulking robed giant in a
                     tintable shroud ("Shirt") under a mantle of skulls and long
                     bones, ribs bound in iron bands; a crown of curling bone
                     horns with a glowing gem (Acc_Ossuary_Crown) and a spine
                     sceptre topped with a glowing skull (Acc_Ossuary_Sceptre)

Faces: two or three presets per outfit (Face_<Outfit>_<Preset>).

Clips: the Knight uses the shielded set (Idle, Walk stomp, Run, Attack, "Drum":
the sword beats the shield rim, the bash telegraph, and "Recover": shield wide
after it); the Creeper the crawler set (style "Crawler"); the Lord the heavy
set (style "Heavy": Idle, stomp, slam, roar, throw, charge).

    python art/blender/build_under_zombies.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_zombie as bz  # noqa: E402
import zombie_anim  # noqa: E402
import zombie_anim as za  # noqa: E402
from build_city_zombies_b import SHIELD_ARM, cop_drum, cop_recover, crawler_clips  # noqa: E402
from zombie_kit import (HEAD_Y, SPARK_EYE, arm, band, base_materials, cap_crown, decal, face_y, faces, head,  # noqa: E402
                        hips, leg, neck, patch, skull, torso)


def materials():
    m = base_materials("under", skin="#bdb4cc", skin_dark="#7d7290", dark="#1b1622", white="#f1ead6", eye=(SPARK_EYE, 3.0))
    m.update(
        shirt=mat("Shirt", "#5a4a3a", rough=0.85),
        bone=mat("UnderBone", "#e8dfc4", rough=0.7),
        bone_dark=mat("UnderBoneDark", "#a89a7a", rough=0.8),
        iron=mat("UnderIron", "#4a4650", rough=0.45, metal=0.65),
        iron_dark=mat("UnderIronDark", "#2a2730", rough=0.55, metal=0.5),
        rust=mat("UnderRust", "#8a4a2a", rough=0.85),
        brass=mat("UnderBrass", "#b8913a", rough=0.4, metal=0.6),
        leather=mat("UnderLeather", "#4a3226", rough=0.75),
        mould=mat("UnderMould", "#6f8a6a", rough=0.9),
        cap=mat("UnderCapGlow", "#57f2c8", rough=0.4, emit=3.2),
        cap_rim=mat("UnderCapRim", "#2f9f9a", rough=0.5, emit=1.2),
        gill=mat("UnderGill", "#c7fff0", rough=0.5, emit=1.6),
        stalk=mat("UnderStalk", "#e6e0d0", rough=0.75),
        ghost=mat("UnderGhostFlame", "#8cff7a", rough=0.3, emit=4.5),
        gem=mat("UnderGem", "#b06bff", rough=0.2, emit=4.0),
        cloth_dark=mat("UnderClothDark", "#2a2032", rough=0.9),
        red=mat("UnderRed", "#8e2a36", rough=0.6),
    )
    return m


def _axis_rot(direction):
    """Euler (x, y, z) that turns local +Z onto `direction` (unit-ish)."""
    dx, dy, dz = direction
    pitch = math.atan2(math.hypot(dx, dy), dz)
    yaw = math.atan2(-dx, dy) if (dx or dy) else 0.0
    # Rotate about X by -pitch (Z -> +Y side), then about Z by yaw.
    return (-pitch, 0.0, yaw)


def mushroom(name, base, direction, stalk_len, cap_r, m, cap=None, tilt=0.0):
    """A glowing mushroom: a stalk from `base` along `direction`, a domed cap
    with a lighter rim and glowing gills underneath."""
    d = [c / math.sqrt(sum(v * v for v in direction)) for c in direction]
    top = tuple(base[i] + d[i] * stalk_len for i in range(3))
    rot = _axis_rot(d)
    rot = (rot[0] + tilt, rot[1], rot[2])
    return [
        tube(name + "Stalk", [base, tuple(base[i] + d[i] * stalk_len * 0.55 + (0.01 if i == 0 else 0.0) for i in range(3)), top],
             cap_r * 0.24, m=m["stalk"], segs=8, radius_end=cap_r * 0.2),
        sphere(name + "Cap", cap_r, top, scale=(1.0, 1.0, 0.5), rot=rot, m=cap or m["cap"], segs=16, rings=8),
        cyl(name + "Gills", cap_r * 0.92, cap_r * 0.08, tuple(top[i] - d[i] * cap_r * 0.04 for i in range(3)), rot=rot, segs=16, bevel=0.0,
            m=m["gill"]),
    ]


# ---------------------------------------------------------------------------
# Mushroom Creeper
# ---------------------------------------------------------------------------

def creeper(m):
    p = "C_"
    w = 0.5
    parts = head(p, m, w, ears=False)
    tor, body = torso(p, m["skin"], w=0.44, d=0.3, z0=0.9, waist=0.72, hunch=0.11, n=2.8)
    parts += tor
    parts += neck(p, m["skin"], 0.17)
    t = tor[0]
    extra = []
    for side in (1, -1):
        for i in range(3):
            z = 1.12 + i * 0.075
            extra.append(tube(f"{p}Rib{side}{i}", [(side * x, body.front(side * x, z - 0.03 * x) + 0.004, z - 0.03 * x) for x in (0.05, 0.11, 0.16)],
                              0.011, m=m["skin_dark"], segs=5))
    # A torn rag wrapped across the chest.
    extra.append(patch(p + "Rag", t, (0.04, body.front(0.04, 1.0), 1.0), (0.34, 0.04, 0.16), m["shirt"], rot=(0, 0.25, 0), bevel=0.01))
    rng = random.Random(17)
    for i in range(7):
        z = rng.uniform(0.98, 1.38)
        x = rng.uniform(-0.18, 0.18)
        extra.append(decal(f"{p}Mould{i}", t, (x, body.front(x, z, back=i % 2 == 0), z), rng.uniform(0.035, 0.06), m["mould"],
                           squash=rng.uniform(0.6, 0.95)))
    # A knobbly spine down the back.
    for i in range(5):
        z = 0.98 + i * 0.09
        extra.append(sphere(f"{p}Vert{i}", 0.034, (0, body.front(0, z, back=True) - 0.01, z), scale=(1, 0.8, 0.9), m=m["skin_dark"], segs=8, rings=5))
    parts += bz.bind("Spine", extra)
    parts += hips(p, m["shirt"], w=0.44, d=0.32, belt=m["leather"], belt_z=0.95)
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        parts += arm(p, side, m, w=0.12, sleeve_len="none", hand=0.05, fingers=3, curl=0.25, nail=m["bone"], seed=83)
        parts += leg(p, side, m, w=0.15, pants=m["shirt"], pants_len="shorts", foot="bare", tear=4, seed=85)
        parts += bz.bind(f"ForeArm.{s}", [cyl(f"{p}Claw{s}{i}", 0.017, 0.14, (side * (0.42 + (i - 1) * 0.04), -0.05, 0.43), rot=rad(25, 0, 0),
                                              segs=5, bevel=0.0, m=m["bone"], radius_top=0.002) for i in range(3)])
    return parts


def creeper_accessories(m):
    p = "CA_"
    w = 0.5
    # The big caps grow out of the back: up and back from the spine, so they
    # stand up off the crawl like a glowing hump.
    caps = []
    for i, (x, z, dx, dz, length, r) in enumerate(((0.0, 1.28, 0.0, 0.75, 0.2, 0.25), (0.13, 1.12, 0.45, 0.55, 0.16, 0.18),
                                                  (-0.14, 1.06, -0.5, 0.45, 0.13, 0.15), (0.05, 0.98, 0.15, 0.3, 0.1, 0.12),
                                                  (-0.06, 1.38, -0.2, 0.9, 0.14, 0.13))):
        y0 = 0.15
        caps += mushroom(f"{p}Cap{i}", (x, y0, z), (dx, 1.0, dz), length, r, m, tilt=0.15 * (i % 2))
    shelf = []
    for i, (x, z) in enumerate(((0.3, 1.33), (-0.3, 1.3))):
        shelf.append(sphere(f"{p}Shelf{i}", 0.08, (x, 0.06, z), scale=(1.2, 1.0, 0.35), m=m["cap"], segs=12, rings=6))
        shelf.append(sphere(f"{p}ShelfB{i}", 0.055, (x * 0.92, 0.1, z - 0.08), scale=(1.2, 1.0, 0.35), m=m["cap_rim"], segs=10, rings=5))
    head_caps = mushroom(p + "Crown", (0.08, HEAD_Y + 0.12, 1.84), (0.3, 0.6, 0.8), 0.08, 0.1, m)
    head_caps += mushroom(p + "Crown2", (-0.12, HEAD_Y + 0.16, 1.78), (-0.6, 0.6, 0.5), 0.06, 0.07, m)
    acc = {
        "Acc_Creeper_Caps": bz.bind("Spine", caps),
        "Acc_Creeper_Shelf": bz.bind("Spine", shelf) + bz.bind("Head", head_caps),
    }
    acc.update(faces("Creeper", m, w, ("Gape", "Snarl", "Derp"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# Bone Knight
# ---------------------------------------------------------------------------

def knight(m):
    p = "K_"
    w = 0.56
    bone = {**m, "skin": m["skin"], "skin_dark": m["skin_dark"]}
    parts = head(p, bone, w, ears=False, nose=False, marks=False)
    # Dark eye sockets and a nasal hole make the head read as a skull.
    fy = face_y(w, 1.5)
    parts += bz.bind("Head", [sphere(p + "NoseHole", 0.045, (0, fy + 0.012, 1.52), scale=(0.8, 0.5, 1.2), m=m["dark"], segs=8, rings=5),
                              box(p + "Cheekbones", (w * 0.86, 0.05, 0.05), (0, face_y(w, 1.49) + 0.01, 1.49), bevel=0.02, m=m["skin_dark"])])
    tor, body = torso(p, m["shirt"], w=0.7, d=0.46, z0=0.88, z1=1.46, waist=0.8, hunch=0.05, chest=1.02)
    parts += tor
    parts += neck(p, m["skin"], 0.2, z1=1.46)
    t = tor[0]
    plates = [
        body.shell(p + "Breastplate", m["iron"], 1.44, 1.1, off=0.035, gap=0, segs=28, steps=4, lip=0.03),
        body.shell(p + "PlateTrim", m["brass"], 1.45, 1.42, off=0.04, segs=28, steps=1, lip=0.012),
        box(p + "PlateRidge", (0.05, 0.05, 0.3), (0, body.front(0, 1.28, off=0.05), 1.28), bevel=0.015, m=m["iron"]),
        decal(p + "Rust0", t, (0.14, body.front(0.14, 1.2, off=0.04), 1.2), 0.07, m["rust"], squash=0.7),
        decal(p + "Rust1", t, (-0.18, body.front(-0.18, 1.32, off=0.04), 1.32), 0.05, m["rust"], squash=0.8),
    ]
    # Bare ribs and spine between the breastplate and the belt.
    for side in (1, -1):
        for i in range(2):
            z = 0.96 + i * 0.07
            plates.append(tube(f"{p}Rib{side}{i}", [(side * x, body.front(side * x, z) - 0.03, z) for x in (0.03, 0.12, 0.2)], 0.018, m=m["bone"], segs=6))
        plates.append(sphere(f"{p}Pauldron{side}", 0.2, (side * 0.42, 0.0, 1.34), scale=(1.1, 1.05, 0.7), m=m["iron"], segs=16, rings=8))
        plates.append(sphere(f"{p}PauldronB{side}", 0.17, (side * 0.45, 0.0, 1.24), scale=(1.05, 1.0, 0.6), m=m["iron_dark"], segs=14, rings=7))
        plates.append(cyl(f"{p}Spike{side}", 0.04, 0.16, (side * 0.46, 0.0, 1.47), rot=rad(0, side * 25, 0), segs=8, bevel=0.0, m=m["bone"],
                          radius_top=0.004))
    parts += bz.bind("Spine", plates)
    parts += hips(p, m["shirt"], w=0.62, d=0.44, belt=m["leather"], buckle=m["brass"], belt_z=0.95)
    # A tattered surcoat skirt front and back.
    parts += bz.bind("Hips", [box(p + "Tabard", (0.36, 0.04, 0.46), (0, -0.25, 0.66), rot=rad(-6, 0, 0), bevel=0.01, m=m["shirt"]),
                              box(p + "TabardBack", (0.4, 0.04, 0.42), (0, 0.24, 0.68), rot=rad(6, 0, 0), bevel=0.01, m=m["shirt"]),
                              box(p + "TabardHem", (0.36, 0.05, 0.04), (0, -0.28, 0.44), rot=rad(-6, 0, 0), bevel=0.01, m=m["brass"])])
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        parts += arm(p, side, m, w=0.15, sleeve=m["iron"], sleeve_len="short", cuff=m["iron"], glove=m["iron_dark"], hand=0.05, out=0.03,
                     nail=m["iron_dark"], seed=91)
        parts += leg(p, side, m, w=0.17, pants=m["iron"], pants_len="long", hem=m["iron_dark"], foot="boot", shoe=m["iron_dark"], sole=m["iron_dark"],
                     knee_m=m["iron_dark"], boot_h=0.24, tear=0)
        parts += bz.bind(f"Shin.{s}", [sphere(f"{p}Poleyn{s}", 0.1, (side * 0.16, -0.08, 0.46), scale=(1.0, 0.7, 1.0), m=m["iron"], segs=12, rings=7)])
        # A bone forearm shows through a broken vambrace.
        parts += bz.bind(f"ForeArm.{s}", [cyl(f"{p}Ulna{s}", 0.028, 0.22, (side * 0.43, 0.06, 0.82), segs=8, bevel=0.0, m=m["bone"])])
    return parts


def knight_accessories(m):
    p = "KS_"
    w = 0.56
    y = -0.64
    zc = 0.95
    hw, hh = 0.44, 0.64
    # The tower shield: iron rim, a face of lashed long bones, a skull boss,
    # and a ghost-flame lantern hanging off its top (the drum telegraph glows).
    shield = [box(p + "Back", (hw * 2, 0.05, hh * 2), (0.05, y + 0.03, zc), bevel=0.03, m=m["iron_dark"])]
    for i in range(7):
        x = 0.05 - hw + 0.08 + i * (hw * 2 - 0.16) / 6
        shield.append(cyl(f"{p}Bone{i}", 0.055, hh * 2 - 0.1, (x, y - 0.03, zc), segs=8, bevel=0.0, m=m["bone"] if i % 2 else m["bone_dark"]))
        for s in (1, -1):
            shield.append(sphere(f"{p}Knob{i}{s}", 0.07, (x, y - 0.03, zc + s * (hh - 0.07)), scale=(1.1, 0.8, 0.8), m=m["bone"], segs=8, rings=5))
    for i, z in enumerate((zc + 0.34, zc - 0.34)):
        shield.append(box(f"{p}Lash{i}", (hw * 2 + 0.02, 0.07, 0.07), (0.05, y - 0.07, z), bevel=0.01, m=m["iron"]))
    shield += [
        sphere(p + "Boss", 0.15, (0.05, y - 0.13, zc + 0.02), scale=(1.0, 0.7, 1.05), m=m["bone"], segs=14, rings=8),
        sphere(p + "BossEyeL", 0.035, (0.0, y - 0.22, zc + 0.05), m=m["ghost"], segs=8, rings=5),
        sphere(p + "BossEyeR", 0.035, (0.1, y - 0.22, zc + 0.05), m=m["ghost"], segs=8, rings=5),
        box(p + "BossJaw", (0.14, 0.05, 0.05), (0.05, y - 0.2, zc - 0.08), bevel=0.015, m=m["bone_dark"]),
        box(p + "Handle", (0.1, 0.18, 0.1), (0.2, y + 0.12, zc), bevel=0.02, m=m["leather"]),
    ]
    rims = ((hw * 2 + 0.06, 0.06, 0.05, zc - hh), (hw * 2 + 0.06, 0.06, 0.05, zc + hh), (0.06, hh * 2, 0.05 - hw, zc), (0.06, hh * 2, 0.05 + hw, zc))
    for i, (sx, sz, lx, lz) in enumerate(rims):
        shield.append(box(f"{p}Rim{i}", (sx, 0.1, sz), (lx, y, lz), bevel=0.015, m=m["iron"]))
    shield += [
        cyl(p + "LanternHook", 0.012, 0.14, (0.05 + hw - 0.06, y - 0.06, zc + hh + 0.07), segs=6, bevel=0.0, m=m["iron"]),
        cyl(p + "Lantern", 0.06, 0.12, (0.05 + hw - 0.06, y - 0.1, zc + hh - 0.06), segs=8, bevel=0.01, m=m["ghost"]),
        cyl(p + "LanternCap", 0.07, 0.03, (0.05 + hw - 0.06, y - 0.1, zc + hh + 0.01), segs=8, bevel=0.0, m=m["iron_dark"]),
    ]
    sk = skull(w)
    fy = face_y(w, 1.62)
    helm = [
        sk.shell(p + "Helm", m["iron"], 1.96, 1.42, off=0.05, gap=96, segs=28, steps=6, lip=0.035),
        cap_crown(p + "HelmTop", w, m["iron"], rim=1.835, top=2.06, off=0.05, segs=28),
        box(p + "Brow", (w * 0.9, 0.06, 0.06), (0, fy - 0.03, 1.74), bevel=0.02, m=m["iron_dark"]),
        box(p + "Nasal", (0.05, 0.05, 0.24), (0, fy - 0.04, 1.6), bevel=0.012, m=m["iron_dark"]),
        box(p + "CrestBase", (0.06, 0.5, 0.06), (0, HEAD_Y + 0.02, 2.07), bevel=0.015, m=m["brass"]),
    ]
    for i in range(6):
        a = math.radians(-60 + i * 24)
        helm.append(cyl(f"{p}Crest{i}", 0.026, 0.22 - abs(i - 2.5) * 0.02, (0, HEAD_Y + math.sin(a) * 0.2, 2.1 + math.cos(a) * 0.08),
                        rot=(a, 0, 0), segs=6, bevel=0.0, m=m["bone"], radius_top=0.006))
    sword = [
        box(p + "Blade", (0.08, 0.025, 0.95), (-0.5, -0.24, 0.2), rot=rad(-62, 0, 0), bevel=0.008, m=m["iron"]),
        box(p + "Edge", (0.1, 0.012, 0.9), (-0.5, -0.25, 0.19), rot=rad(-62, 0, 0), bevel=0.004, m=m["bone"]),
        box(p + "Guard", (0.3, 0.05, 0.05), (-0.48, -0.0, 0.58), rot=rad(-62, 0, 0), bevel=0.012, m=m["brass"]),
        cyl(p + "Grip", 0.028, 0.16, (-0.47, 0.05, 0.64), rot=rad(28, 0, 0), segs=8, bevel=0.0, m=m["leather"]),
        sphere(p + "Pommel", 0.04, (-0.46, 0.1, 0.7), m=m["brass"], segs=8, rings=5),
    ]
    for i in range(3):
        sword.append(box(f"{p}Notch{i}", (0.03, 0.03, 0.04), (-0.455, -0.32 - i * 0.12, 0.13 - i * 0.07), rot=rad(-62, 0, 0), bevel=0.0, m=m["dark"]))
    acc = {
        "Acc_Knight_Shield": bz.bind("Spine", shield),
        "Acc_Knight_Helm": bz.bind("Head", helm),
        "Acc_Knight_Sword": bz.bind("ForeArm.R", sword),
    }
    acc.update(faces("Knight", m, w, ("Clench", "Snarl"), tongue=m["dark"], lid=m["skin_dark"], brow=m["skin_dark"]))
    return acc


# ---------------------------------------------------------------------------
# The Ossuary Lord (the alpha)
# ---------------------------------------------------------------------------

def ossuary(m):
    p = "O_"
    w = 0.64
    parts = head(p, m, w, ears=False, nose=False, marks=False)
    fy = face_y(w, 1.5)
    parts += bz.bind("Head", [sphere(p + "NoseHole", 0.05, (0, fy + 0.012, 1.52), scale=(0.8, 0.5, 1.2), m=m["dark"], segs=8, rings=5)])
    tor, body = torso(p, m["shirt"], w=1.0, d=0.66, z0=0.84, z1=1.48, waist=0.9, belly=0.08, hunch=0.14, chest=1.04, n=2.8)
    parts += tor
    parts += neck(p, m["skin"], 0.36, z1=1.48)
    t = tor[0]
    chest = []
    # The shroud is open down the front over a caged ribcage bound with iron.
    chest.append(patch(p + "Chest", t, (0, body.front(0, 1.2), 1.2), (0.42, 0.04, 0.42), m["cloth_dark"], bevel=0.02))
    for side in (1, -1):
        for i in range(4):
            z = 1.04 + i * 0.09
            chest.append(tube(f"{p}Rib{side}{i}", [(side * x, body.front(side * x, z) - 0.035, z - 0.02 * x / 0.2) for x in (0.02, 0.1, 0.19)],
                              0.022, m=m["bone"], segs=6))
    chest.append(box(p + "Sternum", (0.06, 0.05, 0.36), (0, body.front(0, 1.18) - 0.05, 1.18), bevel=0.02, m=m["bone"]))
    for i, z in enumerate((1.08, 1.3)):
        chest.append(box(f"{p}Band{i}", (0.46, 0.04, 0.04), (0, body.front(0, z) - 0.07, z), bevel=0.01, m=m["iron"]))
    # A glowing heart-gem in the cage: the weak spot the dazed glow points at.
    chest.append(sphere(p + "Heart", 0.08, (0, body.front(0, 1.18) - 0.0, 1.18), scale=(1.0, 0.8, 1.15), m=m["gem"], segs=12, rings=8))
    parts += bz.bind("Spine", chest)
    parts += hips(p, m["shirt"], w=0.92, d=0.62, z0=0.7, belt=m["iron"], buckle=m["bone"])
    # The shroud falls to the ankles as a ragged robe.
    parts += bz.bind("Hips", [band(p + "Robe", (0, 0.0, 0.84), (0, 0.0, 0.12), 0.5, 0.36, m["shirt"], n=2.6, thick=0.03, flare=0.12, segs=24,
                                   b_bot=0.42, a_bot=0.6)])
    for side in (1, -1):
        parts += arm(p, side, m, w=0.28, sleeve=m["shirt"], sleeve_len="short", hand=0.1, out=0.14, curl=0.8, nail=m["bone"], seed=97)
        parts += leg(p, side, m, w=0.28, pants=m["cloth_dark"], pants_len="long", foot="bare", tear=0)
    return parts


def ossuary_accessories(m):
    p = "OA_"
    w = 0.64
    rng = random.Random(23)
    mantle = []
    # A ring of skulls round the shoulders with long bones between them.
    for i in range(11):
        a = math.radians(-150 + i * 30)
        x, y = math.sin(a) * 0.52, math.cos(a) * 0.4
        z = 1.42 + 0.04 * math.cos(a)
        mantle.append(sphere(f"{p}Skull{i}", 0.11, (x, y, z), scale=(1.0, 1.0, 1.05), m=m["bone"], segs=12, rings=8))
        out = (math.sin(a), math.cos(a))
        for s in (1, -1):
            mantle.append(sphere(f"{p}Eye{i}{s}", 0.028, (x + out[0] * 0.09 + s * out[1] * 0.04, y + out[1] * 0.09 - s * out[0] * 0.04, z + 0.02),
                                 m=m["dark"], segs=6, rings=4))
        if i < 10:
            b = math.radians(-135 + i * 30)
            mantle.append(cyl(f"{p}Long{i}", 0.035, 0.3, (math.sin(b) * 0.56, math.cos(b) * 0.43, 1.36), rot=(0.4 * math.cos(b), -0.4 * math.sin(b), 0),
                              segs=6, bevel=0.0, m=m["bone_dark"]))
    for i in range(4):
        mantle.append(sphere(f"{p}Grave{i}", rng.uniform(0.05, 0.07), (rng.uniform(-0.3, 0.3), 0.34, rng.uniform(1.2, 1.4)), m=m["bone_dark"], segs=8,
                             rings=5))
    sk = skull(w)
    crown = [band(p + "Circlet", (0, HEAD_Y, 1.84), (0, HEAD_Y, 1.77), *sk.section(1.8)[:2], m["iron"], n=2.7, thick=0.03, segs=26)]
    # Curling bone horns: tubes that sweep up, out and back.
    for side in (1, -1):
        pts = [(side * 0.24, HEAD_Y, 1.82), (side * 0.42, HEAD_Y + 0.02, 2.0), (side * 0.52, HEAD_Y + 0.12, 2.24), (side * 0.46, HEAD_Y + 0.26, 2.4)]
        crown.append(tube(f"{p}Horn{side}", pts, 0.07, m=m["bone"], segs=10, radius_end=0.012))
        crown.append(cyl(f"{p}Prong{side}", 0.03, 0.18, (side * 0.12, HEAD_Y - 0.12, 1.92), rot=rad(-12, side * 10, 0), segs=6, bevel=0.0, m=m["bone"],
                         radius_top=0.005))
    crown.append(sphere(p + "Gem", 0.06, (0, face_y(w, 1.82) - 0.03, 1.82), scale=(0.9, 0.6, 1.2), m=m["gem"], segs=10, rings=6))
    sceptre = [cyl(p + "Shaft", 0.04, 1.6, (-0.62, -0.32, 0.4), rot=rad(90, 0, 0), segs=8, bevel=0.0, m=m["iron_dark"])]
    for i in range(9):
        sceptre.append(sphere(f"{p}Vert{i}", 0.065, (-0.62, -0.32 - 0.65 + i * 0.12, 0.4), scale=(1.0, 0.6, 1.0), m=m["bone"], segs=8, rings=5))
    sceptre += [
        sphere(p + "Top", 0.16, (-0.62, -1.2, 0.42), m=m["bone"], segs=14, rings=9),
        sphere(p + "TopEyeL", 0.04, (-0.57, -1.34, 0.46), m=m["gem"], segs=8, rings=5),
        sphere(p + "TopEyeR", 0.04, (-0.67, -1.34, 0.46), m=m["gem"], segs=8, rings=5),
        torus(p + "TopRing", 0.2, 0.025, (-0.62, -1.2, 0.42), rot=rad(90, 0, 0), m=m["iron"], major_segs=18, minor_segs=4),
    ]
    acc = {
        "Acc_Ossuary_Mantle": bz.bind("Spine", mantle),
        "Acc_Ossuary_Crown": bz.bind("Head", crown),
        "Acc_Ossuary_Sceptre": bz.bind("ForeArm.R", sceptre),
    }
    acc.update(faces("Ossuary", m, w, ("Clench", "Snarl"), tongue=m["dark"]))
    return acc


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def knight_stomp():
    """Bone Knight: a slow, deliberate stride behind the shield."""
    return za.riot_stomp()


def under_clips(rig):
    """under_zombies.glb: the Knight (shielded idle, stomp, rush, sword chop,
    Drum, Recover), the Creeper (style "Crawler"), the Lord (style "Heavy")."""
    def knight_idle_arms(ph):
        _, s = za._cs(ph)
        return {**SHIELD_ARM, "UpperArm.L": (-58 + 2 * s, 0, -38), "UpperArm.R": (-20 + 3 * s, 16, 0), "ForeArm.R": (-40, 0, 0)}
    return [za.idle(rig, heavy=True, arms_fn=knight_idle_arms), za.gait(rig, "Walk", knight_stomp()), za.gait(rig, "Run", za.riot_charge()),
            za.attack_riot(rig), cop_drum(rig), cop_recover(rig),
            *crawler_clips(rig),
            za.idle(rig, "Idle_Heavy", heavy=True), za.gait(rig, "Walk_Heavy", za.stomp()), za.gait(rig, "Run_Heavy", za.charge()),
            za.attack_heavy(rig), za.throw(rig), za.roar(rig),
            za.stagger(rig, heavy=True), za.stagger(rig, "Stagger_Heavy", heavy=True), za.hit_head(rig), *za.deaths(rig),
            za.emerge(rig, heavy=True), za.emerge(rig, "Emerge_Heavy", heavy=True)]


def build():
    scene = reset_scene()
    scene.render.fps = bz.FPS
    m = materials()
    armature = bz.build_armature()
    meshes = [
        bz.skin("Outfit_Creeper", creeper(m), armature),
        bz.skin("Outfit_Knight", knight(m), armature),
        bz.skin("Outfit_Ossuary", ossuary(m), armature),
    ]
    accessories = {}
    accessories.update(creeper_accessories(m))
    accessories.update(knight_accessories(m))
    accessories.update(ossuary_accessories(m))
    for name, parts in accessories.items():
        meshes.append(bz.skin(name, parts, armature))
    zombie_anim.bake(armature, under_clips, "under_zombies")
    bz.save_zombie("under_zombies", [armature] + meshes)


if __name__ == "__main__":
    build()
