"""First-person viewmodel of the Grand Prize (update 25 secondary, the reward
for clearing Demolition Derby): a gold-plated .50 hand cannon, the prize at
the very top of the prize wall. A heavy slab-sided gold slide and barrel
under a full-length sight rib, a squared compensator with flame ports, a row
of carnival marquee bulbs set into each flank of the barrel, royal-red grip
panels with a gold star medallion, gold scrollwork on the slide, and a blue
first-prize rosette hanging from a lanyard ring at the butt. Held in two
hands (hand_kit.py grip_hand, human sized): the right hand on the grip with
its index finger on the trigger, the left hand wrapped over its fingers.

Same conventions and node contract as build_weapons.py (documented at the
top of weapon_kit.py): origin at the top of the grip, pointing along +Y, its
own palette (set before weapon_mats, so the shared material names stay and
every finish, cell, decal and charm works). Its moving parts are driven by
scripts/weapons/views/grand_prize_view.gd and the reload by
scripts/weapons/reloads/grand_prize_reload.gd:

  Slide       the gold slide (recoils back along -Y on a shot, locks back on empty)
  Mag         the magazine: its body in the grip and the gold base plate with a ruby
  CellHolo    the reload's hologram magazine (hidden)
  Cell        the marquee bulbs along both flanks of the barrel
  Ribbon      the prize rosette and its two tails (swings about its lanyard ring)
  Trigger     the trigger

    python art/blender/build_weapons_grand_prize.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403

HAND_SCALE = 0.8
## The slide and barrel: one slab section (bottom, top), the slide's length and the barrel's.
SLIDE_Y = (-0.084, 0.086)
BARREL_Y = (0.086, 0.252)
BODY_Z = (0.026, 0.088)
SLIDE_W = 0.054
BARREL_W = 0.05
## The sight rib over both (its top is the rail an optic sits on).
RAIL_TOP = 0.1
RIB_W = 0.022
## The compensator and the bore line.
COMP_Y = (0.252, 0.304)
BORE_Z = 0.058
## The frame under the slide (its underside is where the grip meets it).
FRAME_BOTTOM = -0.03
GRIP_LOC = (0.0, -0.036, -0.116)
GRIP_TILT = -15.0
GRIP_SIZE = (0.064, 0.09, 0.19)
## A short trigger guard: it brings the trigger back within the index finger's reach.
GUARD_LEN = 0.06
## The guard's bow: its bottom (where it ends, under the trigger's toe) and radius.
GUARD_Z = FRAME_BOTTOM - 0.047
GUARD_R = 0.028
## The marquee bulbs on each flank of the barrel.
BULBS = 4
BULB_Z = 0.052
## The lanyard ring at the back of the butt (the rosette's pivot).
LANYARD = (0.0, -0.096, -0.212)
## Arms: forearms toward the elbows (weapon space: +X right, +Y forward, +Z up).
FOREARM_R = (0.3, -0.85, -0.45)
FOREARM_L = (-0.3, -0.85, -0.45)
## How the palms lie round the grip (degrees about its axis) and the knuckle lean.
ROLL_R = -30.0
ROLL_L = -37.0
TILT_R = 15.0
TILT_L = 15.0
## The right index finger: its knuckle's fixed flex (the other joints close onto the trigger).
INDEX_FLEX = (18.0, None, None)
## The right thumb: laid forward along the frame's right side, under the slide
## (the grip is too broad for it to reach round to the left), held straight.
THUMB_FLEX_R = (0.0, 5.0, 5.0)
THUMB_DIR_R = (0.3, 0.93, 0.18)
SQUEEZE = 0.12
## Where each hand closes on the grip, up its axis from the grip's middle (right, left).
GRIP_AT = (0.042, 0.012)
## How far the grip's panels, studs and medallions stand off its core: the
## hands close on that outline, not the bare core.
GRIP_PAD = 0.0066


def palette():
    """Prize gold, royal red, polished highlights, near-black ports, rosette blue."""
    mat("Shell", "#ffc63a", rough=0.32, metal=0.25)
    mat("Trim", "#b8142c", rough=0.42)
    mat("GunDark", "#22161c", rough=0.5, metal=0.2)
    mat("GunSteel", "#fff0c0", rough=0.26, metal=0.3)
    mat("GunPink", "#2a5bd8", rough=0.45)


def scroll(name, x, centre, r0, r1, start, sweep, m, steps=22, radius=0.0011):
    """One gold scroll on a flat flank at x: a spiral in the YZ plane from
    radius r0 at angle `start` to r1 after `sweep` degrees."""
    cy, cz = centre
    pts = []
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(start + sweep * t)
        r = r0 + (r1 - r0) * t
        pts.append((x, cy + math.cos(a) * r, cz + math.sin(a) * r))
    return tube(name, pts, radius, m=m, segs=6, radius_end=radius * 0.6)


def engraving(prefix, x, m):
    """The scrollwork on one flank of the slide: two facing curls and a vine between."""
    return [
        scroll(prefix + "CurlA", x, (-0.02, 0.058), 0.014, 0.003, 200, 500, m),
        scroll(prefix + "CurlB", x, (0.044, 0.058), 0.012, 0.003, -20, -480, m),
        tube(prefix + "Vine", [(x, -0.006, 0.05), (x, 0.012, 0.062), (x, 0.03, 0.05)], 0.0011, m=m, segs=6),
        sphere(prefix + "Leaf", 0.0028, (x, 0.012, 0.063), scale=(0.4, 1.5, 0.8), m=m, segs=8, rings=4),
    ]


def slide(M, gold, red):
    """The slide: slab sides, chamfered top, rear serrations, the ejection port on
    the right, a red inlay and the scrollwork on the left, a star on its back."""
    y0, y1 = SLIDE_Y
    z0, z1 = BODY_Z
    parts = [
        side_profile("SlideBody", [(y0, z0), (y1, z0), (y1, z1 - 0.006), (y1 - 0.006, z1), (y0 + 0.008, z1), (y0, z1 - 0.01)],
                     SLIDE_W, (0, 0, 0), M["shell"], bevel=0.005),
        box("SlideInlayL", (0.002, 0.07, 0.006), (-SLIDE_W / 2 - 0.0004, 0.012, 0.038), bevel=0.0, m=red),
        box("SlideInlayR", (0.002, 0.04, 0.006), (SLIDE_W / 2 + 0.0004, -0.03, 0.038), bevel=0.0, m=red),
        box("EjectPort", (0.004, 0.05, 0.018), (SLIDE_W / 2 + 0.0002, 0.04, 0.07), bevel=0.001, m=M["dark"]),
        ycyl("EjectCase", 0.008, 0.03, 0.04, z=0.069, x=SLIDE_W / 2 - 0.004, m=M["steel"], segs=12, bevel=0.001),
        box("SlideBack", (SLIDE_W - 0.012, 0.004, 0.04), (0, y0 - 0.0005, 0.056), bevel=0.002, m=red),
        star("SlideStar", 0.011, 0.003, (0, y0 - 0.002, 0.056), rot=rad(90, 0, 0), m=gold, inner=0.0048),
    ]
    for i in range(6):
        y = y0 + 0.012 + i * 0.008
        for side in (-1, 1):
            parts.append(box(f"Serration{i}{side}", (0.003, 0.0035, 0.046), (side * (SLIDE_W / 2 + 0.0002), y, 0.059),
                             rot=rad(-8, 0, 0), bevel=0.0, m=M["dark"]))
    parts += engraving("EngraveL", -SLIDE_W / 2 - 0.0006, gold)
    return parts


def barrel(M, gold):
    """The static front: the barrel slab, its flank channels for the bulbs, the
    sight rib over slide and barrel, and the ported compensator."""
    y0, y1 = BARREL_Y
    z0, z1 = BODY_Z
    parts = [
        side_profile("BarrelBody", [(y0, z0 + 0.004), (y1, z0 + 0.004), (y1, z1 - 0.005), (y1 - 0.005, z1), (y0, z1)],
                     BARREL_W, (0, 0, 0), M["shell"], bevel=0.005),
        # The chamber hood the slide uncovers when it runs back.
        box("ChamberHood", (0.036, 0.06, 0.05), (0, y0 - 0.03, 0.057), bevel=0.004, m=M["steel"]),
        # The rib: a full-length flat bar, with windows along its front half.
        box("Rib", (RIB_W, COMP_Y[0] + 0.004 - SLIDE_Y[0] - 0.004, RAIL_TOP - z1 - 0.0005),
            (0, (COMP_Y[0] + SLIDE_Y[0]) / 2, (RAIL_TOP + z1) / 2), bevel=0.002, m=M["shell"]),
        box("RibTop", (RIB_W - 0.004, 0.11, 0.0012), (0, 0.03, RAIL_TOP - 0.0004), bevel=0.0, m=M["dark"]),
    ]
    for k in range(5):
        y = 0.104 + k * 0.03
        for side in (-1, 1):
            parts.append(box(f"RibWindow{k}{side}", (0.002, 0.016, 0.006), (side * RIB_W / 2, y, (RAIL_TOP + z1) / 2), bevel=0.0, m=M["dark"]))
    for k in range(4):
        parts.append(box(f"RibSlot{k}", (RIB_W + 0.0006, 0.004, 0.003), (0, -0.01 + k * 0.026, RAIL_TOP - 0.004), bevel=0.0, m=M["dark"]))
    # A dark channel along each flank that the bulbs sit in, gold collars between them.
    for side in (-1, 1):
        x = side * BARREL_W / 2
        parts.append(box(f"BulbChannel{side}", (0.004, 0.124, 0.016), (x, 0.178, BULB_Z), bevel=0.002, m=M["dark"]))
        parts.append(box(f"BarrelInlay{side}", (0.0024, 0.15, 0.003), (x, 0.17, 0.074), bevel=0.0, m=M["trim"]))
        for k in range(BULBS + 1):
            parts.append(box(f"BulbCollar{side}{k}", (0.005, 0.002, 0.016), (x, 0.118 + k * 0.03, BULB_Z), bevel=0.0, m=gold))
    # The compensator: squared, a little bigger than the barrel, flame ports on its sides and top.
    c0, c1 = COMP_Y
    parts += [
        box("Comp", (BARREL_W + 0.006, c1 - c0, z1 - z0 + 0.004), (0, (c0 + c1) / 2, (z0 + z1) / 2 + 0.002), bevel=0.006, m=M["shell"]),
        box("CompBand", (BARREL_W + 0.0074, 0.006, z1 - z0 + 0.0054), (0, c0 + 0.004, (z0 + z1) / 2 + 0.002), bevel=0.002, m=M["trim"]),
        ycyl("CompBore", 0.0118, 0.006, c1 + 0.0004, z=BORE_Z, m=M["dark"], segs=20, bevel=0.0),
        ring("CompCrown", 0.0128, 0.0018, c1 + 0.0012, z=BORE_Z, m=M["steel"], segs=24),
    ]
    for k in range(3):
        y = c0 + 0.016 + k * 0.012
        parts.append(box(f"CompTopPort{k}", (0.03, 0.006, 0.004), (0, y, z1 + 0.0042), bevel=0.0, m=M["dark"]))
        for side in (-1, 1):
            parts.append(box(f"CompSidePort{k}{side}", (0.004, 0.006, 0.03), (side * (BARREL_W / 2 + 0.003), y, BORE_Z), bevel=0.0, m=M["dark"]))
    return parts


def frame_parts(M, gold):
    """The frame under the slide: the beavertail over the web of the hand, the
    dust cover forward with an accessory rail under it, controls and pins."""
    return [
        side_profile("Frame", [(-0.07, FRAME_BOTTOM), (0.204, FRAME_BOTTOM), (0.214, -0.012), (0.214, BODY_Z[0]), (-0.07, BODY_Z[0]),
                               (-0.1, 0.016), (-0.104, 0.004), (-0.09, -0.006)], 0.05, (0, 0, 0), M["shell"], bevel=0.006),
        box("FrameStripeL", (0.002, 0.2, 0.004), (-0.0252, 0.09, 0.016), bevel=0.0, m=M["trim"]),
        box("FrameStripeR", (0.002, 0.2, 0.004), (0.0252, 0.09, 0.016), bevel=0.0, m=M["trim"]),
        box("DustRail", (0.034, 0.09, 0.008), (0, 0.16, FRAME_BOTTOM - 0.003), bevel=0.002, m=M["dark"]),
        box("SlideStop", (0.004, 0.034, 0.008), (-0.0262, 0.03, 0.02), bevel=0.002, m=M["steel"]),
        box("MagRelease", (0.006, 0.012, 0.012), (-0.026, 0.0, -0.018), bevel=0.003, m=M["steel"]),
        box("SafetyLever", (0.006, 0.022, 0.008), (-0.0262, -0.062, 0.016), bevel=0.002, m=gold),
    ] + bolts("FramePin", [(-0.025, 0.11, -0.012), (0.025, 0.11, -0.012), (-0.025, -0.05, -0.016), (0.025, -0.05, -0.016)],
              M["steel"], radius=0.0034, height=0.003)


def grip_dress(G, M, gold):
    """The gold star medallion on each grip panel, and the lanyard ring at the butt."""
    fr = G["frame"]
    sx = G["size"][0]
    parts = []
    for side in (-1, 1):
        at = fpt(fr, side * (sx / 2 + 0.004), 0.004, 0.018)
        parts.append(cyl(f"Medallion{side}", 0.014, 0.003, tuple(at), rot=rad(0, 90, 0), segs=24, bevel=0.001, m=gold))
        parts.append(star(f"MedalStar{side}", 0.0105, 0.0016, tuple(fpt(fr, side * (sx / 2 + 0.0058), 0.004, 0.018)),
                          rot=(G["tilt"], side * math.pi / 2, 0), m=M["steel"], inner=0.0046))
    parts.append(torus("LanyardRing", 0.0065, 0.0018, LANYARD, rot=rad(0, 90, 0), m=gold, major_segs=16, minor_segs=5))
    parts.append(box("LanyardLug", (0.008, 0.012, 0.01), (0, LANYARD[1] + 0.008, LANYARD[2] + 0.009), bevel=0.002, m=gold))
    return parts


def magazine(G, M, gold, ruby):
    """The magazine: a body inside the grip and the base plate under it (gold, a ruby set in its front)."""
    fr = G["frame"]
    half = G["size"][2] / 2
    t = (G["tilt"], 0, 0)
    return [
        box("MagBody", (0.03, 0.06, 0.17), tuple(fpt(fr, 0, 0.006, -0.012)), rot=t, bevel=0.006, m=M["dark"]),
        box("MagBase", (0.07, 0.098, 0.018), tuple(fpt(fr, 0, 0.0, -half - 0.009)), rot=t, bevel=0.007, m=gold),
        box("MagBaseLip", (0.056, 0.084, 0.006), tuple(fpt(fr, 0, 0.0, -half - 0.02)), rot=t, bevel=0.002, m=M["trim"]),
        sphere("MagRuby", 0.0062, tuple(fpt(fr, 0, 0.049, -half - 0.009)), scale=(1, 0.6, 1), m=ruby, segs=12, rings=8),
    ]


def rosette(M, gold):
    """The first-prize rosette hanging from the lanyard ring: two tails, the
    pleated blue ring, a gold centre with a red star. Built hanging straight
    down (pivot = the ring)."""
    x, y, z = LANYARD
    blue = M["pink"]
    cz = z - 0.032
    parts = [tube("RosetteHanger", [(x, y, z - 0.004), (x, y - 0.001, cz + 0.02)], 0.0016, m=gold, segs=6)]
    for k in range(16):
        a = math.tau * k / 16
        parts.append(box(f"Pleat{k}", (0.0035, 0.0075, 0.012), (x, y + math.cos(a) * 0.0145, cz + math.sin(a) * 0.0145),
                         rot=(a + math.pi / 2, 0, 0), bevel=0.0, m=blue))
    parts += [
        cyl("RosetteBack", 0.017, 0.003, (x, y, cz), rot=rad(0, 90, 0), segs=24, bevel=0.0, m=blue),
        cyl("RosetteCentre", 0.0095, 0.006, (x, y, cz), rot=rad(0, 90, 0), segs=20, bevel=0.0015, m=gold),
    ]
    for side in (-1, 1):
        parts.append(star(f"RosetteStar{side}", 0.0068, 0.0012, (x + side * 0.0031, y, cz), rot=(0, side * math.pi / 2, 0), m=M["trim"], inner=0.003))
        # The tails: ribbons hanging down from behind the rosette, notched at the ends.
        parts.append(tube(f"Tail{side}", [(x, y + side * 0.004, cz - 0.006), (x, y + side * 0.009, cz - 0.03), (x, y + side * 0.012, cz - 0.046)],
                          0.0042, m=blue, segs=4, radius_end=0.0048))
    return parts


def guard_points(G):
    """The guard bow's centre line: from its open end under the trigger's toe,
    round the front, up to the frame."""
    y1 = G["trigger"][0] + GUARD_LEN * 0.6
    r = GUARD_R
    pts = []
    for k in range(6):
        a = math.radians(-90 + 18 * k)
        pts.append((0, y1 - r + math.cos(a) * r, GUARD_Z + r + math.sin(a) * r))
    pts.append((0, y1, FRAME_BOTTOM + 0.006))
    return pts


def spur_guard(G, M, gold):
    """The trigger guard: an open bow round the front of the trigger, hung from
    the frame and ending under the trigger's toe in a gold ball (no strap back
    to the grip: the middle finger wraps the grip just under the trigger)."""
    pts = guard_points(G)
    return [tube("Guard", pts, 0.0065, m=M["dark"], segs=10),
            sphere("GuardSpur", 0.0078, pts[0], m=gold, segs=12, rings=8)]


def hands(G, M):
    """Both hands on the grip, human sized: the right hand closed round the grip
    with its index finger on the trigger, the left wrapped over its fingers."""
    th = G["tilt"]
    up = Vector((0.0, -math.sin(th), math.cos(th)))
    fwd = Vector((0.0, math.cos(th), math.sin(th)))
    loc = Vector(GRIP_LOC)
    sx, sy, sz = GRIP_SIZE
    grip_box = box_sdf(tuple(loc), (1, 0, 0), tuple(fwd), (sx / 2 + GRIP_PAD, sy / 2, sz / 2), corner=0.02)
    pts = guard_points(G)
    guard = [capsule_sdf(pts[k], pts[k + 1], 0.0065) for k in range(len(pts) - 1)]
    y_trig, _z_trig = G["trigger"]
    trigger = box_sdf((0.0, y_trig + 0.004, FRAME_BOTTOM - 0.02), (1, 0, 0), (0, 1, 0), (0.007, 0.007, 0.02), corner=0.004)
    body = box_sdf((0.0, 0.07, (FRAME_BOTTOM + BODY_Z[0]) / 2), (1, 0, 0), (0, 1, 0), (0.025, 0.18, (BODY_Z[0] - FRAME_BOTTOM) / 2), corner=0.006)
    c_r = loc + up * GRIP_AT[0]
    right = grip_hand("R", tuple(c_r), tuple(up), FOREARM_R, M, [grip_box], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_R, tilt=TILT_R,
                      extra_obstacles=[trigger, body] + guard, finger_flex={"Index": INDEX_FLEX}, thumb_flex=THUMB_FLEX_R, thumb_dir=THUMB_DIR_R)
    # The left hand closes round the grip with the right hand's fingers on its front and left side.
    pad = HAND_SCALE * 2 * FINGER_R
    over = box_sdf(tuple(loc + fwd * (pad * 0.5) + Vector((-pad * 0.3, 0, 0))), (1, 0, 0), tuple(fwd),
                   (sx / 2 + GRIP_PAD + pad * 0.3, sy / 2 + pad * 0.5, sz / 2), corner=0.022)
    c_l = loc + up * GRIP_AT[1]
    left = grip_hand("L", tuple(c_l), tuple(up), FOREARM_L, M, [over], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_L, tilt=TILT_L,
                     extra_obstacles=[body] + guard)
    return right, left


def build_grand_prize():
    reset_scene()
    palette()
    M = weapon_mats("#ffd75e", emit=2.2)
    gold = mat("PrizeGold", "#ffe070", rough=0.22, metal=0.35)
    ruby = mat("Ruby", "#ff2a4a", rough=0.15, emit=0.8)
    red = M["trim"]

    grip_parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=FRAME_BOTTOM, guard_len=GUARD_LEN, panel="trim")
    trig = [p for p in grip_parts if p.name in ("Trigger", "TriggerToe")]
    grip_parts = [p for p in grip_parts if p not in trig and "GripCapLight" not in p.name and p.name != "Guard"]
    grip_parts += spur_guard(G, M, gold)
    for p in trig:
        p.data.materials[0] = M["steel"]
        p.name = "Gold" + p.name     # the export node takes the name "Trigger"
    y_trig = G["trigger"][0]
    z_line = RAIL_TOP + SIGHT_HEIGHT

    shell = grip_parts + barrel(M, gold) + frame_parts(M, gold) + grip_dress(G, M, gold)
    lug, charm_point = charm_lug(-0.025, 0.168, -0.014, M, out=-1.0)
    shell += lug
    sight_rear, sight_front = sights_notch(0.0, -0.066, 0.236, RAIL_TOP, RAIL_TOP, z_line, M, gap=0.014)

    # The marquee bulbs (the Cell): half sunk in their channels, both flanks.
    cell = []
    for side in (-1, 1):
        for k in range(BULBS):
            cell.append(sphere(f"Bulb{side}{k}", 0.0052, (side * (BARREL_W / 2 + 0.0008), 0.133 + k * 0.03, BULB_Z), scale=(0.7, 1, 1),
                               m=M["cell"], segs=12, rings=8))
    mag = magazine(G, M, gold, ruby)
    holo = holo_copy(mag)
    decal = [side_emblem("Emblem", star_outline(0.012, 0.0052), -BARREL_W / 2 - 0.002, 0.2, 0.074, M["decal"], depth=0.003)]
    right, left = hands(G, M)
    mag_pivot = tuple(fpt(G["frame"], 0, 0, -0.04))
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, -0.066, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, 0.236, RAIL_TOP), None),
        "Slide": (slide(M, gold, red), (0, 0, 0.056), None),
        "Mag": (mag, mag_pivot, None),
        "CellHolo": (holo, mag_pivot, None),
        "Cell": (cell, (0, 0.18, BULB_Z), None),
        "Ribbon": (rosette(M, gold), LANYARD, None),
        "Trigger": (trig, (0, y_trig, FRAME_BOTTOM - 0.004), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    empties = {
        "Muzzle": ((0, COMP_Y[1] + 0.006, BORE_Z), None),
        "SightPoint": ((0, -0.066, z_line), None),
        "SightMount": ((0, 0.03, RAIL_TOP), None),
        "EjectPoint": ((SLIDE_W / 2 + 0.004, 0.04, 0.072), None),
        "VentPoint": ((0, COMP_Y[0] + 0.028, BODY_Z[1] + 0.008), None),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, right, "GripMain", "Shell")
    add_hand(groups, empties, left, "GripSupport", "Shell")
    finish("grand_prize", groups, empties)


if __name__ == "__main__":
    build_grand_prize()
