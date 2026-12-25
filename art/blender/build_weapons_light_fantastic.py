"""The Light Fantastic (update 30 primary, level 86): a roller-disco light rig
you carry. Gloss-black enamel and chrome with magenta trim; the magazine is a
mirror ball hanging from a motor under the barrel in a chrome ring cage, and
the muzzle is a wide fan truss carrying five moving-head show lasers
(magenta, amber, green, cyan, violet): the only colour on it. A five-bar
equaliser on the left flank bounces with the damage dealt. The stock is a
chrome lighting truss. It is aimed over the rig, through a thin chrome hoop
in a yoke: the eye line stands well above the heads, so the beams are seen
to meet under the point of aim.

art/models/light_fantastic.glb, the first-person viewmodel. Same conventions
and node contract as build_weapons.py (documented at the top of
weapon_kit.py): origin at the top of the grip, pointing along +Y, its own
palette (set before weapon_mats, so every finish, cell, decal and charm
works). Both hands are hand_kit.py grip_hand hands at a human size. Moving
parts, driven by scripts/weapons/views/light_fantastic_view.gd and
scripts/weapons/reloads/light_fantastic_reload.gd:

  Ball         the mirror ball: dull tiles on a dark core and its top cap
               (pivot at its centre; it spins about the vertical)
  BallRow0..8  the bright mirror tiles of each latitude row, top row first
               (children of Ball): shown while that share of the magazine
               is left, so the ball goes dull from the bottom up
  BallHolo     the reload's hologram ball (tiles only), on the ball's spot
  CageDoor     the cage's lower half-ring: hinged at its rear end, it swings
               down to let the ball out
  Yoke0..4     the five moving heads' yokes, left to right (pivot on the
               turntable, panning about the vertical; fanned at rest)
  Head0..4     the lamp of each (child of its yoke, pivot on the trunnion,
               tilting about it)
  Lens0..4     each lamp's lit lens and the tally ring on its tail, in its
               own colour (child of its head)
  LensW0..4    the same lit white (the beams converged)
  Eq00..Eq45   the equaliser's lit segments: bar (0-4, rear to front), then
               segment (0-5, bottom to top)
  Cell         the neon strips on the receiver, the nose ring, the motor ring

Lights are lit/dim pairs the view shows and hides (never a halo bulb): the
dim lens glass, tiles and equaliser segments are part of the static mesh.

    python art/blender/build_weapons_light_fantastic.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import _finish_part  # noqa: E402,F401
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

BORE_Z = 0.034
RAIL_TOP = 0.098
HANDGUARD_TOP = 0.072
## The sights: the eye line stands SIGHT_RISE above the kit's usual one, well
## over the heads, so the aimed beams are seen meeting under the point of aim
## and the target shows above the rig. The front sight is a thin hoop round it.
SIGHT_RISE = 0.046
SIGHT_REAR_Y = -0.11
SIGHT_FRONT_Y = 0.33
HOOP_R = 0.024
## The mirror ball: centre and radius of its tiles, the latitude rows (the
## view and the hologram shader count the same ROWS, CAP_DEG and DENSITY).
BALL = (0.0, 0.2, -0.066)
BALL_R = 0.042
ROWS = 9
CAP_DEG = 12.0
DENSITY = 3.45
## The cage: its rings' radius and thickness; the door's hinge is the rear end of its half-ring.
CAGE_R = 0.0485
CAGE_T = 0.0026
HINGE = (0.0, BALL[1] - CAGE_R, BALL[2])
## The five heads: on an arc about ARC (x, y) at radius ARC_R, ARC_STEP degrees
## apart; at rest they fan out FAN_STEP degrees apart (26 degrees in all).
## TRUSS_Z is the truss's height, YOKE_Z the turntables', HEAD_Z the
## trunnions'; HEAD_R is a lamp's radius and LENS_Y its lens ahead of the
## trunnion (scripts/weapons/light_fantastic_beams.gd and the view use the
## same numbers).
HEADS = 5
ARC = (0.0, 0.3)
ARC_R = 0.17
ARC_STEP = 19.0
FAN_STEP = 6.5
TRUSS_Z = 0.026
YOKE_Z = 0.036
HEAD_Z = 0.074
HEAD_R = 0.019
LENS_Y = 0.034
LASERS = ("#ff2fd0", "#ffb020", "#3dff6a", "#2fe8ff", "#7d40ff")
## The equaliser on the left flank: bars along Y, segments up Z.
EQ_BARS = 5
EQ_SEGS = 6
EQ_X = -0.0368
EQ_Y0 = -0.078
EQ_STEP_Y = 0.0185
EQ_Z0 = 0.018
EQ_STEP_Z = 0.0072
## The charm lug's wall (x) and place along the receiver's left flank.
CHARM_WALL = -0.0395
CHARM_Y = -0.132
## The vertical foregrip and the human-sized hands.
FORE = (0.0, 0.335, -0.058)
FORE_R = 0.0185
HAND_SCALE = 0.8
GRIP_LOC = (0.0, -0.036, -0.1)
GRIP_SIZE = (0.05, 0.07, 0.16)
GRIP_TILT = -14.0


def palette():
    """Gloss-black enamel body, magenta trim, chrome, a dark belly, magenta accents."""
    mat("Shell", "#15131b", rough=0.16)
    mat("Trim", "#e0218a", rough=0.28, metal=0.2)
    mat("GunDark", "#1d1926", rough=0.42, metal=0.3)
    # (bright and only half metal: with no reflections to show, full chrome renders black)
    mat("GunSteel", "#e9ecf4", rough=0.2, metal=0.55)
    mat("GunPink", "#ff3fb0", rough=0.3)


def head_xy(i):
    """Head i's turntable on the truss arc (0 = leftmost)."""
    a = math.radians((i - (HEADS - 1) / 2) * ARC_STEP)
    return ARC[0] + math.sin(a) * ARC_R, ARC[1] + math.cos(a) * ARC_R


def head_yaw(i):
    """Head i's rest pan about +Z (radians): fanned outward."""
    return -math.radians((i - (HEADS - 1) / 2) * FAN_STEP)


def turn_about(parts, pivot, angle):
    """Turns freshly built parts about the vertical through `pivot` by `angle` (radians)."""
    bpy.context.view_layer.update()
    p = Vector((pivot[0], pivot[1], 0.0))
    m = Matrix.Translation(p) @ Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation(-p)
    for ob in parts:
        ob.matrix_world = m @ ob.matrix_world
    bpy.context.view_layer.update()


def row_band(k):
    """Row k's polar angles (radians from the top pole): start, end."""
    span = (180.0 - 2 * CAP_DEG) / ROWS
    return math.radians(CAP_DEG + k * span), math.radians(CAP_DEG + (k + 1) * span)


def row_count(k):
    """Tiles round row k (the hologram shader counts them the same way)."""
    t0, t1 = row_band(k)
    return max(6, int(math.floor(math.tau * math.sin((t0 + t1) / 2) * DENSITY + 0.5)))


def ball_point(theta, phi, r):
    """A point of the ball: polar angle theta from the top, azimuth phi."""
    return (BALL[0] + r * math.sin(theta) * math.cos(phi), BALL[1] + r * math.sin(theta) * math.sin(phi), BALL[2] + r * math.cos(theta))


def tiles(name, rows, r, pick, inset=0.86):
    """Mirror tiles of the given rows as flat quads (each with its own
    corners, so it shades as one facet). `pick(k, j)` names the material of
    tile j of row k. Returns one object per material."""
    meshes = {}
    for k in rows:
        t0, t1 = row_band(k)
        n = row_count(k)
        mid, half = (t0 + t1) / 2, (t1 - t0) / 2 * inset
        for j in range(n):
            m = pick(k, j)
            bm = meshes.setdefault(m.name, (m, bmesh.new()))[1]
            pc, ph = math.tau * (j + 0.5) / n, math.pi / n * inset
            quad = [bm.verts.new(ball_point(mid + st * half, pc + sp * ph, r)) for st, sp in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            bm.faces.new(quad)
    out = []
    for m, bm in meshes.values():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        out.append(_finish_part(f"{name}{m.name}", bm, m, smooth=False))
    return out


def build_ball(M, tile_m, glint_m, tint_ms, dull_m, grout_m):
    """The ball (core, dull tiles, caps), its nine rows of bright tiles and
    the hologram tiles. Returns (ball parts, [row parts], holo parts)."""
    rnd = random.Random(86)
    core = [
        sphere("BallCore", BALL_R - 0.0012, BALL, m=grout_m, segs=28, rings=16),
        cyl("BallCap", 0.0075, 0.005, (BALL[0], BALL[1], BALL[2] + BALL_R - 0.001), segs=14, bevel=0.0012, m=M["steel"]),
        cyl("BallEye", 0.0032, 0.007, (BALL[0], BALL[1], BALL[2] + BALL_R + 0.003), segs=10, bevel=0.0008, m=M["steel"]),
        sphere("BallBoss", 0.006, (BALL[0], BALL[1], BALL[2] - BALL_R + 0.0015), scale=(1, 1, 0.5), m=M["steel"], segs=12, rings=6),
    ]
    core += tiles("Dull", range(ROWS), BALL_R - 0.0004, lambda k, j: dull_m)

    def bright(k, j):
        roll = rnd.random()
        if roll < 0.13:
            return glint_m
        if roll < 0.24:
            return tint_ms[rnd.randrange(len(tint_ms))]
        return tile_m

    rows = [tiles(f"Row{k}", [k], BALL_R + 0.0003, bright) for k in range(ROWS)]
    holo = tiles("BallHoloTiles", range(ROWS), BALL_R + 0.0003, lambda k, j: M["holo"])
    return core, rows, holo


def build_cage(M):
    """The fixed cage (the ring round the ball's equator, the arch over its
    top, the posts up to the motor, the hinge and the latch block) and the
    door: the lower half-ring with its latch tongue. Returns (fixed, door)."""
    bx, by, bz = BALL
    chrome = M["steel"]
    fixed = [
        torus("CageEquator", CAGE_R, CAGE_T, BALL, m=chrome, major_segs=48, minor_segs=8),
        # The arch over the top, left to right (the XZ plane).
        torus("CageArch", CAGE_R, CAGE_T, BALL, rot=rad(90, 0, 0), m=chrome, major_segs=28, minor_segs=8, arc=math.pi),
        # The motor under the handguard, its collar and the spindle the ball hangs from.
        box("MotorHousing", (0.04, 0.056, 0.014), (bx, by, -0.006), bevel=0.004, m=M["dark"]),
        cyl("MotorCollar", 0.012, 0.006, (bx, by, -0.0145), segs=20, bevel=0.0012, m=chrome),
        cyl("Spindle", 0.0026, 0.012, (bx, by, bz + BALL_R + 0.009), segs=8, bevel=0.0, m=chrome),
        # The posts from the equator ring up to the receiver, front and rear.
        tube("CagePostRear", [(bx, by - CAGE_R, bz), (bx, by - CAGE_R, -0.004)], 0.0034, m=chrome, segs=10),
        tube("CagePostFront", [(bx, by + CAGE_R, bz), (bx, by + CAGE_R, -0.004)], 0.0034, m=chrome, segs=10),
        xcyl("CageHinge", 0.0048, 0.016, HINGE, m=M["pink"], segs=14, bevel=0.001),
        box("CageLatch", (0.012, 0.008, 0.012), (bx, by + CAGE_R + 0.003, bz + 0.002), bevel=0.002, m=M["dark"]),
        sphere("CageLatchKnob", 0.0042, (bx, by + CAGE_R + 0.0085, bz + 0.002), m=M["pink"], segs=10, rings=6),
    ]
    # The door: the lower half of the fore-and-aft ring (the YZ plane), rear to front.
    door = [
        torus("CageDoorRing", CAGE_R, CAGE_T, BALL, rot=rad(0, 90, 0), m=chrome, major_segs=28, minor_segs=8, arc=math.pi, start=-math.pi / 2),
        box("CageDoorTongue", (0.008, 0.006, 0.005), (bx, by + CAGE_R - 0.001, bz - 0.004), bevel=0.0015, m=M["pink"]),
        sphere("CageDoorCup", 0.007, (bx, by, bz - CAGE_R + 0.001), scale=(1, 1, 0.45), m=chrome, segs=12, rings=6),
    ]
    return fixed, door


def build_truss(M):
    """The fan truss at the muzzle: a neck out of the handguard's nose, two
    chrome arcs with a zigzag web between them, radial ribs, a socket under
    each head and its cable from the nose."""
    chrome = M["steel"]
    half = (HEADS - 1) / 2 * ARC_STEP + 6.0
    depth = 0.046
    parts = [
        box("TrussNeck", (0.036, 0.074, 0.018), (0, 0.394, TRUSS_Z), bevel=0.004, m=M["shell"]),
        box("TrussNeckBand", (0.038, 0.008, 0.02), (0, 0.372, TRUSS_Z), bevel=0.002, m=M["trim"]),
    ]

    def arc(r, z=TRUSS_Z, steps=22):
        return [(ARC[0] + math.sin(math.radians(a)) * r, ARC[1] + math.cos(math.radians(a)) * r, z)
                for a in [-half + 2 * half * s / steps for s in range(steps + 1)]]

    outer, inner = arc(ARC_R + 0.004), arc(ARC_R - depth)
    parts.append(tube("TrussOuter", outer, 0.005, m=chrome, segs=10))
    parts.append(tube("TrussInner", inner, 0.004, m=chrome, segs=10))
    web = [(inner if s % 2 == 0 else outer)[s] for s in range(len(outer))]
    parts.append(tube("TrussWeb", web, 0.0024, m=chrome, segs=6))
    for sx in (-1, 1):
        a = math.radians(sx * half)
        end = (math.sin(a) * (ARC_R + 0.004), ARC[1] + math.cos(a) * (ARC_R + 0.004), TRUSS_Z)
        parts.append(tube(f"TrussRib{sx}", [(sx * 0.02, 0.352, TRUSS_Z), end], 0.0042, m=chrome, segs=10))
        parts.append(sphere(f"TrussEnd{sx}", 0.0075, end, m=M["pink"], segs=12, rings=8))
    for i in range(HEADS):
        x, y = head_xy(i)
        parts.append(cyl(f"Socket{i}", 0.0125, YOKE_Z - TRUSS_Z, (x, y, (YOKE_Z + TRUSS_Z) / 2), segs=18, bevel=0.0012, m=M["dark"]))
        sx = (i - (HEADS - 1) / 2) / ((HEADS - 1) / 2)
        parts.append(tube(f"Cable{i}", [(sx * 0.014, 0.378, 0.044), (sx * 0.03 + x * 0.3, 0.398, 0.044), (x * 0.9, y - 0.03, TRUSS_Z + 0.012),
                                        (x, y - 0.012, TRUSS_Z + 0.006)], 0.002, m=M["dark"], segs=6))
    return parts


def build_head(i, M, lens_m, white_m, glass_m):
    """Moving head i, built pointing along +Y then panned to its rest fan
    angle: a U yoke on a turntable, a lamp can with cooling fins and a tail
    cap on its trunnion. The lit parts are the lens at the front and a tally
    ring round the tail (the lamp's colour seen from behind, where the player
    is), each once in the lamp's colour and once in white. Returns (yoke
    parts, lamp parts, lit lens parts, white lens parts)."""
    x, y = head_xy(i)
    chrome = M["steel"]
    r = HEAD_R
    arm_h = HEAD_Z - YOKE_Z + 0.006
    arm_x = r + 0.0045
    yoke = [
        cyl(f"Yoke{i}Table", 0.015, 0.005, (x, y, YOKE_Z + 0.0025), segs=20, bevel=0.0012, m=chrome),
        box(f"Yoke{i}Bar", (arm_x * 2 + 0.004, 0.012, 0.004), (x, y, YOKE_Z + 0.007), bevel=0.0012, m=chrome),
    ]
    for sx in (-1, 1):
        yoke.append(box(f"Yoke{i}Arm{sx}", (0.0036, 0.011, arm_h), (x + sx * arm_x, y, YOKE_Z + 0.005 + arm_h / 2), bevel=0.0012, m=chrome))
        yoke.append(xcyl(f"Yoke{i}Knob{sx}", 0.006, 0.003, (x + sx * (arm_x + 0.002), y, HEAD_Z), m=M["pink"], segs=14, bevel=0.001))
    lens_r = r - 0.0035
    lamp = [
        xcyl(f"Head{i}Trunnion", 0.0034, arm_x * 2, (x, y, HEAD_Z), m=chrome, segs=8, bevel=0.0),
        ycyl(f"Head{i}Can", r, 0.046, y + 0.008, z=HEAD_Z, x=x, m=M["shell"], segs=24, bevel=0.0025),
        ycyl(f"Head{i}Tail", 0.011, 0.012, y - 0.0205, z=HEAD_Z, x=x, m=M["trim"], segs=20, bevel=0.002, radius_top=r - 0.0008),
        ring(f"Head{i}Fin0", r + 0.001, 0.0016, y - 0.006, z=HEAD_Z, x=x, m=chrome, segs=24),
        ring(f"Head{i}Fin1", r + 0.001, 0.0016, y + 0.003, z=HEAD_Z, x=x, m=chrome, segs=24),
        ring(f"Head{i}Fin2", r + 0.001, 0.0016, y + 0.012, z=HEAD_Z, x=x, m=chrome, segs=24),
        ring(f"Head{i}Bezel", r - 0.0003, 0.0032, y + LENS_Y - 0.0028, z=HEAD_Z, x=x, m=chrome, segs=26),
        ycyl(f"Head{i}Glass", lens_r, 0.004, y + LENS_Y - 0.003, z=HEAD_Z, x=x, m=glass_m, segs=20, bevel=0.0),
        ycyl(f"Head{i}TallyDim", 0.0118, 0.003, y - 0.0275, z=HEAD_Z, x=x, m=glass_m, segs=18, bevel=0.0008),
    ]
    lit = [ycyl(f"Lens{i}Disc", lens_r - 0.0003, 0.003, y + LENS_Y - 0.0012, z=HEAD_Z, x=x, m=lens_m, segs=20, bevel=0.0),
           sphere(f"Lens{i}Dome", 0.0095, (x, y + LENS_Y - 0.0016, HEAD_Z), scale=(1, 0.42, 1), m=lens_m, segs=14, rings=8),
           ycyl(f"Lens{i}Tally", 0.0108, 0.003, y - 0.0284, z=HEAD_Z, x=x, m=lens_m, segs=18, bevel=0.0008)]
    # (just behind the coloured parts, so a model nobody drives shows its colours)
    white = [ycyl(f"LensW{i}Disc", lens_r - 0.0006, 0.003, y + LENS_Y - 0.0018, z=HEAD_Z, x=x, m=white_m, segs=20, bevel=0.0),
             sphere(f"LensW{i}Dome", 0.0092, (x, y + LENS_Y - 0.0022, HEAD_Z), scale=(1, 0.42, 1), m=white_m, segs=14, rings=8),
             ycyl(f"LensW{i}Tally", 0.0104, 0.003, y - 0.0278, z=HEAD_Z, x=x, m=white_m, segs=18, bevel=0.0008)]
    turn_about(yoke + lamp + lit + white, (x, y), head_yaw(i))
    return yoke, lamp, lit, white


def build_sights(M, chrome, z_line):
    """The rig's sights: at the rear a low cradle with a glowing bead on each
    ear, at the front a thin chrome hoop centred on the sight line, carried
    like a lamp in a yoke: an arm up each side, a bead where each meets the
    hoop. Nothing stands on the line itself or under it, so the beams are
    seen to meet below the hoop and the white beam rises through it.
    Returns (rear parts, front parts)."""
    rear = [box("RearBase", (0.044, 0.026, 0.01), (0, SIGHT_REAR_Y, RAIL_TOP + 0.005), bevel=0.003, m=M["dark"])]
    for i, sx in enumerate((-1, 1)):
        rear.append(box(f"RearEar{i}", (0.008, 0.018, 0.016), (sx * 0.017, SIGHT_REAR_Y, RAIL_TOP + 0.016), bevel=0.0025, m=chrome))
        rear.append(sphere(f"RearBead{i}", 0.0042, (sx * 0.017, SIGHT_REAR_Y - 0.008, RAIL_TOP + 0.021), m=M["cell"], segs=10, rings=6))
    foot = HANDGUARD_TOP + 0.008
    front = [
        box("FrontBase", (HOOP_R * 2 + 0.012, 0.024, 0.01), (0, SIGHT_FRONT_Y, HANDGUARD_TOP + 0.004), bevel=0.003, m=M["dark"]),
        torus("FrontHoop", HOOP_R, 0.0022, (0, SIGHT_FRONT_Y, z_line), rot=rad(90, 0, 0), m=chrome, major_segs=32, minor_segs=6),
    ]
    for i, sx in enumerate((-1, 1)):
        x = sx * (HOOP_R + 0.0015)
        front.append(cyl(f"FrontArm{i}", 0.003, z_line - foot, (x, SIGHT_FRONT_Y, (foot + z_line) / 2), segs=10, bevel=0.0, m=chrome))
        front.append(sphere(f"FrontBead{i}", 0.0042, (x, SIGHT_FRONT_Y, z_line), m=M["cell"], segs=10, rings=6))
        front.append(sphere(f"FrontFoot{i}", 0.0048, (x, SIGHT_FRONT_Y, foot), scale=(1, 1, 0.7), m=M["pink"], segs=10, rings=6))
    return rear, front


def build_equaliser(M, lit_ms, dim_m):
    """The five-bar equaliser on the left flank: a dark glass plate in a
    chrome bezel, the dim segments, and each lit segment as its own part."""
    y_mid = EQ_Y0 + EQ_STEP_Y * (EQ_BARS - 1) / 2
    z_mid = EQ_Z0 + EQ_STEP_Z * (EQ_SEGS - 1) / 2
    w, h = EQ_STEP_Y * EQ_BARS + 0.006, EQ_STEP_Z * EQ_SEGS + 0.006
    static = [
        box("EqBezel", (0.003, w + 0.006, h + 0.006), (EQ_X + 0.0012, y_mid, z_mid), bevel=0.0015, m=M["steel"]),
        box("EqPlate", (0.003, w, h), (EQ_X + 0.0004, y_mid, z_mid), bevel=0.001, m=M["dark"]),
    ]
    lit = {}
    for b in range(EQ_BARS):
        for s in range(EQ_SEGS):
            at = (EQ_X - 0.0012, EQ_Y0 + b * EQ_STEP_Y, EQ_Z0 + s * EQ_STEP_Z)
            static.append(box(f"EqDim{b}{s}", (0.0016, 0.0135, 0.0048), at, bevel=0.0007, m=dim_m))
            lit[f"Eq{b}{s}"] = [box(f"EqLit{b}{s}", (0.002, 0.014, 0.0052), (at[0] - 0.0005, at[1], at[2]), bevel=0.0008, m=lit_ms[b])]
    return static, lit


def build_light_fantastic():
    reset_scene()
    palette()
    # Every glow here is a saturated colour: emission much above 1 washes the
    # hue out to white in the game's renderer (green reads cyan, violet white).
    M = weapon_mats("#ff3fd0", emit=1.5)
    chrome = M["steel"]
    black = M["shell"]
    magenta = M["trim"]
    lens_ms = [mat(f"Laser{i}", c, rough=0.3, emit=1.3) for i, c in enumerate(LASERS)]
    eq_ms = [mat(f"EqLit{i}", c, rough=0.35, emit=1.0) for i, c in enumerate(LASERS)]
    white_m = mat("LaserWhite", "#fff6ea", rough=0.3, emit=1.8)
    glass_m = mat("LensGlass", "#2a2638", rough=0.12, metal=0.4)
    eq_dim = mat("EqDim", "#2b2636", rough=0.4)
    # Half metal: a full mirror has nothing to reflect in a viewmodel and renders black.
    tile_m = mat("MirrorTile", "#e4eaf6", rough=0.22, metal=0.5)
    glint_m = mat("MirrorGlint", "#ffffff", rough=0.2, emit=2.4)
    tint_ms = [mat(f"MirrorTint{i}", c, rough=0.2, emit=1.1) for i, c in enumerate(("#ff8fe6", "#8fefff", "#ffd98a"))]
    dull_m = mat("MirrorDull", "#4b4759", rough=0.6, metal=0.3)
    grout_m = mat("MirrorGrout", "#18151f", rough=0.6)
    th = math.radians(GRIP_TILT)
    grip_parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=-0.012)
    # The kit's closed guard would meet the grip where the middle finger wraps
    # it: this one is a spur open at the rear, in front of the fingers.
    for ob in [p for p in grip_parts if p.name == "Guard"]:
        grip_parts.remove(ob)
        bpy.data.objects.remove(ob)
    y_trig = G["trigger"][0]
    guard = [(0, GUARD_Y0, GUARD_Z + 0.004), (0, GUARD_Y0 + 0.008, GUARD_Z), (0, GUARD_Y1 - 0.022, GUARD_Z)]
    for k in range(1, 6):
        a = math.radians(-90 + 18 * k)
        guard.append((0, GUARD_Y1 - 0.022 + math.cos(a) * 0.022, GUARD_Z + 0.022 + math.sin(a) * 0.022))
    guard.append((0, GUARD_Y1, -0.006))
    grip_parts.append(tube("Guard", guard, 0.005, m=chrome, segs=8))
    grip_parts.append(sphere("GuardSpur", 0.0062, (0, GUARD_Y0, GUARD_Z + 0.004), m=M["pink"], segs=10, rings=6))
    z_line = RAIL_TOP + SIGHT_HEIGHT + SIGHT_RISE

    shell = grip_parts + [
        # The receiver: gloss-black enamel, chrome pinstripes, a magenta sill, a dark belly.
        loft("Body", [(-0.15, 0.031, 0.034, 0.03, 0.013), (-0.118, 0.036, 0.042, 0.032, 0.016), (0.13, 0.036, 0.042, 0.032, 0.016),
                      (0.17, 0.032, 0.036, 0.034, 0.014)], black),
        box("PinstripeTop", (0.0745, 0.27, 0.0026), (0, 0.0, 0.066), bevel=0.001, m=chrome),
        box("Sill", (0.0745, 0.27, 0.005), (0, 0.0, 0.004), bevel=0.0014, m=magenta),
        box("Belly", (0.062, 0.24, 0.014), (0, 0.02, -0.008), bevel=0.005, m=M["dark"]),
        box("RailRiser", (0.03, 0.2, 0.014), (0, -0.01, RAIL_TOP - 0.016), bevel=0.003, m=M["dark"]),
        # The handguard: black, chrome bands, a chrome nose cap.
        loft("Handguard", [(0.165, 0.03, 0.036, 0.036, 0.014), (0.2, 0.031, 0.037, 0.036, 0.015), (0.35, 0.029, 0.035, 0.036, 0.014),
                           (0.372, 0.025, 0.03, 0.036, 0.012)], black),
        ring("GuardBand0", 0.0348, 0.003, 0.2, z=0.036, m=chrome, segs=28),
        ring("GuardBand1", 0.0335, 0.003, 0.345, z=0.036, m=chrome, segs=28),
        ycyl("NoseCap", 0.021, 0.014, 0.378, z=0.04, m=chrome, segs=24, bevel=0.003),
        ycyl("NosePort", 0.012, 0.006, 0.386, z=0.04, m=M["dark"], segs=18, bevel=0.001),
        # The vertical foregrip: black, a chrome band, a magenta ball end.
        box("ForegripMount", (0.04, 0.05, 0.026), (0, FORE[1], -0.004), bevel=0.007, m=M["dark"]),
        cyl("Foregrip", FORE_R, 0.1, FORE, segs=20, bevel=0.006, m=black),
        torus("ForegripBand", FORE_R + 0.0005, 0.0026, (0, FORE[1], FORE[2] + 0.036), m=chrome, major_segs=20, minor_segs=5),
        sphere("ForegripKnob", 0.021, (0, FORE[1], FORE[2] - 0.056), scale=(1, 1, 0.72), m=magenta, segs=16, rings=10),
        # The stock: a chrome lighting truss between a black root and butt plate.
        box("StockRoot", (0.05, 0.03, 0.06), (0, -0.16, 0.026), bevel=0.008, m=black),
        box("StockRootBand", (0.052, 0.006, 0.062), (0, -0.172, 0.026), bevel=0.002, m=magenta),
        box("ButtPlate", (0.05, 0.014, 0.108), (0, -0.3, -0.02), bevel=0.006, m=black),
        box("ButtPad", (0.044, 0.01, 0.096), (0, -0.31, -0.02), bevel=0.004, m=M["dark"]),
    ]
    # The stock's chords and web, on both sides: it drops toward the
    # shoulder, out of the sight picture.
    top_a, top_b = (-0.17, 0.05), (-0.295, 0.024)
    bot_a, bot_b = (-0.17, 0.0), (-0.295, -0.064)
    for sx in (-1, 1):
        x = sx * 0.017
        shell.append(tube(f"StockTop{sx}", [(x, top_a[0], top_a[1]), (x, top_b[0], top_b[1])], 0.0048, m=chrome, segs=10))
        shell.append(tube(f"StockBot{sx}", [(x, bot_a[0], bot_a[1]), (x, bot_b[0], bot_b[1])], 0.0048, m=chrome, segs=10))
        web = []
        for k in range(6):
            t = k / 5
            y = top_a[0] + (top_b[0] - top_a[0]) * t
            zt = top_a[1] + (top_b[1] - top_a[1]) * t
            zb = bot_a[1] + (bot_b[1] - bot_a[1]) * t
            web.append((x, y, zt if k % 2 == 0 else zb))
        shell.append(tube(f"StockWeb{sx}", web, 0.0028, m=chrome, segs=6))
    shell.append(xcyl("StockTieTop", 0.0026, 0.034, (0, -0.2325, 0.037), m=chrome, segs=8))
    shell.append(xcyl("StockTieBot", 0.0026, 0.034, (0, -0.2325, -0.032), m=chrome, segs=8))
    # The name plate on the left flank, ahead of the equaliser: chrome letters on black glass.
    sign_y = 0.092
    shell.append(box("SignRim", (0.003, 0.128, 0.024), (-0.0362, sign_y, 0.036), bevel=0.0012, m=chrome))
    shell.append(box("SignPlate", (0.004, 0.122, 0.019), (-0.0366, sign_y, 0.036), bevel=0.0012, m=M["dark"]))
    shell.append(text("SignText", "LIGHT FANTASTIC", 0.0118, 0.0014, (-0.0392, sign_y, 0.0322), rot=(0.0, 0.0, math.radians(-90)), m=chrome))
    shell += bolts("Pin", [(0.037, -0.11, 0.0), (0.037, 0.11, 0.0), (-0.037, 0.14, 0.0)], chrome, radius=0.0045, height=0.004)
    shell += top_rail("TopRail", -0.105, 0.06, RAIL_TOP, M, width=0.028)
    sight_rear, sight_front = build_sights(M, chrome, z_line)
    # The charm lug on the left flank of the receiver's rear, behind the
    # equaliser, where the player sees a charm hang: it stands on a boss
    # that carries it clear of the sill and the equaliser's bezel.
    lug, charm_point = charm_lug(CHARM_WALL, CHARM_Y, 0.03, M)
    shell += lug
    shell.append(box("CharmLugBoss", (0.009, 0.03, 0.022), (CHARM_WALL + 0.0035, CHARM_Y, 0.034), bevel=0.002, m=chrome))

    cage, door = build_cage(M)
    shell += cage + build_truss(M)
    eq_static, eq_lit = build_equaliser(M, eq_ms, eq_dim)
    shell += eq_static
    cell = [
        box("CellStripL", (0.004, 0.19, 0.0045), (-0.0368, 0.04, 0.0125), bevel=0.001, m=M["cell"]),
        box("CellStripR", (0.004, 0.19, 0.0045), (0.0368, 0.04, 0.0125), bevel=0.001, m=M["cell"]),
        ring("CellNose", 0.0145, 0.0018, 0.3865, z=0.04, m=M["cell"], segs=24),
        torus("CellMotor", 0.0128, 0.0016, (BALL[0], BALL[1], -0.0178), m=M["cell"], major_segs=24, minor_segs=5),
    ]
    ball, rows, holo = build_ball(M, tile_m, glint_m, tint_ms, dull_m, grout_m)

    emblem = star_outline(0.014, 0.0045, points=4)
    # (on the handguard's left flank, between its chrome bands)
    decal = [side_emblem("Emblem", emblem, -0.0272, 0.272, 0.036, M["decal"])]

    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "Cell": (cell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, SIGHT_REAR_Y, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, SIGHT_FRONT_Y, HANDGUARD_TOP), None),
        "Ball": (ball, BALL, None),
        "BallHolo": (holo, BALL, None),
        "CageDoor": (door, HINGE, None),
        "Decal": (decal, (0, 0, 0), None),
    }
    for k in range(ROWS):
        groups[f"BallRow{k}"] = (rows[k], BALL, "Ball")
    for name, parts in eq_lit.items():
        groups[name] = (parts, (0, 0, 0), None)
    for i in range(HEADS):
        yoke, lamp, lit, white = build_head(i, M, lens_ms[i], white_m, glass_m)
        x, y = head_xy(i)
        turn = Matrix.Rotation(head_yaw(i), 4, "Z")
        groups[f"Yoke{i}"] = (yoke, Matrix.Translation((x, y, YOKE_Z)) @ turn, None)
        groups[f"Head{i}"] = (lamp, Matrix.Translation((x, y, HEAD_Z)) @ turn, f"Yoke{i}")
        groups[f"Lens{i}"] = (lit, Matrix.Translation((x, y, HEAD_Z)) @ turn, f"Head{i}")
        groups[f"LensW{i}"] = (white, Matrix.Translation((x, y, HEAD_Z)) @ turn, f"Head{i}")

    # The firing hand: a pistol grip hold, the palm high in the web under the
    # tang, three fingers round the front strap, the index finger curled
    # in front of the trigger; the forearm runs back and down to the
    # right elbow.
    gx = (1.0, 0.0, 0.0)
    gy = (0.0, math.cos(th), math.sin(th))
    g_axis = (0.0, -math.sin(th), math.cos(th))
    # (the handle's sides stand out by the panel studs)
    grip_sdf = box_sdf(GRIP_LOC, gx, gy, (GRIP_SIZE[0] / 2 + 0.004, GRIP_SIZE[1] / 2, GRIP_SIZE[2] / 2), corner=0.016)
    trigger_sdf = capsule_sdf((0, y_trig, -0.017), (0, y_trig + 0.006, -0.047), 0.007)
    guard_sdf = capsule_sdf((0, GUARD_Y0, GUARD_Z), (0, GUARD_Y1 - 0.02, GUARD_Z), 0.005)
    body_sdf = box_sdf((0, 0.0, 0.03), (1, 0, 0), (0, 1, 0), (0.036, 0.15, 0.042), corner=0.01)
    centre_r = tuple(Vector(GRIP_LOC) + Vector(g_axis) * R_HAND_UP)
    hand_r = grip_hand("R", centre_r, g_axis, R_FOREARM, M, [grip_sdf], scale=HAND_SCALE, squeeze=0.25, roll=R_ROLL, thumb_len=0.85,
                       extra_obstacles=[trigger_sdf, guard_sdf, body_sdf])
    # The support hand round the vertical foregrip, thumb on top of the
    # fingers; the forearm drops back and down to the left elbow, clear of
    # the cage behind it.
    fore_sdf = cylinder_sdf(FORE, (0, 0, 1), FORE_R)
    centre_l = (FORE[0], FORE[1], FORE[2] + 0.004)
    hand_l = grip_hand("L", centre_l, (0.0, 0.12, 1.0), L_FOREARM, M, [fore_sdf], scale=HAND_SCALE, squeeze=0.25, roll=L_ROLL, thumb_len=0.85)

    mx, my = head_xy((HEADS - 1) // 2)
    empties = {
        "Muzzle": ((mx, my + LENS_Y + 0.006, HEAD_Z), None),
        "SightPoint": ((0, SIGHT_REAR_Y, z_line), None),
        "SightMount": ((0, -0.025, RAIL_TOP), None),
        "EjectPoint": ((0.04, 0.03, 0.05), None),
        "VentPoint": ((0.03, 0.27, 0.04), None),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, hand_r, "GripMain", "Shell")
    add_hand(groups, empties, hand_l, "GripFore", "Shell")
    print("light_fantastic: tiles per row", [row_count(k) for k in range(ROWS)])
    finish("light_fantastic", groups, empties)


## The forearms' directions (wrist to elbow, weapon space) and the trigger finger's flex.
R_FOREARM = (0.2, -0.85, -0.45)
L_FOREARM = (-0.2, -0.38, -0.9)
## The firing hand: how far up the grip (from its centre) it holds, and how
## far its palm turns round the grip; the support hand's turn on the foregrip.
R_HAND_UP = 0.025
R_ROLL = 25.0
L_ROLL = -25.0
## The trigger guard's spur: its rear end and front (y) and its bar's height.
GUARD_Y0 = 0.04
GUARD_Y1 = 0.1
GUARD_Z = -0.06

if __name__ == "__main__":
    build_light_fantastic()
