"""First-person viewmodel of the Star Turn (star_turn, update 30 primary,
unlocked at level 73): an orrery rifle, a toy planetarium built into a
marksman rifle. Where the action should be there is a hollow sphere: three
nested brass rings turning round a small spiked sun. Each ring carries two
glass planets, six different bodies, one per round: a banded giant, an ocean
world with a moonlet of its own, a lava world, a teal world in a tilted
halo, a jade world with a polar cap and a cratered pearl.

The sphere hangs in a navy enamel cage: a keel under it and twin meridian
arcs over it, which run on forward as the two rails of the barrel, so the
slot between them (the planet's track) stays open to the eye from the sun
to the muzzle. A flat meridian bar (the optic rail, graduated in gold) lies
on the arcs with globe sights at its ends. A zodiac collar of twelve glyph
tiles turns round the barrel's root, a moon ball on the left flank wanes
with the magazine, and a star chart is inlaid in the stock's cheek. Deep
navy enamel with gold star inlays, mahogany stock and forend, brass only on
the three rings.

Axes (Blender): the barrel along +Y, up +Z, origin at the top of the grip.
Same node contract as every weapon (top of weapon_kit.py), its own palette
set before weapon_mats so the shared material names stay and every finish,
cell, decal and charm works. The hands are hand_kit.grip_hand hands at a
human size. Moving parts, driven by scripts/weapons/views/star_turn_view.gd
and scripts/weapons/reloads/star_turn_reload.gd:

  Cell          the sun: a spiked ball on the Cell material (pivot = its centre)
  RingA/B/C     the outer, middle and inner ring (pivot = the sun's centre;
                each node is turned to its rest pose: local X runs through its
                two planets, local Z is the ring's normal)
  Planet0..5    the planets, one per round in firing order (children of their
                ring, pivot = their centre, local X = out from the sun):
                0 and 3 on RingA, 1 and 4 on RingB, 2 and 5 on RingC
  Planet0..5Holo  the reload's hologram of each planet (hidden)
  Moonlet       the ocean world's own moon (child of Planet1, pivot = the
                planet's centre: it turns about the planet's local X)
  Zodiac        the collar of twelve glyph tiles (turns about the bore, a
                twelfth of a turn per shot)
  ZodiacLit0..11  the lit glyph of each tile (children of Zodiac; the view
                shows the one under the pointer)
  MoonBall      the moon-phase ball on the left flank (turns about its
                vertical axis: the lit half faces out on a full magazine)
  StarsA/B/C    three sets of lit star inlays (the view makes them twinkle)
  Latch         the meridian's clasp on the left arc (hinged at its rear end)
  Trigger       the trigger
  ArmR / ArmL   the hand on the grip and the hand under the forend
Empties: Muzzle, SightPoint, SightMount, EjectPoint and Gate (the gate at the
barrel's root, where a planet waits for the shot), VentPoint (over the sun),
CharmPoint.

    python art/blender/build_weapons_star_turn.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import finish, weapon_mats, charm_lug, side_emblem, side_profile, sights_globe, grip, holo_copy  # noqa: E402
from weapon_kit import xcyl, ycyl, ring, bolts, obox, _ring, _aim, SIGHT_HEIGHT  # noqa: E402

HAND_SCALE = 0.8
## The sun's centre: the bore runs through it.
SUN = (0.0, 0.125, 0.05)
SUN_R = 0.0145
SUN_RAY = 0.006
BORE_Z = SUN[2]
## The three rings (outer, middle, inner): radius and tube radius.
RING_R = (0.056, 0.043, 0.030)
RING_MINOR = (0.0024, 0.0021, 0.0019)
## Each ring's rest pose (degrees: about X, then about Z, then about its own
## normal): three different planes, like an armillary sphere at rest.
RING_REST = ((24.0, 18.0, 35.0), (-58.0, -30.0, -20.0), (72.0, 64.0, 80.0))
## The cage: inner and outer radius of the keel and the meridian arcs, the
## keel's half width, the arcs' offset from the centre plane and their width.
YOKE_IN = 0.066
YOKE_OUT = 0.073
KEEL_HW = 0.009
ARC_X = 0.013
ARC_W = 0.004
## The meridian bar on top of the arcs (the optic rail): its ends, top, depth and half width.
BAR_Y = (SUN[1] - 0.085, SUN[1] + 0.085)
RAIL_TOP = BORE_Z + YOKE_OUT + 0.003
BAR_T = 0.006
BAR_HW = 0.015
Z_LINE = RAIL_TOP + SIGHT_HEIGHT
REAR_SIGHT_Y = SUN[1] - 0.068
FRONT_SIGHT_Y = SUN[1] + 0.068
## The gate between the rails' rear ends, where the next planet waits (its centre).
GATE = (0.0, SUN[1] + 0.0715, BORE_Z)
## The receiver behind the sphere: back, front, bottom, top, half width.
REC_Y = (-0.045, SUN[1] - YOKE_IN - 0.004)
REC_Z = (-0.012, 0.062)
REC_HW = 0.021
## The barrel: two rails beside the bore (their centres' offset, width, height) to the muzzle.
RAIL_X = 0.0115
RAIL_W = 0.007
RAIL_H = 0.014
BARREL_Y = (SUN[1] + YOKE_IN - 0.0005, 0.492)
MUZZLE_Y = 0.498
## The zodiac collar round the barrel's root: centre (y), the tiles' circle, their length.
ZODIAC_Y = 0.2235
ZODIAC_R = 0.032
ZODIAC_LEN = 0.024
ZODIAC_TILES = 12
## Where the lit tile shows (degrees round the bore from +X): on top, under the pointer.
ZODIAC_POINTER = 90.0
## The forend under the barrel: back, front, half width, bottom, top.
FORE_Y = (0.243, 0.378)
FORE_HW = 0.023
FORE_Z = (0.004, BORE_Z - RAIL_H / 2 - 0.0005)
## The grip (the kit's pistol grip in mahogany) and the guard's spur.
GRIP_LOC = (0.0, -0.036, -0.1)
GRIP_SIZE = (0.05, 0.07, 0.16)
GRIP_TILT = -14.0
## The guard: an open bow round the front of the trigger (how far the trigger
## hangs ahead of the grip, the bow's radius and its lowest line).
GUARD_LEN = 0.06
GUARD_R = 0.028
GUARD_Z = REC_Z[0] - 0.047
## The stock: its heel end and its half width.
BUTT_Y = -0.3
STOCK_HW = 0.021
## The moon ball on the receiver's left flank: centre and radius.
MOON = (-REC_HW - 0.001, 0.012, 0.036)
MOON_R = 0.0085
## The forearms' directions (wrist to elbow, weapon space): the right one back,
## down and out; the left one back, out to the left and down, to the left elbow.
R_FOREARM = (0.2, -0.85, -0.45)
L_FOREARM = (-0.62, -0.62, -0.48)
## The firing hand: how far up the grip it holds (low enough that the middle
## finger closes under the trigger's toe) and how far its palm turns round it.
R_HAND_UP = 0.028
R_ROLL = -30.0
R_TILT = 15.0
## The right index finger: its knuckle's fixed flex (the other joints close onto the trigger).
INDEX_FLEX = (18.0, None, None)
## The right thumb lies forward along the receiver's flank, held straight.
THUMB_FLEX_R = (0.0, 5.0, 5.0)
THUMB_DIR_R = (0.3, 0.93, 0.18)
## How far the grip's panels and studs stand off its core, and its ridges off
## its back: the hand closes on that outline.
GRIP_PAD = 0.0078
RIDGE_PAD = 0.0056
## The support hand under the forend: where along it the hand holds (behind
## its middle, so the thumb ends short of the front cap); its palm on the
## forend's lower left (the roll), so the fingers go under it and end at its
## top right edge; the knuckle lean; the thumb's lie forward along its left
## face and its length against the kit's.
FORE_HAND_Y = 0.296
FORE_ROLL = -40.0
FORE_TILT = 18.0
FORE_THUMB = (0.85, 0.15, -0.35)
FORE_THUMB_LEN = 0.85
## The two gold bands clamping the rails, and the charm lug on the left rail
## (far enough forward that a hanging charm swings clear of the forend).
BAND_Y = (0.394, 0.481)
CHARM_Y = 0.454
## The six planets, in firing order: (name, radius, body colour).
PLANETS = (("Jove", 0.0062, "#ffc36b"), ("Tide", 0.0056, "#3f8dff"), ("Ember", 0.0050, "#3a1614"),
           ("Halo", 0.0048, "#35d9c4"), ("Jade", 0.0058, "#3fd47c"), ("Pearl", 0.0052, "#d8ccff"))


def palette():
    """Deep navy enamel, gold inlays, polished brass (the rings), mahogany, moon ivory."""
    mat("Shell", "#17256b", rough=0.2, metal=0.15)
    mat("Trim", "#ffc94a", rough=0.28, metal=0.55)
    mat("GunDark", "#5b2f1c", rough=0.5)
    mat("GunSteel", "#e9b24a", rough=0.2, metal=0.85)
    mat("GunPink", "#f6edd2", rough=0.4)


def smooth_path(points, rounds=2):
    """Chaikin corner cutting: a polyline with rounded corners."""
    pts = [Vector(p) for p in points]
    for _ in range(rounds):
        out = [pts[0]]
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            out += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
        out.append(pts[-1])
        pts = out
    return [tuple(p) for p in pts]


def turn(parts, world):
    """Moves freshly built parts (made round the origin) by the matrix `world`."""
    bpy.context.view_layer.update()
    for ob in parts:
        ob.matrix_world = world @ ob.matrix_world
    return parts


def ring_matrix(i):
    """Rest matrix of ring i: its origin on the sun, turned by RING_REST."""
    ax, az, spin = RING_REST[i]
    rot = Matrix.Rotation(math.radians(az), 4, "Z") @ Matrix.Rotation(math.radians(ax), 4, "X") @ Matrix.Rotation(math.radians(spin), 4, "Z")
    return Matrix.Translation(Vector(SUN)) @ rot


def flank_star(name, x, y, z, size, m, side=-1, depth=0.0012):
    """A five-point star lying on a flank at x (side -1 = the left, facing the eye)."""
    return star(name, size, depth, (x + side * depth * 0.4, y, z), rot=rad(0, 0, 90 * side), m=m, inner=size * 0.42)


def top_star(name, y, z, size, m, x=0.0, depth=0.0012):
    """A five-point star lying on a top surface at height z."""
    return star(name, size, depth, (x, y, z + depth * 0.4), rot=rad(-90, 0, 0), m=m, inner=size * 0.42)


def cap(name, radius, z_min, m, segs=16, rings=10):
    """The part of a sphere above z_min (a polar cap, a hemisphere...), round the origin."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    doomed = [f for f in bm.faces if f.calc_center_median().z < z_min]
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    source_collection().objects.link(ob)
    me.materials.append(m)
    return ob


# --- the cage and the receiver -----------------------------------------------------

def arc_outline(r_in, r_out, a0, a1, steps=30):
    """Outline (y, z) of a hoop's arc from a0 to a1 degrees (0 = toward the muzzle, 90 = up)."""
    out = []
    for k in range(steps + 1):
        a = math.radians(a0 + (a1 - a0) * k / steps)
        out.append((SUN[1] + math.cos(a) * r_out, SUN[2] + math.sin(a) * r_out))
    for k in range(steps, -1, -1):
        a = math.radians(a0 + (a1 - a0) * k / steps)
        out.append((SUN[1] + math.cos(a) * r_in, SUN[2] + math.sin(a) * r_in))
    return out


def hoop_point(angle_deg, radius, x=0.0):
    """A point of the cage's circle (0 degrees = toward the muzzle, 90 = up)."""
    a = math.radians(angle_deg)
    return (x, SUN[1] + math.cos(a) * radius, SUN[2] + math.sin(a) * radius)


def side_arc(name, x, radius, minor, a0, a1, m, segs=48):
    """A thin arc of the cage's circle on the plane at x, from a0 to a1 degrees."""
    return torus(name, radius, minor, (x, SUN[1], SUN[2]), rot=rad(0, 90, 0), m=m, major_segs=segs, minor_segs=4,
                 arc=math.radians(a1 - a0), start=math.radians(a0 + 90.0))


def cage(M):
    """The keel under the sphere, the twin meridian arcs over it, the bar
    they carry with its gold graduations and scroll braces, the trunnion
    bosses, the gate ring and the pointer over the zodiac collar."""
    navy, gold = M["shell"], M["trim"]
    mid = (YOKE_IN + YOKE_OUT) / 2
    parts = [
        side_profile("Keel", arc_outline(YOKE_IN, YOKE_OUT, 179.0, 353.5), KEEL_HW * 2, (0, 0, 0), navy, bevel=0.0018),
        box("MeridianBar", (BAR_HW * 2, BAR_Y[1] - BAR_Y[0], BAR_T), (0, (BAR_Y[0] + BAR_Y[1]) / 2, RAIL_TOP - BAR_T / 2), bevel=0.0015, m=navy),
    ]
    for side in (-1, 1):
        x = side * ARC_X
        parts.append(side_profile(f"Meridian{side}", arc_outline(YOKE_IN, YOKE_OUT, 4.0, 181.0), ARC_W, (x, 0, 0), navy, bevel=0.0012))
        # A gold pinstripe on each arc's outer face and round each side of the keel, one along each edge of the bar.
        parts.append(side_arc(f"MeridianStripe{side}", x + side * (ARC_W / 2 + 0.0001), mid, 0.0007, 12.0, 176.0, gold))
        parts.append(side_arc(f"KeelStripe{side}", side * (KEEL_HW + 0.0001), mid, 0.0007, 184.0, 348.0, gold))
        parts.append(box(f"BarStripe{side}", (0.0012, BAR_Y[1] - BAR_Y[0] - 0.006, 0.0012),
                         (side * (BAR_HW + 0.0002), (BAR_Y[0] + BAR_Y[1]) / 2, RAIL_TOP - BAR_T / 2), bevel=0.0, m=gold))
        # Scroll braces from the bar's ends down onto the arcs.
        for end, a_deg in ((-1, 150.0), (1, 30.0)):
            foot = hoop_point(a_deg, YOKE_OUT - 0.0015, x)
            y_end = BAR_Y[0] + 0.007 if end < 0 else BAR_Y[1] - 0.007
            pts = [(x, y_end, RAIL_TOP - BAR_T + 0.001), (x, y_end - end * 0.002, RAIL_TOP - BAR_T - 0.016), foot]
            parts.append(tube(f"Brace{side}{end}", smooth_path(pts, rounds=2), 0.0019, m=gold, segs=8, radius_end=0.0014))
    # Graduations along the bar's edges (the meridian's degrees): every fourth one long.
    count = 41
    for k in range(count):
        y = BAR_Y[0] + 0.006 + (BAR_Y[1] - BAR_Y[0] - 0.012) * k / (count - 1)
        if abs(y - REAR_SIGHT_Y) < 0.019 or abs(y - FRONT_SIGHT_Y) < 0.017:
            continue
        w = 0.0052 if k % 4 == 0 else 0.0028
        for side in (-1, 1):
            parts.append(box(f"Grad{k}{side}", (w, 0.0008, 0.0006), (side * (BAR_HW - 0.0016 - w / 2), y, RAIL_TOP - 0.00015), bevel=0.0, m=gold))
    # The trunnion boss at the rear (on the receiver) and the gate ring in front (round the bore, in the rails).
    parts.append(ycyl("RearBoss", 0.0125, 0.008, SUN[1] - YOKE_IN - 0.0025, z=BORE_Z, m=gold, segs=20, bevel=0.002))
    parts.append(ring("GateRing", 0.0112, 0.0019, GATE[1], z=BORE_Z, m=gold, segs=28))
    # The pointer: a little bridge across the arcs' front and a gold arrowhead over the collar's top tile.
    by, bz = hoop_point(27.0, mid)[1:]
    tip = (0.0, ZODIAC_Y - ZODIAC_LEN / 2 + 0.003, BORE_Z + ZODIAC_R + 0.0052)
    parts.append(box("PointerBridge", (ARC_X * 2 + ARC_W, 0.006, 0.0042), (0, by, bz), rot=rad(-27, 0, 0), bevel=0.0012, m=navy))
    parts.append(tube("PointerStem", [(0, by + 0.001, bz + 0.002), (0, by + 0.01, bz + 0.0048), tip], 0.0019, m=gold, segs=8, radius_end=0.0003))
    parts.append(sphere("PointerBoss", 0.003, (0, by + 0.0005, bz + 0.0024), m=gold, segs=10, rings=6))
    return parts


def receiver(M, twinkle):
    """The navy receiver behind the sphere with its gold star inlays, the
    housing under the keel's rear that the trigger hangs from, and the moon
    ball's bezel."""
    navy, gold = M["shell"], M["trim"]
    y0, y1 = REC_Y
    z0, z1 = REC_Z
    parts = [
        side_profile("Receiver", [(y0, z0), (y1, z0), (y1, z1 - 0.004), (y1 - 0.012, z1), (y0 + 0.01, z1), (y0, z1 - 0.01)],
                     REC_HW * 2, (0, 0, 0), navy, bevel=0.006),
        # The housing: fills in under the keel's rear quarter and carries the trigger.
        side_profile("Housing", [(y1 - 0.012, z0), (0.088, z0), (0.076, 0.0), (0.063, 0.02), (y1 + 0.001, 0.036), (y1 - 0.012, 0.036)],
                     0.03, (0, 0, 0), navy, bevel=0.003),
        # A gold line round the receiver's waist and a gold tang plate on top.
        box("WaistL", (0.0012, y1 - y0 - 0.014, 0.0016), (-REC_HW - 0.0002, (y0 + y1) / 2, -0.001), bevel=0.0, m=gold),
        box("WaistR", (0.0012, y1 - y0 - 0.014, 0.0016), (REC_HW + 0.0002, (y0 + y1) / 2, -0.001), bevel=0.0, m=gold),
        box("TopPlate", (0.02, y1 - y0 - 0.03, 0.0016), (0, (y0 + y1) / 2 - 0.002, z1 + 0.0002), bevel=0.0006, m=gold),
        box("TopPlateInlay", (0.016, y1 - y0 - 0.034, 0.0014), (0, (y0 + y1) / 2 - 0.002, z1 + 0.0006), bevel=0.0004, m=navy),
    ]
    # The moon ball's seat: a gold bezel with seven phase pips over it, like a clock's chapter ring.
    my, mz = MOON[1], MOON[2]
    parts.append(torus("MoonBezel", MOON_R + 0.0012, 0.0015, (-REC_HW - 0.0004, my, mz), rot=rad(0, 90, 0), m=gold, major_segs=28, minor_segs=6))
    for k in range(7):
        a = math.radians(30 + 20 * k)
        parts.append(sphere(f"MoonPip{k}", 0.0011, (-REC_HW - 0.0006, my - math.cos(a) * (MOON_R + 0.0052), mz + math.sin(a) * (MOON_R + 0.0052)),
                            m=gold, segs=8, rings=5))
    # Star inlays on both flanks, the left one (toward the eye) the richer; one of them twinkles.
    left = [(-0.03, 0.046, 0.0052), (-0.014, 0.05, 0.0028), (0.038, 0.046, 0.0038), (0.042, 0.024, 0.0028), (-0.032, 0.02, 0.0032),
            (-0.02, 0.008, 0.0024), (0.03, 0.008, 0.0036), (0.005, 0.01, 0.002)]
    for k, (y, z, s) in enumerate(left):
        if k == 0:
            twinkle["A"].append(flank_star(f"RecStarL{k}", -REC_HW, y, z, s, twinkle["mats"][0], -1, depth=0.0016))
        else:
            parts.append(flank_star(f"RecStarL{k}", -REC_HW, y, z, s, gold, -1))
    for k, (y, z, s) in enumerate([(-0.02, 0.04, 0.0052), (0.025, 0.046, 0.0034), (0.03, 0.014, 0.0042), (-0.03, 0.014, 0.003)]):
        parts.append(flank_star(f"RecStarR{k}", REC_HW, y, z, s, gold, 1))
    for k, (y, s) in enumerate([(-0.022, 0.0034), (0.0, 0.0026), (0.02, 0.0034)]):
        parts.append(top_star(f"RecStarT{k}", y, z1 + 0.0012, s, gold))
    parts += bolts("RecPin", [(-REC_HW - 0.0002, 0.047, -0.006), (REC_HW + 0.0002, 0.047, -0.006)], gold, radius=0.0024, height=0.002)
    return parts


def moon_ball(M):
    """The moon-phase ball: an ivory half that glows a little and a dark half.
    At rest the lit half faces out of the left flank (a full magazine)."""
    lit = mat("MoonLit", "#fff4cf", rough=0.35, emit=0.9)
    dark = mat("MoonDark", "#0b1030", rough=0.4)
    out = []
    for name, m, keep in (("MoonLitHalf", lit, -1.0), ("MoonDarkHalf", dark, 1.0)):
        half = cap(name, MOON_R, 0.0, m, segs=20, rings=12)
        # cap() keeps the +Z half: turn it to face -X (the lit half) or +X (the dark one).
        half.rotation_euler = Euler(rad(0, 90 * keep, 0), "XYZ")
        half.location = MOON
        out.append(half)
    # Three small seas on the lit face, so it reads as a moon and its turn shows.
    sea_m = mat("MoonSea", "#d9c79a", rough=0.5, emit=0.3)
    for k, (dy, dz, r) in enumerate(((0.0025, 0.002, 0.0022), (-0.003, -0.0015, 0.0016), (0.0005, -0.004, 0.0012))):
        d = Vector((-1.0, dy / MOON_R, dz / MOON_R)).normalized()
        sea = cyl(f"MoonSea{k}", r, 0.0004, segs=12, bevel=0.0, m=sea_m)
        _aim(sea, Vector(MOON) + d * (MOON_R * math.sqrt(max(0.0, 1.0 - (r / MOON_R) ** 2)) + 0.0002), d)
        out.append(sea)
    return out


# --- stock, grip, forend -----------------------------------------------------------

def stock(M, twinkle):
    """The mahogany stock: a deep comb behind the receiver, an ivory butt pad,
    a navy cheek panel on each flank with a star chart inlaid in gold (some
    of its stars twinkle)."""
    wood, navy, gold = M["dark"], M["shell"], M["trim"]
    y0 = REC_Y[0] + 0.004
    outline = [(y0, -0.01), (-0.14, -0.01), (BUTT_Y, -0.05), (BUTT_Y, 0.056), (-0.275, 0.068), (-0.125, 0.071), (-0.09, 0.062), (y0, 0.056)]
    parts = [
        side_profile("Stock", outline, STOCK_HW * 2, (0, 0, 0), wood, bevel=0.009),
        side_profile("ButtPad", [(BUTT_Y + 0.002, -0.052), (BUTT_Y - 0.011, -0.05), (BUTT_Y - 0.011, 0.054), (BUTT_Y + 0.002, 0.058)],
                     STOCK_HW * 2 + 0.002, (0, 0, 0), M["pink"], bevel=0.004),
        box("ButtLine", (STOCK_HW * 2 + 0.003, 0.0022, 0.106), (0, BUTT_Y + 0.003, 0.003), bevel=0.0008, m=gold),
        # A gold collar where the stock meets the receiver.
        box("StockCollar", (REC_HW * 2 + 0.002, 0.005, 0.066), (0, y0 + 0.001, 0.024), bevel=0.0015, m=gold),
    ]
    # The cheek panels and the star chart: an invented constellation (a carousel horse's arc).
    chart = [(-0.25, 0.046), (-0.228, 0.03), (-0.2, 0.038), (-0.178, 0.02), (-0.152, 0.03), (-0.128, 0.048), (-0.166, 0.052), (-0.212, 0.056)]
    links = [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 6), (6, 7)]
    sizes = [0.0046, 0.003, 0.0036, 0.0028, 0.004, 0.0052, 0.003, 0.0034]
    lit = {0: "B", 2: "C", 5: "A", 6: "B"}
    for side in (-1, 1):
        x = side * STOCK_HW
        panel = [(-0.268, 0.012), (-0.118, 0.012), (-0.108, 0.022), (-0.108, 0.054), (-0.12, 0.063), (-0.262, 0.061), (-0.274, 0.05), (-0.274, 0.022)]
        parts.append(side_profile(f"Cheek{side}", panel, 0.0024, (x, 0, 0), navy, bevel=0.0008))
        parts.append(tube(f"CheekLine{side}", [(x + side * 0.0013, y, z) for y, z in panel + [panel[0]]], 0.0006, m=gold, segs=4))
        xs = x + side * 0.0013
        for a, b in links:
            parts.append(tube(f"ChartLine{side}{a}{b}", [(xs, *chart[a]), (xs, *chart[b])], 0.00035, m=gold, segs=4))
        for k, (y, z) in enumerate(chart):
            if k in lit:
                group = lit[k]
                twinkle[group].append(flank_star(f"ChartStar{side}{k}", xs, y, z, sizes[k], twinkle["mats"]["ABC".index(group)], side, depth=0.0016))
            else:
                parts.append(flank_star(f"ChartStar{side}{k}", xs, y, z, sizes[k], gold, side))
        # Loose little stars round the constellation.
        for k, (y, z, s) in enumerate([(-0.24, 0.022, 0.0018), (-0.19, 0.05, 0.0016), (-0.14, 0.02, 0.002), (-0.26, 0.036, 0.0014)]):
            parts.append(flank_star(f"ChartDust{side}{k}", xs, y, z, s, gold, side))
    # Three stars along the comb, seen from above.
    for k, (y, s) in enumerate([(-0.15, 0.0034), (-0.19, 0.0026), (-0.23, 0.0034)]):
        twinkle["ABC"[k]].append(top_star(f"CombStar{k}", y, 0.0702, s, twinkle["mats"][k], depth=0.0016))
    return parts


def guard_points(G):
    """The guard bow's centre line: from its open end under the trigger's toe,
    round the front, up into the housing."""
    y1 = G["trigger"][0] + GUARD_LEN * 0.6
    pts = []
    for k in range(6):
        a = math.radians(-90 + 18 * k)
        pts.append((0, y1 - GUARD_R + math.cos(a) * GUARD_R, GUARD_Z + GUARD_R + math.sin(a) * GUARD_R))
    pts.append((0, y1, REC_Z[0] + 0.006))
    return pts


def grip_parts(M):
    """The kit's pistol grip in mahogany with navy panels and gold ridges, a
    navy guard bow that runs up into the housing with a gold ball on its open
    end, and the trigger (its own node)."""
    parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=REC_Z[0], guard_len=GUARD_LEN, panel="shell")
    trig = [p for p in parts if p.name in ("Trigger", "TriggerToe")]
    parts = [p for p in parts if p not in trig and "GripCapLight" not in p.name and p.name != "Guard"]
    for p in parts:
        if p.name.startswith("BackRidge") or p.name == "GripCap":
            p.data.materials[0] = M["trim"]
    for p in trig:
        p.data.materials[0] = M["trim"]
        p.name = "Gold" + p.name     # the export node takes the name "Trigger"
    guard = guard_points(G)
    parts.append(tube("GuardSpur", guard, 0.0055, m=M["shell"], segs=10))
    parts.append(sphere("GuardSpurTip", 0.0068, guard[0], m=M["trim"], segs=12, rings=8))
    return parts, trig, G


def forend(M, twinkle):
    """The mahogany forend under the barrel between navy caps with gold lines."""
    wood, navy, gold = M["dark"], M["shell"], M["trim"]
    y0, y1 = FORE_Y
    yc, ly = (y0 + y1) / 2, y1 - y0
    zc, lz = (FORE_Z[0] + FORE_Z[1]) / 2, FORE_Z[1] - FORE_Z[0]
    parts = [box("Forend", (FORE_HW * 2, ly, lz), (0, yc, zc), bevel=0.011, m=wood)]
    for k, y in enumerate((y0 + 0.002, y1 - 0.002)):
        parts.append(box(f"ForeCap{k}", (FORE_HW * 2 + 0.003, 0.008, lz + 0.003), (0, y, zc), bevel=0.004, m=navy))
        parts.append(box(f"ForeCapLine{k}", (FORE_HW * 2 + 0.0036, 0.0014, lz - 0.012), (0, y, zc + 0.001), bevel=0.0005, m=gold))
    # A row of three stars on each side (the middle one twinkles).
    for side in (-1, 1):
        for k in range(3):
            y = yc - 0.034 + 0.034 * k
            if k == 1:
                twinkle["C"].append(flank_star(f"ForeStar{side}{k}", side * FORE_HW, y, zc + 0.006, 0.0036, twinkle["mats"][2], side, depth=0.0016))
            else:
                parts.append(flank_star(f"ForeStar{side}{k}", side * FORE_HW, y, zc + 0.006, 0.0026, gold, side))
    return parts


# --- barrel, collar, muzzle ---------------------------------------------------------

def barrel(M):
    """Two navy rails with the slot between them open above and below (the
    forend closes it underneath for a way), gold bands and a sunburst muzzle."""
    navy, gold = M["shell"], M["trim"]
    y0, y1 = BARREL_Y
    yc, ly = (y0 + y1) / 2, y1 - y0
    parts = []
    for side in (-1, 1):
        x = side * RAIL_X
        parts.append(box(f"Rail{side}", (RAIL_W, ly, RAIL_H), (x, yc, BORE_Z), bevel=0.0018, m=navy))
        parts.append(box(f"RailStripe{side}", (0.0012, y1 - 0.25, 0.0014), (x + side * (RAIL_W / 2), (y1 + 0.24) / 2, BORE_Z), bevel=0.0, m=gold))
        # A thin gold runner along each rail's inner top edge: the track the planet rides.
        parts.append(box(f"RailRunner{side}", (0.0012, y1 - 0.245, 0.001), (x - side * (RAIL_W / 2 - 0.0008), (y1 + 0.24) / 2, BORE_Z + RAIL_H / 2 + 0.0002),
                         bevel=0.0, m=gold))
    # Bands clamping the rails (thin over the slot, so the planet passes under).
    span = RAIL_X * 2 + RAIL_W
    for k, y in enumerate(BAND_Y):
        parts.append(box(f"BandUnder{k}", (span + 0.004, 0.011, 0.004), (0, y, BORE_Z - RAIL_H / 2 - 0.001), bevel=0.0015, m=gold))
        parts.append(box(f"BandOver{k}", (span + 0.004, 0.011, 0.0022), (0, y, BORE_Z + RAIL_H / 2 + 0.0006), bevel=0.0008, m=gold))
        for side in (-1, 1):
            parts.append(box(f"BandSide{k}{side}", (0.0024, 0.011, RAIL_H + 0.004), (side * (span / 2 + 0.0008), y, BORE_Z), bevel=0.0008, m=gold))
    # The muzzle: a gold ring with eight short rays, a little sun at the end of the barrel.
    parts.append(ring("MuzzleRing", 0.0175, 0.0034, MUZZLE_Y - 0.004, z=BORE_Z, m=gold, segs=28))
    parts.append(ring("MuzzleLip", 0.0125, 0.0018, MUZZLE_Y, z=BORE_Z, m=navy, segs=24))
    for k in range(8):
        a = math.tau * k / 8 + math.radians(22.5)
        d = Vector((math.cos(a), 0.0, math.sin(a)))
        spike = cyl(f"MuzzleRay{k}", 0.0028, 0.008, segs=6, bevel=0.0, m=gold, radius_top=0.0004)
        _aim(spike, Vector((0, MUZZLE_Y - 0.004, BORE_Z)) + d * 0.0235, d)
        parts.append(spike)
    return parts


## The twelve glyphs of the carnival zodiac, drawn for this weapon: each a few
## strokes [(u, v), ...] and dots (u, v, radius) or rings (u, v, radius, True)
## on a tile (u across, v along the barrel), in millimetres. The Comet, the
## Crown, the Kite, the Key, the Wave, the Lantern, the Anchor, the Lollipop,
## the Arrow, the Hourglass, the Mask and the Spark.
GLYPHS = (
    ([[(-2.5, -4.5), (1.0, 1.0)], [(-0.5, -5.0), (2.0, 0.0)], [(-3.5, -3.0), (0.2, 2.2)]], [(2.2, 3.2, 1.5)]),
    ([[(-3.4, -3.0), (-3.4, 2.0), (-1.7, -0.4), (0.0, 3.6), (1.7, -0.4), (3.4, 2.0), (3.4, -3.0), (-3.4, -3.0)]], [(0.0, 5.0, 0.7)]),
    ([[(0.0, 5.0), (3.0, 1.0), (0.0, -2.0), (-3.0, 1.0), (0.0, 5.0)], [(0.0, -2.0), (1.2, -3.6), (-0.8, -5.2)]], []),
    ([[(0.0, 1.6), (0.0, -5.0)], [(0.0, -3.0), (2.2, -3.0)], [(0.0, -4.8), (2.2, -4.8)]], [(0.0, 3.6, 2.0, True)]),
    ([[(-3.6, 1.0), (-1.8, 3.0), (0.0, 1.0), (1.8, 3.0), (3.6, 1.0)], [(-3.6, -3.0), (-1.8, -1.0), (0.0, -3.0), (1.8, -1.0), (3.6, -3.0)]], []),
    ([[(-2.6, 3.4), (2.6, 3.4)], [(-2.6, -3.4), (2.6, -3.4)], [(0.0, 3.4), (0.0, 5.2)], [(-2.6, 3.4), (-3.2, 0.0), (-2.6, -3.4)],
      [(2.6, 3.4), (3.2, 0.0), (2.6, -3.4)]], [(0.0, 0.0, 1.0)]),
    ([[(0.0, 4.0), (0.0, -4.4)], [(-2.4, 2.2), (2.4, 2.2)], [(-3.4, -1.4), (-2.4, -3.6), (0.0, -4.6), (2.4, -3.6), (3.4, -1.4)]], [(0.0, 5.0, 0.8)]),
    ([[(0.0, -1.2), (0.0, -5.4)]], [(0.0, 2.2, 3.2, True), (0.0, 2.2, 1.3, True)]),
    ([[(0.0, -5.0), (0.0, 5.0)], [(-2.6, 2.2), (0.0, 5.0), (2.6, 2.2)], [(-2.2, -3.4), (2.2, -3.4)]], []),
    ([[(-3.0, 4.6), (3.0, 4.6), (-3.0, -4.6), (3.0, -4.6), (-3.0, 4.6)]], [(0.0, 0.0, 0.6)]),
    ([[(-3.8, 0.0), (-1.6, 2.6), (1.6, 2.6), (3.8, 0.0), (1.6, -2.6), (-1.6, -2.6), (-3.8, 0.0)]], [(-1.5, 0.2, 0.8), (1.5, 0.2, 0.8)]),
    ([[(0.0, -5.0), (0.0, 5.0)], [(-3.6, 0.0), (3.6, 0.0)], [(-2.0, -2.8), (2.0, 2.8)], [(-2.0, 2.8), (2.0, -2.8)]], []),
)


def glyph(prefix, index, origin, across, along, out, m, radius, lift, size=1.0):
    """Glyph `index` on a tile whose centre is `origin` (unit vectors: across
    the tile, along the barrel, out of its face), raised by `lift`."""
    strokes, dots = GLYPHS[index]
    o, t, a, n = Vector(origin), Vector(across), Vector(along), Vector(out)

    def at(u, v):
        return tuple(o + t * (u * 0.001 * size) + a * (v * 0.001 * size) + n * lift)
    parts = []
    for k, line in enumerate(strokes):
        parts.append(tube(f"{prefix}S{k}", [at(u, v) for u, v in line], radius, m=m, segs=5))
    for k, dot in enumerate(dots):
        u, v, r = dot[0], dot[1], dot[2] * 0.001 * size
        if len(dot) > 3:
            parts.append(_ring(f"{prefix}D{k}", at(u, v), tuple(n), r, radius, m, segs=14, minor_segs=4))
        else:
            parts.append(sphere(f"{prefix}D{k}", r, at(u, v), m=m, segs=8, rings=5))
    return parts


def tile_frame(k):
    """Tile k of the collar at rest: centre, the tangent across it, the outward normal."""
    a = math.radians(ZODIAC_POINTER) + math.tau * k / ZODIAC_TILES
    n = Vector((math.cos(a), 0.0, math.sin(a)))
    t = Vector((-math.sin(a), 0.0, math.cos(a)))
    c = Vector((0, ZODIAC_Y, BORE_Z)) + n * ZODIAC_R
    return c, t, n


def zodiac(M):
    """The collar: a navy drum, twelve navy tiles in gold rims with a dull
    gold glyph each, and each tile's lit pane and glyph (its own node).
    Returns (collar parts, [(lit parts, pivot), ...])."""
    navy, gold = M["shell"], M["trim"]
    lit_m = mat("ZodiacGlow", "#fff3bf", rough=0.3, emit=3.2)
    pane_m = mat("ZodiacPane", "#4a63d8", rough=0.3, emit=1.1)
    dull = mat("ZodiacDull", "#a8842f", rough=0.45, metal=0.5)
    width = 2 * ZODIAC_R * math.tan(math.pi / ZODIAC_TILES)
    parts = [
        ring("ZodiacDrum", 0.0232, 0.0055, ZODIAC_Y, z=BORE_Z, m=navy, segs=36),
        ring("ZodiacRimR", ZODIAC_R + 0.0004, 0.002, ZODIAC_Y - ZODIAC_LEN / 2, z=BORE_Z, m=gold, segs=36),
        ring("ZodiacRimF", ZODIAC_R + 0.0004, 0.002, ZODIAC_Y + ZODIAC_LEN / 2, z=BORE_Z, m=gold, segs=36),
    ]
    lit = []
    for k in range(ZODIAC_TILES):
        c, t, n = tile_frame(k)
        parts.append(obox(f"Tile{k}", (width * 0.92, ZODIAC_LEN - 0.003, 0.0032), tuple(c - n * 0.0006), tuple(t), (0, 1, 0), bevel=0.0009, m=navy))
        parts += glyph(f"Glyph{k}", k, c, t, (0, 1, 0), n, dull, 0.00045, 0.0011, size=1.25)
        glow = glyph(f"GlyphLit{k}", k, c, t, (0, 1, 0), n, lit_m, 0.0007, 0.0016, size=1.25)
        glow.append(obox(f"TileLit{k}", (width * 0.92 - 0.0012, ZODIAC_LEN - 0.0042, 0.0006), tuple(c + n * 0.0011), tuple(t), (0, 1, 0), bevel=0.0, m=pane_m))
        lit.append((glow, tuple(c)))
    return parts, lit


# --- the armillary ------------------------------------------------------------------

def sun_parts(M):
    """The sun: a ball of the Cell material with two crowns of short rays."""
    parts = [sphere("Sun", SUN_R, SUN, m=M["cell"], segs=24, rings=14)]
    for crown, (count, tilt, length) in enumerate(((10, 0.0, SUN_RAY), (6, 90.0, SUN_RAY * 0.8))):
        for k in range(count):
            a = math.tau * k / count + crown * 0.3
            d = Vector((math.cos(a), math.sin(a), 0.0))
            d = Matrix.Rotation(math.radians(tilt), 3, "X") @ d
            d = Matrix.Rotation(math.radians(20.0), 3, "Y") @ d
            ray = cyl(f"SunRay{crown}{k}", 0.0032, length, segs=6, bevel=0.0, m=M["cell"], radius_top=0.0004)
            _aim(ray, Vector(SUN) + d * (SUN_R - 0.0008 + length / 2), d)
            parts.append(ray)
    return parts


def ring_parts(i, M):
    """Ring i built round the origin in its own frame (planets on +X and -X,
    normal +Z): the brass hoop, a fine gold band beside it, sleeves where the
    planets ride and two little pivot balls a quarter turn away."""
    brass = M["steel"]
    r, minor = RING_R[i], RING_MINOR[i]
    parts = [
        torus(f"Ring{i}Hoop", r, minor, m=brass, major_segs=64, minor_segs=8),
        torus(f"Ring{i}Band", r, minor * 0.5, (0, 0, minor * 1.05), m=M["trim"], major_segs=64, minor_segs=4),
    ]
    for sign in (-1, 1):
        parts.append(sphere(f"Ring{i}Pivot{sign}", minor * 1.7, (0, sign * r, 0), m=brass, segs=10, rings=6))
        sleeve = cyl(f"Ring{i}Sleeve{sign}", minor * 1.55, 0.0034, segs=10, bevel=0.0005, m=brass)
        _aim(sleeve, (sign * r, 0, 0), (0, 1, 0))
        parts.append(sleeve)
    # Degree studs: tiny gold beads round the outer ring.
    if i == 0:
        for k in range(24):
            a = math.tau * (k + 0.5) / 24
            if abs(math.cos(a)) > 0.94 or abs(math.sin(a)) > 0.985:
                continue
            parts.append(sphere(f"Ring{i}Stud{k}", 0.0009, (math.cos(a) * (r + minor * 0.8), math.sin(a) * (r + minor * 0.8), 0), m=M["trim"], segs=6, rings=4))
    return parts


def planet_parts(k):
    """Planet k built round the origin in its ring's frame (X = out from the
    sun, Z = the ring's normal). Returns (parts, moonlet parts or [])."""
    name, r, colour = PLANETS[k]
    body = mat(f"Planet{name}", colour, rough=0.12, metal=0.05, emit=0.55)
    parts = [sphere(f"{name}Body", r, m=body, segs=20, rings=12)]
    moonlet = []
    if name == "Jove":
        # Banded giant: rust belts and a pale storm.
        belt = mat("PlanetJoveBelt", "#c8642e", rough=0.2, emit=0.45)
        for j, (lat, w) in enumerate(((0.38, 0.9), (-0.2, 1.3), (-0.62, 0.8))):
            rr = r * math.cos(math.asin(lat)) * 1.012
            parts.append(torus(f"JoveBelt{j}", rr, 0.0005 * w, (0, 0, r * lat), m=belt, major_segs=24, minor_segs=4))
        storm = cyl("JoveStorm", r * 0.26, 0.0004, segs=12, bevel=0.0, m=mat("PlanetJoveStorm", "#fff0c9", rough=0.2, emit=0.9))
        d = Vector((0.5, -0.8, 0.12)).normalized()
        _aim(storm, d * (r * 0.97), d)
        parts.append(storm)
    elif name == "Tide":
        # Ocean world: white swirls of cloud and its own moonlet on a hair of gold wire.
        cloud = mat("PlanetTideCloud", "#f2fbff", rough=0.3, emit=0.6)
        for j, (rx, ry, rz) in enumerate(((35, 0, 20), (-28, 40, 70), (80, 12, 130))):
            parts.append(torus(f"TideCloud{j}", r * 1.008, 0.00045, rot=rad(rx, ry, rz), m=cloud, major_segs=20, minor_segs=4,
                               arc=math.radians(150), start=math.radians(40 * j)))
        orbit = r + 0.0034
        moonlet = [sphere("MoonletBody", 0.0016, (0, orbit, 0), m=mat("PlanetMoonlet", "#fff1c0", rough=0.3, emit=0.8), segs=10, rings=6),
                   torus("MoonletWire", orbit, 0.00022, rot=rad(0, 90, 0), m=mat("Trim"), major_segs=28, minor_segs=3)]
    elif name == "Ember":
        # Lava world: a dark crust with glowing cracks and pools.
        lava = mat("PlanetEmberLava", "#ff7a1f", rough=0.3, emit=2.4)
        for j, (rx, ry, rz, arc) in enumerate(((0, 0, 0, 200), (70, 20, 40, 160), (-50, 60, 100, 140), (20, -70, 10, 120), (110, 10, 150, 110))):
            parts.append(torus(f"EmberCrack{j}", r * 1.004, 0.0005, rot=rad(rx, ry, rz), m=lava, major_segs=22, minor_segs=4,
                               arc=math.radians(arc), start=math.radians(37 * j)))
        for j, d in enumerate(((0.6, -0.7, 0.3), (-0.5, -0.6, -0.6), (0.2, 0.5, 0.84))):
            dv = Vector(d).normalized()
            pool = cyl(f"EmberPool{j}", r * 0.2, 0.0004, segs=10, bevel=0.0, m=lava)
            _aim(pool, dv * (r * 0.985), dv)
            parts.append(pool)
    elif name == "Halo":
        # A teal world in a broad, tilted halo of pale gold with a fine outer line.
        halo = mat("PlanetHaloRing", "#ffe9a6", rough=0.25, emit=0.9)
        band = torus("HaloBand", r * 1.42, 0.001, rot=rad(0, 90 - 24, 0), m=halo, major_segs=32, minor_segs=6)
        band.scale = (1.0, 1.0, 0.3)
        parts.append(band)
        parts.append(torus("HaloLine", r * 1.68, 0.00035, rot=rad(0, 90 - 24, 0), m=halo, major_segs=32, minor_segs=4))
        parts.append(torus("HaloStripe", r * 1.006, 0.0004, rot=rad(0, 90 - 24, 0), m=mat("PlanetHaloStripe", "#bff8ee", rough=0.2, emit=0.6),
                           major_segs=20, minor_segs=4))
    elif name == "Jade":
        # A green world with a pale polar cap and a darker belt.
        parts.append(cap("JadeCap", r * 1.012, r * 0.7, mat("PlanetJadeCap", "#f1fff2", rough=0.25, emit=0.7)))
        parts.append(torus("JadeBelt", r * 1.006, 0.0007, rot=rad(18, 0, 0), m=mat("PlanetJadeBelt", "#128a4a", rough=0.25, emit=0.3),
                           major_segs=24, minor_segs=4))
    elif name == "Pearl":
        # A pale cratered moon: dark-rimmed dimples.
        rim = mat("PlanetPearlRim", "#8b79c8", rough=0.4, emit=0.2)
        for j, (d, s) in enumerate((((0.3, -0.9, 0.3), 0.3), ((-0.6, -0.6, -0.5), 0.22), ((0.8, -0.2, -0.56), 0.18), ((-0.2, 0.5, 0.84), 0.26),
                                    ((0.5, 0.7, -0.5), 0.2), ((-0.9, 0.1, 0.42), 0.16))):
            dv = Vector(d).normalized()
            parts.append(_ring(f"PearlRim{j}", tuple(dv * (r * math.sqrt(1.0 - s * s))), tuple(dv), r * s, 0.0004, rim, segs=12, minor_segs=4))
    return parts, moonlet


def armillary(M, groups):
    """Adds the three rings, their planets (and holograms) to `groups`."""
    order = ((0, 1), (1, 1), (2, 1), (0, -1), (1, -1), (2, -1))
    names = ("RingA", "RingB", "RingC")
    for i in range(3):
        world = ring_matrix(i)
        groups[names[i]] = (turn(ring_parts(i, M), world), world, None)
    for k, (i, sign) in enumerate(order):
        world = ring_matrix(i) @ Matrix.Translation((sign * RING_R[i], 0, 0))
        # A ring's second planet is turned half round, so its X still points away from the sun.
        if sign < 0:
            world = world @ Matrix.Rotation(math.pi, 4, "Z")
        parts, moonlet = planet_parts(k)
        turn(parts, world)
        groups[f"Planet{k}"] = (parts, world, names[i])
        groups[f"Planet{k}Holo"] = (holo_copy(parts), world, names[i])
        if moonlet:
            groups["Moonlet"] = (turn(moonlet, world), world, f"Planet{k}")


def latch(M):
    """The meridian's clasp: a gold tongue lying along the left arc's outer
    face behind the top, hinged at its rear end. Returns (parts, hinge)."""
    x = -(ARC_X + ARC_W / 2 + 0.0012)
    mid = (YOKE_IN + YOKE_OUT) / 2
    hinge = Vector(hoop_point(152.0, mid, x))
    free = Vector(hoop_point(136.0, mid, x))
    centre = (hinge + free) / 2
    along = (free - hinge).normalized()
    parts = [obox("LatchTongue", (0.0022, (free - hinge).length + 0.004, 0.0062), tuple(centre), (1, 0, 0), tuple(along), bevel=0.0009, m=M["trim"]),
             xcyl("LatchPin", 0.0026, 0.0034, tuple(hinge), m=M["trim"], segs=10, bevel=0.0006),
             sphere("LatchGem", 0.0021, tuple(free + Vector((-0.0008, 0, 0))), m=M["cell"], segs=10, rings=6)]
    return parts, tuple(hinge)


def build_star_turn():
    reset_scene()
    palette()
    M = weapon_mats("#ffd75e", emit=2.4)
    twinkle = {"A": [], "B": [], "C": [], "mats": [mat(f"StarGlow{c}", "#ffe9a0", rough=0.3, emit=1.6) for c in "ABC"]}

    grip_p, trig, G = grip_parts(M)
    y_trig = G["trigger"][0]
    shell = grip_p + cage(M) + receiver(M, twinkle) + stock(M, twinkle) + forend(M, twinkle) + barrel(M)
    wall_x = -(RAIL_X + RAIL_W / 2)
    lug, charm_point = charm_lug(wall_x, CHARM_Y, BORE_Z - 0.006, M, out=-1.0)
    for p in lug:
        p.data.materials[0] = M["trim"]
    shell += lug
    sight_rear, sight_front = sights_globe(0.0, REAR_SIGHT_Y, FRONT_SIGHT_Y, RAIL_TOP, RAIL_TOP, Z_LINE, M)
    for p in sight_rear + sight_front:
        if p.data.materials[0] == M["dark"]:
            p.data.materials[0] = M["shell"]
    collar, lit = zodiac(M)
    latch_parts, latch_hinge = latch(M)
    decal = [side_emblem("Emblem", star_outline(0.011, 0.0048), -STOCK_HW - 0.0018, -0.075, 0.025, M["decal"], depth=0.003)]

    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, REAR_SIGHT_Y, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, FRONT_SIGHT_Y, RAIL_TOP), None),
        "Cell": (sun_parts(M), SUN, None),
        "Zodiac": (collar, (0, ZODIAC_Y, BORE_Z), None),
        "MoonBall": (moon_ball(M), MOON, None),
        "Latch": (latch_parts, latch_hinge, None),
        "Trigger": (trig, (0, y_trig, REC_Z[0] - 0.004), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    for c in "ABC":
        groups[f"Stars{c}"] = (twinkle[c], (0, 0, 0), None)
    for k, (parts, pivot) in enumerate(lit):
        groups[f"ZodiacLit{k}"] = (parts, pivot, "Zodiac")
    armillary(M, groups)
    empties = {
        "Muzzle": ((0, MUZZLE_Y + 0.006, BORE_Z), None),
        "SightPoint": ((0, REAR_SIGHT_Y, Z_LINE), None),
        "SightMount": ((0, SUN[1], RAIL_TOP), None),
        "EjectPoint": (GATE, None),
        "VentPoint": ((0, SUN[1], SUN[2] + 0.03), None),
        "Gate": (GATE, None),
        "CharmPoint": (charm_point, None),
    }

    # The firing hand: a pistol-grip hold, three fingers round the front strap
    # under the trigger, the index finger on the trigger, the thumb forward
    # along the receiver; the forearm runs back and down to the right elbow.
    th = math.radians(GRIP_TILT)
    gx = (1.0, 0.0, 0.0)
    gy = (0.0, math.cos(th), math.sin(th))
    g_axis = (0.0, -math.sin(th), math.cos(th))
    sx, sy, sz = GRIP_SIZE
    grip_sdf = box_sdf(tuple(Vector(GRIP_LOC) - Vector(gy) * (RIDGE_PAD / 2)), gx, gy,
                       (sx / 2 + GRIP_PAD, sy / 2 + RIDGE_PAD / 2, sz / 2), corner=0.017)
    bow = guard_points(G)
    guard_sdf = [capsule_sdf(bow[k], bow[k + 1], 0.0065) for k in range(len(bow) - 1)]
    trigger_sdf = box_sdf((0.0, y_trig + 0.004, REC_Z[0] - 0.02), (1, 0, 0), (0, 1, 0), (0.007, 0.007, 0.02), corner=0.004)
    # The receiver, the stock's wrist behind it and the housing ahead, as one block over the hand.
    body_sdf = box_sdf((0, 0.0, (REC_Z[0] + REC_Z[1]) / 2), (1, 0, 0), (0, 1, 0), (REC_HW + 0.002, 0.13, (REC_Z[1] - REC_Z[0]) / 2), corner=0.006)
    centre_r = tuple(Vector(GRIP_LOC) + Vector(g_axis) * R_HAND_UP)
    hand_r = grip_hand("R", centre_r, g_axis, R_FOREARM, M, [grip_sdf], scale=HAND_SCALE, squeeze=0.0, roll=R_ROLL, tilt=R_TILT,
                       extra_obstacles=[trigger_sdf, body_sdf] + guard_sdf, finger_flex={"Index": INDEX_FLEX},
                       thumb_flex=THUMB_FLEX_R, thumb_dir=THUMB_DIR_R)
    # The support hand under the forend: palm on its lower left, fingers
    # under it and up its right side to the top edge, the thumb forward along
    # its left; the rails above stop the fingertips curling over the top.
    fore_z = (FORE_Z[0] + FORE_Z[1]) / 2
    fore_c = (0.0, FORE_HAND_Y, fore_z)
    fore = [box_sdf((0.0, (FORE_Y[0] + FORE_Y[1]) / 2, fore_z), (1, 0, 0), (0, 1, 0),
                    (FORE_HW + 0.002, (FORE_Y[1] - FORE_Y[0]) / 2, (FORE_Z[1] - FORE_Z[0]) / 2 + 0.002), corner=0.011)]
    over = [box_sdf((0, fore_c[1], BORE_Z), (1, 0, 0), (0, 1, 0), (RAIL_X + RAIL_W / 2 + 0.0015, 0.2, RAIL_H / 2 + 0.0015), corner=0.002)]
    hand_l = grip_hand("L", fore_c, (0, 1, 0), L_FOREARM, M, fore, scale=HAND_SCALE, squeeze=0.15, roll=FORE_ROLL, tilt=FORE_TILT,
                       extra_obstacles=over, thumb_dir=FORE_THUMB, thumb_len=FORE_THUMB_LEN)
    add_hand(groups, empties, hand_r, "GripMain", "Shell")
    add_hand(groups, empties, hand_l, "GripFore", "Shell")
    finish("star_turn", groups, empties)


if __name__ == "__main__":
    build_star_turn()
