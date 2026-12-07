"""First-person viewmodel of the Loop-de-Loop (loop_de_loop), the level-50
coaster SMG primary: a midnight-blue receiver styled like the lead car of a
roller coaster (a magenta nose round the barrel with two headlamps, chevrons,
a boarding station at the back) carrying its magazine on top: a neon coaster
loop of chrome rails on a glowing spine, ringed with chaser bulbs, with a
train of sixteen little carts riding it (each cart is four rounds). The
train rolls round the loop and into the tunnel over the chamber as it fires;
the sight rail rides above the loop on a gantry from the right side, so the
loop stays under the eye line.

Same conventions and node contract as build_weapons.py (documented at the top
of weapon_kit.py): origin at the top of the grip, pointing along +Y, its own
palette (set before weapon_mats, so the shared material names stay and every
finish, cell, decal and charm works). The hands are hand_kit.grip_hand hands
at a human size: the right on the pistol grip with its index finger on the
trigger, the left round the vertical foregrip. Moving parts, driven by
scripts/weapons/views/loop_de_loop_view.gd and
scripts/weapons/reloads/loop_de_loop_reload.gd:

  Track       the loop (rails, spine, ties, bulb sockets); its pivot is the
              hinge at its left foot (local Y axis): the reload rolls it out
              to the left
    Bulb0..23 the chaser bulbs round the loop's left face (children of Track)
    Cart0..15 the train, cart 0 leading (children of Track; each node's origin
              is the cart's centre, local Y along the track, local Z towards
              the loop's centre); the view places them on the path below
    RiderCart the rare inspect's little cart with its rider (hidden at rest)
  Trigger     the trigger
  Cell        the neon glow strips, headlamp lenses and muzzle ring

The cart path (Blender space; LoopDeLoopView mirrors it, keep both in sync):
the entry straight at x = -XS along y up to LOOP_Y at TRACK_Z, the loop round
(LOOP_Y, LOOP_Z) at radius LOOP_R drifting from x = -XS to +XS, then the exit
straight at x = +XS forward into the tunnel. Carts ride CART_LIFT inside.

Empties: Muzzle, SightPoint, SightMount, EjectPoint (ejection port, right),
VentPoint, FeedPoint (the tunnel mouth), LoopHub (the loop's centre, on
Track), CharmPoint, ElbowR/L, GripMain, GripFore.

    python art/blender/build_weapons_loop_de_loop.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import finish, weapon_mats, charm_lug, side_emblem, sights_notch, top_rail, grip  # noqa: E402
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
## radius, the sideways drift over the loop, rail half gauge and radius.
TRACK_Z = 0.064
LOOP_Y = -0.008
LOOP_R = 0.05
LOOP_Z = TRACK_Z + LOOP_R
XS = 0.012
## The loop turns this far (degrees) about the upright through its foot, so
## its face looks back toward the player's eye.
LOOP_YAW = 24.0
GAUGE = 0.0072
RAIL_R = 0.0026
## Entry straight back to the station, exit straight forward into the tunnel.
ENTRY_LEN = 0.1
EXIT_LEN = 0.075
TUNNEL_Y = (LOOP_Y + 0.04, LOOP_Y + 0.092)
## The carts: count, spacing along the track, how far inside the rails they ride.
CARTS = 16
CART_GAP = 0.0205
CART_LIFT = 0.0085
BULBS = 24
## The Track node's hinge (its foot on the left of the deck).
HINGE = (-0.03, LOOP_Y, DECK + 0.004)
## The sight gantry: rail top over the loop, the towers' x and their y.
RAIL_TOP = 0.196
POST_X = 0.033
POST_Y = (LOOP_Y - 0.078, LOOP_Y + 0.07)
## The pistol grip and the vertical foregrip.
GRIP_LOC = (0.0, -0.045, -0.104)
GRIP_TILT = -12.0
GRIP_SIZE = (0.06, 0.082, 0.17)
FORE = (0.0, 0.2, -0.062)
FORE_R = 0.019
FORE_LEN = 0.1
## Arms: forearms toward the elbows (weapon space: +X right, +Y forward, +Z up).
FOREARM_R = (0.24, -0.78, -0.55)
FOREARM_L = (-0.45, -0.55, -0.7)
INDEX_FLEX = (20.0, None, None)
## Where the right hand closes, up the grip's axis from its middle; the
## panels' stand-off from the grip's core.
GRIP_AT = 0.025
GRIP_PAD = 0.006


def palette():
    """Midnight-blue coaster car, magenta and track-yellow trim, chrome, cyan neon."""
    mat("Shell", "#2436a8", rough=0.28, metal=0.2)
    mat("Trim", "#ff2d9b", rough=0.34)
    mat("GunDark", "#171a33", rough=0.5, metal=0.2)
    mat("GunSteel", "#dfe4f2", rough=0.2, metal=0.8)
    mat("GunPink", "#ffd53d", rough=0.36)


def path(s):
    """Point on the rails' centre line `s` metres from the loop's entry
    (negative: back along the entry straight), its tangent and the track's
    up (towards the loop's centre on the loop)."""
    length = math.tau * LOOP_R
    if s < 0.0:
        return Vector((-XS, LOOP_Y + s, TRACK_Z)), Vector((0, 1, 0)), Vector((0, 0, 1))
    if s > length:
        return Vector((XS, LOOP_Y + s - length, TRACK_Z)), Vector((0, 1, 0)), Vector((0, 0, 1))
    a = s / LOOP_R
    x = -XS + 2 * XS * a / math.tau
    turn = Matrix.Rotation(math.radians(LOOP_YAW), 3, "Z")
    p = turn @ Vector((x, LOOP_R * math.sin(a), 0.0)) + Vector((0, LOOP_Y, LOOP_Z - LOOP_R * math.cos(a)))
    return p, turn @ Vector((0, math.cos(a), math.sin(a))), turn @ Vector((0, -math.sin(a), math.cos(a)))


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
             tube(prefix + "Spine", rail_points(s0, s1, 0.0, -0.0062, steps), 0.0034, m=M["cell"], segs=8)]
    count = max(1, int((s1 - s0) / ties_every))
    for i in range(count + 1):
        s = s0 + (s1 - s0) * i / count
        p, t, n = path(s)
        parts.append(obox(f"{prefix}Tie{i}", (2 * GAUGE + 0.004, 0.0034, 0.0042), tuple(p - n * 0.0032), tuple(side(t, n)), tuple(t), bevel=0.0008, m=M["dark"]))
    return parts


def cart(name, s, M, body_m, lamp_m, seat_m):
    """One cart at `s` along the track: a rounded tub with a raised nose, a seat
    back, a stripe, a headlamp and four wheels under it. Returns (parts, frame)."""
    p, t, n = path(s)
    c = p + n * CART_LIFT
    x = side(t, n)

    def at(u, v, w):
        return tuple(c + x * u + t * v + n * w)
    parts = [
        obox(name + "Tub", (0.0148, 0.0158, 0.0072), at(0, -0.0005, 0), tuple(x), tuple(t), bevel=0.0026, m=body_m),
        obox(name + "Nose", (0.0136, 0.0052, 0.0094), at(0, 0.0072, 0.0012), tuple(x), tuple(t), bevel=0.0022, m=body_m),
        obox(name + "Seat", (0.0118, 0.0034, 0.0078), at(0, -0.0066, 0.0042), tuple(x), tuple(t), bevel=0.0012, m=seat_m),
        obox(name + "Stripe", (0.0152, 0.0026, 0.0074), at(0, 0.0028, 0.0002), tuple(x), tuple(t), bevel=0.0006, m=M["pink"]),
        sphere(name + "Lamp", 0.0022, at(0, 0.0101, 0.0018), m=lamp_m, segs=8, rings=5),
    ]
    for i, (u, v) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        parts.append(cyl(f"{name}Wheel{i}", 0.0022, 0.0026, at(u * GAUGE, v * 0.0048, -0.0052), rot=(0, math.pi / 2, math.radians(LOOP_YAW) if 0 <= s <= math.tau * LOOP_R else 0),
                         m=M["dark"], segs=8, bevel=0.0))
    fr = Matrix(((x.x, t.x, n.x, c.x), (x.y, t.y, n.y, c.y), (x.z, t.z, n.z, c.z), (0, 0, 0, 1)))
    return parts, fr


def rider(M, body_m, lamp_m, seat_m):
    """The rare inspect's cart: a cart like the others with a tiny rider in it,
    arms thrown up (parked on the entry straight, hidden at rest)."""
    s = -0.07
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
    """The coaster-car body, its belly and deck, chevrons, the nose round the
    barrel's root and its headlamps."""
    parts = [
        loft("Body", [(REC_Y0, 0.03, 0.026, 0.022, 0.012), (REC_Y0 + 0.03, REC_HW, 0.032, 0.018, 0.016), (0.1, REC_HW, 0.032, 0.018, 0.016),
                      (REC_Y1, 0.031, 0.026, 0.02, 0.014)], M["shell"]),
        box("Belly", (0.062, 0.24, 0.016), (0, 0.0, REC_ZB + 0.004), bevel=0.006, m=M["trim"]),
        box("Deck", (0.064, 0.27, 0.006), (0, 0.0, DECK - 0.002), bevel=0.002, m=M["dark"]),
        box("DeckEdgeL", (0.004, 0.27, 0.007), (-REC_HW + 0.001, 0.0, DECK - 0.001), bevel=0.0012, m=M["pink"]),
        box("DeckEdgeR", (0.004, 0.27, 0.007), (REC_HW - 0.001, 0.0, DECK - 0.001), bevel=0.0012, m=M["pink"]),
        loft("Nose", [(0.13, 0.035, 0.03, 0.019, 0.015), (0.19, 0.031, 0.026, 0.02, 0.014), (0.222, 0.024, 0.02, 0.021, 0.012)], M["trim"]),
        box("NoseGrille", (0.026, 0.006, 0.01), (0, 0.222, 0.029), bevel=0.002, m=M["dark"]),
    ]
    k32 = (math.cos(math.radians(32)), math.sin(math.radians(32)))
    for side in (-1, 1):
        parts.append(ycyl(f"Headlamp{side}", 0.0075, 0.008, 0.219, z=0.008, x=side * 0.017, m=M["steel"], segs=16))
        # Chevrons down the flanks, pointing forward.
        for k in range(3):
            y = -0.06 + k * 0.03
            for sgn in (-1, 1):
                parts.append(obox(f"Chev{side}{k}{sgn}", (0.016, 0.0055, 0.0025), (side * (REC_HW + 0.0004), y, 0.006 + sgn * 0.0055),
                                  (0, k32[0], -sgn * k32[1]), (0, 0, 1), bevel=0.0006, m=M["pink"]))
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
    """The boarding station at the back of the deck: a canopy over the entry
    straight on two posts, its back wall and floor."""
    y0 = LOOP_Y - ENTRY_LEN
    parts = [
        box("StationRoof", (0.032, 0.036, 0.004), (-XS, y0 + 0.012, TRACK_Z + 0.032), bevel=0.0018, m=M["trim"]),
        box("StationRoofTrim", (0.034, 0.038, 0.002), (-XS, y0 + 0.012, TRACK_Z + 0.0285), bevel=0.0006, m=M["pink"]),
        box("StationBack", (0.03, 0.004, 0.026), (-XS, y0 - 0.004, TRACK_Z + 0.016), bevel=0.0015, m=M["trim"]),
    ]
    for i, sx in enumerate((-1, 1)):
        parts.append(cyl(f"StationPost{i}", 0.0022, 0.03, (-XS + sx * 0.016, y0 + 0.03, TRACK_Z + 0.013), segs=8, bevel=0.0, m=M["steel"]))
    return parts


def tunnel(M):
    """The tunnel over the exit straight (the chamber's mouth): a blue arch with a
    yellow portal ring; the front gantry tower rises out of its roof."""
    y0, y1 = TUNNEL_Y
    return [
        loft("Tunnel", [(y0, 0.019, 0.016, TRACK_Z + 0.004, 0.012, XS), (y1, 0.019, 0.016, TRACK_Z + 0.004, 0.012, XS)], M["shell"]),
        torus("PortalArch", 0.0185, 0.0028, (XS, y0 - 0.001, TRACK_Z + 0.004), rot=rad(90, 0, 0), m=M["pink"], major_segs=24, minor_segs=6),
        box("PortalMouth", (0.026, 0.004, 0.022), (XS, y0 + 0.0005, TRACK_Z + 0.004), bevel=0.003, m=mat("TunnelDark", "#05060d", rough=0.95)),
    ]


def gantry(M):
    """The sight gantry: two lattice towers on the right of the deck, cross arms
    over the loop, the beam and the rail along the top."""
    parts = []
    beam_z = RAIL_TOP - 0.018
    for i, y in enumerate(POST_Y):
        z0 = DECK if i == 0 else TRACK_Z + 0.018
        h = beam_z - z0
        for j, dx in enumerate((-0.005, 0.005)):
            parts.append(cyl(f"Post{i}Leg{j}", 0.0024, h, (POST_X + dx, y, z0 + h / 2), segs=8, bevel=0.0, m=M["steel"]))
        for k in range(3):
            za = z0 + h * (0.14 + 0.3 * k)
            zb = za + h * 0.26
            parts.append(tube(f"Post{i}Brace{k}", [(POST_X - 0.005, y, za), (POST_X + 0.005, y, zb)], 0.0012, m=M["trim"], segs=6))
        parts.append(box(f"Post{i}Foot", (0.018, 0.014, 0.005), (POST_X, y, z0 + 0.002), bevel=0.0015, m=M["dark"]))
        parts.append(box(f"Post{i}Arm", (POST_X + 0.012, 0.012, 0.008), (POST_X / 2, y, beam_z), bevel=0.002, m=M["trim"]))
    parts.append(box("BridgeBeam", (0.026, POST_Y[1] - POST_Y[0] + 0.024, 0.01), (0, (POST_Y[0] + POST_Y[1]) / 2, beam_z), bevel=0.003, m=M["shell"]))
    parts += top_rail("TopRail", POST_Y[0] - 0.006, POST_Y[1] + 0.006, RAIL_TOP, M, width=0.024)
    return parts


def track(M, lamp_m, socket_m):
    """The loop (the Track node's parts) and the chaser bulbs on its left face."""
    length = math.tau * LOOP_R
    parts = track_section("Loop", 0.0, length, 64, M)
    bulbs = {}
    for i in range(BULBS):
        s = length * (i + 0.5) / BULBS
        p, t, n = path(s)
        x = side(t, n)
        c = p - n * 0.0062 - x * 0.0062
        turn = (0, math.pi / 2, math.radians(LOOP_YAW))
        parts.append(cyl(f"Socket{i}", 0.0028, 0.002, tuple(c + x * 0.0012), rot=turn, m=socket_m, segs=10, bevel=0.0))
        bulbs[f"Bulb{i}"] = ([sphere(f"Bulb{i}Glass", 0.0024, tuple(c), m=lamp_m, segs=8, rings=5)], tuple(c))
    # Two struts from the loop's foot down to the hinge on the deck.
    for k, s in enumerate((0.0, length)):
        p, _t, _n = path(s)
        parts.append(tube(f"Foot{k}", [tuple(p + Vector((0, 0, -0.004))), (p.x - 0.006, p.y, DECK + 0.003)], 0.0028, m=M["dark"], segs=8))
    parts.append(xcyl("Hinge", 0.0035, 0.016, (HINGE[0] + 0.01, HINGE[1], HINGE[2]), m=M["steel"], segs=12))
    parts.append(box("HingeFoot", (0.03, 0.016, 0.004), (-0.012, HINGE[1], DECK + 0.002), bevel=0.001, m=M["dark"]))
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
    right = grip_hand("R", tuple(c_r), tuple(up), FOREARM_R, M, [grip_box], scale=HAND_SCALE, squeeze=0.05, roll=-28.0, tilt=14.0,
                      extra_obstacles=[trig, body] + guard, finger_flex={"Index": INDEX_FLEX})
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
    lamp_m = mat("TrackLamp", "#fff1a8", rough=0.3, emit=4.0)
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

    shell = grip_parts + receiver(M) + barrel(M) + station(M) + tunnel(M) + gantry(M)
    # The straights the loop joins: the entry from the station and the exit into the tunnel.
    length = math.tau * LOOP_R
    shell += track_section("Entry", -ENTRY_LEN, -0.003, 6, M)
    shell += track_section("Exit", length + 0.003, length + EXIT_LEN, 5, M)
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
    sight_rear, sight_front = sights_notch(0.0, POST_Y[0], POST_Y[1], RAIL_TOP, RAIL_TOP, RAIL_TOP + SIGHT_HEIGHT, M, gap=0.015)

    # The neon: strips along both flanks, the headlamp lenses, the foregrip lens, the muzzle ring.
    cell = [box("CellStripL", (0.003, 0.16, 0.005), (-REC_HW - 0.0006, 0.0, 0.032), bevel=0.001, m=M["cell"]),
            box("CellStripR", (0.003, 0.16, 0.005), (REC_HW + 0.0006, -0.02, 0.032), bevel=0.001, m=M["cell"]),
            ring("MuzzleGlow", 0.0128, 0.0022, MUZZLE_Y - 0.0005, z=BORE_Z, m=M["cell"], segs=18),
            cyl("ForeLens", 0.008, 0.003, (FORE[0], FORE[1], FORE[2] - FORE_LEN / 2 - 0.0095), segs=16, bevel=0.0, m=M["cell"])]
    for side in (-1, 1):
        cell.append(ycyl(f"HeadlampLens{side}", 0.0055, 0.003, 0.2235, z=0.008, x=side * 0.017, m=M["cell"], segs=14, bevel=0.0))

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
        "IronSightRear": (sight_rear, (0, POST_Y[0], RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, POST_Y[1], RAIL_TOP), None),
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
        "SightPoint": ((0, POST_Y[0], RAIL_TOP + SIGHT_HEIGHT), None),
        "SightMount": ((0, (POST_Y[0] + POST_Y[1]) / 2, RAIL_TOP), None),
        "EjectPoint": ((REC_HW + 0.006, 0.06, 0.024), None),
        "VentPoint": ((0, 0.26, BORE_Z + 0.018), None),
        "FeedPoint": ((XS, TUNNEL_Y[0], TRACK_Z + 0.006), None),
        "LoopHub": ((0.0, LOOP_Y, LOOP_Z), "Track"),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, right, "GripMain", "Shell")
    add_hand(groups, empties, left, "GripFore", "Shell")
    finish("loop_de_loop", groups, empties)


if __name__ == "__main__":
    build_loop_de_loop()
