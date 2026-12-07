"""First-person viewmodel of the Loop-de-Loop (loop_de_loop), the level-50
coaster SMG primary: a midnight-blue receiver styled like the front car of a
roller coaster (a rounded magenta nose round the barrel with two big
headlamps and a chrome bumper, chevrons, rivets and panel seams, a "50" ride
plate, a lap bar, a boarding station at the back) carrying its magazine on
top: a neon coaster loop standing across the barrel, face on to the eye, on
two lattice towers, its chrome rails on a glowing spine ringed with chaser
bulbs, with a train of sixteen little carts riding it (each cart is four
rounds). The loop is the sight: aimed, the eye looks through it at a glowing
pip on a hoop in front of it, the train riding round the target. The
station's roof ridge is the optic rail, with the rear notch at its back.

Same conventions and node contract as build_weapons.py (documented at the top
of weapon_kit.py): origin at the top of the grip, pointing along +Y, its own
palette (set before weapon_mats, so the shared material names stay and every
finish, cell, decal and charm works). The hands are hand_kit.grip_hand hands
at a human size: the right on the pistol grip with its index finger on the
trigger, the left round the vertical foregrip. Moving parts, driven by
scripts/weapons/views/loop_de_loop_view.gd and
scripts/weapons/reloads/loop_de_loop_reload.gd:

  Track       the loop (rails, spine, ties, bulb sockets, lattice towers); its
              pivot is the hinge at its left foot: the reload rolls it out
              to the left about the barrel's axis
    Bulb0..31 the chaser bulbs round the loop's face toward the eye (children of Track)
    IronSightFront  the pip's hoop (child of Track, it rides with the loop)
    Cart0..15 the train, cart 0 leading (children of Track; each node's origin
              is the cart's centre, local Y along the track, local Z towards
              the loop's centre); the view places them on the path below
    RiderCart the rare inspect's little cart with its rider (hidden at rest)
  Trigger     the trigger
  Cell        the neon glow strips, headlamp lenses and muzzle ring

The cart path (Blender space; LoopDeLoopView mirrors it, keep both in sync):
the entry straight from the station at x = -BEND_R along y, a bend to the
right into the loop's foot, the loop round (0, LOOP_Z) across the barrel at
radius LOOP_R drifting from y = LOOP_Y - YS to LOOP_Y + YS, a bend to the left
and the exit straight at x = +BEND_R forward into the tunnel. Carts ride
CART_LIFT inside.

Empties: Muzzle, SightPoint, SightMount, SightFrame (on Track: the irons look through it), EjectPoint (ejection port, right),
VentPoint, FeedPoint (the tunnel mouth), LoopHub (the loop's centre, on
Track), CharmPoint, ElbowR/L, GripMain, GripFore.

    python art/blender/build_weapons_loop_de_loop.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import finish, weapon_mats, charm_lug, side_emblem, top_rail, grip  # noqa: E402
from weapon_kit import xcyl, ycyl, ring, bolts, loft, obox, SIGHT_HEIGHT  # noqa: E402

HAND_SCALE = 0.8
## The receiver: back and front, bottom, deck top, half width.
REC_Y0, REC_Y1 = -0.15, 0.15
REC_ZB, DECK = -0.014, 0.05
REC_HW = 0.034
## The bore and the muzzle.
BORE_Z = 0.02
MUZZLE_Y = 0.312
## The coaster track: rail height on the straights, the loop's centre and
## radius (the loop stands across the barrel, face on to the eye: its centre
## is on the sight line), the drift along the barrel over the loop (entry
## behind, exit in front), the bends' radius from the straights into the loop,
## rail half gauge and radius.
TRACK_Z = 0.064
LOOP_Y = -0.008
LOOP_R = 0.06
LOOP_Z = TRACK_Z + LOOP_R
YS = 0.012
BEND_R = 0.022
BEND_LEN = BEND_R * math.pi / 2
GAUGE = 0.0072
RAIL_R = 0.0026
## The track's length before the loop (straight from the station, then the
## bend) and after it (the bend, then the straight into the tunnel).
ENTRY_LEN = 0.11
EXIT_LEN = 0.1
## The bends' centres (y).
BEND_IN_Y = LOOP_Y - YS - BEND_R
BEND_OUT_Y = LOOP_Y + YS + BEND_R
TUNNEL_Y = (BEND_OUT_Y + 0.016, BEND_OUT_Y + EXIT_LEN - BEND_LEN + 0.004)
## The carts: count, spacing along the track, how far inside the rails they
## ride, their size against the first sketch.
CARTS = 16
CART_GAP = 0.024
CART_LIFT = 0.0095
CART_SCALE = 1.15
BULBS = 32
## The Track node's hinge (its foot on the left of the deck).
HINGE = (-0.03, LOOP_Y, DECK + 0.004)
## The sight: the eye line through the loop's centre, the station's rail
## (an optic's seat, SIGHT_HEIGHT under the eye line), the rear notch, the
## front pip's hoop in front of the loop.
EYE_Z = LOOP_Z
RAIL_TOP = EYE_Z - SIGHT_HEIGHT
MOUNT_Y = -0.085
REAR_Y = -0.139
HOOP_Y = LOOP_Y + 0.027
HOOP_R = LOOP_R - 0.003
## The station's portals (y) and posts (x).
PORTAL_Y = (-0.137, -0.044)
PORTAL_X = (-0.038, 0.017)
## The lattice towers: where on the loop they take hold (radians from its
## foot) and their feet on the deck (x).
TOWER_A = 1.02
TOWER_FOOT_X = 0.03
## The pistol grip and the vertical foregrip.
GRIP_LOC = (0.0, -0.045, -0.104)
GRIP_TILT = -12.0
GRIP_SIZE = (0.06, 0.082, 0.17)
FORE = (0.0, 0.2, -0.062)
FORE_R = 0.019
FORE_LEN = 0.1
## Arms: forearms toward the elbows (weapon space: +X right, +Y forward, +Z up).
FOREARM_R = (0.3, -0.85, -0.45)
FOREARM_L = (-0.45, -0.55, -0.7)
INDEX_FLEX = (18.0, None, None)
## The right hand's roll and tilt, its thumb (over the grip's far side).
ROLL_R = -30.0
TILT_R = 15.0
THUMB_FLEX_R = (0.0, 5.0, 5.0)
THUMB_DIR_R = (0.3, 0.93, 0.18)
## Where the right hand closes, up the grip's axis from its middle; the
## panels' stand-off from the grip's core.
GRIP_AT = 0.04
GRIP_PAD = 0.006


def palette():
    """Midnight-blue coaster car, magenta and track-yellow trim, chrome, cyan neon."""
    mat("Shell", "#2436a8", rough=0.28, metal=0.2)
    mat("Trim", "#ff2d9b", rough=0.34)
    mat("GunDark", "#171a33", rough=0.5, metal=0.2)
    mat("GunSteel", "#dfe4f2", rough=0.2, metal=0.8)
    mat("GunPink", "#ffd53d", rough=0.36)


def path(s):
    """Point on the rails' centre line `s` metres from the loop's foot
    (negative: back round the entry bend and along the straight from the
    station), its tangent and the track's up (towards the loop's centre on
    the loop). LoopDeLoopView.path() is the same sum."""
    length = math.tau * LOOP_R
    if s < -BEND_LEN:
        return Vector((-BEND_R, BEND_IN_Y + s + BEND_LEN, TRACK_Z)), Vector((0, 1, 0)), Vector((0, 0, 1))
    if s < 0.0:
        f = (s + BEND_LEN) / BEND_R
        return (Vector((-BEND_R * math.cos(f), BEND_IN_Y + BEND_R * math.sin(f), TRACK_Z)),
                Vector((math.sin(f), math.cos(f), 0)), Vector((0, 0, 1)))
    if s <= length:
        a = s / LOOP_R
        p = Vector((LOOP_R * math.sin(a), LOOP_Y - YS + 2 * YS * a / math.tau, LOOP_Z - LOOP_R * math.cos(a)))
        return p, Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
    if s < length + BEND_LEN:
        f = (s - length) / BEND_R
        return (Vector((BEND_R * math.sin(f), BEND_OUT_Y - BEND_R * math.cos(f), TRACK_Z)),
                Vector((math.cos(f), math.sin(f), 0)), Vector((0, 0, 1)))
    return Vector((BEND_R, BEND_OUT_Y + s - length - BEND_LEN, TRACK_Z)), Vector((0, 1, 0)), Vector((0, 0, 1))


def side(t, n):
    """The track's sideways axis (to the right of travel) at a point of the path."""
    return t.cross(n).normalized()


def rail_points(s0, s1, off_x, off_n, steps):
    """The polyline of one rail between s0 and s1, `off_x` to the side and `off_n` along the up."""
    pts = []
    for i in range(steps + 1):
        p, t, n = path(s0 + (s1 - s0) * i / steps)
        pts.append(tuple(p + side(t, n) * off_x + n * off_n))
    return pts


def track_section(prefix, s0, s1, steps, M, ties_every=0.017):
    """Two chrome rails on a glowing spine, tied together, between s0 and s1."""
    parts = [tube(prefix + "RailL", rail_points(s0, s1, -GAUGE, 0.0, steps), RAIL_R, m=M["steel"], segs=8),
             tube(prefix + "RailR", rail_points(s0, s1, GAUGE, 0.0, steps), RAIL_R, m=M["steel"], segs=8),
             tube(prefix + "Spine", rail_points(s0, s1, 0.0, -0.0052, steps), 0.003, m=M["cell"], segs=8)]
    count = max(1, int((s1 - s0) / ties_every))
    for i in range(count + 1):
        s = s0 + (s1 - s0) * i / count
        p, t, n = path(s)
        parts.append(obox(f"{prefix}Tie{i}", (2 * GAUGE + 0.004, 0.0034, 0.0042), tuple(p - n * 0.0032), tuple(side(t, n)), tuple(t), bevel=0.0008, m=M["dark"]))
    return parts


def cart(name, s, M, body_m, lamp_m, seat_m):
    """One cart at `s` along the track: a rounded tub with a raised nose, a seat
    back, a stripe, two tiny headlights and four wheels under it (CART_SCALE
    times the sketch's size). Returns (parts, frame)."""
    p, t, n = path(s)
    c = p + n * CART_LIFT
    x = side(t, n)
    k = CART_SCALE

    def at(u, v, w):
        return tuple(c + x * (u * k) + t * (v * k) + n * (w * k))
    parts = [
        obox(name + "Tub", (0.0148 * k, 0.0158 * k, 0.0072 * k), at(0, -0.0005, 0), tuple(x), tuple(t), bevel=0.0026 * k, m=body_m),
        obox(name + "Nose", (0.0136 * k, 0.0052 * k, 0.0094 * k), at(0, 0.0072, 0.0012), tuple(x), tuple(t), bevel=0.0022 * k, m=body_m),
        obox(name + "Seat", (0.0118 * k, 0.0034 * k, 0.0078 * k), at(0, -0.0066, 0.0042), tuple(x), tuple(t), bevel=0.0012 * k, m=seat_m),
        obox(name + "Stripe", (0.0152 * k, 0.0026 * k, 0.0074 * k), at(0, 0.0028, 0.0002), tuple(x), tuple(t), bevel=0.0006 * k, m=M["pink"]),
    ]
    for j, u in enumerate((-0.0036, 0.0036)):
        parts.append(sphere(f"{name}Lamp{j}", 0.0017 * k, at(u, 0.0099, 0.0022), m=lamp_m, segs=8, rings=5))
    for i, (u, v) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        w = Vector(at(u * GAUGE / k, v * 0.0048, -0.0052))
        parts.append(tube(f"{name}Wheel{i}", [tuple(w - x * 0.0013), tuple(w + x * 0.0013)], 0.0022, m=M["dark"], segs=8))
    fr = Matrix(((x.x, t.x, n.x, c.x), (x.y, t.y, n.y, c.y), (x.z, t.z, n.z, c.z), (0, 0, 0, 1)))
    return parts, fr


def rider(M, body_m, lamp_m, seat_m):
    """The rare inspect's cart: a cart like the others with a tiny rider in it,
    arms thrown up (parked on the entry straight, hidden at rest)."""
    s = -0.075
    parts, fr = cart("Rider", s, M, body_m, lamp_m, seat_m)
    p, t, n = path(s)
    c = p + n * CART_LIFT
    skin = mat("RiderSkin", "#ffcf9e", rough=0.6)
    shirt = mat("RiderShirt", "#35f2ff", rough=0.5, emit=0.4)
    head = c + n * 0.0122 - t * 0.0012
    parts += [
        sphere("RiderBody", 0.0042, tuple(c + n * 0.0062 - t * 0.0016), scale=(1.1, 0.9, 1.2), m=shirt, segs=10, rings=6),
        sphere("RiderHead", 0.0036, tuple(head), m=skin, segs=10, rings=6),
        sphere("RiderCap", 0.0034, tuple(head + n * 0.0016), scale=(1.05, 1.05, 0.6), m=M["trim"], segs=10, rings=6),
    ]
    for k in (-1, 1):
        a = c + n * 0.0074 + side(t, n) * (k * 0.004)
        b = c + n * 0.0168 + side(t, n) * (k * 0.0074) + t * 0.002
        parts.append(tube(f"RiderArm{k}", [tuple(a), tuple(b)], 0.0011, m=shirt, segs=6))
        parts.append(sphere(f"RiderHand{k}", 0.0015, tuple(b), m=skin, segs=6, rings=4))
    return parts, fr


def receiver(M):
    """The coaster-car body: its belly and deck, chevrons, rivet rows and panel
    seams, the ride-number plate on the left flank, and the front car's
    rounded magenta nose round the barrel's root with two big headlamps and a
    chrome bumper."""
    parts = [
        loft("Body", [(REC_Y0, 0.03, 0.026, 0.022, 0.012), (REC_Y0 + 0.03, REC_HW, 0.032, 0.018, 0.016), (0.1, REC_HW, 0.032, 0.018, 0.016),
                      (0.13, 0.033, 0.03, 0.02, 0.016)], M["shell"]),
        box("Belly", (0.062, 0.24, 0.016), (0, 0.0, REC_ZB + 0.004), bevel=0.006, m=M["trim"]),
        box("Deck", (0.064, 0.27, 0.006), (0, 0.0, DECK - 0.002), bevel=0.002, m=M["dark"]),
        box("DeckEdgeL", (0.004, 0.27, 0.007), (-REC_HW + 0.001, 0.0, DECK - 0.001), bevel=0.0012, m=M["pink"]),
        box("DeckEdgeR", (0.004, 0.27, 0.007), (REC_HW - 0.001, 0.0, DECK - 0.001), bevel=0.0012, m=M["pink"]),
        # The front car's nose: a rounded magenta hood swelling over the
        # receiver's front and rolling down round the barrel.
        loft("Nose", [(0.118, 0.035, 0.031, 0.019, 0.016), (0.15, 0.038, 0.033, 0.019, 0.02), (0.185, 0.036, 0.031, 0.019, 0.022),
                      (0.21, 0.031, 0.026, 0.019, 0.02), (0.226, 0.024, 0.02, 0.019, 0.016), (0.236, 0.016, 0.014, 0.02, 0.012)], M["trim"], n=36),
        box("NoseGrille", (0.022, 0.006, 0.008), (0, 0.226, 0.003), bevel=0.002, m=M["dark"]),
        box("NoseStripe", (0.012, 0.09, 0.004), (0, 0.17, 0.0515), bevel=0.0015, m=M["pink"]),
        tube("Bumper", [(-0.036, 0.205, -0.008), (-0.03, 0.229, -0.009), (0.03, 0.229, -0.009), (0.036, 0.205, -0.008)], 0.0035, m=M["steel"], segs=10),
    ]
    for sd in (-1, 1):
        # Headlamps on the hood's front shoulders: a chrome bezel, a dark cup (the lens is Cell).
        parts.append(ycyl(f"Headlamp{sd}", 0.0095, 0.008, 0.214, z=0.03, x=sd * 0.019, m=M["steel"], segs=20))
        parts.append(ycyl(f"HeadlampCup{sd}", 0.0078, 0.004, 0.2185, z=0.03, x=sd * 0.019, m=M["dark"], segs=18))
        parts.append(sphere(f"BumperEnd{sd}", 0.0048, (sd * 0.036, 0.205, -0.008), m=M["pink"], segs=12, rings=8))
    k32 = (math.cos(math.radians(32)), math.sin(math.radians(32)))
    for sd in (-1, 1):
        # Chevrons down the flanks, pointing forward.
        for k in range(3):
            y = -0.06 + k * 0.03
            for sgn in (-1, 1):
                parts.append(obox(f"Chev{sd}{k}{sgn}", (0.016, 0.0055, 0.0025), (sd * (REC_HW + 0.0004), y, 0.006 + sgn * 0.0055),
                                  (0, k32[0], -sgn * k32[1]), (0, 0, 1), bevel=0.0006, m=M["pink"]))
        # Panel seams and rivet rows.
        for j, y in enumerate((-0.098, 0.022, 0.104)):
            parts.append(box(f"Seam{sd}{j}", (0.0012, 0.0016, 0.038), (sd * (REC_HW + 0.0001), y, 0.019), bevel=0.0, m=M["dark"]))
        for j in range(12):
            y = -0.128 + j * 0.0205
            if sd < 0 and 0.03 < y < 0.09:
                continue    # the number plate
            parts.append(sphere(f"Rivet{sd}{j}", 0.0016, (sd * (REC_HW + 0.0002), y, 0.0425), m=M["steel"], segs=8, rings=5))
            parts.append(sphere(f"RivetLo{sd}{j}", 0.0016, (sd * (REC_HW + 0.0002), y, -0.0045), m=M["steel"], segs=8, rings=5))
    # The ride-number plate on the left flank: a yellow plate, a dark rim and
    # a big "50" in blocky segments (read from the left: forward is to the reader's left).
    px = -REC_HW - 0.0012
    parts.append(box("PlateRim", (0.0024, 0.046, 0.03), (px, 0.06, 0.02), bevel=0.003, m=M["dark"]))
    parts.append(box("Plate", (0.0024, 0.041, 0.025), (px - 0.0008, 0.06, 0.02), bevel=0.0025, m=M["pink"]))
    dx = px - 0.0021
    w, h, th = 0.012, 0.016, 0.0026

    def seg(name, y, z, ly, lz):
        parts.append(box(name, (0.0016, ly, lz), (dx, y, z), bevel=0.0003, m=M["dark"]))
    for d, yc in (("5", 0.069), ("0", 0.051)):
        top, mid, bot = 0.02 + h / 2 - th / 2, 0.02, 0.02 - h / 2 + th / 2
        yl, yr = yc - w / 2 + th / 2, yc + w / 2 - th / 2
        seg(f"Digit{d}Top", yc, top, w, th)
        seg(f"Digit{d}Bot", yc, bot, w, th)
        if d == "5":
            seg("Digit5Mid", yc, mid, w, th)
            seg("Digit5Up", yr, (top + mid) / 2, th, h / 2)
            seg("Digit5Lo", yl, (mid + bot) / 2, th, h / 2)
        else:
            seg("Digit0L", yl, mid, th, h)
            seg("Digit0R", yr, mid, th, h)
    return parts


def barrel(M):
    """The barrel in a ventilated chrome shroud, magenta bands, the muzzle crown."""
    parts = [
        ycyl("Barrel", 0.0105, 0.1, 0.27, z=BORE_Z, m=M["dark"], segs=16),
        ycyl("Shroud", 0.0175, 0.075, 0.27, z=BORE_Z, m=M["steel"], segs=20),
        ring("ShroudBand0", 0.018, 0.0026, 0.238, z=BORE_Z, m=M["trim"], segs=20),
        ring("ShroudBand1", 0.018, 0.0026, 0.3, z=BORE_Z, m=M["trim"], segs=20),
        ycyl("Crown", 0.016, 0.012, 0.305, z=BORE_Z, m=M["dark"], segs=18),
        ycyl("Bore", 0.0075, 0.004, MUZZLE_Y - 0.0015, z=BORE_Z, m=mat("Bore", "#0b0c1a", rough=0.9), segs=14, bevel=0.0),
    ]
    for k in range(4):
        parts.append(xcyl(f"PortL{k}", 0.0042, 0.006, (-0.0155, 0.25 + k * 0.014, BORE_Z), m=M["dark"], segs=10))
        parts.append(cyl(f"PortT{k}", 0.0042, 0.006, (0, 0.25 + k * 0.014, BORE_Z + 0.0155), segs=10, bevel=0.0, m=M["dark"]))
    return parts


def station(M):
    """The boarding station over the entry straight: two portal frames that
    carry the optic rail on their crossbars (the rail is the station's roof
    ridge), a magenta canopy on the left over the cars, and a little sign."""
    parts = []
    z_bar = RAIL_TOP - 0.0055
    for i, y in enumerate(PORTAL_Y):
        for j, x in enumerate(PORTAL_X):
            parts.append(cyl(f"StationPost{i}{j}", 0.0024, z_bar - DECK, (x, y, (DECK + z_bar) / 2), segs=10, bevel=0.0, m=M["steel"]))
            parts.append(box(f"StationFoot{i}{j}", (0.009, 0.009, 0.004), (x, y, DECK + 0.002), bevel=0.0012, m=M["dark"]))
        parts.append(box(f"StationBar{i}", (PORTAL_X[1] - PORTAL_X[0] + 0.008, 0.007, 0.005), ((PORTAL_X[0] + PORTAL_X[1]) / 2, y, z_bar),
                         bevel=0.0015, m=M["trim"]))
    yc, ly = (PORTAL_Y[0] + PORTAL_Y[1]) / 2, PORTAL_Y[1] - PORTAL_Y[0] + 0.01
    parts.append(box("Canopy", (0.022, ly, 0.004), (PORTAL_X[0] + 0.007, yc, z_bar + 0.0035), bevel=0.0015, m=M["trim"]))
    parts.append(box("CanopyTrim", (0.003, ly, 0.006), (PORTAL_X[0] - 0.003, yc, z_bar + 0.0005), bevel=0.001, m=M["pink"]))
    parts.append(box("StationSign", (0.003, 0.034, 0.012), (PORTAL_X[0] - 0.0035, yc, z_bar - 0.009), bevel=0.0012, m=M["shell"]))
    parts += top_rail("TopRail", MOUNT_Y - 0.05, MOUNT_Y + 0.05, RAIL_TOP, M, width=0.024)
    return parts


def tunnel(M):
    """The tunnel over the exit straight (the chamber's mouth): a blue arch with a
    yellow portal ring."""
    y0, y1 = TUNNEL_Y
    return [
        loft("Tunnel", [(y0, 0.019, 0.016, TRACK_Z + 0.004, 0.012, BEND_R), (y1, 0.019, 0.016, TRACK_Z + 0.004, 0.012, BEND_R)], M["shell"]),
        torus("PortalArch", 0.0185, 0.0028, (BEND_R, y0 - 0.001, TRACK_Z + 0.004), rot=rad(90, 0, 0), m=M["pink"], major_segs=24, minor_segs=6),
        box("PortalMouth", (0.026, 0.004, 0.022), (BEND_R, y0 + 0.0005, TRACK_Z + 0.004), bevel=0.003, m=mat("TunnelDark", "#05060d", rough=0.95)),
    ]


def sights(M):
    """The iron sights: a low notch at the back of the station's rail
    (IronSightRear) and, in front of the loop, a thin chrome hoop with a
    glowing pip on a fine post at its centre (IronSightFront): aimed, the eye
    looks through the loop at the pip, the train riding round the target."""
    h = EYE_Z - RAIL_TOP
    # The rear sight sits low (two glowing dots on short ears) so that, aimed,
    # the loop and its pip fill the view over it.
    ear = h * 0.45
    rear = [box("RearBase", (0.026, 0.008, h * 0.2), (0, REAR_Y, RAIL_TOP + h * 0.1), bevel=0.002, m=M["dark"])]
    for i, sd in enumerate((-1, 1)):
        rear.append(box(f"RearEar{i}", (0.0055, 0.006, ear), (sd * 0.0085, REAR_Y, RAIL_TOP + ear / 2), bevel=0.0015, m=M["dark"]))
        rear.append(sphere(f"RearDot{i}", 0.002, (sd * 0.0085, REAR_Y - 0.0035, RAIL_TOP + ear - 0.002), m=M["cell"], segs=8, rings=5))
    front = [
        torus("PipHoop", HOOP_R, 0.0014, (0, HOOP_Y, EYE_Z), rot=rad(90, 0, 0), m=M["steel"], major_segs=64, minor_segs=6),
        obox("PipPost", (0.0018, 0.0018, HOOP_R - 0.003), (0, HOOP_Y, EYE_Z - (HOOP_R - 0.003) / 2 - 0.0026), (1, 0, 0), (0, 1, 0), bevel=0.0, m=M["steel"]),
        sphere("PipDot", 0.0028, (0, HOOP_Y - 0.0006, EYE_Z), m=M["cell"], segs=12, rings=8),
    ]
    # The hoop's clips onto the loop's front rail (left, right, top).
    for i, a in enumerate((math.pi / 2, math.pi, 3 * math.pi / 2)):
        x, z = HOOP_R * math.sin(a), EYE_Z - HOOP_R * math.cos(a)
        front.append(obox(f"PipClip{i}", (0.003, 0.012, 0.003), (x, HOOP_Y - 0.006, z), (1, 0, 0), (0, 1, 0), bevel=0.0008, m=M["steel"]))
    return rear, front


def track(M, lamp_m, socket_m):
    """The loop (the Track node's parts): its rails, spine and ties, the
    chaser bulbs round its face toward the eye, and two lattice towers that
    stand it on the deck like a coaster's steel supports."""
    length = math.tau * LOOP_R
    parts = track_section("Loop", 0.0, length, 96, M, ties_every=0.014)
    bulbs = {}
    for i in range(BULBS):
        s = length * i / BULBS    # one on the crest, where the sight's outline samples it
        p, t, n = path(s)
        x = side(t, n)
        c = p - n * 0.0045 + x * 0.0066
        parts.append(tube(f"Socket{i}", [tuple(c - x * 0.0006), tuple(c - x * 0.0026)], 0.0028, m=socket_m, segs=10))
        bulbs[f"Bulb{i}"] = ([sphere(f"Bulb{i}Glass", 0.0024, tuple(c), m=lamp_m, segs=8, rings=5)], tuple(c))
    # The lattice towers: from the loop's lower flanks down to the deck, two
    # legs each (behind and in front of the rails) laced with zig-zag braces.
    for k, a in enumerate((TOWER_A, math.tau - TOWER_A)):
        p, _t, n = path(a * LOOP_R)
        top = p - n * 0.008
        sd = 1 if k == 0 else -1
        foot = Vector((sd * TOWER_FOOT_X, p.y, DECK + 0.003))
        legs = []
        for j, dy in enumerate((-0.0085, 0.0085)):
            a_ = top + Vector((0, dy, 0))
            b_ = foot + Vector((0, dy * 1.5, 0))
            legs.append((a_, b_))
            parts.append(tube(f"Tower{k}Leg{j}", [tuple(a_), tuple(b_)], 0.0019, m=M["steel"], segs=8))
        steps = 4
        for i in range(steps):
            u0, u1 = i / steps, (i + 1) / steps
            (a0, b0), (a1, b1) = legs
            pa = a0.lerp(b0, u0) if i % 2 == 0 else a1.lerp(b1, u0)
            pb = a1.lerp(b1, u1) if i % 2 == 0 else a0.lerp(b0, u1)
            parts.append(tube(f"Tower{k}Brace{i}", [tuple(pa), tuple(pb)], 0.0011, m=M["trim"], segs=6))
        parts.append(box(f"Tower{k}Foot", (0.012, 0.03, 0.004), (foot.x, foot.y, DECK + 0.002), bevel=0.0012, m=M["dark"]))
    # The loop's foot down to the hinge on the deck.
    parts.append(box("LoopFoot", (0.03, 0.03, 0.006), (0, LOOP_Y, DECK + 0.003), bevel=0.0015, m=M["dark"]))
    parts.append(xcyl("Hinge", 0.0035, 0.016, (HINGE[0] + 0.006, HINGE[1], HINGE[2]), m=M["steel"], segs=12))
    return parts, bulbs


def guard_points(loc, tilt_deg, size, body_bottom, guard_len=0.1):
    """weapon_kit.grip()'s trigger guard bow (the same sums), for the hand solver."""
    _sx, sy, _sz = size
    th = math.radians(tilt_deg)

    def front_y(zw):
        zl = (zw - loc[2] - (sy / 2) * math.sin(th)) / math.cos(th)
        return loc[1] + (sy / 2) * math.cos(th) - zl * math.sin(th)
    z_strap = body_bottom - 0.047
    y0 = front_y(z_strap)
    y1 = y0 + guard_len
    pts = [(0, y0 - 0.01, z_strap), (0, y1 - 0.034, z_strap)]
    for k in range(1, 6):
        a = math.radians(-90 + 18 * k)
        pts.append((0, y1 - 0.034 + math.cos(a) * 0.034, z_strap + 0.034 + math.sin(a) * 0.034))
    pts.append((0, y1, body_bottom + 0.006))
    return pts


def hands(G, M):
    """The right hand round the pistol grip (index on the trigger), the left
    round the vertical foregrip."""
    th = G["tilt"]
    up = Vector((0.0, -math.sin(th), math.cos(th)))
    fwd = Vector((0.0, math.cos(th), math.sin(th)))
    loc = Vector(GRIP_LOC)
    sx, sy, sz = GRIP_SIZE
    grip_box = box_sdf(tuple(loc), (1, 0, 0), tuple(fwd), (sx / 2 + GRIP_PAD, sy / 2 + GRIP_PAD, sz / 2), corner=0.02)
    y_trig, _z_trig = G["trigger"]
    trig = box_sdf((0.0, y_trig + 0.004, REC_ZB - 0.02), (1, 0, 0), (0, 1, 0), (0.007, 0.008, 0.02), corner=0.004)
    body = box_sdf((0.0, 0.0, (REC_ZB + DECK) / 2), (1, 0, 0), (0, 1, 0), (REC_HW + 0.002, 0.16, (DECK - REC_ZB) / 2 + 0.006), corner=0.01)
    pts = guard_points(GRIP_LOC, GRIP_TILT, GRIP_SIZE, REC_ZB)
    guard = [capsule_sdf(a, b, 0.0075) for a, b in zip(pts[:-1], pts[1:])]
    c_r = loc + up * GRIP_AT
    right = grip_hand("R", tuple(c_r), tuple(up), FOREARM_R, M, [grip_box], scale=HAND_SCALE, squeeze=0.0, roll=ROLL_R, tilt=TILT_R,
                      extra_obstacles=[trig, body] + guard, finger_flex={"Index": INDEX_FLEX}, thumb_flex=THUMB_FLEX_R, thumb_dir=THUMB_DIR_R)
    fore = [cylinder_sdf(FORE, (0, 0, 1), FORE_R + 0.0025)]
    over = [box_sdf((0.0, FORE[1], REC_ZB - 0.002), (1, 0, 0), (0, 1, 0), (0.02, 0.027, 0.013), corner=0.006),
            cylinder_sdf((0, 0.27, BORE_Z), (0, 1, 0), 0.018)]
    c_l = Vector(FORE) + Vector((0, 0, 0.006))
    left = grip_hand("L", tuple(c_l), (0, 0.12, 1.0), FOREARM_L, M, fore, scale=HAND_SCALE, squeeze=0.12, roll=-24.0, tilt=10.0,
                     extra_obstacles=over)
    return right, left


def build_loop_de_loop():
    reset_scene()
    palette()
    M = weapon_mats("#35f2ff", emit=2.4)
    lamp_m = mat("TrackLamp", "#fff1a8", rough=0.3, emit=1.6)
    socket_m = mat("TrackSocket", "#2a1030", rough=0.5)
    cart_a = mat("CartMagenta", "#ff2d9b", rough=0.3)
    cart_b = mat("CartYellow", "#ffd53d", rough=0.3)
    seat_m = mat("CartSeat", "#171a33", rough=0.6)
    cart_lamp = mat("CartLamp", "#fffbe0", rough=0.3, emit=3.0)

    grip_parts, G = grip("", GRIP_LOC, M, tilt=GRIP_TILT, size=GRIP_SIZE, body_bottom=REC_ZB, guard_len=0.1, panel="trim")
    trig = [p for p in grip_parts if p.name in ("Trigger", "TriggerToe")]
    grip_parts = [p for p in grip_parts if p not in trig]
    for p in trig:
        p.name = "Trig" + p.name     # the export node takes the name "Trigger"
    y_trig = G["trigger"][0]

    shell = grip_parts + receiver(M) + barrel(M) + station(M) + tunnel(M)
    # The straights the loop joins: the entry from the station and the exit into the tunnel.
    length = math.tau * LOOP_R
    shell += track_section("Entry", -ENTRY_LEN, -0.003, 16, M)
    shell += track_section("Exit", length + 0.003, length + EXIT_LEN, 16, M)
    # The lap bar across the deck in front of the tunnel: a chrome U with a padded top.
    shell += [tube("LapBar", [(-0.03, 0.118, DECK), (-0.028, 0.118, DECK + 0.016), (-0.02, 0.118, DECK + 0.022), (0.02, 0.118, DECK + 0.022),
                              (0.028, 0.118, DECK + 0.016), (0.03, 0.118, DECK)], 0.0028, m=M["steel"], segs=10),
              xcyl("LapPad", 0.0055, 0.036, (0, 0.118, DECK + 0.022), m=M["dark"], segs=16),
              xcyl("LapPadBand", 0.0059, 0.006, (0, 0.118, DECK + 0.022), m=M["pink"], segs=16)]
    # The vertical foregrip: a ribbed post under the nose with a magenta cap and a neon lens.
    shell += [
        box("ForeMount", (0.036, 0.05, 0.022), (0, FORE[1], REC_ZB - 0.002), bevel=0.007, m=M["dark"]),
        cyl("Foregrip", FORE_R, FORE_LEN, FORE, segs=20, bevel=0.006, m=M["dark"]),
        cyl("ForeCap", FORE_R + 0.0025, 0.01, (FORE[0], FORE[1], FORE[2] - FORE_LEN / 2 - 0.003), segs=20, bevel=0.003, m=M["trim"]),
    ]
    for k in range(5):
        shell.append(torus(f"ForeRib{k}", FORE_R + 0.0004, 0.0016, (FORE[0], FORE[1], FORE[2] - 0.034 + k * 0.017), m=M["trim"], major_segs=20, minor_segs=5))
    # The rear: a magenta cap with a yellow bumper (no stock: it is an SMG).
    shell += [
        box("RearCap", (0.07, 0.03, 0.06), (0, REC_Y0 + 0.004, 0.018), bevel=0.012, m=M["trim"]),
        box("RearBumper", (0.074, 0.01, 0.012), (0, REC_Y0 - 0.011, 0.012), bevel=0.004, m=M["pink"]),
        box("EjectPort", (0.004, 0.034, 0.014), (REC_HW + 0.0012, 0.06, 0.024), bevel=0.001, m=M["dark"]),
    ]
    shell += bolts("Pin", [(-REC_HW - 0.001, -0.1, 0.03), (REC_HW + 0.001, 0.11, 0.0), (-REC_HW - 0.001, 0.11, 0.0)], M["steel"], radius=0.0045, height=0.004)
    lug, charm_point = charm_lug(-REC_HW, -0.118, -0.002, M)
    shell += lug
    sight_rear, sight_front = sights(M)

    # The neon: strips along both flanks, the headlamp lenses, the foregrip lens, the muzzle ring.
    cell = [box("CellStripL", (0.003, 0.16, 0.005), (-REC_HW - 0.0006, 0.0, 0.032), bevel=0.001, m=M["cell"]),
            box("CellStripR", (0.003, 0.16, 0.005), (REC_HW + 0.0006, -0.02, 0.032), bevel=0.001, m=M["cell"]),
            ring("MuzzleGlow", 0.0128, 0.0022, MUZZLE_Y - 0.0005, z=BORE_Z, m=M["cell"], segs=18),
            cyl("ForeLens", 0.008, 0.003, (FORE[0], FORE[1], FORE[2] - FORE_LEN / 2 - 0.0095), segs=16, bevel=0.0, m=M["cell"])]
    for side in (-1, 1):
        cell.append(ycyl(f"HeadlampLens{side}", 0.0072, 0.003, 0.2205, z=0.03, x=side * 0.019, m=M["cell"], segs=18, bevel=0.0))

    track_parts, bulbs = track(M, lamp_m, socket_m)
    carts = {}
    s0 = length + EXIT_LEN - 0.012 - (CARTS - 1) * CART_GAP
    for i in range(CARTS):
        parts, fr = cart(f"Cart{i}", s0 + (CARTS - 1 - i) * CART_GAP, M, cart_a if i % 2 == 0 else cart_b, cart_lamp, seat_m)
        carts[f"Cart{i}"] = (parts, fr)
    rider_parts, rider_fr = rider(M, cart_a, cart_lamp, seat_m)

    emblem = [(-0.012, -0.008), (0.012, -0.008), (0.012, 0.008), (-0.012, 0.008)]
    decal = [side_emblem("Emblem", emblem, -REC_HW - 0.001, -0.075, 0.03, M["decal"], depth=0.003)]
    right, left = hands(G, M)
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "Cell": (cell, (0, 0.0, 0.032), None),
        "IronSightRear": (sight_rear, (0, REAR_Y, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, HOOP_Y, EYE_Z), "Track"),
        "Trigger": (trig, (0, y_trig, REC_ZB - 0.004), None),
        "Track": (track_parts, HINGE, None),
        "RiderCart": (rider_parts, rider_fr, "Track"),
        "Decal": (decal, (0, 0, 0), None),
    }
    for name, (parts, c) in bulbs.items():
        groups[name] = (parts, c, "Track")
    for name, (parts, fr) in carts.items():
        groups[name] = (parts, fr, "Track")
    empties = {
        "Muzzle": ((0, MUZZLE_Y + 0.004, BORE_Z), None),
        "SightPoint": ((0, REAR_Y, EYE_Z), None),
        "SightMount": ((0, MOUNT_Y, RAIL_TOP), None),
        "EjectPoint": ((REC_HW + 0.006, 0.06, 0.024), None),
        "VentPoint": ((0, 0.26, BORE_Z + 0.018), None),
        "FeedPoint": ((BEND_R, TUNNEL_Y[0], TRACK_Z + 0.006), None),
        "LoopHub": ((0.0, LOOP_Y, LOOP_Z), "Track"),
        # The iron sights look through the loop (SightRig leaves its parent out of the iron-sight outline).
        "SightFrame": ((0.0, LOOP_Y, LOOP_Z), "Track"),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, right, "GripMain", "Shell")
    add_hand(groups, empties, left, "GripFore", "Shell")
    finish("loop_de_loop", groups, empties)


if __name__ == "__main__":
    build_loop_de_loop()
