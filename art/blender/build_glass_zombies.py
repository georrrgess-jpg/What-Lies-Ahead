"""Glasshouse zombies (World 16, Night Conservatory): the shared rig
(build_zombie.py), three outfits.

    Outfit_Thorn    Thorn Shambler: a gaunt head gardener grown through with briars;
                    a tintable smock ("Shirt") under a leather apron, briar coils
                    round the chest and limbs, magenta thorns bristling from the
                    shoulders, back and forearms (the spiky outline reads at 20 m);
                    a ragged straw hat (Acc_Thorn_Hat), a rose (Acc_Thorn_Rose),
                    garden shears (Acc_Thorn_Shears)
    Outfit_Bloat    Spore Bloat: a swollen visitor eaten by fungus; a huge round
                    belly of mottled tintable skin ("Shirt") studded with glowing
                    spore sacs, mushroom shelves on the shoulders and back, stubby
                    legs; a cluster of caps on the head (Acc_Bloat_Caps) and a
                    burst-open satchel (Acc_Bloat_Satchel)
    Outfit_Queen    The Venus Queen (the alpha): a towering plant matriarch in a
                    leaf gown ("Shirt") whose hem is a skirt of roots, a collar of
                    pink petals, thorny vine arms with claw hands; a giant flytrap
                    maw framing the head (Acc_Queen_Maw) and four lashing vines off
                    the back, each ending in a small trap (Acc_Queen_Vines)

Faces: Face_<Outfit>_<Preset> from zombie_kit.

Clips (glass_clips below): the shared set; the Shambler's lurch ("Walk") and
sprint; the Bloat's waddle ("Walk_Bloat", "Idle_Bloat") and Crouch (it swells
before it bursts); the Queen's heavy set (stomp, slam, Roar, Throw, Run charge).

    python art/blender/build_glass_zombies.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from jungle_common import *  # noqa: F401,F403
import jungle_common as jc  # noqa: E402
import build_zombie as bz  # noqa: E402
import zombie_anim as za  # noqa: E402
from zombie_kit import (HEAD_Y, SPARK_EYE, arm, band, base_materials, blob, cap_crown, face_y, faces, hair, head, head_band,  # noqa: E402
                        hips, leg, neck, patch, torso)


def materials():
    m = base_materials("glass", skin="#9cc77a", skin_dark="#5f8a50", dark="#1e2422", white="#f2efe6", eye=(SPARK_EYE, 2.6))
    m.update(
        shirt=mat("Shirt", "#6f8a7a", rough=0.7),
        apron=mat("GlassZApron", "#5a3c28", rough=0.7),
        trouser=mat("GlassZTrouser", "#3a3a40", rough=0.75),
        boot=mat("GlassZBoot", "#2e221a", rough=0.6),
        straw=mat("GlassZStraw", "#d6b46a", rough=0.85),
        briar=mat("GlassZBriar", "#3b2a2e", rough=0.8),
        thorn=mat("GlassZThorn", "#d23a78", rough=0.45, emit=0.5),
        rose=mat("GlassZRose", "#c0204a", rough=0.5),
        steel=mat("GlassZSteel", "#a8b0b4", rough=0.3, metal=0.7),
        cap=mat("GlassZCap", "#b07a9a", rough=0.6),
        cap_dark=mat("GlassZCapDark", "#6a3a5a", rough=0.7),
        gill=mat("GlassZGill", "#e8d8c8", rough=0.8),
        spore=mat("GlassZSpore", "#c6ff6a", rough=0.4, emit=2.2),
        satchel=mat("GlassZSatchel", "#7a5a3a", rough=0.7),
        leaf=mat("GlassZLeaf", "#2f7a3e", rough=0.7),
        leaf_light=mat("GlassZLeafLight", "#5cae48", rough=0.7),
        root=mat("GlassZRoot", "#5a4030", rough=0.85),
        petal=mat("GlassZPetal", "#ff5a9a", rough=0.5),
        maw=mat("GlassZMaw", "#ff3a6a", rough=0.4, emit=1.4),
        trap=mat("GlassZTrap", "#7ab03a", rough=0.6),
        tooth=mat("GlassZTooth", "#efe8c0", rough=0.4),
    )
    return m


def coil(name, centre, radius, z0, z1, turns, m, thick=0.035, phase=0.0):
    """A briar or vine coiled round a limb or the chest."""
    pts = []
    n = int(turns * 12) + 1
    for i in range(n):
        t = i / (n - 1)
        a = phase + t * turns * math.tau
        pts.append((centre[0] + math.cos(a) * radius[0], centre[1] + math.sin(a) * radius[1], z0 + (z1 - z0) * t))
    return jc.tube(name, pts, thick, m=m, segs=6)


def thorns(prefix, centre, radii, count, m, seed, length=0.2, keep=None, out_bias=(0, 0, 0)):
    """Cone thorns pointing outward from an ellipsoid (shoulders, back, limbs)."""
    rng = random.Random(seed)
    out = []
    tries = 0
    while len(out) < count and tries < count * 10:
        tries += 1
        a = rng.uniform(0, math.tau)
        z = rng.uniform(-0.6, 1.0)
        r = math.sqrt(max(0.0, 1 - z * z))
        d = (math.cos(a) * r + out_bias[0], math.sin(a) * r + out_bias[1], z + out_bias[2])
        pos = (centre[0] + math.cos(a) * r * radii[0], centre[1] + math.sin(a) * r * radii[1], centre[2] + z * radii[2])
        if keep and not keep(*pos):
            continue
        ln = length * rng.uniform(0.7, 1.3)
        tip = (pos[0] + d[0] * ln, pos[1] + d[1] * ln, pos[2] + d[2] * ln)
        out.append(jc.tube(f"{prefix}{len(out):02d}", [pos, tip], 0.035 * ln / 0.2 + 0.01, m=m, segs=5, radius_end=0.002))
    return out


# ---------------------------------------------------------------------------
# Thorn Shambler
# ---------------------------------------------------------------------------

def thorn_shambler(m):
    p = "T_"
    w = 0.56
    parts = head(p, m, w)
    parts += hair(p, w, m["briar"], "fringe", 71)
    tor, body = torso(p, m["shirt"], w=0.6, d=0.4, z0=0.86, hunch=0.09, n=3.0, hem=m["shirt"], hem_tear=4, seed=73)
    parts += tor
    parts += neck(p, m["skin"], 0.22)
    t = tor[0]
    spine = [
        body.shell(p + "Apron", m["apron"], 1.28, 0.8, off=0.02, gap=200, gap_at=180, segs=24, steps=4, lip=0.015),
        coil(p + "ChestBriar", (0, 0.02), (0.36, 0.25), 0.95, 1.42, 1.6, m["briar"], thick=0.03),
        patch(p + "Pocket", t, (0.12, body.front(0.12, 1.0), 1.0), (0.16, 0.03, 0.14), m["apron"], bevel=0.015),
    ]
    spine += thorns(p + "BackThorn", (0, 0.16, 1.2), (0.32, 0.18, 0.24), 16, m["thorn"], 5, length=0.24, keep=lambda x, y, z: y > 0.06,
                    out_bias=(0, 0.6, 0.3))
    spine += thorns(p + "ShoulderThorn", (0, 0.0, 1.4), (0.42, 0.2, 0.06), 12, m["thorn"], 9, length=0.26, out_bias=(0, 0, 0.9))
    parts += bz.bind("Spine", spine)
    parts += hips(p, m["trouser"], w=0.54, d=0.4, belt=m["apron"])
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        parts += arm(p, side, m, w=0.14, sleeve=m["shirt"], sleeve_len="short", sleeve_tear=3, hand=0.06, curl=0.8, seed=75, nail=m["briar"])
        parts += leg(p, side, m, w=0.16, pants=m["trouser"], pants_len="long", foot="boot", shoe=m["boot"], sole=m["dark"], tear=2, boot_h=0.34)
        parts += bz.bind(f"ForeArm.{s}", [coil(f"{p}ForeBriar{s}", (side * 0.42, 0.0), (0.09, 0.09), 0.66, 0.96, 2.0, m["briar"], thick=0.022)]
                         + thorns(f"{p}ForeThorn{s}", (side * 0.43, 0.0, 0.8), (0.1, 0.1, 0.15), 6, m["thorn"], 11 + side, length=0.16))
        parts += bz.bind(f"UpperArm.{s}", thorns(f"{p}ArmThorn{s}", (side * 0.4, 0.0, 1.12), (0.1, 0.1, 0.12), 4, m["thorn"], 21 + side, length=0.15))
        parts += bz.bind(f"Shin.{s}", [coil(f"{p}ShinBriar{s}", (side * 0.16, 0.0), (0.11, 0.11), 0.3, 0.55, 1.5, m["briar"], thick=0.025)])
    return parts


def thorn_accessories(m):
    p = "TA_"
    w = 0.56
    rng = random.Random(4)
    hat = [cyl(p + "Brim", 0.46, 0.04, (0, HEAD_Y, 1.86), segs=24, bevel=0.01, m=m["straw"]),
           cyl(p + "Crown", 0.25, 0.2, (0, HEAD_Y, 1.97), segs=20, bevel=0.03, m=m["straw"], radius_top=0.22),
           cyl(p + "Band", 0.255, 0.05, (0, HEAD_Y, 1.9), segs=20, bevel=0.0, m=m["briar"])]
    for k in range(6):
        a = rng.uniform(0, math.tau)
        hat.append(box(f"{p}Fray{k}", (0.12, 0.04, 0.02), (math.cos(a) * 0.47, HEAD_Y + math.sin(a) * 0.47, 1.85), rot=(0, 0, a), bevel=0.0,
                       m=m["straw"]))
    hat += thorns(p + "HatThorn", (0, HEAD_Y, 2.0), (0.24, 0.24, 0.08), 5, m["thorn"], 31, length=0.14, out_bias=(0, 0, 0.5))
    rose = [sphere(p + "RoseHead", 0.1, (0.26, HEAD_Y - 0.05, 1.9), scale=(1, 1, 0.8), m=m["rose"], segs=10, rings=6),
            torus(p + "RosePetals", 0.09, 0.035, (0.26, HEAD_Y - 0.05, 1.87), m=m["rose"], major_segs=12, minor_segs=4),
            jc.leaf(p + "RoseLeaf", 0.14, 0.08, (0.3, HEAD_Y - 0.02, 1.84), 0.4, droop=0.4, m=m["leaf"], segs=3)]
    shears = [box(p + "BladeA", (0.04, 0.42, 0.012), (-0.45, -0.32, 0.6), rot=(0, 0, 0.12), bevel=0.004, m=m["steel"]),
              box(p + "BladeB", (0.04, 0.42, 0.012), (-0.45, -0.32, 0.585), rot=(0, 0, -0.12), bevel=0.004, m=m["steel"]),
              cyl(p + "Pivot", 0.025, 0.04, (-0.45, -0.1, 0.59), segs=8, bevel=0.0, m=m["steel"]),
              cyl(p + "Grip", 0.03, 0.22, (-0.45, 0.04, 0.6), rot=rad(90, 0, 0), segs=8, bevel=0.01, m=m["apron"])]
    acc = {
        "Acc_Thorn_Hat": bz.bind("Head", hat),
        "Acc_Thorn_Rose": bz.bind("Head", rose),
        "Acc_Thorn_Shears": bz.bind("ForeArm.R", shears),
    }
    acc.update(faces("Thorn", m, w, ("Snarl", "Gape")))
    return acc


# ---------------------------------------------------------------------------
# Spore Bloat
# ---------------------------------------------------------------------------

def bloat(m):
    p = "B_"
    w = 0.6
    parts = head(p, m, w)
    tor, body = torso(p, m["shirt"], w=1.15, d=0.95, z0=0.72, z1=1.46, waist=0.82, belly=0.38, hunch=0.06, chest=1.05, n=2.4)
    parts += tor
    parts += neck(p, m["shirt"], 0.36, z1=1.48)
    rng = random.Random(17)
    sacs = []
    for k in range(14):
        a = rng.uniform(-math.pi, math.pi)
        z = rng.uniform(0.85, 1.38)
        r = rng.uniform(0.07, 0.12)
        x, y = math.sin(a) * 0.58, -math.cos(a) * 0.5
        sacs.append(sphere(f"{p}Sac{k}", r, (x, y, z), m=m["spore"], segs=10, rings=6))
    shelves = []
    for k, (x, y, z, r) in enumerate(((0.45, 0.25, 1.45, 0.2), (-0.4, 0.3, 1.38, 0.17), (0.2, 0.45, 1.15, 0.16), (-0.25, 0.48, 1.0, 0.14),
                                      (0.5, 0.2, 1.05, 0.13))):
        shelves += [sphere(f"{p}Shelf{k}", r, (x, y, z), scale=(1.0, 1.0, 0.35), m=m["cap"], segs=12, rings=6),
                    sphere(f"{p}ShelfGill{k}", r * 0.9, (x, y, z - r * 0.12), scale=(1.0, 1.0, 0.2), m=m["gill"], segs=12, rings=5)]
    parts += bz.bind("Spine", sacs + shelves)
    parts += hips(p, m["trouser"], w=0.86, d=0.7, z0=0.62, z1=0.86, belt=m["satchel"], buckle=m["steel"])
    for side in (1, -1):
        parts += arm(p, side, m, w=0.2, sleeve=m["shirt"], sleeve_len="none", hand=0.06, out=0.16, curl=0.7, seed=81)
        parts += leg(p, side, m, w=0.26, pants=m["trouser"], pants_len="shorts", foot="shoe", shoe=m["boot"], sole=m["dark"], tear=2, seed=83)
    return parts


def bloat_accessories(m):
    p = "BA_"
    w = 0.6
    caps = []
    for k, (x, y, z, r, h) in enumerate(((0.0, 0.05, 2.0, 0.24, 0.2), (0.22, -0.02, 1.9, 0.15, 0.14), (-0.2, 0.1, 1.95, 0.17, 0.16),
                                         (0.1, 0.22, 1.85, 0.12, 0.12))):
        caps += [cyl(f"{p}Stem{k}", r * 0.3, h, (x, HEAD_Y + y, z - h * 0.3), segs=8, bevel=0.0, m=m["gill"]),
                 sphere(f"{p}Cap{k}", r, (x, HEAD_Y + y, z + h * 0.25), scale=(1, 1, 0.55), m=m["cap"] if k % 2 == 0 else m["cap_dark"], segs=12, rings=6)]
        for d in range(4):
            a = d * math.tau / 4 + k
            caps.append(sphere(f"{p}Dot{k}{d}", r * 0.15, (x + math.cos(a) * r * 0.55, HEAD_Y + y + math.sin(a) * r * 0.55, z + h * 0.25 + r * 0.42),
                               m=m["spore"], segs=6, rings=4))
    satchel = [box(p + "Bag", (0.3, 0.12, 0.26), (0.5, -0.1, 0.78), bevel=0.04, m=m["satchel"]),
               sphere(p + "BagSpores", 0.1, (0.5, -0.12, 0.92), m=m["spore"], segs=8, rings=5)]
    acc = {"Acc_Bloat_Caps": bz.bind("Head", caps), "Acc_Bloat_Satchel": bz.bind("Hips", satchel)}
    acc.update(faces("Bloat", m, w, ("Gape", "Grin"), tongue=m["cap"]))
    return acc


# ---------------------------------------------------------------------------
# The Venus Queen
# ---------------------------------------------------------------------------

def queen(m):
    p = "Q_"
    w = 0.62
    parts = head(p, m, w)
    tor, body = torso(p, m["shirt"], w=0.86, d=0.56, z0=0.9, z1=1.48, waist=0.7, hunch=0.05, chest=1.06, n=2.8)
    parts += tor
    parts += neck(p, m["skin"], 0.3)
    collar = []
    for k in range(12):
        a = k * math.tau / 12
        collar.append(jc.leaf(f"{p}Petal{k:02d}", 0.34, 0.2, (math.cos(a) * 0.3, math.sin(a) * 0.22, 1.47), a, droop=-0.2, m=m["petal"], segs=4, curl=0.3))
    spine = collar + [coil(p + "Bodice", (0, 0.0), (0.44, 0.3), 0.95, 1.4, 2.0, m["root"], thick=0.03)]
    spine += thorns(p + "BackThorn", (0, 0.2, 1.25), (0.36, 0.2, 0.2), 10, m["thorn"], 41, length=0.22, keep=lambda x, y, z: y > 0.1,
                    out_bias=(0, 0.5, 0.3))
    parts += bz.bind("Spine", spine)
    # The gown's hem: a skirt of leaves over a mass of roots down to the floor.
    skirt = [blob(p + "Skirt", (0, 0, 0.12), (0, 0, 0.98), [(0, 0.62, 0.55), (0.5, 0.48, 0.42), (1, 0.36, 0.3)], m["shirt"], n=2.4, r0=0.05,
                  r1=0.03, segs=24, mid=5)]
    rng = random.Random(51)
    for k in range(16):
        a = k * math.tau / 16 + rng.uniform(-0.1, 0.1)
        skirt.append(jc.leaf(f"{p}SkirtLeaf{k:02d}", 0.5, 0.26, (math.cos(a) * 0.4, math.sin(a) * 0.34, 0.75), a, droop=0.9,
                             m=m["leaf"] if k % 2 else m["leaf_light"], segs=4, curl=0.2))
    for k in range(10):
        a = k * math.tau / 10 + 0.3
        r0, r1 = 0.5, 0.95 + rng.uniform(0, 0.2)
        skirt.append(jc.tube(f"{p}Root{k}", [(math.cos(a) * r0 * 0.9, math.sin(a) * r0 * 0.8, 0.3), (math.cos(a) * (r0 + 0.2), math.sin(a) * (r0 + 0.15), 0.1),
                                            (math.cos(a + 0.15) * r1, math.sin(a + 0.15) * r1 * 0.85, 0.02)], 0.06, m=m["root"], segs=6, radius_end=0.01))
    parts += bz.bind("Hips", skirt)
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        parts += arm(p, side, m, w=0.18, skin=m["trap"], sleeve=m["leaf"], sleeve_len="short", hand=0.12, out=0.06, curl=0.9, seed=53,
                     nail=m["thorn"])
        parts += leg(p, side, m, w=0.22, pants=m["root"], pants_len="long", foot="bare", skin=m["root"], tear=0)
        parts += bz.bind(f"ForeArm.{s}", [coil(f"{p}ForeVine{s}", (side * 0.42, 0.0), (0.12, 0.12), 0.64, 0.98, 2.2, m["root"], thick=0.025)]
                         + thorns(f"{p}ForeThorn{s}", (side * 0.43, 0.0, 0.82), (0.12, 0.12, 0.16), 6, m["thorn"], 61 + side, length=0.16))
    return parts


def trap_head(prefix, centre, size, yaw, m, open_deg=40.0):
    """A small flytrap head: two lobes with teeth, opened `open_deg` apart."""
    cx, cy, cz = centre
    out = []
    for s in (1, -1):
        tilt = math.radians(open_deg * 0.5) * s
        out.append(sphere(f"{prefix}Lobe{s}", size, (cx, cy, cz + s * size * 0.3), scale=(1.0, 1.15, 0.35), rot=(tilt, 0, yaw), m=m["trap"],
                          segs=12, rings=7))
        out.append(sphere(f"{prefix}Inner{s}", size * 0.9, (cx, cy, cz + s * size * 0.22), scale=(0.95, 1.08, 0.18), rot=(tilt, 0, yaw), m=m["maw"],
                          segs=12, rings=6))
    return out


def queen_accessories(m):
    p = "QA_"
    w = 0.62
    # The maw: two great lobes framing the head like a hood, teeth along the rims.
    fy = face_y(w, 1.62)
    maw = []
    for s in (1, -1):
        zc = 1.62 + s * 0.42
        maw += [sphere(f"{p}Lobe{s}", 0.62, (0, HEAD_Y - 0.02, zc), scale=(0.95, 0.9, 0.4), rot=(s * 0.35, 0, 0), m=m["trap"], segs=18, rings=10),
                sphere(f"{p}LobeIn{s}", 0.56, (0, HEAD_Y - 0.06, zc - s * 0.05), scale=(0.92, 0.86, 0.22), rot=(s * 0.35, 0, 0), m=m["maw"], segs=18, rings=8),
                torus(f"{p}Rim{s}", 0.56, 0.035, (0, HEAD_Y - 0.08, zc - s * 0.1), rot=(s * 0.35, 0, 0), m=m["petal"], major_segs=24, minor_segs=5)]
        for k in range(11):
            a = math.radians(-170 + k * 16)
            x = math.cos(a) * 0.56
            y = HEAD_Y - 0.08 + math.sin(a) * 0.5
            if y > HEAD_Y + 0.05:
                continue
            z = zc - s * 0.12
            maw.append(jc.tube(f"{p}Tooth{s}{k}", [(x, y, z), (x * 1.02, y - 0.04, z - s * 0.26)], 0.04, m=m["tooth"], segs=5, radius_end=0.003))
    vines = []
    for k, (a, lift) in enumerate(((0.6, 0.9), (-0.6, 0.9), (1.3, 0.5), (-1.3, 0.5))):
        base = (math.sin(a) * 0.2, 0.25, 1.3)
        pts = [base]
        for i in range(1, 9):
            t = i / 8
            pts.append((base[0] + math.sin(a) * 0.9 * t + 0.1 * math.sin(t * 7 + k), base[1] + 0.45 * t + 0.25 * math.sin(t * 4 + k),
                        base[2] + lift * t * 1.4 - 0.4 * t * t))
        vines.append(jc.tube(f"{p}Vine{k}", pts, 0.075, m=m["root"], segs=7, radius_end=0.04))
        vines += thorns(f"{p}VineThorn{k}", pts[4], (0.08, 0.08, 0.08), 3, m["thorn"], 70 + k, length=0.12)
        vines += trap_head(f"{p}Trap{k}", pts[-1], 0.2, a, m)
    acc = {"Acc_Queen_Maw": bz.bind("Head", maw), "Acc_Queen_Vines": bz.bind("Spine", vines)}
    acc.update(faces("Queen", m, w, ("Snarl", "Gape"), tongue=m["petal"]))
    return acc


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def glass_clips(rig):
    """glass_zombies.glb: Shambler (Walk lurch, Run), Bloat (style "Bloat": waddle,
    idle, Crouch for the swell), Queen (style "Heavy": stomp, charge, slam, Roar, Throw)."""
    return [za.idle(rig), za.gait(rig, "Walk", za.trudge()), za.gait(rig, "Run", za.flail_sprint()), za.attack(rig),
            za.idle(rig, "Idle_Bloat", heavy=True), za.gait(rig, "Walk_Bloat", za.waddle()), za.crouch(rig),
            za.idle(rig, "Idle_Heavy", heavy=True), za.gait(rig, "Walk_Heavy", za.stomp()), za.gait(rig, "Run_Heavy", za.charge()),
            za.attack_heavy(rig), za.roar(rig), za.throw(rig), *za._common(rig, heavy=True)]


def build():
    scene = reset_scene()
    scene.render.fps = bz.FPS
    m = materials()
    armature = bz.build_armature()
    meshes = [
        bz.skin("Outfit_Thorn", thorn_shambler(m), armature),
        bz.skin("Outfit_Bloat", bloat(m), armature),
        bz.skin("Outfit_Queen", queen(m), armature),
    ]
    accessories = {}
    accessories.update(thorn_accessories(m))
    accessories.update(bloat_accessories(m))
    accessories.update(queen_accessories(m))
    for name, parts in accessories.items():
        meshes.append(bz.skin(name, parts, armature))
    za.bake(armature, glass_clips, "glass_zombies")
    bz.save_zombie("glass_zombies", [armature] + meshes)


if __name__ == "__main__":
    build()
