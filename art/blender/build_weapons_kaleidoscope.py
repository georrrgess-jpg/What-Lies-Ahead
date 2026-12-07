"""First-person viewmodel of the Kaleidoscope (secondary, the reward for
clearing Bone Catacombs): a chunky brass-and-glass prism hand cannon. Its
barrel is a hexagonal kaleidoscope tube of coloured glass tiles in brass
ribs, a rainbow that winds round it band by band, with a glowing jewel on
each face of its middle band and a faceted lens in its brass crown. Behind
the tube, in an open window of the frame, sits the cartridge: a glass drum
holding five heavy glass marbles round its axis like a revolver's cylinder.
A brass receiver with a kaleidoscope eyepiece at its back, a short top rail,
pistol sights, a dark grip with brass medallions. Held in two hands
(hand_kit.py grip_hand, human sized): the right hand on the grip with its
index finger on the trigger, the left wrapped over its fingers.

Same conventions and node contract as build_weapons.py (documented at the
top of weapon_kit.py): origin at the top of the grip, pointing along +Y, its
own palette (set before weapon_mats, so the shared material names stay and
every finish, cell, decal and charm works). Its moving parts are driven by
scripts/weapons/views/kaleidoscope_view.gd and the reload by
scripts/weapons/reloads/kaleidoscope_reload.gd:

  Tube        the kaleidoscope barrel: glass tiles, ribs, collars, crown and
              lens (turns about the bore; unscrews forward on a reload)
  Facet0..5   the jewel on each face of the tube's middle band (children of
              Tube): they light one by one as a reload finishes
  Cell        the cartridge drum (glowing glass, brass end rings), turning a
              fifth of a turn per shot
  Marble0..4  the five marbles in the drum (children of Cell), one per round
  CellHolo    the reload's hologram cartridge (hidden)
  Trigger     the trigger

    python art/blender/build_weapons_kaleidoscope.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403

HAND_SCALE = 0.8
## The bore line, the receiver (a slab behind the cartridge window) and its width.
BORE_Z = 0.06
RECV_Y = (-0.09, 0.052)
RECV_Z = (0.02, 0.1)
RECV_W = 0.058
## The open window the cartridge drum sits in, and the static collar the tube screws into.
WINDOW_Y = (0.052, 0.118)
COLLAR_Y = (0.118, 0.134)
COLLAR_R = 0.046
## The cartridge drum: radius, its length, the marbles' circle and size, how many.
DRUM_R = 0.034
DRUM_Y = (0.056, 0.114)
MARBLE_RING = 0.0215
MARBLE_R = 0.0112
MARBLES = 5
## The kaleidoscope tube: hexagonal, its apothem, length, bands of tiles, the crown.
TUBE_Y = (0.134, 0.338)
TUBE_A = 0.031
BANDS = 3
CROWN_Y = (0.338, 0.37)
CROWN_R = 0.04
SIDES = 6
## The frame under it all, the top rail and the sights.
FRAME_W = 0.054
FRAME_BOTTOM = -0.03
FRAME_FRONT = 0.134
RAIL_TOP = 0.112
RAIL_Y = (-0.06, 0.06)
REAR_SIGHT_Y = -0.075
FRONT_SIGHT_Y = (COLLAR_Y[0] + COLLAR_Y[1]) / 2
## The kaleidoscope eyepiece at the back of the receiver.
EYEPIECE_Z = 0.062
GRIP_LOC = (0.0, -0.036, -0.116)
GRIP_TILT = -15.0
GRIP_SIZE = (0.064, 0.09, 0.19)
GUARD_LEN = 0.06
GUARD_Z = FRAME_BOTTOM - 0.047
GUARD_R = 0.028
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
## The right thumb lies forward along the frame's right side, held straight.
THUMB_FLEX_R = (0.0, 5.0, 5.0)
THUMB_DIR_R = (0.3, 0.93, 0.18)
## The left thumb lies along the right thumb instead of curling over it.
THUMB_FLEX_L = (-15.0, 40.0, 10.0)
SQUEEZE = 0.0
## Where each hand closes on the grip, up its axis from the grip's middle (right, left).
GRIP_AT = (0.042, 0.012)
## How far the grip's panels and studs stand off its core: the hands close on that outline.
GRIP_PAD = 0.0066
RIDGE_PAD = 0.0048
## The glass colours, round the spectrum (each band of the tube starts one further on).
SPECTRUM = ["#ff3b5c", "#ff9a2e", "#ffe14a", "#3ddc84", "#3d8bff", "#b25cff"]


def palette():
    """Polished brass shell, oxblood trim, dark walnut, bright brass highlights, ice-glass."""
    mat("Shell", "#d9a441", rough=0.3, metal=0.45)
    mat("Trim", "#7a2236", rough=0.42)
    mat("GunDark", "#2a1c1a", rough=0.5, metal=0.2)
    mat("GunSteel", "#ffe7a6", rough=0.24, metal=0.5)
    mat("GunPink", "#c9fbff", rough=0.2, emit=0.6)


def face(a):
    """Outward normal and tangent (round the bore, XZ) of the face at `a` radians."""
    return (math.cos(a), 0.0, math.sin(a)), (-math.sin(a), 0.0, math.cos(a))


def tube_parts(M, glass, gems):
    """The kaleidoscope barrel: BANDS rings of SIDES glass tiles in a hexagon,
    brass ribs along the corners, brass collars between the bands, the crown
    with its prism teeth and the faceted lens. Returns (tube parts, facets)."""
    y0, y1 = TUBE_Y
    side = 2 * TUBE_A * math.tan(math.pi / SIDES)
    band = (y1 - y0) / BANDS
    parts = []
    for b in range(BANDS):
        yc = y0 + band * (b + 0.5)
        for i in range(SIDES):
            n, t = face(math.tau * i / SIDES)
            c = (n[0] * TUBE_A, yc, BORE_Z + n[2] * TUBE_A)
            parts.append(obox(f"Tile{b}{i}", (side * 0.98, band - 0.006, 0.006), c, t, (0, 1, 0), bevel=0.0015, m=glass[(i + b) % SIDES]))
    r_corner = TUBE_A / math.cos(math.pi / SIDES)
    for i in range(SIDES):
        a = math.tau * (i + 0.5) / SIDES
        parts.append(ycyl(f"Rib{i}", 0.0034, y1 - y0, (y0 + y1) / 2, x=math.cos(a) * r_corner, z=BORE_Z + math.sin(a) * r_corner,
                          m=M["shell"], segs=8, bevel=0.001))
    for b in range(BANDS + 1):
        y = y0 + band * b
        parts.append(ycyl(f"Collar{b}", r_corner + 0.004, 0.008 if 0 < b < BANDS else 0.012, y + (0.004 if b == 0 else 0.0),
                          z=BORE_Z, m=M["shell"], segs=24, bevel=0.0015))
    parts.append(ycyl("Thread", r_corner + 0.001, 0.006, y0 - 0.002, z=BORE_Z, m=M["steel"], segs=24, bevel=0.001))
    c0, c1 = CROWN_Y
    parts += [
        ycyl("Crown", CROWN_R, c1 - c0, (c0 + c1) / 2, z=BORE_Z, m=M["shell"], segs=SIDES * 2, bevel=0.004, radius_top=CROWN_R - 0.006),
        ycyl("CrownBand", CROWN_R + 0.002, 0.007, c0 + 0.006, z=BORE_Z, m=M["trim"], segs=SIDES * 2, bevel=0.0015),
        ycyl("LensSeat", CROWN_R - 0.01, 0.004, c1 + 0.0006, z=BORE_Z, m=M["dark"], segs=24, bevel=0.0),
        ycyl("Lens", CROWN_R - 0.013, 0.008, c1 + 0.003, z=BORE_Z, m=M["pink"], segs=SIDES, bevel=0.002, radius_top=0.012),
    ]
    for i in range(SIDES):
        a = math.tau * (i + 0.5) / SIDES
        at = (math.cos(a) * (CROWN_R - 0.004), c1 + 0.003, BORE_Z + math.sin(a) * (CROWN_R - 0.004))
        parts.append(cyl(f"CrownTooth{i}", 0.0058, 0.012, at, rot=rad(-90, 0, 0), segs=4, bevel=0.0008, m=M["steel"], radius_top=0.0008))
    # The jewels on the middle band's faces (their own nodes: they light on a reload).
    facets = []
    yc = y0 + band * 1.5
    for i in range(SIDES):
        n, t = face(math.tau * i / SIDES)
        c = (n[0] * (TUBE_A + 0.004), yc, BORE_Z + n[2] * (TUBE_A + 0.004))
        facets.append(([obox(f"Gem{i}", (0.009, 0.024, 0.004), c, t, (0, 1, 0), bevel=0.0012, m=gems[(i + 3) % SIDES])], c))
    return parts, facets


def drum_parts(M):
    """The cartridge: a glowing glass core between two brass end plates, the
    marbles sitting in the open between them like a revolver's chambers."""
    y0, y1 = DRUM_Y
    yc = (y0 + y1) / 2
    parts = [
        ycyl("DrumCore", 0.0105, y1 - y0 - 0.006, yc, z=BORE_Z, m=M["cell"], segs=SIDES * 2, bevel=0.002),
        ycyl("DrumPlateR", DRUM_R, 0.005, y0 + 0.0025, z=BORE_Z, m=M["shell"], segs=30, bevel=0.0015),
        ycyl("DrumPlateF", DRUM_R, 0.005, y1 - 0.0025, z=BORE_Z, m=M["shell"], segs=30, bevel=0.0015),
        ycyl("DrumHub", 0.006, y1 - y0 + 0.004, yc, z=BORE_Z, m=M["steel"], segs=12, bevel=0.0015),
    ]
    # Thin brass spokes between the plates, one between each pair of marbles.
    for i in range(MARBLES):
        a = math.pi / 2 + math.tau * (i + 0.5) / MARBLES
        parts.append(ycyl(f"DrumSpoke{i}", 0.0028, y1 - y0 - 0.004, yc, x=math.cos(a) * (DRUM_R - 0.004), z=BORE_Z + math.sin(a) * (DRUM_R - 0.004),
                          m=M["shell"], segs=8, bevel=0.0008))
    return parts


def marble_at(i):
    """Centre of marble i in the drum (marble 0 at the top, by the bore)."""
    a = math.pi / 2 + math.tau * i / MARBLES
    return (math.cos(a) * MARBLE_RING, (DRUM_Y[0] + DRUM_Y[1]) / 2, BORE_Z + math.sin(a) * MARBLE_RING)


def marble(i, gems, M):
    """One glass marble: a coloured ball with a pale swirl band round it."""
    c = marble_at(i)
    return [sphere(f"MarbleBall{i}", MARBLE_R, c, m=gems[(i * 2) % SIDES], segs=16, rings=10),
            torus(f"MarbleSwirl{i}", MARBLE_R * 0.8, 0.0022, c, rot=rad(30 + 25 * i, 40, 0), m=M["pink"], major_segs=16, minor_segs=4)]


def receiver(M, glass):
    """The brass receiver: a slab with a chamfered back, oxblood inlays, the
    kaleidoscope eyepiece at its back, the top and bottom straps round the
    cartridge window and the static collar the tube screws into."""
    y0, y1 = RECV_Y
    z0, z1 = RECV_Z
    wy = (WINDOW_Y[0] + WINDOW_Y[1]) / 2
    wl = WINDOW_Y[1] - WINDOW_Y[0] + 0.01
    parts = [
        side_profile("Receiver", [(y0, z0), (y1, z0), (y1, z1), (y0 + 0.016, z1), (y0, z1 - 0.018)], RECV_W, (0, 0, 0), M["shell"], bevel=0.005),
        box("InlayL", (0.002, 0.13, 0.008), (-RECV_W / 2 - 0.0004, -0.02, 0.031), bevel=0.0, m=M["trim"]),
        box("InlayR", (0.002, 0.13, 0.008), (RECV_W / 2 + 0.0004, -0.02, 0.031), bevel=0.0, m=M["trim"]),
        cyl("Eyepiece", 0.019, 0.012, (0, y0 - 0.004, EYEPIECE_Z), rot=rad(-90, 0, 0), segs=24, bevel=0.003, m=M["steel"]),
        cyl("EyepieceCup", 0.0135, 0.006, (0, y0 - 0.009, EYEPIECE_Z), rot=rad(-90, 0, 0), segs=24, bevel=0.0, m=M["dark"]),
        cyl("EyepieceLens", 0.0065, 0.004, (0, y0 - 0.011, EYEPIECE_Z), rot=rad(-90, 0, 0), segs=SIDES, bevel=0.0, m=M["pink"]),
        box("TopStrap", (0.018, wl, 0.008), (0, wy, BORE_Z + DRUM_R + 0.006), bevel=0.002, m=M["shell"]),
        box("BottomStrap", (0.03, wl, 0.012), (0, wy, BORE_Z - DRUM_R - 0.008), bevel=0.003, m=M["shell"]),
        ycyl("Axle", 0.005, wl - 0.004, wy, z=BORE_Z, m=M["dark"], segs=10, bevel=0.0),
        ycyl("Collar", COLLAR_R, COLLAR_Y[1] - COLLAR_Y[0], (COLLAR_Y[0] + COLLAR_Y[1]) / 2, z=BORE_Z, m=M["shell"], segs=36, bevel=0.003),
        ring("CollarLip", COLLAR_R - 0.002, 0.0022, COLLAR_Y[1], z=BORE_Z, m=M["steel"], segs=36),
        ycyl("CollarBack", COLLAR_R - 0.004, 0.004, COLLAR_Y[0] - 0.001, z=BORE_Z, m=M["dark"], segs=36, bevel=0.0),
    ]
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        parts.append(sphere(f"CollarRivet{k}", 0.0026, (math.cos(a) * (COLLAR_R + 0.0004), (COLLAR_Y[0] + COLLAR_Y[1]) / 2, BORE_Z + math.sin(a) * (COLLAR_R + 0.0004)),
                            m=M["steel"], segs=8, rings=5))
    for side in (-1, 1):
        x = side * (RECV_W / 2 + 0.0006)
        parts.append(star(f"RecvStar{side}", 0.009, 0.0016, (x, -0.066, 0.078), rot=(0, side * math.pi / 2, 0),
                          m=M["steel"], inner=0.0040))
        # A hexagonal prism window on each flank, in a brass bezel, with a gold scroll round it.
        parts.append(cyl(f"PrismBezel{side}", 0.017, 0.003, (x, -0.02, 0.064), rot=(0, math.pi / 2, 0), segs=SIDES, bevel=0.001, m=M["steel"]))
        for k in range(SIDES):
            a = math.tau * k / SIDES
            c = (x + side * 0.0016, -0.02 + math.cos(a) * 0.0072, 0.064 + math.sin(a) * 0.0072)
            parts.append(obox(f"PrismPane{side}{k}", (0.0105, 0.0066, 0.0016), c, (0, math.cos(a), math.sin(a)), (0, -math.sin(a), math.cos(a)),
                              bevel=0.0004, m=glass[k]))
        parts.append(scroll(f"ScrollA{side}", x, (0.018, 0.056), 0.012, 0.003, 160, 420, M["steel"]))
        parts.append(scroll(f"ScrollB{side}", x, (-0.05, 0.044), 0.009, 0.002, 0, -400, M["steel"]))
    return parts


def scroll(name, x, centre, r0, r1, start, sweep, m, steps=22, radius=0.0011):
    """One brass scroll on a flat flank at x: a spiral in the YZ plane from
    radius r0 at angle `start` to r1 after `sweep` degrees."""
    cy, cz = centre
    pts = []
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(start + sweep * t)
        r = r0 + (r1 - r0) * t
        pts.append((x, cy + math.cos(a) * r, cz + math.sin(a) * r))
    return tube(name, pts, radius, m=m, segs=6, radius_end=radius * 0.6)


def frame_parts(M):
    """The frame under the receiver, running forward under the window to the collar."""
    fx = FRAME_W / 2
    f1 = FRAME_FRONT
    post_top = BORE_Z - DRUM_R - 0.012
    return [
        side_profile("Frame", [(-0.07, FRAME_BOTTOM), (f1 - 0.012, FRAME_BOTTOM), (f1, -0.012), (f1, RECV_Z[0]), (-0.07, RECV_Z[0]),
                               (-0.1, 0.012), (-0.104, 0.0), (-0.09, -0.008)], FRAME_W, (0, 0, 0), M["dark"], bevel=0.006),
        box("FrameStripeL", (0.002, f1 - 0.03, 0.004), (-fx - 0.0002, f1 / 2 - 0.01, 0.006), bevel=0.0, m=M["shell"]),
        box("FrameStripeR", (0.002, f1 - 0.03, 0.004), (fx + 0.0002, f1 / 2 - 0.01, 0.006), bevel=0.0, m=M["shell"]),
        box("WindowPost", (0.03, 0.014, post_top - RECV_Z[0] + 0.004), (0, COLLAR_Y[0] - 0.006, (RECV_Z[0] + post_top) / 2), bevel=0.002, m=M["shell"]),
    ] + bolts("FramePin", [(-fx, 0.11, -0.012), (fx, 0.11, -0.012), (-fx, -0.05, -0.016), (fx, -0.05, -0.016)],
              M["steel"], radius=0.0034, height=0.003)


def grip_dress(G, M):
    """A brass medallion with an ice-glass star on each grip panel."""
    fr = G["frame"]
    sx = G["size"][0]
    parts = []
    for side in (-1, 1):
        at = fpt(fr, side * (sx / 2 + 0.0015), 0.004, 0.018)
        parts.append(cyl(f"Medallion{side}", 0.014, 0.003, tuple(at), rot=rad(0, 90, 0), segs=24, bevel=0.001, m=M["shell"]))
        parts.append(star(f"MedalStar{side}", 0.0105, 0.0016, tuple(fpt(fr, side * (sx / 2 + 0.0032), 0.004, 0.018)),
                          rot=(0, 0, side * math.pi / 2), m=M["pink"], inner=0.0046))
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


def spur_guard(G, M):
    """The trigger guard: an open bow round the front of the trigger ending in a brass ball."""
    pts = guard_points(G)
    return [tube("Guard", pts, 0.0065, m=M["dark"], segs=10),
            sphere("GuardSpur", 0.0078, pts[0], m=M["shell"], segs=12, rings=8)]


def hands(G, M):
    """Both hands on the grip, human sized: the right hand closed round the grip
    with its index finger on the trigger, the left wrapped over its fingers."""
    th = G["tilt"]
    up = Vector((0.0, -math.sin(th), math.cos(th)))
    fwd = Vector((0.0, math.cos(th), math.sin(th)))
    loc = Vector(GRIP_LOC)
    sx, sy, sz = GRIP_SIZE
    grip_box = box_sdf(tuple(loc - fwd * (RIDGE_PAD / 2)), (1, 0, 0), tuple(fwd), (sx / 2 + GRIP_PAD, sy / 2 + RIDGE_PAD / 2, sz / 2), corner=0.02)
    pts = guard_points(G)
    guard = [capsule_sdf(pts[k], pts[k + 1], 0.0065) for k in range(len(pts) - 1)]
    y_trig, _z_trig = G["trigger"]
    trigger = box_sdf((0.0, y_trig + 0.004, FRAME_BOTTOM - 0.02), (1, 0, 0), (0, 1, 0), (0.007, 0.007, 0.02), corner=0.004)
    body = box_sdf((0.0, 0.03, (FRAME_BOTTOM + RECV_Z[0]) / 2), (1, 0, 0), (0, 1, 0), (FRAME_W / 2, 0.13, (RECV_Z[0] - FRAME_BOTTOM) / 2), corner=0.006)
    c_r = loc + up * GRIP_AT[0]
    right = grip_hand("R", tuple(c_r), tuple(up), FOREARM_R, M, [grip_box], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_R, tilt=TILT_R,
                      extra_obstacles=[trigger, body] + guard, finger_flex={"Index": INDEX_FLEX}, thumb_flex=THUMB_FLEX_R, thumb_dir=THUMB_DIR_R)
    # The left hand closes round the grip with the right hand's fingers on its front and left side.
    pad = HAND_SCALE * 2 * FINGER_R
    over = box_sdf(tuple(loc + fwd * ((pad - RIDGE_PAD) * 0.5) + Vector((-pad * 0.3, 0, 0))), (1, 0, 0), tuple(fwd),
                   (sx / 2 + GRIP_PAD + pad * 0.3, sy / 2 + (pad + RIDGE_PAD) * 0.5, sz / 2), corner=0.022)
    c_l = loc + up * GRIP_AT[1]
    left = grip_hand("L", tuple(c_l), tuple(up), FOREARM_L, M, [over], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_L, tilt=TILT_L,
                     extra_obstacles=[body] + guard, thumb_flex=THUMB_FLEX_L)
    return right, left


def build_kaleidoscope():
    reset_scene()
    palette()
    M = weapon_mats("#8ff3ff", emit=1.6)
    glass = [mat(f"Glass{i}", c, rough=0.08, metal=0.1, emit=0.7) for i, c in enumerate(SPECTRUM)]
    gems = [mat(f"Gem{i}", c, rough=0.05, emit=2.6) for i, c in enumerate(SPECTRUM)]

    grip_parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=FRAME_BOTTOM, guard_len=GUARD_LEN, panel="trim")
    trig = [p for p in grip_parts if p.name in ("Trigger", "TriggerToe")]
    grip_parts = [p for p in grip_parts if p not in trig and "GripCapLight" not in p.name and p.name != "Guard"]
    grip_parts += spur_guard(G, M)
    for p in trig:
        p.data.materials[0] = M["steel"]
        p.name = "Brass" + p.name     # the export node takes the name "Trigger"
    y_trig = G["trigger"][0]
    z_line = RAIL_TOP + SIGHT_HEIGHT

    shell = grip_parts + receiver(M, glass) + frame_parts(M) + grip_dress(G, M)
    shell += top_rail("TopRail", RAIL_Y[0], RAIL_Y[1], RAIL_TOP, M, width=0.03)
    # The rear sight stands on a block behind the rail.
    shell.append(box("RearSightBlock", (0.04, 0.024, RAIL_TOP - RECV_Z[1] + 0.004), (0, REAR_SIGHT_Y, (RAIL_TOP + RECV_Z[1]) / 2 - 0.002), bevel=0.003, m=M["dark"]))
    lug, charm_point = charm_lug(-FRAME_W / 2, 0.09, -0.014, M, out=-1.0)
    shell += lug
    collar_top = BORE_Z + COLLAR_R
    sight_rear, sight_front = sights_notch(0.0, REAR_SIGHT_Y, FRONT_SIGHT_Y, RAIL_TOP, collar_top, z_line, M, gap=0.014)

    tube, facets = tube_parts(M, glass, gems)
    drum = drum_parts(M)
    marbles = {i: marble(i, gems, M) for i in range(MARBLES)}
    holo = holo_copy(drum + [p for i in range(MARBLES) for p in marbles[i]])
    decal = [side_emblem("Emblem", star_outline(0.012, 0.0052), -RECV_W / 2 - 0.002, 0.03, 0.05, M["decal"], depth=0.003)]
    right, left = hands(G, M)
    drum_c = (0, (DRUM_Y[0] + DRUM_Y[1]) / 2, BORE_Z)
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, REAR_SIGHT_Y, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, FRONT_SIGHT_Y, collar_top), None),
        "Tube": (tube, (0, TUBE_Y[0], BORE_Z), None),
        "Cell": (drum, drum_c, None),
        "CellHolo": (holo, drum_c, None),
        "Trigger": (trig, (0, y_trig, FRAME_BOTTOM - 0.004), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    for i, (parts, at) in enumerate(facets):
        groups[f"Facet{i}"] = (parts, at, "Tube")
    for i in range(MARBLES):
        groups[f"Marble{i}"] = (marbles[i], marble_at(i), "Cell")
    empties = {
        "Muzzle": ((0, CROWN_Y[1] + 0.008, BORE_Z), None),
        "SightPoint": ((0, REAR_SIGHT_Y, z_line), None),
        "SightMount": ((0, (RAIL_Y[0] + RAIL_Y[1]) / 2, RAIL_TOP), None),
        "EjectPoint": ((-DRUM_R, drum_c[1], BORE_Z), None),
        "VentPoint": ((0, COLLAR_Y[1] + 0.004, collar_top), None),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, right, "GripMain", "Shell")
    add_hand(groups, empties, left, "GripSupport", "Shell")
    finish("kaleidoscope", groups, empties)


if __name__ == "__main__":
    build_kaleidoscope()
