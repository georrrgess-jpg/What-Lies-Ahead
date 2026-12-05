"""The Undercroft props (World 16, Bone Catacombs): one kit, art/models/under_kit.glb,
whose top-level objects are the separate props (the level generator picks them
by name), the loadout station and the exit portal's arch. Origins at the centre
of the base, fronts facing -Y (Godot +Z).

    Skull         one skull (0.3 m)
    OssuaryWall   ossuary wall module, 3.0 m along X, 3.4 m tall, 0.5 m deep:
                  stone frames round four rows of stacked skulls and long bones
    BonePile      a heap of skulls and long bones (1.6 x 1.2 m, 0.8 m tall)
    Candles       a cluster of church candles on a stone block (0.6 m), glowing
    Candelabrum   a tall iron candle stand (2.3 m) with seven lit candles
    ShroomGiant   a giant glowing mushroom (4.2 m): pale stalk, teal cap
    ShroomTall    a slimmer violet one (2.8 m)
    ShroomCluster small glowing mushrooms round a rock (0.7 m)
    Sarcophagus   a stone sarcophagus with a carved lid (2.3 x 1.1 m, 1.1 m tall)
    Pillar        a crypt column, 8.0 m, with a base and a capital
    Rubble        a heap of fallen masonry (2.4 x 1.8 m, 1.2 m tall)
    Balustrade    stone railing module, 2.0 m along X, 1.1 m tall
    Lantern       an iron cage lantern with a warm glow (0.5 m), hung by its top
    Stalactite    a dripping rock spike hanging from the vault (2.0 m)
    Boat          a flat funeral punt for the canal (4.0 x 1.4 m)

under_station.glb: "BONES & BRASS", a reliquary shrine-kiosk (3.6 m wide) with a
candle-lit counter and an iron grille (Shutter) that swings up when it opens.
under_portal_arch.glb: the exit, a crypt doorway of fitted stone with skulls in
its keystones and glowing mushrooms climbing it.

    python art/blender/build_under_props.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fright_common import save_glb  # noqa: E402
from wla_common import *  # noqa: F401,F403
import build_world_portals as wp  # noqa: E402

UNDER = {
    "Stone": "#8a8494",
    "StoneDark": "#4c4756",
    "StoneLight": "#b3adb8",
    "Bone": "#e6dcc0",
    "BoneDark": "#b0a17e",
    "Socket": "#1a1420",
    "Iron": "#3a3640",
    "Wax": "#f2e8cf",
    "Stalk": "#e8e2d4",
    "Rock": "#5a5262",
    "Wood": "#5a3e2c",
    "Moss": "#4f6a4a",
    "Cloth": "#5a2a3a",
}


def umat(name, rough=0.8, metal=0.0, emit=0.0):
    return mat("Under" + name, UNDER[name], rough=rough, metal=metal, emit=emit)


def uglow(name, color, strength=3.0):
    return mat("Under" + name, color, rough=0.35, emit=strength)


def flame():
    return uglow("Flame", "#ffc46a", 4.5)


def cap_teal():
    return uglow("CapTeal", "#3fd8b4", 1.3)


def cap_violet():
    return uglow("CapViolet", "#a868f0", 1.3)


def gills():
    return uglow("Gills", "#bff5e6", 0.9)


def skull_parts(p, loc, r=0.15, yaw=0.0, m=None):
    """A skull: cranium, cheeks, jaw and dark sockets, looking along -Y rotated by yaw."""
    bone = m or umat("Bone", rough=0.6)
    sock = umat("Socket", rough=0.9)
    x, y, z = loc
    c, s = math.cos(yaw), math.sin(yaw)

    def at(dx, dy, dz):
        return (x + dx * c - dy * s, y + dx * s + dy * c, z + dz)
    parts = [sphere(p + "Cran", r, at(0, 0.02 * r / 0.15, r * 0.15), scale=(0.92, 1.05, 0.95), m=bone, segs=12, rings=8),
             box(p + "Jaw", (r * 1.1, r * 0.8, r * 0.5), at(0, -r * 0.45, -r * 0.6), rot=(0, 0, yaw), bevel=r * 0.2, m=bone)]
    for k in (1, -1):
        parts.append(sphere(f"{p}Eye{k}", r * 0.28, at(k * r * 0.36, -r * 0.82, r * 0.05), scale=(1.0, 0.55, 1.1), m=sock, segs=8, rings=5))
    parts.append(sphere(p + "Nose", r * 0.12, at(0, -r * 0.92, -r * 0.25), scale=(0.8, 0.5, 1.2), m=sock, segs=6, rings=4))
    return parts


def long_bone(p, a, b, r=0.045, m=None):
    bone = m or umat("Bone", rough=0.6)
    return [tube(p + "Shaft", [a, b], r, m=bone, segs=6),
            sphere(p + "KnobA", r * 1.7, a, m=bone, segs=8, rings=5),
            sphere(p + "KnobB", r * 1.7, b, m=bone, segs=8, rings=5)]


def mushroom(p, base, height, cap_r, cap_m, lean=(0.0, 0.0), stalk_r=None):
    stalk = umat("Stalk", rough=0.7)
    x, y, z = base
    top = (x + lean[0], y + lean[1], z + height)
    mid = (x + lean[0] * 0.35, y + lean[1] * 0.35, z + height * 0.5)
    sr = stalk_r or cap_r * 0.22
    return [tube(p + "Stalk", [base, mid, top], sr, m=stalk, segs=10, radius_end=sr * 0.8),
            sphere(p + "Cap", cap_r, (top[0], top[1], top[2] + cap_r * 0.12), scale=(1.0, 1.0, 0.45), m=cap_m, segs=20, rings=10),
            cyl(p + "Gill", cap_r * 0.9, cap_r * 0.06, (top[0], top[1], top[2] + cap_r * 0.02), segs=20, bevel=0.0, m=gills())]


# ---------------------------------------------------------------------------
# Kit
# ---------------------------------------------------------------------------

def skull_single():
    return merge("Skull", skull_parts("S", (0, 0, 0.15)))


def ossuary_wall():
    stone, dark = umat("Stone", rough=0.9), umat("StoneDark", rough=0.95)
    bone, bone_d = umat("Bone", rough=0.6), umat("BoneDark", rough=0.7)
    rng = random.Random(31)
    p = [box("Back", (3.0, 0.2, 3.4), (0, 0.15, 1.7), bevel=0.02, m=dark)]
    # Frame: plinth, cornice, side posts and shelves.
    p += [box("Plinth", (3.0, 0.5, 0.35), (0, 0.0, 0.175), bevel=0.03, m=stone),
          box("Cornice", (3.0, 0.55, 0.28), (0, -0.02, 3.26), bevel=0.04, m=stone)]
    for k in (-1, 1):
        p.append(box(f"Post{k}", (0.22, 0.48, 3.0), (k * 1.39, 0.0, 1.7), bevel=0.03, m=stone))
    rows = (0.55, 1.25, 1.95, 2.6)
    for i, z in enumerate(rows):
        p.append(box(f"Shelf{i}", (2.6, 0.44, 0.08), (0, 0.0, z - 0.06), bevel=0.01, m=stone))
        if i % 2 == 0:
            # A row of skulls staring out.
            for j in range(7):
                x = -1.08 + j * 0.36 + rng.uniform(-0.02, 0.02)
                p += skull_parts(f"R{i}S{j}", (x, -0.05, z + 0.15), r=0.14, yaw=rng.uniform(-0.3, 0.3), m=bone if j % 3 else bone_d)
        else:
            # Long bones stacked end-on (knobs out) with a skull at each end.
            for j in range(4):
                for k in range(6):
                    xx = -0.95 + k * 0.38
                    zz = z + 0.06 + j * 0.11
                    p.append(cyl(f"R{i}B{j}{k}", 0.055, 0.42, (xx + (j % 2) * 0.19, -0.02, zz), rot=rad(90, 0, 0), segs=8, bevel=0.0,
                                 m=bone_d if (j + k) % 2 else bone))
    return merge("OssuaryWall", p)


def bone_pile():
    rng = random.Random(7)
    bone, bone_d = umat("Bone", rough=0.6), umat("BoneDark", rough=0.7)
    p = [sphere("Mound", 0.75, (0, 0, 0.0), scale=(1.0, 0.75, 0.55), m=bone_d, segs=16, rings=8)]
    for i in range(14):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.1, 0.7)
        x, y = math.cos(a) * r, math.sin(a) * r * 0.7
        z = 0.38 * (1.0 - (r / 0.8) ** 2) + 0.05
        b = rng.uniform(0, math.tau)
        p += long_bone(f"B{i}", (x - math.cos(b) * 0.25, y - math.sin(b) * 0.25, z), (x + math.cos(b) * 0.25, y + math.sin(b) * 0.25, z + 0.05),
                       r=0.04, m=bone if i % 2 else bone_d)
    for i in range(6):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.0, 0.5)
        x, y = math.cos(a) * r, math.sin(a) * r * 0.7
        p += skull_parts(f"S{i}", (x, y, 0.42 * (1.0 - (r / 0.8) ** 2) + 0.1), r=0.15, yaw=rng.uniform(-1.0, 1.0))
    return merge("BonePile", p)


def candles():
    wax, stone = umat("Wax", rough=0.5), umat("StoneDark", rough=0.9)
    p = [box("Block", (0.6, 0.5, 0.2), (0, 0, 0.1), bevel=0.04, m=stone)]
    rng = random.Random(3)
    for i in range(6):
        x, y = rng.uniform(-0.22, 0.22), rng.uniform(-0.16, 0.16)
        h = rng.uniform(0.12, 0.34)
        p += [cyl(f"C{i}", 0.045, h, (x, y, 0.2 + h / 2), segs=10, bevel=0.01, m=wax),
              sphere(f"F{i}", 0.03, (x, y, 0.2 + h + 0.04), scale=(1, 1, 1.8), m=flame(), segs=8, rings=5)]
        p.append(sphere(f"D{i}", 0.05, (x, y, 0.21), scale=(1.3, 1.3, 0.3), m=wax, segs=8, rings=4))
    return merge("Candles", p)


def candelabrum():
    iron, wax = umat("Iron", rough=0.45, metal=0.6), umat("Wax", rough=0.5)
    p = [cyl("Foot", 0.32, 0.08, (0, 0, 0.04), segs=12, bevel=0.02, m=iron),
         cyl("Stem", 0.045, 1.9, (0, 0, 1.0), segs=8, bevel=0.0, m=iron),
         torus("Ring", 0.55, 0.03, (0, 0, 1.9), m=iron, major_segs=24, minor_segs=5)]
    for k in range(7):
        a = math.tau * k / 7
        x, y = (math.cos(a) * 0.55, math.sin(a) * 0.55) if k else (0.0, 0.0)
        z = 1.95 if k else 2.0
        h = 0.22 if k else 0.3
        if k:
            p.append(cyl(f"Arm{k}", 0.02, 0.55, (x * 0.5, y * 0.5, 1.9), rot=(math.sin(a) * math.pi / 2, -math.cos(a) * math.pi / 2, 0), segs=6, bevel=0.0,
                         m=iron))
        p += [cyl(f"Cup{k}", 0.06, 0.05, (x, y, z - 0.02), segs=10, bevel=0.0, m=iron),
              cyl(f"C{k}", 0.04, h, (x, y, z + h / 2), segs=8, bevel=0.01, m=wax),
              sphere(f"F{k}", 0.03, (x, y, z + h + 0.04), scale=(1, 1, 1.8), m=flame(), segs=8, rings=5)]
    return merge("Candelabrum", p)


def shrooms():
    rock = umat("Rock", rough=0.95)
    giant = mushroom("G", (0, 0, 0), 3.6, 1.6, cap_teal(), lean=(0.15, -0.1), stalk_r=0.38)
    giant += mushroom("Gs", (0.55, -0.35, 0), 1.2, 0.5, cap_teal(), lean=(0.2, -0.15))
    giant.append(sphere("GRoot", 0.62, (0, 0, 0), scale=(1.0, 1.0, 0.35), m=umat("Stalk", rough=0.7), segs=14, rings=6))
    tall = mushroom("T", (0, 0, 0), 2.5, 0.85, cap_violet(), lean=(-0.2, 0.1), stalk_r=0.2)
    tall += mushroom("Ts", (-0.35, 0.25, 0), 0.9, 0.35, cap_violet(), lean=(-0.15, 0.1))
    cluster = [sphere("Rock", 0.35, (0, 0, 0.05), scale=(1.2, 1.0, 0.7), m=rock, segs=12, rings=7)]
    rng = random.Random(11)
    for i in range(6):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.25, 0.45)
        cluster += mushroom(f"C{i}", (math.cos(a) * r, math.sin(a) * r, 0.0), rng.uniform(0.18, 0.45), rng.uniform(0.09, 0.17),
                            cap_teal() if i % 2 else cap_violet(), lean=(math.cos(a) * 0.06, math.sin(a) * 0.06))
    return [merge("ShroomGiant", giant), merge("ShroomTall", tall), merge("ShroomCluster", cluster)]


def sarcophagus():
    stone, light, dark = umat("Stone", rough=0.85), umat("StoneLight", rough=0.8), umat("StoneDark", rough=0.9)
    p = [box("Base", (2.3, 1.1, 0.2), (0, 0, 0.1), bevel=0.03, m=dark),
         box("Body", (2.1, 0.95, 0.75), (0, 0, 0.55), bevel=0.04, m=stone),
         box("Lid", (2.25, 1.05, 0.16), (0, 0, 1.0), bevel=0.04, m=light),
         box("LidRidge", (1.9, 0.5, 0.1), (0, 0, 1.12), bevel=0.04, m=light)]
    # The carved figure on the lid: a head and folded hands.
    p += [sphere("Head", 0.18, (-0.7, 0, 1.2), scale=(1.0, 1.0, 0.6), m=light, segs=12, rings=7),
          box("Hands", (0.3, 0.25, 0.08), (0.0, 0, 1.2), bevel=0.04, m=light)]
    for k in (-1, 1):
        p.append(box(f"Panel{k}", (1.7, 0.03, 0.45), (0, k * 0.49, 0.55), bevel=0.01, m=dark))
    return merge("Sarcophagus", p)


def pillar():
    stone, dark = umat("Stone", rough=0.85), umat("StoneDark", rough=0.9)
    p = [box("Base", (1.3, 1.3, 0.5), (0, 0, 0.25), bevel=0.06, m=dark),
         cyl("Torus", 0.6, 0.2, (0, 0, 0.6), segs=16, bevel=0.06, m=stone),
         cyl("Shaft", 0.5, 6.6, (0, 0, 3.9), segs=16, bevel=0.0, m=stone, radius_top=0.44),
         cyl("Neck", 0.52, 0.15, (0, 0, 7.25), segs=16, bevel=0.03, m=dark),
         box("Capital", (1.3, 1.3, 0.6), (0, 0, 7.7), bevel=0.08, m=stone)]
    for k in range(8):
        a = math.tau * k / 8
        p.append(box(f"Flute{k}", (0.06, 0.06, 6.0), (math.cos(a) * 0.47, math.sin(a) * 0.47, 3.9), rot=(0, 0, a), bevel=0.0, m=dark))
    return merge("Pillar", p)


def rubble():
    rng = random.Random(5)
    stone, dark, light = umat("Stone", rough=0.9), umat("StoneDark", rough=0.95), umat("StoneLight", rough=0.85)
    p = [sphere("Heap", 1.0, (0, 0, 0), scale=(1.2, 0.9, 0.6), m=dark, segs=14, rings=8)]
    for i in range(10):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.0, 0.9)
        x, y = math.cos(a) * r * 1.1, math.sin(a) * r * 0.8
        z = 0.6 * (1.0 - (r / 1.1) ** 2)
        s = rng.uniform(0.3, 0.6)
        p.append(box(f"Block{i}", (s * 1.4, s, s * 0.8), (x, y, z), rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, math.pi)),
                     bevel=0.05, m=light if i % 3 == 0 else stone))
    return merge("Rubble", p)


def balustrade():
    stone, light = umat("Stone", rough=0.85), umat("StoneLight", rough=0.8)
    p = [box("Rail", (2.0, 0.3, 0.14), (0, 0, 1.03), bevel=0.03, m=light),
         box("Foot", (2.0, 0.3, 0.12), (0, 0, 0.06), bevel=0.02, m=stone)]
    for k in range(5):
        x = -0.8 + k * 0.4
        p += [cyl(f"Bal{k}", 0.08, 0.84, (x, 0, 0.54), segs=10, bevel=0.0, m=stone, radius_top=0.06),
              sphere(f"Bulb{k}", 0.1, (x, 0, 0.4), scale=(1, 1, 1.3), m=stone, segs=10, rings=6)]
    return merge("Balustrade", p)


def lantern():
    iron = umat("Iron", rough=0.45, metal=0.6)
    p = [cyl("Top", 0.16, 0.08, (0, 0, -0.06), segs=8, bevel=0.02, m=iron, radius_top=0.06),
         torus("Hook", 0.06, 0.012, (0, 0, 0.02), rot=rad(90, 0, 0), m=iron, major_segs=10, minor_segs=4),
         cyl("Bottom", 0.15, 0.05, (0, 0, -0.44), segs=8, bevel=0.01, m=iron),
         sphere("Glow", 0.12, (0, 0, -0.27), scale=(1, 1, 1.3), m=uglow("LanternGlow", "#ffb860", 4.0), segs=10, rings=6)]
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        p.append(cyl(f"Bar{k}", 0.012, 0.36, (math.cos(a) * 0.13, math.sin(a) * 0.13, -0.25), segs=5, bevel=0.0, m=iron))
    return merge("Lantern", p)


def stalactite():
    rock = umat("Rock", rough=0.95)
    p = [cyl("Spike", 0.05, 2.0, (0, 0, -1.0), segs=9, bevel=0.0, m=rock, radius_top=0.55),
         cyl("Spike2", 0.04, 1.2, (0.55, 0.2, -0.6), segs=8, bevel=0.0, m=rock, radius_top=0.28)]
    return merge("Stalactite", p)


def boat():
    wood, dark, cloth = umat("Wood", rough=0.8), umat("Iron", rough=0.5), umat("Cloth", rough=0.9)
    p = [box("Hull", (3.6, 1.2, 0.35), (0, 0, 0.18), bevel=0.1, m=wood),
         box("Gunwale", (3.8, 1.35, 0.08), (0, 0, 0.38), bevel=0.03, m=dark),
         box("Bier", (1.6, 0.7, 0.25), (0.2, 0, 0.5), bevel=0.04, m=cloth)]
    for k in (-1, 1):
        p.append(cyl(f"Post{k}", 0.05, 1.0, (k * 1.6, 0, 0.8), segs=6, bevel=0.0, m=dark))
    p += skull_parts("BS", (0.2, 0, 0.75), r=0.16)
    p += [sphere("Lamp", 0.1, (1.6, 0, 1.35), m=uglow("LanternGlow", "#ffb860", 4.0), segs=8, rings=5)]
    return merge("Boat", p)


# ---------------------------------------------------------------------------
# Station and portal
# ---------------------------------------------------------------------------

def build_station():
    stone, light, dark = umat("Stone", rough=0.85), umat("StoneLight", rough=0.8), umat("StoneDark", rough=0.9)
    iron, bone, cloth = umat("Iron", rough=0.45, metal=0.6), umat("Bone", rough=0.6), umat("Cloth", rough=0.9)
    brass = mat("UnderBrass", "#c79a3e", rough=0.35, metal=0.6)
    p = [box("Floor", (4.2, 3.2, 0.25), (0, 0.2, 0.125), bevel=0.04, m=dark),
         box("Counter", (3.6, 1.0, 1.1), (0, -0.5, 0.8), bevel=0.05, m=stone),
         box("CounterTop", (3.8, 1.15, 0.12), (0, -0.5, 1.4), bevel=0.03, m=light),
         box("BackWall", (4.0, 0.4, 4.0), (0, 1.6, 2.25), bevel=0.05, m=stone),
         box("Roof", (4.6, 3.6, 0.35), (0, 0.15, 4.4), bevel=0.06, m=dark)]
    for k in (-1, 1):
        p += [box(f"Side{k}", (0.45, 3.1, 4.0), (k * 1.95, 0.15, 2.25), bevel=0.05, m=stone),
              cyl(f"Col{k}", 0.24, 3.0, (k * 1.95, -1.35, 2.75), segs=12, bevel=0.0, m=light)]
        p += skull_parts(f"Corner{k}", (k * 1.95, -1.45, 4.75), r=0.3)
    # A pediment with a skull and crossed bones, and the brass sign board.
    p += [prism("Pediment", [(-2.3, 0.0), (2.3, 0.0), (0.0, 1.1)], 0.5, (0, -1.2, 4.55), m=stone)]
    p += skull_parts("Crest", (0, -1.55, 5.05), r=0.32)
    p += [box("Sign", (3.0, 0.1, 0.5), (0, -1.5, 3.7), bevel=0.04, m=brass),
          text("SignText", "BONES & BRASS", 0.34, 0.03, (0, -1.57, 3.6), m=uglow("SignGlow", "#ffe0a0", 1.6))]
    # Goods on the counter and shelves: bottles, a skull lamp, candles.
    for i in range(5):
        x = -1.4 + i * 0.7
        p.append(cyl(f"Bottle{i}", 0.08, 0.3, (x, 1.25, 2.1), segs=8, bevel=0.01, m=uglow(f"Tonic{i % 3}", ("#4ff0c8", "#c07aff", "#ffb860")[i % 3], 1.6)))
    p += [box("Shelf", (3.2, 0.4, 0.08), (0, 1.25, 1.9), bevel=0.01, m=iron),
          box("Shelf2", (3.2, 0.4, 0.08), (0, 1.25, 2.8), bevel=0.01, m=iron)]
    for i in range(4):
        p += skull_parts(f"Shelf{i}", (-1.2 + i * 0.8, 1.25, 3.0), r=0.14)
    for k in (-1, 1):
        for i in range(3):
            x = k * (1.3 + i * 0.12)
            p += [cyl(f"Cn{k}{i}", 0.05, 0.2 + i * 0.08, (x, -0.7, 1.56 + i * 0.04), segs=8, bevel=0.01, m=umat("Wax", rough=0.5)),
                  sphere(f"Fl{k}{i}", 0.035, (x, -0.7, 1.7 + i * 0.12), scale=(1, 1, 1.8), m=flame(), segs=8, rings=5)]
    p += [box("Drape", (3.4, 0.06, 0.5), (0, -1.0, 3.25), bevel=0.02, m=cloth)]
    station = merge("Station", p)
    # The grille: hinged at its top edge (the opener swings it up).
    g = []
    for i in range(9):
        g.append(cyl(f"Bar{i}", 0.025, 1.9, (-1.6 + i * 0.4, 0, -0.95), segs=6, bevel=0.0, m=iron))
    g += [box("RailT", (3.4, 0.06, 0.06), (0, 0, -0.05), bevel=0.01, m=iron), box("RailB", (3.4, 0.06, 0.06), (0, 0, -1.85), bevel=0.01, m=iron)]
    g += skull_parts("GrilleSkull", (0, -0.08, -0.9), r=0.18)
    shutter = merge("Shutter", g, pivot=(0, -1.15, 3.3))
    open_d = merge("OpenDressing", [sphere("OpenGlow", 0.2, (0, -0.5, 1.75), m=cap_teal(), segs=12, rings=8)])
    closed = merge("ClosedSign", [box("Closed", (1.0, 0.05, 0.3), (0, -1.25, 2.2), bevel=0.02, m=cloth)])
    save_glb("under_station", [station, shutter, open_d, closed])


def build_portal():
    stone, light, dark = umat("Stone", rough=0.85), umat("StoneLight", rough=0.8), umat("StoneDark", rough=0.9)
    p = []
    for s in (-1, 1):
        x = s * (wp.OPEN_W + 0.5)
        p += [box(f"Base{s}", (1.2, 1.0, 0.5), (x, 0, 0.25), bevel=0.06, m=dark)]
        for k in range(5):
            p.append(box(f"Block{s}{k}", (0.95 if k % 2 else 0.8, 0.75, 0.66), (x, 0, 0.8 + k * 0.66), bevel=0.06, m=stone if k % 2 else light))
        p += mushroom(f"Shroom{s}", (x + s * 0.35, -0.3, 1.2 + (s + 1) * 0.6), 0.5, 0.3, cap_teal(), lean=(s * 0.3, -0.1))
        p += mushroom(f"ShroomB{s}", (x + s * 0.4, -0.25, 0.5), 0.35, 0.2, cap_violet(), lean=(s * 0.2, -0.05))
    hw, rise = wp.OPEN_W + 0.5, wp.OPEN_RISE + 0.5
    for i in range(9):
        a = 180.0 * (i + 0.5) / 9
        p.append(wp.block_on_arc(f"Voussoir{i}", hw, rise, a, (0.75, 0.8, 0.55), stone if i % 2 else light))
    top = wp.OPEN_SPRING + rise
    p += skull_parts("Key", (0, -0.45, top + 0.05), r=0.42)
    for s in (-1, 1):
        p += skull_parts(f"KeyS{s}", (s * 0.9, -0.42, top - 0.25), r=0.22, yaw=s * 0.3)
    p += [box("Board", (1.3, 0.1, 0.42), (0, -0.45, wp.OPEN_SPRING + 0.75), bevel=0.04, m=dark),
          text("BoardText", "EXIT", 0.3, 0.03, (0, -0.52, wp.OPEN_SPRING + 0.73), m=uglow("ExitText", "#7dfff0", 2.4))]
    p.append(wp.backing("Back", umat("Socket", rough=0.9)))
    save_glb("under_portal_arch", [merge("PortalArch", p)])


def build():
    reset_scene()
    objects = [skull_single(), ossuary_wall(), bone_pile(), candles(), candelabrum()] + shrooms()
    objects += [sarcophagus(), pillar(), rubble(), balustrade(), lantern(), stalactite(), boat()]
    save_glb("under_kit", objects)
    reset_scene()
    build_station()
    reset_scene()
    build_portal()


if __name__ == "__main__":
    build()
