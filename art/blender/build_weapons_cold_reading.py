"""First-person viewmodel of the Cold Reading (update 30 secondary, player
level 61): the fortune-teller's booth as a sidearm. A brass card shoe for a
slide on a deep purple frame, plum velvet grip panels tufted with gilt
buttons, gold filigree, and a crystal ball in a three-claw brass mount where
the hammer would be: the part of the weapon nearest the eye. The deck of
nine glowing cards stands in an open chamber over the grip: a window in the
left flank shows its edge and a window in the lid its top card. Each shot
slides the top card forward into the shoe and out between the brass lips at
the muzzle, and a brass follower lifts the rest. On the slope at the back of
the shoe, above the ball, sits a brass eye whose lids open for a fated card.
The rear sight is two little candles (the notch is the gap between their
flames), the trigger guard comes to a planchette's point with its little
crystal window, and a gold tassel hangs from the pommel. Held in two hands
(hand_kit.py grip_hand, human sized): the right hand on the grip with its
index finger on the trigger, the left wrapped over its fingers.

Same conventions and node contract as build_weapons.py (documented at the
top of weapon_kit.py): origin at the top of the grip, pointing along +Y, its
own palette (set before weapon_mats, so the shared material names stay and
every finish, cell, decal and charm works). Its moving parts are driven by
scripts/weapons/views/cold_reading_view.gd and the reload by
scripts/weapons/reloads/cold_reading_reload.gd:

  Card0..8        the deck, Card0 on top (the next one dealt); pivot = its centre
  Cell            the brass follower under the deck with its glow strips (it
                  rises a card's pitch per shot)
  Riffle0..8Holo  the reload's hologram cards, on the cards' places (hidden)
  Lid             the chamber's lid with the top window (pivot on its front
                  hinge: its back flips up on a reload)
  Ball            the crystal ball as menus show it (the view draws its own
                  in first person, with the mist and the next card's sign)
  BallShine       the highlight on the ball's glass
  IrisEye         the glowing eye in the brass ring on the shoe's back slope
  IrisLidU/D      its brass lids (pivot = the eye's centre; they turn about X)
  Tassel          the gold tassel (pivot = the pommel ring; it swings)
  Trigger         the trigger

    python art/blender/build_weapons_cold_reading.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import _aim, _finish_part  # noqa: E402

HAND_SCALE = 0.8
## The frame under the shoe (its underside is where the grip meets it) and its width.
FRAME_W = 0.054
FRAME_BOTTOM = -0.03
FRAME_TOP = 0.02
FRAME_FRONT = 0.168
## The card shoe (the slide): its length, height and width.
SHOE_Y = (-0.086, 0.196)
SHOE_Z = (FRAME_TOP, 0.078)
SHOE_W = 0.058
WALL = 0.004
## The open chamber the deck stands in (between the shoe's rear and front blocks).
CHAMBER_Y = (-0.026, 0.05)
## The back slope of the rear block that carries the eye: its foot and its top (y, z).
SLOPE = ((-0.086, 0.046), (-0.058, 0.078))
## One card (across, along the barrel, thick), how many, their pitch in the deck,
## and where the deck stands. The top card lies on the bore line.
CARD = (0.044, 0.064, 0.0022)
CARDS = 9
CARD_PITCH = 0.0034
DECK_Y = 0.012
BORE_Z = 0.056
## The left flank's window on the deck's edge (heights).
WINDOW_Z = (0.0265, 0.0655)
## The brass lips at the muzzle.
LIPS_Y = (0.194, 0.224)
## The top rail on the front block, the sights and the eye line.
RAIL_TOP = SHOE_Z[1] + 0.01
RAIL_Y = (0.054, 0.164)
REAR_SIGHT_Y = -0.042
FRONT_SIGHT_Y = 0.176
CANDLE_X = 0.0125
## The crystal ball: its centre and radius (below the eye line, behind the rear sight).
BALL = (0.0, -0.121, 0.0505)
BALL_R = 0.025
## Where its three claws stand round it (degrees from +X towards +Y) and how
## high up the glass each reaches (degrees of latitude): a tall one at the
## front, and two on the flanks that stop under the ball's middle, so no claw
## crosses the glass as the eye sees it, however the pistol is turned.
CLAWS = ((72.0, 26.0), (168.0, -8.0), (336.0, -8.0))
## The ball in menus: the tilt of its bands (degrees) and the colour of each
## ring of the sphere from its top to its bottom (indices into its mists).
BALL_TILT = (28.0, -18.0, 0.0)
BALL_BANDS = (0, 0, 0, 1, 1, 2, 2, 4, 4, 5, 3, 3, 0, 0, 1, 2, 4, 4, 4, 5, 5, 3, 1, 1, 0, 0)
## The eye on the slope: its ring, the glowing ball inside, the lids' shell
## (inner, outer radius) and how deep the eye's centre sits under the slope.
IRIS_RING = 0.0135
IRIS_EYE_R = 0.0112
IRIS_LID_R = (0.0116, 0.0128)
IRIS_SINK = 0.004
GRIP_LOC = (0.0, -0.036, -0.116)
GRIP_TILT = -15.0
GRIP_SIZE = (0.064, 0.09, 0.19)
GUARD_LEN = 0.06
GUARD_Z = FRAME_BOTTOM - 0.047
GUARD_R = 0.028
## The pommel ring at the back of the butt (the tassel's pivot).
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
## The right thumb lies forward along the frame's right side, held straight.
THUMB_FLEX_R = (0.0, 5.0, 5.0)
THUMB_DIR_R = (0.3, 0.93, 0.18)
## The left thumb lies along the right thumb instead of curling over it.
THUMB_FLEX_L = (-15.0, 40.0, 10.0)
SQUEEZE = 0.0
## Where each hand closes on the grip, up its axis from the grip's middle (right, left).
GRIP_AT = (0.042, 0.012)
## How far the grip's velvet pads and buttons stand off its core: the hands close on that outline.
GRIP_PAD = 0.0066
RIDGE_PAD = 0.0048


def palette():
    """Antique brass shell, deep purple enamel, aubergine black, bright gilt, pale crystal."""
    mat("Shell", "#c9973a", rough=0.34, metal=0.5)
    mat("Trim", "#42207a", rough=0.72)
    mat("GunDark", "#1c1226", rough=0.55, metal=0.15)
    mat("GunSteel", "#f6d27a", rough=0.26, metal=0.45)
    mat("GunPink", "#dccdff", rough=0.15, emit=0.7)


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


def crescent_outline(r, bite=0.62, offset=0.42, steps=14):
    """A crescent moon: the circle of radius r less a circle of radius r * bite
    whose centre is r * offset to the right."""
    c2 = r * offset
    r2 = r * bite
    # Where the two circles cross.
    x = (r * r - r2 * r2 + c2 * c2) / (2 * c2)
    a0 = math.acos(max(-1.0, min(1.0, x / r)))
    b0 = math.acos(max(-1.0, min(1.0, (x - c2) / r2)))
    pts = []
    for i in range(steps + 1):
        a = a0 + (math.tau - 2 * a0) * i / steps
        pts.append((math.cos(a) * r, math.sin(a) * r))
    for i in range(1, steps):
        b = -b0 + (2 * b0 - math.tau) * i / steps
        pts.append((c2 + math.cos(b) * r2, math.sin(b) * r2))
    return pts


def flank_emblems(prefix, side, M):
    """One flank of the shoe's front block: a purple enamel panel in a gilt
    border carrying the three fated signs (sun, moon, star) between two scrolls."""
    x = side * (SHOE_W / 2 + 0.0004)
    xo = side * (SHOE_W / 2 + 0.0016)
    turn = (0, 0, side * math.pi / 2)
    y0, y1, z0, z1 = 0.06, 0.168, 0.031, 0.067
    yc, zc = (y0 + y1) / 2, (z0 + z1) / 2
    gold = M["steel"]
    parts = [box(prefix + "Panel", (0.002, y1 - y0, z1 - z0), (x, yc, zc), bevel=0.0006, m=M["trim"])]
    border = [(xo, y0, z0), (xo, y1, z0), (xo, y1, z1), (xo, y0, z1), (xo, y0, z0)]
    parts.append(tube(prefix + "Border", border, 0.0011, m=gold, segs=6))
    parts.append(prism(prefix + "Sun", star_outline(0.0082, 0.0052, points=8, rotation=22.5), 0.0016, (xo, yc - 0.031, zc), rot=turn, m=gold))
    parts.append(cyl(prefix + "SunDisc", 0.0042, 0.0026, (xo, yc - 0.031, zc), rot=rad(0, 90, 0), segs=16, bevel=0.0006, m=gold))
    parts.append(prism(prefix + "Moon", crescent_outline(0.0078), 0.0018, (xo, yc, zc), rot=turn, m=M["pink"]))
    parts.append(prism(prefix + "Star", star_outline(0.0085, 0.0036), 0.0018, (xo, yc + 0.031, zc), rot=turn, m=gold))
    parts.append(scroll(prefix + "ScrollA", xo, (y0 + 0.009, zc), 0.0075, 0.0018, 90, 430, gold))
    parts.append(scroll(prefix + "ScrollB", xo, (y1 - 0.009, zc), 0.0075, 0.0018, 90, -430, gold))
    for k, (dy, dz) in enumerate(((-0.0155, 0.011), (0.0155, -0.011), (-0.0155, -0.011), (0.0155, 0.011))):
        parts.append(sphere(f"{prefix}Dot{k}", 0.0013, (xo, yc + dy, zc + dz), m=gold, segs=8, rings=5))
    return parts


def shoe_parts(M, shine):
    """The card shoe: the rear block with its back slope, the front block the
    cards run through to the lips, and between them the chamber's right wall,
    the left window's sill and lintel and the slot the top card leaves by."""
    y0, y1 = SHOE_Y
    z0, z1 = SHOE_Z
    c0, c1 = CHAMBER_Y
    (sy0, sz0), (sy1, sz1) = SLOPE
    hw = SHOE_W / 2
    gold = M["steel"]
    yc = (c0 + c1) / 2
    parts = [
        side_profile("ShoeRear", [(y0, z0), (c0, z0), (c0, z1), (sy1, z1), (sy0, sz0)], SHOE_W, (0, 0, 0), M["shell"], bevel=0.004),
        side_profile("ShoeFront", [(c1, z0), (FRAME_FRONT + 0.004, z0), (y1, z0 + 0.016), (y1, z1 - 0.01), (y1 - 0.012, z1), (c1, z1)],
                     SHOE_W, (0, 0, 0), M["shell"], bevel=0.004),
        # The chamber: a floor, the right wall, the left window's sill and lintel.
        box("ChamberFloor", (SHOE_W - 0.004, c1 - c0 + 0.004, 0.003), (0, yc, z0 + 0.0015), bevel=0.0, m=M["dark"]),
        box("ChamberRight", (WALL, c1 - c0 + 0.004, z1 - z0 - 0.004), (hw - WALL / 2, yc, (z0 + z1) / 2 - 0.002), bevel=0.001, m=M["shell"]),
        box("ChamberRightInlay", (0.0016, c1 - c0 - 0.014, 0.03), (hw + 0.0004, yc, 0.046), bevel=0.0005, m=M["trim"]),
        box("WindowSill", (WALL, c1 - c0 + 0.004, WINDOW_Z[0] - z0), (-hw + WALL / 2, yc, (z0 + WINDOW_Z[0]) / 2), bevel=0.001, m=M["shell"]),
        box("WindowLintel", (WALL, c1 - c0 + 0.004, z1 - 0.004 - WINDOW_Z[1]), (-hw + WALL / 2, yc, (WINDOW_Z[1] + z1 - 0.004) / 2),
            bevel=0.001, m=M["shell"]),
        # The dark slot in the front block's back face that the top card slides into.
        box("FeedSlot", (CARD[0] + 0.004, 0.003, 0.0052), (0, c1 + 0.0002, BORE_Z), bevel=0.0, m=M["dark"]),
        box("FeedLip", (CARD[0] + 0.008, 0.004, 0.0022), (0, c1 - 0.0012, BORE_Z - 0.0042), bevel=0.0008, m=gold),
        # The back wall of the chamber wears a dark felt.
        box("ChamberBack", (SHOE_W - 2 * WALL, 0.0016, z1 - z0 - 0.012), (0, c0 + 0.0006, (z0 + z1) / 2 - 0.004), bevel=0.0, m=M["dark"]),
    ]
    # The right wall's inlay carries an eye: a gilt almond, a purple iris, a gilt pupil, dots above and below.
    xe = hw + 0.0012
    almond = ([(0.0165 * (1.0 - k / 7.0), 0.0078 * (1.0 - (1.0 - k / 7.0) ** 2)) for k in range(14)]
              + [(0.0165 * (k / 7.0 - 1.0), -0.0078 * (1.0 - (k / 7.0 - 1.0) ** 2)) for k in range(14)])
    parts.append(prism("WallEye", almond, 0.0014, (xe, yc, 0.046), rot=(0, 0, math.pi / 2), m=gold))
    parts.append(cyl("WallEyeIris", 0.0058, 0.0022, (xe, yc, 0.046), rot=rad(0, 90, 0), segs=20, bevel=0.0004, m=M["trim"]))
    parts.append(cyl("WallEyePupil", 0.0026, 0.003, (xe, yc, 0.046), rot=rad(0, 90, 0), segs=14, bevel=0.0004, m=gold))
    for k, (dy, dz) in enumerate(((-0.012, 0.0105), (0.0, 0.0125), (0.012, 0.0105), (-0.012, -0.0105), (0.0, -0.0125), (0.012, -0.0105))):
        parts.append(sphere(f"WallEyeDot{k}", 0.0012, (xe, yc + dy, 0.046 + dz), m=gold, segs=8, rings=5))
    # The gilt bezel of the left window, and two glints across its corner (it is glazed).
    xo = -hw - 0.0006
    wy0, wy1 = c0 + 0.001, c1 - 0.001
    parts.append(tube("WindowBezel", [(xo, wy0, WINDOW_Z[0]), (xo, wy1, WINDOW_Z[0]), (xo, wy1, WINDOW_Z[1]), (xo, wy0, WINDOW_Z[1]), (xo, wy0, WINDOW_Z[0])],
                      0.0013, m=gold, segs=6))
    parts.append(tube("WindowGlintA", [(xo + 0.0006, wy0 + 0.006, WINDOW_Z[1] - 0.005), (xo + 0.0006, wy0 + 0.019, WINDOW_Z[1] - 0.022)], 0.0008, m=shine, segs=5))
    parts.append(tube("WindowGlintB", [(xo + 0.0006, wy0 + 0.012, WINDOW_Z[1] - 0.005), (xo + 0.0006, wy0 + 0.019, WINDOW_Z[1] - 0.014)], 0.0006, m=shine, segs=5))
    for k, y in enumerate((wy0 + 0.004, wy1 - 0.004)):
        for j, z in enumerate((z0 + 0.0032, z1 - 0.0085)):
            parts.append(sphere(f"WindowRivet{k}{j}", 0.0017, (-hw - 0.0004, y, z), m=gold, segs=8, rings=5))
    # The rear block's flanks: a purple enamel panel in a gilt line, a scroll in it.
    inset = [(y0 + 0.008, z0 + 0.006), (c0 - 0.006, z0 + 0.006), (c0 - 0.006, z1 - 0.008), (sy1 + 0.002, z1 - 0.008), (y0 + 0.008, sz0 - 0.002)]
    for side in (-1, 1):
        x = side * (hw + 0.0006)
        parts.append(side_profile(f"RearPanel{side}", inset, 0.0016, (side * (hw + 0.0001), 0, 0), M["trim"], bevel=0.0))
        parts.append(tube(f"RearLine{side}", [(x, y, z) for y, z in inset + inset[:1]], 0.001, m=gold, segs=6))
        parts.append(scroll(f"RearScroll{side}", x, (-0.044, 0.058), 0.0075, 0.002, 200, 420, gold))
        parts += bolts(f"ShoePin{side}", [(side * hw, c1 + 0.008, z0 + 0.007), (side * hw, y1 - 0.02, z0 + 0.022)], gold, radius=0.0026, height=0.0024)
    # The brass lips: two rolled bars round a dark slot, gilt beads at the corners of the mouth.
    l0, l1 = LIPS_Y
    ly = (l0 + l1) / 2
    for k, sign in enumerate((1, -1)):
        parts.append(box(f"Lip{k}", (CARD[0] + 0.012, l1 - l0, 0.0085), (0, ly, BORE_Z + sign * 0.0072), rot=rad(sign * 7, 0, 0), bevel=0.0036, segs=3, m=M["shell"]))
        parts.append(tube(f"LipRim{k}", [(-CARD[0] / 2 - 0.004, l1 - 0.001, BORE_Z + sign * 0.0052), (CARD[0] / 2 + 0.004, l1 - 0.001, BORE_Z + sign * 0.0052)],
                          0.0016, m=gold, segs=8))
    parts.append(box("LipSlot", (CARD[0] + 0.006, l1 - l0 - 0.004, 0.0062), (0, ly - 0.002, BORE_Z), bevel=0.0, m=M["dark"]))
    for side in (-1, 1):
        parts.append(sphere(f"LipBead{side}", 0.0042, (side * (CARD[0] / 2 + 0.0064), l1 - 0.004, BORE_Z), m=gold, segs=12, rings=8))
        parts.append(box(f"LipCheek{side}", (0.005, l1 - l0 - 0.006, 0.02), (side * (CARD[0] / 2 + 0.0056), ly - 0.003, BORE_Z), bevel=0.002, m=M["shell"]))
    return parts


def frame_parts(M):
    """The purple frame under the shoe, sweeping up to its nose."""
    fx = FRAME_W / 2
    f1 = FRAME_FRONT
    gold = M["steel"]
    parts = [
        side_profile("Frame", [(-0.07, FRAME_BOTTOM), (0.118, FRAME_BOTTOM), (f1, -0.006), (f1, FRAME_TOP), (-0.07, FRAME_TOP),
                               (-0.1, 0.012), (-0.104, 0.0), (-0.09, -0.008)], FRAME_W, (0, 0, 0), M["trim"], bevel=0.006),
    ]
    for side in (-1, 1):
        x = side * (fx + 0.0003)
        xs = x + side * 0.0006
        parts.append(box(f"FrameStripe{side}", (0.0018, 0.2, 0.003), (x, 0.062, 0.0125), bevel=0.0, m=gold))
        parts.append(scroll(f"FrameScrollA{side}", xs, (0.136, 0.0), 0.0078, 0.0018, 180, 400, gold))
        parts.append(scroll(f"FrameScrollB{side}", xs, (0.112, -0.012), 0.006, 0.0016, 20, -380, gold, steps=18))
        parts.append(tube(f"FrameVine{side}", [(xs, 0.036, -0.012), (xs, 0.05, -0.004), (xs, 0.066, -0.012)], 0.001, m=gold, segs=6))
    parts += bolts("FramePin", [(-fx, -0.05, -0.016), (fx, -0.05, -0.016), (-fx, 0.156, 0.006), (fx, 0.156, 0.006)], gold, radius=0.003, height=0.003)
    return parts


def card_at(i):
    """Centre of card i in the full deck (0 on top, on the bore line)."""
    return (0.0, DECK_Y, BORE_Z - CARD_PITCH * i)


def deck_card(i, M, back):
    """Card i of the deck (0 = the top one): a glowing tile with a purple back
    in a bright border and a gilt lozenge in its middle."""
    w, length, t = CARD
    c = card_at(i)
    loz = prism(f"CardLozenge{i}", [(0.0, 0.0105), (0.0062, 0.0), (0.0, -0.0105), (-0.0062, 0.0)], 0.0006, (0, 0, 0), m=M["steel"])
    # prism() stands the outline in XZ facing -Y: lay it flat on the card (its long axis along the barrel).
    for v in loz.data.vertices:
        x, y, z = v.co
        v.co = Vector((x, z, -y))
    loz.location = (c[0], c[1], c[2] + t / 2 + 0.0007)
    return [
        box(f"CardBody{i}", (w, length, t), c, bevel=0.0007, m=M["cell"]),
        box(f"CardBack{i}", (w - 0.0062, length - 0.0062, 0.0006), (c[0], c[1], c[2] + t / 2 + 0.0002), bevel=0.0, m=back),
        loz,
    ]


def follower(M):
    """The brass follower under the deck: a plate on a post, a glow strip along
    each long edge and a gilt star (it shows in the lid's window when the deck is spent)."""
    w, length, _t = CARD
    z = BORE_Z - CARD_PITCH * CARDS
    parts = [
        box("FollowerPlate", (w + 0.003, length + 0.003, 0.003), (0, DECK_Y, z), bevel=0.0008, m=M["shell"]),
        cyl("FollowerPost", 0.004, 0.036, (0, DECK_Y, z - 0.0195), segs=10, bevel=0.0, m=M["dark"]),
        star("FollowerMark", 0.0075, 0.0008, (0, DECK_Y, z + 0.0018), rot=rad(90, 0, 0), m=M["steel"], inner=0.0032),
    ]
    for side in (-1, 1):
        parts.append(box(f"FollowerGlow{side}", (0.0016, length - 0.004, 0.0034), (side * (w / 2 + 0.0022), DECK_Y, z), bevel=0.0, m=M["cell"]))
    return parts


def lid_parts(M, shine):
    """The chamber's lid: a brass frame round the top window (two glints across
    its glazing) with a finger tab at the back. Its hinge is at the front."""
    c0, c1 = CHAMBER_Y
    z = SHOE_Z[1] - 0.002
    hw = SHOE_W / 2
    yc = (c0 + c1) / 2
    length = c1 - c0
    rim = 0.0075
    gold = M["steel"]
    zt = z + 0.0024
    return [
        box("LidLeft", (rim, length, 0.004), (-hw + rim / 2, yc, z), bevel=0.0012, m=M["shell"]),
        box("LidRight", (rim, length, 0.004), (hw - rim / 2, yc, z), bevel=0.0012, m=M["shell"]),
        box("LidBack", (SHOE_W, rim, 0.004), (0, c0 + rim / 2, z), bevel=0.0012, m=M["shell"]),
        box("LidFront", (SHOE_W, rim, 0.004), (0, c1 - rim / 2, z), bevel=0.0012, m=M["shell"]),
        box("LidTab", (0.016, 0.005, 0.0045), (0, c0 + 0.0026, z + 0.0026), bevel=0.0016, m=gold),
        xcyl("LidHinge", 0.0026, SHOE_W - 0.01, (0, c1 - 0.0016, z + 0.0016), m=gold, segs=10, bevel=0.0006),
        tube("LidBezel", [(-hw + rim, c0 + rim, zt), (hw - rim, c0 + rim, zt), (hw - rim, c1 - rim, zt), (-hw + rim, c1 - rim, zt), (-hw + rim, c0 + rim, zt)],
             0.0011, m=gold, segs=6),
        tube("LidGlintA", [(-hw + rim + 0.005, c0 + rim + 0.004, zt - 0.0008), (-hw + rim + 0.016, c0 + rim + 0.018, zt - 0.0008)], 0.0008, m=shine, segs=5),
        tube("LidGlintB", [(-hw + rim + 0.011, c0 + rim + 0.004, zt - 0.0008), (-hw + rim + 0.018, c0 + rim + 0.013, zt - 0.0008)], 0.0006, m=shine, segs=5),
    ]


def slope_frame():
    """The eye's place on the back slope: its centre on the surface, the
    outward normal, the direction up the slope and the hinge axis (+X)."""
    (y0, z0), (y1, z1) = SLOPE
    d = Vector((0.0, y1 - y0, z1 - z0)).normalized()
    n = Vector((0.0, -d.z, d.y))
    c = Vector((0.0, (y0 + y1) / 2, (z0 + z1) / 2))
    return c, n, d, Vector((1.0, 0.0, 0.0))


def sphere_wedge(name, centre, n, d, x, r_in, r_out, phi0, phi1, theta, m, steps=10, across=14):
    """A shell from a sphere round `centre`: between radii r_in and r_out,
    angles phi0..phi1 (degrees about x, measured from n towards d) and
    -theta..theta across. One lid of the eye."""
    bm = bmesh.new()
    grid = []
    for r in (r_out, r_in):
        rows = []
        for i in range(steps + 1):
            phi = math.radians(phi0 + (phi1 - phi0) * i / steps)
            row = []
            for j in range(across + 1):
                th = math.radians(-theta + 2 * theta * j / across)
                row.append(bm.verts.new(centre + r * (math.cos(th) * (math.cos(phi) * n + math.sin(phi) * d) + math.sin(th) * x)))
            rows.append(row)
        grid.append(rows)
    outer, inner = grid
    for i in range(steps):
        for j in range(across):
            bm.faces.new((outer[i][j], outer[i][j + 1], outer[i + 1][j + 1], outer[i + 1][j]))
            bm.faces.new((inner[i][j], inner[i + 1][j], inner[i + 1][j + 1], inner[i][j + 1]))
        bm.faces.new((outer[i][0], outer[i + 1][0], inner[i + 1][0], inner[i][0]))
        bm.faces.new((outer[i][across], inner[i][across], inner[i + 1][across], outer[i + 1][across]))
    for j in range(across):
        bm.faces.new((outer[0][j], inner[0][j], inner[0][j + 1], outer[0][j + 1]))
        bm.faces.new((outer[steps][j], outer[steps][j + 1], inner[steps][j + 1], inner[steps][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish_part(name, bm, m)


def iris_parts(M, glow):
    """The eye on the shoe's back slope. Returns (the ring's parts for the
    shell, the eye, the upper lid, the lower lid, the eye's centre)."""
    c, n, d, x = slope_frame()
    e = c - n * IRIS_SINK
    gold = M["steel"]
    ring_parts = [
        _aim(cyl("IrisSeat", IRIS_RING + 0.003, 0.0026, segs=28, bevel=0.0008, m=M["shell"]), c + n * 0.0002, n, x),
        _aim(torus("IrisRing", IRIS_RING, 0.0024, m=gold, major_segs=30, minor_segs=8), c + n * 0.0016, n, x),
        _aim(cyl("IrisWell", IRIS_RING - 0.001, 0.0012, segs=28, bevel=0.0, m=M["dark"]), c + n * 0.0012, n, x),
    ]
    # Eight lash rays round the ring.
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        out = math.cos(a) * x + math.sin(a) * d
        ring_parts.append(obox(f"IrisLash{k}", (0.0044, 0.0016, 0.0014), c + out * (IRIS_RING + 0.0042) + n * 0.0012, out, n, bevel=0.0005, m=gold))
    eye = [
        sphere("IrisBall", IRIS_EYE_R, tuple(e), m=glow, segs=20, rings=12),
        sphere("IrisPupil", 0.0042, tuple(e + n * (IRIS_EYE_R - 0.0018)), m=M["dark"], segs=12, rings=8),
        sphere("IrisGlint", 0.0013, tuple(e + n * (IRIS_EYE_R - 0.0004) + (d - x) * 0.0032), m=M["pink"], segs=8, rings=5),
    ]
    r_in, r_out = IRIS_LID_R
    upper = [sphere_wedge("LidUpper", e, n, d, x, r_in, r_out, 0.0, 96.0, 84.0, M["shell"])]
    lower = [sphere_wedge("LidLower", e, n, d, x, r_in, r_out, -96.0, 0.0, 84.0, M["shell"])]
    return ring_parts, eye, upper, lower, tuple(e)


def ball_mount(M):
    """The crystal ball's brass mount: a stem off the back of the frame, a cup
    under the glass and three claws up round it, each ending in a bead."""
    b = Vector(BALL)
    gold = M["steel"]
    foot = b.z - BALL_R
    parts = [
        tube("BallStem", [(0, -0.094, 0.008), (0, -0.108, 0.014), (0, b.y, foot - 0.006)], 0.0056, m=M["shell"], segs=10, radius_end=0.0048),
        cyl("BallCup", 0.012, 0.005, (0, b.y, foot - 0.0018), segs=20, bevel=0.0016, m=M["shell"], radius_top=0.0145),
        torus("BallCupRim", 0.0142, 0.0015, (0, b.y, foot + 0.0008), m=gold, major_segs=24, minor_segs=6),
        cyl("BallBoss", 0.0075, 0.006, (0, -0.094, 0.011), rot=rad(-60, 0, 0), segs=12, bevel=0.0015, m=gold),
    ]
    r = BALL_R + 0.0034
    for k, (deg, top) in enumerate(CLAWS):
        a = math.radians(deg)
        pts = []
        for i in range(12):
            t = math.radians(-70 + (top + 70) * i / 11)
            pts.append(b + r * Vector((math.cos(t) * math.cos(a), math.cos(t) * math.sin(a), math.sin(t))))
        parts.append(tube(f"Claw{k}", pts, 0.0033, m=M["shell"], segs=8, radius_end=0.0017))
        parts.append(sphere(f"ClawBead{k}", 0.0026, tuple(pts[-1]), m=gold, segs=10, rings=6))
    return parts


def ball_parts(mists):
    """The ball as menus show it: glass with the violet and teal mist that
    turns in it in first person (the view draws that itself) lying in bands
    round a tilted axis, like a little gas giant. `mists` are its colours;
    BALL_BANDS says which colour each ring of the sphere wears, pole to pole."""
    ob = sphere("BallGlass", BALL_R, (0, 0, 0), m=None, segs=40, rings=len(BALL_BANDS))
    for m in mists:
        ob.data.materials.append(m)
    for p in ob.data.polygons:
        ring = min(len(BALL_BANDS) - 1, int((0.5 - math.asin(max(-1.0, min(1.0, p.center.normalized().z))) / math.pi) * len(BALL_BANDS)))
        p.material_index = BALL_BANDS[ring]
    ob.rotation_euler = rad(*BALL_TILT)
    ob.location = BALL
    bpy.context.view_layer.update()
    return [ob]


def ball_shine(shine):
    """The glass's highlight: a curved streak and a dot on the side the eye is on."""
    b = Vector(BALL)
    u = Vector((-0.42, -0.6, 0.68)).normalized()
    major = 0.0145
    h = math.sqrt((BALL_R + 0.0005) ** 2 - major * major)
    streak = _aim(torus("BallStreak", major, 0.0011, m=shine, major_segs=40, minor_segs=6, arc=math.radians(62), start=math.radians(118)), b + u * h, u,
                  x_hint=(1.0, 0.0, 0.0))
    side = u.cross(Vector((0, 0, 1))).normalized()
    dot = sphere("BallDot", 0.0016, tuple(b + (u * 0.93 - side * 0.37).normalized() * (BALL_R + 0.0002)), m=shine, segs=8, rings=5)
    return [streak, dot]


def candle(prefix, x, y, z_base, z_tip, M, wax, flame):
    """One candle of the rear sight: a brass dish, the wax, a wick and its
    flame (its tip at z_tip)."""
    flame_h = 0.0135
    z_wax = z_tip - flame_h - 0.001
    return [
        cyl(prefix + "Dish", 0.0078, 0.0022, (x, y, z_base + 0.0011), segs=16, bevel=0.0008, m=M["steel"], radius_top=0.0088),
        cyl(prefix + "Wax", 0.0046, z_wax - z_base - 0.001, (x, y, (z_base + 0.001 + z_wax) / 2), segs=14, bevel=0.001, m=wax),
        cyl(prefix + "Drip", 0.0052, 0.003, (x, y, z_wax - 0.0018), segs=14, bevel=0.0012, m=wax),
        cyl(prefix + "Wick", 0.0007, 0.003, (x, y, z_wax + 0.0012), segs=6, bevel=0.0, m=M["dark"]),
        sphere(prefix + "FlameBulb", 0.0036, (x, y, z_wax + 0.0052), scale=(1.0, 1.0, 1.25), m=flame, segs=12, rings=8),
        cyl(prefix + "FlameTip", 0.0029, flame_h - 0.0062, (x, y, z_tip - (flame_h - 0.0062) / 2), segs=12, bevel=0.0, m=flame, radius_top=0.0004),
    ]


def sights(M, wax, flame, z_line):
    """The rear sight: two candles whose flames flank the notch. The front
    sight: a gilt blade with a flame-coloured bead on the eye line."""
    top = SHOE_Z[1]
    rear = [box("CandleBase", (0.04, 0.016, 0.003), (0, REAR_SIGHT_Y, top + 0.0012), bevel=0.001, m=M["dark"])]
    for k, side in enumerate((-1, 1)):
        rear += candle(f"Candle{k}", side * CANDLE_X, REAR_SIGHT_Y, top + 0.002, z_line + 0.0015, M, wax, flame)
    h = z_line - top
    front = [
        box("FrontBase", (0.014, 0.022, 0.004), (0, FRONT_SIGHT_Y, top + 0.0016), bevel=0.0012, m=M["dark"]),
        side_profile("FrontBlade", [(-0.009, 0.0), (0.008, 0.0), (0.003, h - 0.006), (-0.003, h - 0.006)], 0.0042, (0, FRONT_SIGHT_Y, top + 0.002), M["steel"], bevel=0.0008),
        sphere("FrontBead", 0.0034, (0, FRONT_SIGHT_Y, z_line - 0.0034), m=flame, segs=12, rings=8),
    ]
    return rear, front


def grip_dress(G, M, velvet):
    """Plum velvet pads on the grip's panels, tufted with gilt buttons, and the
    pommel ring the tassel hangs from."""
    fr = G["frame"]
    sx, sy, sz = G["size"]
    th = (G["tilt"], 0, 0)
    gold = M["steel"]
    parts = []
    for side in (-1, 1):
        parts.append(box(f"VelvetPad{side}", (0.0052, sy * 0.66, sz * 0.6), tuple(fpt(fr, side * (sx / 2 + 0.0012), 0.002, 0.004)), rot=th, bevel=0.0024, m=velvet))
        for k, (y, z) in enumerate(((-0.016, 0.042), (0.016, 0.042), (0.0, 0.014), (-0.016, -0.014), (0.016, -0.014), (0.0, -0.042))):
            parts.append(sphere(f"Tuft{side}{k}", 0.0027, tuple(fpt(fr, side * (sx / 2 + 0.0034), y + 0.002, z + 0.004)), m=gold, segs=10, rings=6))
    parts.append(torus("PommelRing", 0.0065, 0.0018, LANYARD, rot=rad(0, 90, 0), m=gold, major_segs=16, minor_segs=5))
    parts.append(box("PommelLug", (0.008, 0.012, 0.01), (0, LANYARD[1] + 0.008, LANYARD[2] + 0.009), bevel=0.002, m=gold))
    return parts


def tassel(M, cord):
    """The gold tassel on the pommel ring, hanging straight down (pivot = the ring)."""
    x, y, z = LANYARD
    y -= 0.001
    gold = M["steel"]
    parts = [
        tube("TasselCord", [(x, y + 0.001, z - 0.004), (x, y, z - 0.024)], 0.0013, m=cord, segs=6),
        sphere("TasselKnot", 0.0048, (x, y, z - 0.027), m=gold, segs=12, rings=8),
        sphere("TasselHead", 0.0074, (x, y, z - 0.036), scale=(1.0, 1.0, 0.9), m=cord, segs=14, rings=9),
        torus("TasselBand", 0.0064, 0.0016, (x, y, z - 0.0425), m=M["trim"], major_segs=16, minor_segs=6),
        cyl("TasselSkirt", 0.0092, 0.034, (x, y, z - 0.0605), segs=14, bevel=0.0, m=cord, radius_top=0.0058),
    ]
    for k in range(14):
        a = math.tau * k / 14
        top = (x + math.cos(a) * 0.0059, y + math.sin(a) * 0.0059, z - 0.044)
        end = (x + math.cos(a) * 0.0102, y + math.sin(a) * 0.0102, z - 0.08 - 0.003 * (k % 3))
        parts.append(tube(f"TasselThread{k}", [top, end], 0.0011, m=gold, segs=5))
    return parts


def guard_points(G):
    """The trigger guard's centre line: from its open end under the trigger's
    toe forward along the bottom, out to the planchette's point, and back up
    to the frame."""
    y1 = G["trigger"][0] + GUARD_LEN * 0.6
    return [(0, y1 - GUARD_R, GUARD_Z), (0, y1 - 0.01, GUARD_Z - 0.001), (0, y1 + 0.006, GUARD_Z + 0.002), (0, y1 + 0.034, GUARD_Z + 0.018),
            (0, y1 + 0.007, GUARD_Z + 0.042), (0, y1, FRAME_BOTTOM + 0.006)]


def planchette_guard(G, M):
    """The trigger guard: an open bow that comes to a planchette's point at the
    front. The point is a purple enamel plate with the planchette's little
    crystal window in a gilt ring; the bow ends under the trigger's toe in a
    gilt ball."""
    pts = guard_points(G)
    gold = M["steel"]
    y1 = G["trigger"][0] + GUARD_LEN * 0.6
    web = [(y1 + 0.006, GUARD_Z + 0.004), (y1 + 0.032, GUARD_Z + 0.018), (y1 + 0.008, GUARD_Z + 0.039)]
    cy = sum(p[0] for p in web) / 3 - 0.001
    cz = sum(p[1] for p in web) / 3
    parts = [
        tube("Guard", pts, 0.0058, m=gold, segs=10),
        sphere("GuardSpur", 0.0074, pts[0], m=gold, segs=12, rings=8),
        side_profile("GuardWeb", web, 0.0046, (0, 0, 0), M["trim"], bevel=0.0008),
    ]
    for side in (-1, 1):
        parts.append(torus(f"GuardEyeRing{side}", 0.0056, 0.0013, (side * 0.0026, cy, cz), rot=rad(0, 90, 0), m=gold, major_segs=18, minor_segs=6))
        parts.append(cyl(f"GuardEyeLens{side}", 0.0048, 0.0014, (side * 0.0024, cy, cz), rot=rad(0, 90, 0), segs=16, bevel=0.0004, m=M["pink"]))
    return parts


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
    guard = [capsule_sdf(pts[k], pts[k + 1], 0.0062) for k in range(len(pts) - 1)]
    y_trig, _z_trig = G["trigger"]
    trigger = box_sdf((0.0, y_trig + 0.004, FRAME_BOTTOM - 0.02), (1, 0, 0), (0, 1, 0), (0.007, 0.007, 0.02), corner=0.004)
    body = box_sdf((0.0, 0.03, (FRAME_BOTTOM + FRAME_TOP) / 2), (1, 0, 0), (0, 1, 0), (FRAME_W / 2, 0.14, (FRAME_TOP - FRAME_BOTTOM) / 2), corner=0.006)
    shoe = box_sdf((0.0, 0.055, (SHOE_Z[0] + SHOE_Z[1]) / 2), (1, 0, 0), (0, 1, 0), (SHOE_W / 2 + 0.002, 0.142, (SHOE_Z[1] - SHOE_Z[0]) / 2), corner=0.004)
    ball = [capsule_sdf(BALL, BALL, BALL_R + 0.005), capsule_sdf((0, -0.094, 0.008), (0, BALL[1], BALL[2] - BALL_R - 0.004), 0.007)]
    c_r = loc + up * GRIP_AT[0]
    right = grip_hand("R", tuple(c_r), tuple(up), FOREARM_R, M, [grip_box], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_R, tilt=TILT_R,
                      extra_obstacles=[trigger, body, shoe] + ball + guard, finger_flex={"Index": INDEX_FLEX}, thumb_flex=THUMB_FLEX_R,
                      thumb_dir=THUMB_DIR_R)
    # The left hand closes round the grip with the right hand's fingers on its front and left side.
    pad = HAND_SCALE * 2 * FINGER_R
    over = box_sdf(tuple(loc + fwd * ((pad - RIDGE_PAD) * 0.5) + Vector((-pad * 0.3, 0, 0))), (1, 0, 0), tuple(fwd),
                   (sx / 2 + GRIP_PAD + pad * 0.3, sy / 2 + (pad + RIDGE_PAD) * 0.5, sz / 2), corner=0.022)
    c_l = loc + up * GRIP_AT[1]
    left = grip_hand("L", tuple(c_l), tuple(up), FOREARM_L, M, [over], scale=HAND_SCALE, squeeze=SQUEEZE, roll=ROLL_L, tilt=TILT_L,
                     extra_obstacles=[body, shoe] + ball + guard, thumb_flex=THUMB_FLEX_L)
    return right, left


def build_cold_reading():
    reset_scene()
    palette()
    M = weapon_mats("#b27bff", emit=1.15)
    velvet = mat("Velvet", "#7b2456", rough=1.0)
    wax = mat("Wax", "#f3e6c8", rough=0.6)
    flame = mat("Flame", "#ffb040", rough=0.4, emit=3.2)
    mists = [mat(f"BallMist{k}", color, rough=0.08, emit=strength)
             for k, (color, strength) in enumerate((("#9c46ff", 0.9), ("#6a2ed6", 0.7), ("#7f86ff", 0.9), ("#3f55cc", 0.7), ("#48e6ff", 0.9), ("#8fd0ff", 0.8)))]
    shine = mat("Shine", "#ffffff", rough=0.2, emit=1.0)
    iris_glow = mat("IrisGlow", "#62f0ff", rough=0.15, emit=2.2)
    card_back = mat("CardBack", "#3a1466", rough=0.5, emit=0.3)
    cord = mat("TasselGold", "#e8ae36", rough=0.8)

    grip_parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=FRAME_BOTTOM, guard_len=GUARD_LEN, panel="trim")
    trig = [p for p in grip_parts if p.name in ("Trigger", "TriggerToe")]
    grip_parts = [p for p in grip_parts if p not in trig and "GripCapLight" not in p.name and p.name != "Guard" and "GripStud" not in p.name
                  and "GripPanel" not in p.name]
    grip_parts += planchette_guard(G, M)
    for p in grip_parts:
        if "BackRidge" in p.name:
            p.data.materials[0] = M["shell"]     # brass ribs, not gilt bars: they show between the hands
    for p in trig:
        p.data.materials[0] = M["steel"]
        p.name = "Gilt" + p.name     # the export node takes the name "Trigger"
    y_trig = G["trigger"][0]
    z_line = RAIL_TOP + SIGHT_HEIGHT

    iris_ring, iris_eye, lid_u, lid_d, iris_c = iris_parts(M, iris_glow)
    shell = grip_parts + shoe_parts(M, shine) + frame_parts(M) + grip_dress(G, M, velvet) + ball_mount(M) + iris_ring
    for side in (-1, 1):
        shell += flank_emblems(f"Flank{side}", side, M)
    shell += top_rail("TopRail", RAIL_Y[0], RAIL_Y[1], RAIL_TOP, M, width=0.03)
    lug, charm_point = charm_lug(-FRAME_W / 2, 0.09, -0.014, M, out=-1.0)
    shell += lug
    sight_rear, sight_front = sights(M, wax, flame, z_line)

    cards = {i: deck_card(i, M, card_back) for i in range(CARDS)}
    riffle = {i: holo_copy([cards[i][0]], suffix="Riffle") for i in range(CARDS)}
    decal = [side_emblem("Emblem", star_outline(0.0085, 0.0038), -SHOE_W / 2 - 0.002, -0.064, 0.038, M["decal"], depth=0.003)]
    right, left = hands(G, M)
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, REAR_SIGHT_Y, SHOE_Z[1]), None),
        "IronSightFront": (sight_front, (0, FRONT_SIGHT_Y, SHOE_Z[1]), None),
        "Lid": (lid_parts(M, shine), (0, CHAMBER_Y[1] - 0.0016, SHOE_Z[1] - 0.0004), None),
        "Cell": (follower(M), (0, DECK_Y, BORE_Z - CARD_PITCH * CARDS), None),
        "Ball": (ball_parts(mists), BALL, None),
        "BallShine": (ball_shine(shine), BALL, None),
        "IrisEye": (iris_eye, iris_c, None),
        "IrisLidU": (lid_u, iris_c, None),
        "IrisLidD": (lid_d, iris_c, None),
        "Tassel": (tassel(M, cord), LANYARD, None),
        "Trigger": (trig, (0, y_trig, FRAME_BOTTOM - 0.004), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    for i in range(CARDS):
        groups[f"Card{i}"] = (cards[i], card_at(i), None)
        groups[f"Riffle{i}Holo"] = (riffle[i], card_at(i), None)
    empties = {
        "Muzzle": ((0, LIPS_Y[1] + 0.004, BORE_Z), None),
        "SightPoint": ((0, REAR_SIGHT_Y, z_line), None),
        "SightMount": ((0, (RAIL_Y[0] + RAIL_Y[1]) / 2, RAIL_TOP), None),
        "EjectPoint": ((0, DECK_Y - 0.01, SHOE_Z[1] + 0.004), None),
        "VentPoint": ((0, LIPS_Y[0] - 0.004, SHOE_Z[1]), None),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, right, "GripMain", "Shell")
    add_hand(groups, empties, left, "GripSupport", "Shell")
    finish("cold_reading", groups, empties)


if __name__ == "__main__":
    build_cold_reading()
