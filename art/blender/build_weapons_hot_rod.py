"""First-person viewmodel of the Hot Rod (hot_rod, update 25 primary, unlocked
by clearing The Gearworks): a lever-action rifle built like a flame-painted
hot rod. A candy-apple red receiver and stock licked by orange and yellow
flames, a chrome octagon barrel ending in an exhaust-tip muzzle, three chrome
zoomie stacks on the left flank (their throats glow), a tach gauge whose
needle jumps with every shot, a cream tuck-and-roll forend, a chrome grille
at the front of the receiver and a big chrome loop lever, its rear bar
wrapped like a steering wheel, with a red shift knob.

Axes (Blender): the barrel along +Y, up +Z, origin at the top of the grip
(the receiver's rear bottom). Same node contract as every weapon (top of
weapon_kit.py), its own palette set before weapon_mats so the shared
material names stay and every finish, cell, decal and charm works. The
hands are hand_kit.grip_hand hands at a human size. Moving parts, driven by
scripts/weapons/views/hot_rod_view.gd and scripts/weapons/reloads/hot_rod_reload.gd:

  Lever      the loop lever, pivot on its pin at the receiver's front bottom
             (local X hinge; opens by turning the loop down and forward)
    GripLever  the right hand's grip anchor on the lever's wrapped rear bar
  Hammer     on its pin behind the receiver (cocked at rest, falls on a shot)
  Bolt       slides back out of the receiver when the lever opens
  Trigger    the trigger
  Gate       the loading gate on the left flank under the stacks, hinged at its front edge
  Needle     the tach gauge's needle (turns about the gauge's axis, local X)
  Casing     the spent case thrown out of the top (hidden at rest)
  LoadRound  the round the left hand thumbs into the gate (hidden at rest)
  Cell       the glowing tach face and stack throats
  ArmR       the hand round the lever's rear bar (GripLever)
  ArmL       the hand under the forend (GripFore)
Empties: Muzzle, SightPoint, SightMount, EjectPoint (the ejection port),
VentPoint (the middle stack), Stack0..2 (each stack's throat), GateMouth
(where a round enters the gate, pointing along +Y), CharmPoint.

    python art/blender/build_weapons_hot_rod.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import finish, weapon_mats, charm_lug, side_emblem, side_profile, sights_notch  # noqa: E402
from weapon_kit import xcyl, ycyl, ring, bolts, _ring, SIGHT_HEIGHT  # noqa: E402
from sky_common import lathe  # noqa: E402

HAND_SCALE = 0.8
## The receiver: back and front (y), bottom, flat top (the optic sits on it) and half width.
REC_Y0, REC_Y1 = -0.03, 0.125
REC_ZB = -0.034
RAIL_TOP = 0.054
REC_HW = 0.025
Z_LINE = RAIL_TOP + SIGHT_HEIGHT
## Barrel (octagonal) and the magazine tube under it: axis height, radius, front end.
BARREL_Z, BARREL_R, BARREL_Y1 = 0.031, 0.0128, 0.43
TUBE_Z, TUBE_R, TUBE_Y1 = 0.0072, 0.0098, 0.385
MUZZLE_Y = 0.474
## Forend (tuck-and-roll upholstery): back, front, half width, bottom and top.
FORE_Y0, FORE_Y1 = 0.14, 0.3
FORE_HW, FORE_ZB, FORE_ZT = 0.023, -0.014, 0.033
## The lever: its pin, the wrapped rear bar (top, bottom; the hand holds it), its wrap radius.
PIVOT = (0.0, 0.078, -0.03)
REAR_TOP = (0.0, -0.03, -0.044)
REAR_BOT = (0.0, -0.054, -0.126)
WRAP_R = 0.0125
## The right index finger's knuckle flex (degrees; the other joints are solved against the trigger).
INDEX_FLEX = (35.0, None, None)
## Where the trigger hangs from the belly (forward of the wrap, room for the index finger).
TRIGGER_Y = 0.034
## Where the right hand sits along the wrist, from the butt end (0) to the receiver (1): low enough that
## the index finger clears the lever strap under the belly.
GRIP_AT = 0.43
LOOP_R = 0.0052
## Wrist to elbow for each hand (weapon space): the right one back, down and out
## to the right; the left one back, down and to the left, under the forend.
FOREARM_R = (0.2, -0.66, -0.6)
FOREARM_L = (-0.4, -0.62, -0.68)
FORE_ROLL = -38.0
FORE_TILT = 18.0
## The three zoomie stacks on the left flank (y of each base).
STACK_Y = (0.047, 0.07, 0.093)
## The tach gauge on the left flank: centre (y, z) and radius.
GAUGE = (0.004, 0.012)
GAUGE_R = 0.0125
## Hammer pin, the gate (left flank, under the stacks, where the left hand
## reaches it: back, front, centre height) and the round.
HAMMER_PIN = (0.0, -0.036, 0.008)
GATE_Y0, GATE_Y1, GATE_Z = 0.042, 0.088, -0.012
ROUND_R, ROUND_LEN = 0.0055, 0.052


def palette():
    """Candy-apple paint, flame-orange trim, black, chrome and cream upholstery."""
    mat("Shell", "#c8102e", rough=0.22)
    mat("Trim", "#ff7417", rough=0.3)
    mat("GunDark", "#1b1820", rough=0.5, metal=0.2)
    mat("GunSteel", "#dfe4ec", rough=0.12, metal=0.95)
    mat("GunPink", "#f2e4c4", rough=0.62)


def ylathe(name, profile, m, x=0.0, z=0.0, segs=24):
    """A surface of revolution along +Y: profile [(radius, y), ...] back to front."""
    y0 = profile[0][1]
    return lathe(name, [(r, y - y0) for r, y in profile], [m], segs=segs, loc=(x, y0, z), rot=rad(-90, 0, 0))


def smooth_path(points, closed=False, rounds=3):
    """Chaikin corner cutting: a polyline with rounded corners."""
    pts = [Vector(p) for p in points]
    for _ in range(rounds):
        out = [] if closed else [pts[0]]
        n = len(pts)
        for i in range(n if closed else n - 1):
            a, b = pts[i], pts[(i + 1) % n]
            out += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
        if not closed:
            out.append(pts[-1])
        pts = out
    return [tuple(p) for p in pts]


def flame_outline(y0, z_lo, z_hi, lengths, rise=0.35, valley=0.22):
    """Hot rod flames as a side outline [(y, z), ...]: a straight base at y0
    and one tongue per length licking back (towards -y), each rising a little
    and tapering to a point that curls up."""
    count = len(lengths)
    h = (z_hi - z_lo) / count
    out = [(y0, z_hi)]
    steps = 9
    for i, length in enumerate(lengths):
        top = z_hi - h * i
        mid = top - h / 2
        lift = h * rise

        def edge(t, sign, top=top, mid=mid, length=length, lift=lift):
            w = h / 2 * (1.0 - t) ** 0.85
            c = mid + lift * math.sin(math.pi * t * 0.5) ** 2 + lift * 0.35 * math.sin(math.pi * t)
            return (y0 - length * t, c + sign * w)
        t0 = valley * min(lengths[max(0, i - 1)], length) / length if i else 0.0
        t1 = valley * min(lengths[min(count - 1, i + 1)], length) / length if i < count - 1 else 0.0
        for k in range(steps + 1):
            t = t0 + (1.0 - t0) * k / steps
            out.append(edge(t, 1.0))
        for k in range(1, steps + 1):
            t = 1.0 - (1.0 - t1) * k / steps
            out.append(edge(t, -1.0))
    out.append((y0, z_lo))
    return out


def flames(prefix, x, y0, z_lo, z_hi, lengths, outer, inner, side):
    """Two-layer flames on a flat flank at x: the orange body and a yellow core."""
    s = 1.0 if side > 0 else -1.0
    body = side_profile(prefix + "Body", flame_outline(y0, z_lo, z_hi, lengths), 0.0012, (x + s * 0.0006, 0, 0), outer, bevel=0.0)
    pad = (z_hi - z_lo) * 0.14
    core = side_profile(prefix + "Core", flame_outline(y0 - 0.004, z_lo + pad, z_hi - pad, [l * 0.62 for l in lengths], rise=0.3),
                        0.0012, (x + s * 0.0014, 0, 0), inner, bevel=0.0)
    return [body, core]


def receiver(M, flame_core):
    """The receiver block, its grille, ejection port, flames and the pins."""
    shell, dark, steel = M["shell"], M["dark"], M["steel"]
    parts = [
        side_profile("Receiver", [(REC_Y0, REC_ZB), (REC_Y1, REC_ZB), (REC_Y1, RAIL_TOP), (REC_Y0 + 0.004, RAIL_TOP),
                                  (REC_Y0, RAIL_TOP - 0.006)], REC_HW * 2, (0, 0, 0), shell, bevel=0.005),
        # The flat top: a dark ejection port in the chrome deck (flush: the optic sits on it).
        box("TopDeck", (0.03, 0.125, 0.002), (0, 0.045, RAIL_TOP - 0.0009), bevel=0.0006, m=steel),
        box("EjectPort", (0.016, 0.046, 0.0022), (0, 0.045, RAIL_TOP - 0.0008), bevel=0.0005, m=dark),
        # The chrome radiator grille at the receiver's front, with dark slats.
        box("Grille", (REC_HW * 2 + 0.004, 0.016, RAIL_TOP - REC_ZB + 0.003), (0, REC_Y1 - 0.006, (RAIL_TOP + REC_ZB) / 2),
            bevel=0.003, m=steel),
        # A dark belly panel under the receiver and a chrome tang plate behind it.
        box("Belly", (REC_HW * 2 - 0.006, REC_Y1 - REC_Y0 - 0.02, 0.004), (0, (REC_Y0 + REC_Y1) / 2, REC_ZB + 0.0012), bevel=0.001, m=dark),
    ]
    for side in (-1, 1):
        for k in range(5):
            z = REC_ZB + 0.012 + k * 0.014
            parts.append(box(f"GrilleSlat{side}_{k}", (0.003, 0.012, 0.008), (side * (REC_HW + 0.0015), REC_Y1 - 0.006, z), bevel=0.0005, m=dark))
    # Flames on both flanks of the receiver, licking back from the grille.
    for side in (-1, 1):
        parts += flames(f"RecFlame{side}", side * REC_HW, REC_Y1 - 0.016, REC_ZB + 0.006, RAIL_TOP - 0.012,
                        [0.11, 0.142, 0.122, 0.085], M["trim"], flame_core, side)
    # Pins: the lever's, the hammer's (through the tang) and two screws.
    parts.append(xcyl("LeverPinHead", 0.0062, REC_HW * 2 + 0.006, PIVOT, m=steel, segs=16))
    parts += bolts("RecScrew", [(-REC_HW - 0.0003, 0.03, -0.018), (REC_HW + 0.0003, 0.03, -0.018), (REC_HW + 0.0003, 0.105, 0.03)],
                   steel, radius=0.003, height=0.003)
    return parts


def stock(M, flame_core):
    """The candy-red stock: a low tang behind the receiver (the hammer rides
    in it), a comb under the eye and a red butt pad."""
    outline = [(REC_Y0 + 0.002, REC_ZB + 0.002), (-0.075, -0.04), (-0.165, -0.1), (-0.165, 0.02), (-0.1, 0.023),
               (-0.075, 0.006), (REC_Y0 + 0.002, 0.004)]
    parts = [
        side_profile("Stock", outline, 0.044, (0, 0, 0), M["shell"], bevel=0.008),
        side_profile("ButtPlate", [(-0.165, -0.102), (-0.173, -0.102), (-0.173, 0.022), (-0.165, 0.022)], 0.046, (0, 0, 0), M["shell"], bevel=0.004),
        # The tang: a chrome strap along the stock's top behind the receiver.
        box("Tang", (0.016, 0.05, 0.003), (0, -0.054, 0.0055), bevel=0.001, m=M["steel"]),
    ]
    for side in (-1, 1):
        parts += flames(f"StockFlame{side}", side * 0.022, -0.036, -0.032, 0.0, [0.07, 0.1, 0.08], M["trim"], flame_core, side)
        # A cream pinstripe along the comb.
        parts.append(tube(f"Pinstripe{side}", [(side * 0.0224, -0.098, 0.016), (side * 0.0224, -0.13, 0.0165), (side * 0.0224, -0.16, 0.0155)],
                          0.0009, m=M["pink"], segs=5))
    return parts


def barrel(M):
    """The chrome octagon barrel, the exhaust-tip muzzle, the magazine tube
    and the barrel band (the charm hangs from it)."""
    steel, dark = M["steel"], M["dark"]
    length = BARREL_Y1 - REC_Y1 + 0.004
    parts = [
        cyl("Barrel", BARREL_R, length, (0, (REC_Y1 + BARREL_Y1) / 2, BARREL_Z), rot=rad(-90, 22.5, 0), segs=8, bevel=0.0008, m=steel),
        # The exhaust tip: flares out with a rolled lip, a dark bore.
        ylathe("MuzzleTip", [(BARREL_R * 1.02, BARREL_Y1 - 0.004), (0.0134, BARREL_Y1 + 0.006), (0.0152, BARREL_Y1 + 0.024),
                             (0.0164, MUZZLE_Y - 0.004), (0.0164, MUZZLE_Y)], steel, z=BARREL_Z, segs=28),
        torus("MuzzleLip", 0.0158, 0.0018, (0, MUZZLE_Y, BARREL_Z), rot=rad(90, 0, 0), m=steel, major_segs=28, minor_segs=6),
        ycyl("MuzzleBore", 0.0082, 0.004, MUZZLE_Y - 0.0005, z=BARREL_Z, m=dark, segs=20, bevel=0.0),
        ring("MuzzleStripe", BARREL_R + 0.0004, 0.0014, BARREL_Y1 - 0.016, z=BARREL_Z, m=M["trim"], segs=24),
        ycyl("Tube", TUBE_R, TUBE_Y1 - REC_Y1, (REC_Y1 + TUBE_Y1) / 2, z=TUBE_Z, m=dark, segs=20, bevel=0.001),
        ycyl("TubeCap", TUBE_R + 0.0008, 0.012, TUBE_Y1 + 0.004, z=TUBE_Z, m=steel, segs=20, bevel=0.002),
        ycyl("TubeCapNose", 0.0048, 0.004, TUBE_Y1 + 0.011, z=TUBE_Z, m=steel, segs=14, bevel=0.0012),
        # The band clamping barrel and tube together.
        box("Band", (0.027, 0.014, BARREL_Z - TUBE_Z + 0.024), (0, 0.375, (BARREL_Z + TUBE_Z) / 2), bevel=0.004, m=steel),
    ]
    return parts


def forend(M):
    """Cream tuck-and-roll upholstery round the tube, between chrome caps."""
    cream, steel = M["pink"], M["steel"]
    yc, ly = (FORE_Y0 + FORE_Y1) / 2, FORE_Y1 - FORE_Y0
    zc = (FORE_ZB + FORE_ZT) / 2
    parts = [box("ForeCore", (FORE_HW * 2 - 0.006, ly, FORE_ZT - FORE_ZB - 0.005), (0, yc, zc), bevel=0.008, m=cream)]
    rolls = [(-0.0165, 0.022), (-0.0175, 0.008), (-0.0125, -0.0055), (0.0, -0.0102), (0.0125, -0.0055), (0.0175, 0.008), (0.0165, 0.022)]
    for k, (x, z) in enumerate(rolls):
        parts.append(ycyl(f"ForeRoll{k}", 0.0062, ly - 0.01, yc, z=z, x=x, m=cream, segs=12, bevel=0.003))
    for k, y in enumerate((FORE_Y0 + 0.003, FORE_Y1 - 0.003)):
        parts.append(box(f"ForeCap{k}", (FORE_HW * 2 + 0.004, 0.007, FORE_ZT - FORE_ZB + 0.004), (0, y, zc), bevel=0.003, m=steel))
    # Button studs between the rolls.
    for k in range(4):
        y = FORE_Y0 + 0.03 + k * 0.042
        for side in (-1, 1):
            parts.append(sphere(f"ForeStud{k}{side}", 0.0022, (side * 0.0215, y, 0.015), m=steel, segs=8, rings=5))
    return parts


def stacks(M):
    """Three chrome zoomie stacks out of the left flank, angled up and back,
    each with a glowing throat. Returns (parts, cell parts, throat points)."""
    steel, dark = M["steel"], M["dark"]
    x0 = -REC_HW
    parts = [box("StackFlange", (0.004, STACK_Y[-1] - STACK_Y[0] + 0.02, 0.018), (x0 - 0.0015, sum(STACK_Y) / 3, 0.013), bevel=0.0015, m=steel)]
    cell = []
    throats = []
    for k, y in enumerate(STACK_Y):
        path = [(x0 - 0.002, y, 0.013), (x0 - 0.012, y - 0.002, 0.016), (x0 - 0.019, y - 0.009, 0.025), (x0 - 0.0235, y - 0.017, 0.035),
                (x0 - 0.0255, y - 0.022, 0.041)]
        parts.append(tube(f"Stack{k}", smooth_path(path, rounds=2), 0.0052, m=steel, segs=14))
        tip = Vector(path[-1])
        d = (Vector(path[-1]) - Vector(path[-2])).normalized()
        end = tip + d * 0.006
        parts.append(tube(f"StackTip{k}", [tuple(tip - d * 0.001), tuple(end)], 0.0058, m=steel, segs=14, radius_end=0.0068))
        parts.append(_ring(f"StackLip{k}", tuple(end), tuple(d), 0.0064, 0.0011, steel, segs=16, minor_segs=5))
        cell.append(_disc_at(f"StackThroat{k}", tuple(end - d * 0.0015), tuple(d), 0.0053, M["cell"]))
        parts.append(_disc_at(f"StackSoot{k}", tuple(end - d * 0.004), tuple(d), 0.0055, dark))
        throats.append(tuple(end))
    return parts, cell, throats


def _disc_at(name, centre, normal, radius, m):
    """A thin disc facing `normal`."""
    ob = cyl(name, radius, 0.0008, (0, 0, 0), segs=16, bevel=0.0, m=m)
    _aim_z(ob, centre, normal)
    return ob


def _aim_z(ob, origin, z_axis):
    z = Vector(z_axis).normalized()
    x = Vector((1, 0, 0)) if abs(z.x) < 0.9 else Vector((0, 1, 0))
    x = (x - z * x.dot(z)).normalized()
    y = z.cross(x)
    o = Vector(origin)
    ob.matrix_world = Matrix(((x.x, y.x, z.x, o.x), (x.y, y.y, z.y, o.y), (x.z, y.z, z.z, o.z), (0, 0, 0, 1)))


def gauge(M):
    """The tach gauge on the left flank: a chrome bezel round a glowing face
    with dark ticks and a red redline. Returns (bezel parts, face parts, needle parts)."""
    gy, gz = GAUGE
    x = -REC_HW - 0.0015
    bezel = [
        xcyl("GaugeCup", GAUGE_R + 0.0012, 0.004, (x, gy, gz), m=M["dark"], segs=28, bevel=0.0008),
        torus("GaugeBezel", GAUGE_R + 0.0006, 0.0016, (x - 0.002, gy, gz), rot=rad(0, 90, 0), m=M["steel"], major_segs=28, minor_segs=6),
    ]
    face = [xcyl("GaugeFace", GAUGE_R - 0.0008, 0.0008, (x - 0.0022, gy, gz), m=M["cell"], segs=28, bevel=0.0)]
    # Ticks from the low stop (back and down) round over the top to the redline (front and down).
    for k in range(9):
        a = math.radians(225 - k * 33.75)
        r0, r1 = GAUGE_R - 0.0042, GAUGE_R - 0.0016
        m = mat("Redline", "#e8121f", rough=0.4) if k >= 7 else M["dark"]
        p0 = (x - 0.0028, gy + math.cos(a) * r0, gz + math.sin(a) * r0)
        p1 = (x - 0.0028, gy + math.cos(a) * r1, gz + math.sin(a) * r1)
        bezel.append(tube(f"GaugeTick{k}", [p0, p1], 0.0006, m=m, segs=4))
    needle = [
        tube("NeedleBlade", [(x - 0.0034, gy, gz), (x - 0.0034, gy + math.cos(math.radians(225)) * (GAUGE_R - 0.0025),
                                                    gz + math.sin(math.radians(225)) * (GAUGE_R - 0.0025))],
             0.0007, m=mat("NeedleRed", "#ff2a1a", rough=0.35, emit=0.6), segs=5, radius_end=0.0004),
        xcyl("NeedleHub", 0.0018, 0.0016, (x - 0.0034, gy, gz), m=M["steel"], segs=10, bevel=0.0003),
    ]
    return bezel, face, needle


def lever(M):
    """The loop lever (closed): a flat bar under the receiver from its pin,
    the big loop below, its rear bar wrapped like a steering wheel (the hand
    holds it) and a red shift knob on the front corner. Returns parts."""
    steel, dark = M["steel"], M["dark"]
    px, py, pz = PIVOT
    rt, rb = Vector(REAR_TOP), Vector(REAR_BOT)
    parts = [
        box("LeverBar", (0.012, py - REC_Y0 + 0.004, 0.007), (0, (py + REC_Y0) / 2, REC_ZB - 0.0045), bevel=0.0025, m=steel),
        xcyl("LeverBoss", 0.0085, 0.013, PIVOT, m=steel, segs=18, bevel=0.002),
    ]
    loop = [(0, REC_Y0 + 0.004, REC_ZB - 0.006), tuple(rt), tuple(rt.lerp(rb, 0.5)), tuple(rb), (0, -0.04, -0.142), (0, 0.0, -0.142),
            (0, 0.04, -0.132), (0, 0.054, -0.1), (0, 0.054, -0.062), (0, 0.062, -0.042), (0, 0.07, REC_ZB - 0.006)]
    parts.append(tube("LeverLoop", smooth_path(loop, rounds=3), LOOP_R, m=steel, segs=12))
    # The wrap: a dark leather sleeve with raised red stitched rings, chrome ferrules.
    axis = (rt - rb).normalized()
    a0, a1 = rb + axis * 0.004, rt - axis * 0.004
    parts.append(tube("LeverWrap", [tuple(a0), tuple(a1)], WRAP_R, m=dark, segs=18))
    for k in range(7):
        c = a0.lerp(a1, (k + 0.5) / 7)
        parts.append(_ring(f"WrapRib{k}", tuple(c), tuple(axis), WRAP_R, 0.0011, M["shell"], segs=18, minor_segs=4))
    for k, c in enumerate((a0, a1)):
        parts.append(_ring(f"WrapFerrule{k}", tuple(c), tuple(axis), WRAP_R + 0.0002, 0.0022, steel, segs=18, minor_segs=6))
    # The shift knob: a red ball on a chrome collar at the loop's front-bottom corner.
    knob_c = Vector((0, 0.05, -0.135))
    parts.append(tube("KnobStem", [(0, 0.046, -0.124), tuple(knob_c)], 0.0035, m=steel, segs=10))
    parts.append(sphere("ShiftKnob", 0.0098, tuple(knob_c + Vector((0, 0.003, -0.006))), m=M["shell"], segs=18, rings=12))
    parts.append(sphere("KnobDot", 0.0046, tuple(knob_c + Vector((-0.0078, 0.003, -0.0065))), scale=(0.35, 1, 1), m=M["pink"], segs=12, rings=8))
    return parts


def hammer(M):
    """The hammer on its pin in the tang, spur back (cocked)."""
    hx, hy, hz = HAMMER_PIN
    parts = [
        box("HammerBody", (0.011, 0.012, 0.026), (0, hy - 0.001, hz + 0.01), rot=rad(-14, 0, 0), bevel=0.003, m=M["steel"]),
        tube("HammerSpur", [(0, hy - 0.004, hz + 0.02), (0, hy - 0.012, hz + 0.026), (0, hy - 0.022, hz + 0.026)], 0.0045, m=M["steel"], segs=10,
             radius_end=0.004),
        xcyl("HammerPin", 0.0035, 0.014, HAMMER_PIN, m=M["dark"], segs=10),
    ]
    for k in range(3):
        parts.append(box(f"HammerKnurl{k}", (0.0095, 0.0016, 0.0014), (0, hy - 0.011 - k * 0.0042, hz + 0.0303), bevel=0.0, m=M["dark"]))
    return parts


def bolt(M):
    """The bolt in the receiver's top rear: chrome, a red stripe on its back face."""
    return [box("BoltBody", (0.018, 0.06, 0.016), (0, 0.0, 0.041), bevel=0.003, m=M["steel"]),
            box("BoltFace", (0.0165, 0.003, 0.005), (0, REC_Y0 - 0.0005, 0.041), bevel=0.0008, m=M["shell"])]


def trigger(M):
    """The trigger blade hanging into the loop."""
    return [tube("TriggerBlade", smooth_path([(0, TRIGGER_Y, REC_ZB - 0.002), (0, TRIGGER_Y - 0.001, -0.05), (0, TRIGGER_Y - 0.008, -0.062)], rounds=2), 0.0028, m=M["steel"],
                 segs=8, radius_end=0.0022)]


def gate(M):
    """The loading gate: a chrome plate on the left flank hinged at its front."""
    gy = (GATE_Y0 + GATE_Y1) / 2
    x = -REC_HW - 0.0012
    return [
        box("GatePlate", (0.0028, GATE_Y1 - GATE_Y0, 0.018), (x, gy, GATE_Z), bevel=0.001, m=M["steel"]),
        box("GateLip", (0.0034, 0.008, 0.012), (x - 0.0005, GATE_Y0 + 0.004, GATE_Z), bevel=0.0012, m=M["steel"]),
    ]


def round_parts(prefix, M, brass, centre, with_bullet=True):
    """A cartridge along +Y centred on `centre`: brass case, rim, and a red-tipped nose."""
    x, y, z = centre
    case_len = ROUND_LEN * (0.72 if with_bullet else 0.8)
    yb = y - ROUND_LEN / 2
    parts = [
        ycyl(prefix + "Case", ROUND_R, case_len, yb + case_len / 2, z=z, x=x, m=brass, segs=14, bevel=0.0008),
        ycyl(prefix + "Rim", ROUND_R * 1.12, 0.0018, yb + 0.0009, z=z, x=x, m=brass, segs=14, bevel=0.0003),
    ]
    if with_bullet:
        parts.append(ylathe(prefix + "Nose", [(ROUND_R * 0.94, yb + case_len - 0.001), (ROUND_R * 0.9, yb + case_len + 0.006),
                                              (ROUND_R * 0.6, yb + ROUND_LEN - 0.004), (0.0012, yb + ROUND_LEN)], M["shell"], x=x, z=z, segs=14))
    return parts


def build_hot_rod():
    reset_scene()
    palette()
    M = weapon_mats("#ff8a1f", emit=2.2)
    flame_core = mat("FlameCore", "#ffd23a", rough=0.32)
    brass = mat("Brass", "#d9a441", rough=0.28, metal=0.8)

    shell = receiver(M, flame_core) + stock(M, flame_core) + barrel(M) + forend(M)
    stack_parts, throats_cell, throats = stacks(M)
    shell += stack_parts
    bezel, face, needle = gauge(M)
    shell += bezel
    lug, charm_point = charm_lug(-0.0135, 0.375, 0.014, M, out=-1.0)
    shell += lug
    sight_rear, sight_front = sights_notch(0.0, -0.016, 0.414, RAIL_TOP, BARREL_Z + BARREL_R * 0.9, Z_LINE, M, gap=0.014)

    gx, gy = GAUGE
    casing_c = (0.0, 0.045, 0.04)
    load_c = (-REC_HW - 0.012, GATE_Y0 - ROUND_LEN / 2 - 0.004, GATE_Z)
    decal = [side_emblem("Emblem", star_outline(0.011, 0.0048), -0.0228, -0.125, -0.038, M["decal"], depth=0.003)]
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, -0.016, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, 0.414, BARREL_Z + BARREL_R), None),
        "Cell": (face + throats_cell, (-REC_HW, 0.04, 0.02), None),
        "Needle": (needle, (-REC_HW - 0.0034, gx, gy), None),
        "Lever": (lever(M), PIVOT, None),
        "Hammer": (hammer(M), HAMMER_PIN, None),
        "Bolt": (bolt(M), (0, 0.0, 0.041), None),
        "Trigger": (trigger(M), (0, TRIGGER_Y, REC_ZB), None),
        "Gate": (gate(M), (-REC_HW - 0.0012, GATE_Y1, GATE_Z), None),
        "Casing": (round_parts("Casing", M, brass, casing_c, with_bullet=False), casing_c, None),
        "LoadRound": (round_parts("LoadRound", M, brass, load_c), load_c, None),
        "Decal": (decal, (0, 0, 0), None),
    }
    empties = {
        "Muzzle": ((0, MUZZLE_Y + 0.004, BARREL_Z), None),
        "SightPoint": ((0, -0.016, Z_LINE), None),
        "SightMount": ((0, 0.05, RAIL_TOP), None),
        "EjectPoint": ((0, 0.045, RAIL_TOP + 0.004), None),
        "VentPoint": (throats[1], None),
        "GateMouth": ((-REC_HW - 0.004, GATE_Y0 + 0.002, GATE_Z), None),
        "CharmPoint": (charm_point, None),
    }
    for k, t in enumerate(throats):
        empties[f"Stack{k}"] = (t, None)

    # The right hand round the lever's wrapped rear bar, like a pistol grip:
    # palm on its right and back, fingers through the loop round its front,
    # the thumb over its left side; the forearm back, down and out to the elbow.
    rt, rb = Vector(REAR_TOP), Vector(REAR_BOT)
    axis = (rt - rb).normalized()
    centre = rb.lerp(rt, GRIP_AT)
    # The handle is the wrap out to its ferrules; the receiver's underside and
    # the stock's wrist above it, the lever's strap along the belly and the
    # trigger blade are in the fingers' way. The index knuckle is set
    # (INDEX_FLEX) so the finger runs forward under the strap and its tip
    # comes to rest on the trigger's face.
    bar = [capsule_sdf(tuple(rb), tuple(rt), WRAP_R + 0.0026)]
    above = [box_sdf((0, -0.03, 0.0), (1, 0, 0), (0, 1, 0), (REC_HW + 0.002, 0.07, -REC_ZB + 0.001), corner=0.004),
             box_sdf((0, (PIVOT[1] + REC_Y0) / 2, REC_ZB - 0.0045), (1, 0, 0), (0, 1, 0),
                     (0.0075, (PIVOT[1] - REC_Y0) / 2 + 0.003, 0.0055), corner=0.002),
             capsule_sdf((0, TRIGGER_Y, REC_ZB - 0.002), (0, TRIGGER_Y - 0.006, -0.06), 0.0028 + 0.0012)]
    hand_r = grip_hand("R", tuple(centre), tuple(axis), FOREARM_R, M, bar, scale=HAND_SCALE, squeeze=0.1, extra_obstacles=above,
                       finger_flex={"Index": INDEX_FLEX})
    # The left hand under the forend: palm on its lower left, fingers up its
    # right side, the thumb forward along its left.
    fore_c = (0.0, 0.222, (FORE_ZB + FORE_ZT) / 2)
    fore = [box_sdf(fore_c, (1, 0, 0), (0, 1, 0), (FORE_HW + 0.002, (FORE_Y1 - FORE_Y0) / 2, (FORE_ZT - FORE_ZB) / 2 + 0.002), corner=0.011)]
    # The barrel above the forend stops the fingertips curling over its top.
    over = [cylinder_sdf((0, 0.222, BARREL_Z), (0, 1, 0), BARREL_R + 0.0015)]
    hand_l = grip_hand("L", fore_c, (0, 1, 0), FOREARM_L, M, fore, scale=HAND_SCALE, squeeze=0.15, roll=FORE_ROLL, tilt=FORE_TILT,
                       extra_obstacles=over)
    add_hand(groups, empties, hand_r, "GripLever", "Lever")
    add_hand(groups, empties, hand_l, "GripFore", "Shell")
    finish("hot_rod", groups, empties)


if __name__ == "__main__":
    build_hot_rod()
