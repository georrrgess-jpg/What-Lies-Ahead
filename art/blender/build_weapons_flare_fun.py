"""First-person model of the Flare Fun (flare_fun, update 25 secondary, Night
Conservatory): a carnival break-action flare pistol. A safety-orange frame
with a cream grip and cherry star medallions, a fat cherry-red barrel wound
with a cream candy stripe between brass bands, a starburst brass muzzle
crown, a flat sighting rib with a glowing bead, a big cocked hammer and a
thumb latch. Little glass portholes either side of the breech glow with the
loaded flare; the flare shell itself (a brass rim, a red paper hull and a
star on its base) sits in the chamber.

Same conventions and node contract as the other weapons (documented at the
top of weapon_kit.py): origin at the top of the grip, pointing along +Y. The
hands are hand_kit's articulated hands at human size: the right hand round
the grip with its index finger on the trigger, the left hand under the
barrel, thumb along its left side. Moving parts (driven by
scripts/weapons/views/flare_fun_view.gd and
scripts/weapons/reloads/flare_fun_reload.gd):

  Barrel          the barrel, pivot on the hinge pin (turns about X: the
                  muzzle drops when the gun breaks open)
    Round         the flare shell in the chamber, pivot on its rim
    CellHolo      the reload's hologram shell (hidden), in the chamber
    Cell          the glowing portholes either side of the breech
    IronSightFront  the bead on the rib
  Hammer          turns about its pin (cocked back, falls on a shot)
  Trigger         turns about its pin
  Latch           the thumb latch on the left of the frame (pressed down to break)

    python art/blender/build_weapons_flare_fun.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import finish, weapon_mats, charm_lug, side_emblem, side_profile  # noqa: E402
from weapon_kit import xcyl, ycyl, ring, _spike  # noqa: E402
from sky_common import lathe  # noqa: E402

HAND_SCALE = 0.8
GRIP_SQUEEZE = 0.3
## The barrel: axis height, outer radius, bore radius, breech face and muzzle (y).
BZ = 0.036
BR = 0.024
BORE = 0.0172
BY0 = 0.002
BY1 = 0.19
## The flat sighting rib on the barrel's top.
RIB_TOP = BZ + BR + 0.0055
## The eye line over the rib.
SIGHT_RISE = 0.0125
## The hinge pin, under the front of the breech.
HINGE = (0.0, 0.03, BZ - BR - 0.005)
## The grip: lean (degrees, the butt goes back), centre and half sizes (across, front to back, along).
GRIP_TILT = 17.0
GRIP_C = (0.0, -0.064, -0.074)
GRIP_HALF = (0.0165, 0.026, 0.07)
GRIP_CORNER = 0.012
FRAME_W = 0.036
FRAME_BOTTOM = -0.012
HAMMER_PIN = (0.0, -0.052, 0.03)
## The arms: wrist to elbow (weapon space).
FOREARM_R = (0.14, -0.82, -0.55)
FOREARM_L = (-0.55, -0.62, -0.56)
## Where the left hand holds the barrel (y along it).
SUPPORT_Y = 0.118
## How far the left palm turns round the barrel (from where the forearm puts it) to lie under it.
SUPPORT_ROLL = -58.0
## The support thumb wraps the barrel's left side (thumb_wrap); this shortens it
## so its tip stops below the rib instead of rising past the sight line.
SUPPORT_THUMB_LEN = 0.78
## How far up the grip (from its centre) the right hand holds it.
GRIP_HOLD = 0.026
## The trigger finger's fixed curl (degrees per joint).
INDEX_FLEX = (22.0, 38.0, 26.0)
## The other grip fingers and the thumb, fixed at the solver's own curl except
## the middle finger, which the solver bends backwards at its middle joint
## against the trigger guard.
MIDDLE_FLEX = (30.0, 48.0, 30.0)
RING_FLEX = (48.0, 74.0, 18.0)
PINKY_FLEX = (37.0, 65.0, 2.0)
GRIP_THUMB_FLEX = (48.0, 32.0, 44.0)


def palette():
    """Safety orange frame, cherry barrel, plum dark, brass metal, cream panels."""
    mat("Shell", "#ff7a1c", rough=0.36)
    mat("Trim", "#e0223c", rough=0.32)
    mat("GunDark", "#33213a", rough=0.5, metal=0.2)
    mat("GunSteel", "#e2aa45", rough=0.28, metal=0.75)
    mat("GunPink", "#fff0d4", rough=0.42)


def ylathe(name, profile, m, x=0.0, z=BZ, segs=32):
    """A surface of revolution along +Y: profile [(radius, y), ...] back to front."""
    y0 = profile[0][1]
    return lathe(name, [(r, y - y0) for r, y in profile], [m], segs=segs, loc=(x, y0, z), rot=rad(-90, 0, 0))


def grip_axes():
    """The grip's across, front-to-back and along (butt to top) axes."""
    th = math.radians(GRIP_TILT)
    return Vector((1, 0, 0)), Vector((0, math.cos(th), -math.sin(th))), Vector((0, math.sin(th), math.cos(th)))


def grip_point(x, y, z):
    """A point in the grip's frame (around GRIP_C)."""
    ax, ay, az = grip_axes()
    return tuple(Vector(GRIP_C) + ax * x + ay * y + az * z)


def build_grip(M, star_m):
    """The grip: a dark core with cream side panels, a brass butt cap with a
    lanyard ring, cherry stars on the panels."""
    ax, ay, az = grip_axes()
    hx, hy, hz = GRIP_HALF
    rot = (math.radians(GRIP_TILT), 0, 0)
    parts = [box("GripCore", (hx * 2, hy * 2, hz * 2 + 0.02), grip_point(0, 0, 0.01), rot=rot, bevel=GRIP_CORNER, segs=3, m=M["dark"])]
    for side in (-1, 1):
        parts.append(box(f"GripPanel{side}", (0.004, hy * 1.5, hz * 1.5), grip_point(side * (hx - 0.0012), 0.001, -0.004), rot=rot,
                         bevel=0.0018, m=M["pink"]))
        parts.append(star(f"GripStar{side}", 0.0085, 0.002, grip_point(side * (hx + 0.0008), 0.001, 0.012), rot=(rot[0], side * math.pi / 2, 0),
                          m=star_m, inner=0.0036))
        for k in range(3):
            parts.append(box(f"GripGroove{side}{k}", (0.0012, hy * 1.2, 0.0016), grip_point(side * (hx + 0.0006), 0.001, -0.05 + k * 0.007),
                             rot=rot, bevel=0.0, m=M["dark"]))
    parts.append(box("ButtCap", (hx * 2 + 0.004, hy * 2 + 0.004, 0.008), grip_point(0, 0, -hz - 0.002), rot=rot, bevel=0.003, m=M["steel"]))
    return parts


def front_of_grip(z):
    """The y of the grip's front face at weapon height z."""
    _ax, ay, az = grip_axes()
    hy = GRIP_HALF[1]
    t = (z - GRIP_C[2] - ay.z * hy) / az.z
    return GRIP_C[1] + ay.y * hy + az.y * t


def build_frame(M):
    """The frame behind the breech (recoil shield and hammer hump), its foot
    under the barrel's hinge with the cheeks round the pin, the trigger guard."""
    top = BZ + BR - 0.001
    parts = [
        side_profile("FrameRear", [(-0.074, FRAME_BOTTOM), (0.0, FRAME_BOTTOM), (0.0, top), (-0.036, top), (-0.05, top - 0.004),
                                   (-0.066, top - 0.02), (-0.078, 0.012)], FRAME_W, (0, 0, 0), M["shell"], bevel=0.006),
        box("ShieldFace", (FRAME_W - 0.004, 0.004, top - FRAME_BOTTOM - 0.008), (0, -0.0015, (top + FRAME_BOTTOM) / 2), bevel=0.0015, m=M["dark"]),
        box("FrameFoot", (FRAME_W, 0.05, 0.016), (0, 0.022, FRAME_BOTTOM + 0.004), bevel=0.005, m=M["shell"]),
        box("TopStrapLine", (FRAME_W * 0.6, 0.03, 0.0016), (0, -0.016, top + 0.0004), bevel=0.0, m=M["steel"]),
    ]
    for side in (-1, 1):
        parts.append(box(f"HingeCheek{side}", (0.006, 0.026, 0.022), (side * 0.0155, HINGE[1], HINGE[2] - 0.002), bevel=0.003, m=M["shell"]))
        parts.append(xcyl(f"HingePinCap{side}", 0.0052, 0.003, (side * 0.0195, HINGE[1], HINGE[2]), m=M["steel"], segs=14))
        # Cream pinstripe sweeping along the frame's flank.
        parts.append(tube(f"Pinstripe{side}", [(side * (FRAME_W / 2 + 0.0002), -0.07, 0.016), (side * (FRAME_W / 2 + 0.0002), -0.04, 0.008),
                                               (side * (FRAME_W / 2 + 0.0002), -0.006, 0.006)], 0.0011, m=M["pink"], segs=6))
    # The trigger guard: from the front of the grip, forward and up to the foot.
    zb = FRAME_BOTTOM - 0.036
    y0 = front_of_grip(zb + 0.004)
    guard = [(0, y0 - 0.004, zb + 0.004), (0, y0 + 0.012, zb)]
    for k in range(7):
        a = math.radians(-90 + 15 * k)
        guard.append((0, 0.022 + math.cos(a) * 0.02, zb + 0.02 + math.sin(a) * 0.02))
    guard.append((0, 0.04, FRAME_BOTTOM + 0.002))
    parts.append(tube("Guard", guard, 0.0036, m=M["shell"], segs=10))
    return parts


def build_barrel(M, stripe_m, gold):
    """The barrel on its hinge: a hollow fat tube with a candy stripe, brass
    bands, the starburst crown, the rib and the lug round the pin."""
    flare = BR + 0.0045
    parts = [
        ylathe("BarrelTube", [(BORE, BY0), (BR - 0.002, BY0), (BR, BY0 + 0.003), (BR, BY1 - 0.012), (flare, BY1 - 0.002), (flare - 0.002, BY1 + 0.002),
                              (BORE + 0.0025, BY1 + 0.002), (BORE, BY1 - 0.004), (BORE, BY0)], M["trim"]),
        ring("BandRear", BR + 0.0004, 0.0024, BY0 + 0.012, z=BZ, m=M["steel"], segs=32),
        ring("BandMid", BR + 0.0002, 0.0018, 0.118, z=BZ, m=M["steel"], segs=32),
        ring("BandFront", BR + 0.0004, 0.0024, BY1 - 0.022, z=BZ, m=M["steel"], segs=32),
        ycyl("BoreLiner", BORE + 0.0006, 0.006, BY1 - 0.003, z=BZ, m=M["dark"], segs=28, bevel=0.0),
        # The lug under the breech, round the hinge pin.
        box("BarrelLug", (0.022, 0.036, 0.02), (0, HINGE[1] - 0.004, HINGE[2] + 0.006), bevel=0.004, m=M["trim"]),
        xcyl("HingeKnuckle", 0.0062, 0.024, HINGE, m=M["steel"], segs=16),
        # The flat sighting rib along the top.
        box("Rib", (0.011, BY1 - 0.03, RIB_TOP - BZ - BR + 0.004), (0, (BY0 + BY1) / 2 + 0.008, (RIB_TOP + BZ + BR - 0.004) / 2), bevel=0.0018,
            m=M["dark"]),
    ]
    for k in range(7):
        parts.append(box(f"RibNotch{k}", (0.0116, 0.003, 0.0014), (0, 0.03 + k * 0.022, RIB_TOP - 0.0006), bevel=0.0, m=M["steel"]))
    # The candy stripe: two cream ribbons wound round the barrel between the bands.
    for s in range(2):
        pts = []
        for i in range(61):
            t = i / 60
            y = 0.024 + t * (BY1 - 0.046 - 0.024)
            a = math.tau * (1.6 * t) + s * math.pi
            pts.append((math.cos(a) * (BR + 0.0003), y, BZ + math.sin(a) * (BR + 0.0003)))
        parts.append(tube(f"Stripe{s}", pts, 0.0034, m=stripe_m, segs=8))
    # The starburst crown: brass points round the muzzle bell.
    for k in range(10):
        a = math.tau * k / 10 + math.pi / 10
        c = Vector((math.cos(a) * (BR + 0.003), BY1 - 0.004, BZ + math.sin(a) * (BR + 0.003)))
        out = Vector((math.cos(a), 0.0, math.sin(a)))
        parts.append(_spike(f"Crown{k}", c, Vector((0, 1, 0)) + out * 0.45, 0.0038, 0.008, gold, segs=6, x_hint=(0, 1, 0)))
    return parts


def build_round(M, prefix=""):
    """The flare shell in the chamber: a brass rim on the breech face, a red
    paper hull down the bore and a cream star on its base."""
    return [
        ycyl(prefix + "ShellRim", BORE + 0.0028, 0.003, BY0 + 0.0015, z=BZ, m=M["steel"], segs=28, bevel=0.0008),
        ycyl(prefix + "ShellHull", BORE - 0.0006, 0.086, BY0 + 0.046, z=BZ, m=M["trim"], segs=24, bevel=0.002),
        ycyl(prefix + "ShellPrimer", 0.004, 0.0012, BY0 - 0.0002, z=BZ, m=M["steel"], segs=14, bevel=0.0),
        star(prefix + "ShellStar", 0.009, 0.001, (0, BY0 - 0.0004, BZ), rot=rad(90, 0, 0), m=M["pink"], inner=0.004),
    ]


def build_hammer(M):
    """The hammer on its pin: a cherry body and a brass spur curling back, cocked."""
    hx, hy, hz = HAMMER_PIN
    parts = [
        box("HammerBody", (0.012, 0.016, 0.03), (0, hy + 0.002, hz + 0.012), rot=rad(-20, 0, 0), bevel=0.004, m=M["trim"]),
        tube("HammerSpur", [(0, hy - 0.002, hz + 0.022), (0, hy - 0.009, hz + 0.03), (0, hy - 0.019, hz + 0.034), (0, hy - 0.029, hz + 0.033)],
             0.0055, m=M["trim"], segs=12, radius_end=0.0052),
        xcyl("HammerPin", 0.004, 0.0385, HAMMER_PIN, m=M["steel"], segs=12),
    ]
    for k in range(4):
        parts.append(box(f"SpurKnurl{k}", (0.0118, 0.0018, 0.0016), (0, hy - 0.012 - k * 0.0045, hz + 0.0355 - 0.0006 * k),
                         rot=rad(-8 * k, 0, 0), bevel=0.0, m=M["steel"]))
    return parts


def build_latch(M):
    """The thumb latch on the left of the frame: a lever with a ridged pad."""
    x = -FRAME_W / 2 - 0.002
    return [
        xcyl("LatchPivot", 0.0045, 0.004, (x, -0.03, 0.036), m=M["steel"], segs=12),
        box("LatchArm", (0.003, 0.026, 0.006), (x - 0.0005, -0.018, 0.036), rot=rad(-6, 0, 0), bevel=0.0012, m=M["steel"]),
        box("LatchPad", (0.005, 0.012, 0.01), (x - 0.001, -0.005, 0.0375), bevel=0.0018, m=M["trim"]),
    ]


def sights(y_rear, y_front, z_line, M, gold):
    """Small pistol sights: a rear notch block on the frame's top with two
    glowing dots, a brass post with a glowing bead on the rib's front."""
    z0 = BZ + BR - 0.002
    rear = [box("RearBase", (0.022, 0.012, z_line - 0.006 - z0), (0, y_rear, (z_line - 0.006 + z0) / 2), bevel=0.002, m=M["dark"])]
    for side in (-1, 1):
        x = side * 0.0072
        rear.append(box(f"RearEar{side}", (0.0064, 0.011, z_line + 0.001 - z0), (x, y_rear, (z_line + 0.001 + z0) / 2), bevel=0.0018, m=M["dark"]))
        rear.append(sphere(f"RearDot{side}", 0.0018, (x, y_rear - 0.0056, z_line - 0.0028), m=M["cell"], segs=8, rings=5))
    front = [
        box("FrontPost", (0.0045, 0.008, z_line - 0.002 - RIB_TOP + 0.001), (0, y_front, (z_line - 0.002 + RIB_TOP - 0.001) / 2), bevel=0.0015,
            m=gold),
        sphere("FrontBead", 0.0026, (0, y_front - 0.001, z_line - 0.0012), m=M["cell"], segs=10, rings=6),
    ]
    return rear, front


def build_trigger(M):
    """A curved brass trigger blade on its pin."""
    pin = (0.0, front_of_grip(FRAME_BOTTOM) + 0.017, FRAME_BOTTOM - 0.002)
    blade = tube("TriggerBlade", [(0, pin[1], pin[2]), (0, pin[1] + 0.003, pin[2] - 0.012), (0, pin[1] + 0.0015, pin[2] - 0.022),
                                  (0, pin[1] - 0.004, pin[2] - 0.029)], 0.0032, m=M["steel"], segs=8, radius_end=0.0026)
    return [blade], pin


def build_flare_fun():
    reset_scene()
    palette()
    M = weapon_mats("#ff5a32", emit=2.2)
    stripe = mat("CandyStripe", "#fff4e4", rough=0.34)
    gold = mat("CrownGold", "#ffc93c", rough=0.24, metal=0.85)
    cherry = mat("StarCherry", "#e0223c", rough=0.3, metal=0.2)
    glass = mat("PortGlass", "#ff8a3a", rough=0.1, emit=0.5)

    shell = build_frame(M) + build_grip(M, cherry)
    trig_parts, trig_pin = build_trigger(M)
    lug, charm_point = charm_lug(GRIP_HALF[0] + 0.0004, grip_point(0, 0, -GRIP_HALF[2] + 0.006)[1], grip_point(0, 0, -GRIP_HALF[2] + 0.006)[2],
                                 M, out=1.0)
    shell += lug
    z_line = RIB_TOP + SIGHT_RISE
    rear_y, front_y = -0.056, BY1 - 0.012
    sight_rear, sight_front = sights(rear_y, front_y, z_line, M, gold)
    barrel = build_barrel(M, stripe, gold)
    # The portholes: glass rims either side of the breech, the glow (Cell) behind.
    cell = []
    for side in (-1, 1):
        x = side * (BR - 0.0018)
        barrel.append(xcyl(f"PortRim{side}", 0.0068, 0.004, (x, 0.045, BZ), m=M["steel"], segs=16))
        cell.append(xcyl(f"PortGlow{side}", 0.0052, 0.0052, (x + side * 0.0006, 0.045, BZ), m=M["cell"], segs=16))
    decal = [side_emblem("Emblem", star_outline(0.009, 0.004), -FRAME_W / 2 - 0.0005, -0.04, 0.024, M["decal"], depth=0.002)]
    rnd = build_round(M)
    holo = holo_copy(build_round(M, "H"))

    # The right hand: a firm grip, index finger along the trigger, thumb on the left flank.
    ax, ay, az = grip_axes()
    grip_sdf = box_sdf(GRIP_C, (1, 0, 0), tuple(ay), (GRIP_HALF[0] + 0.0015, GRIP_HALF[1] + 0.0015, GRIP_HALF[2] + 0.02), corner=GRIP_CORNER)
    frame_sdf = box_sdf((0, -0.035, (BZ + BR + FRAME_BOTTOM) / 2), (1, 0, 0), (0, 1, 0), (FRAME_W / 2 + 0.001, 0.042, (BZ + BR - FRAME_BOTTOM) / 2))
    guard_sdf = capsule_sdf((0, front_of_grip(FRAME_BOTTOM - 0.032), FRAME_BOTTOM - 0.036), (0, 0.03, FRAME_BOTTOM - 0.036), 0.006)
    hand_r = grip_hand("R", grip_point(0, 0, GRIP_HOLD), tuple(az), FOREARM_R, M, [grip_sdf], scale=HAND_SCALE, squeeze=GRIP_SQUEEZE,
                       extra_obstacles=[frame_sdf, guard_sdf], finger_flex={"Index": INDEX_FLEX, "Middle": MIDDLE_FLEX, "Ring": RING_FLEX, "Pinky": PINKY_FLEX},
                       thumb_flex=GRIP_THUMB_FLEX)
    # The left hand under the barrel: palm up, fingers round its right side, thumb forward along its left.
    barrel_sdf = cylinder_sdf((0, 0, BZ), (0, 1, 0), BR + 0.001)
    rib_sdf = box_sdf((0, 0.1, (RIB_TOP + BZ + BR) / 2), (1, 0, 0), (0, 1, 0), (0.007, 0.09, 0.006))
    hand_l = grip_hand("L", (0, SUPPORT_Y, BZ), (0, 1, 0), FOREARM_L, M, [barrel_sdf], scale=HAND_SCALE, squeeze=0.12,
                       extra_obstacles=[rib_sdf], roll=SUPPORT_ROLL,
                       thumb_wrap=True, thumb_len=SUPPORT_THUMB_LEN)

    hammer = build_hammer(M)
    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, rear_y, BZ + BR), None),
        "Barrel": (barrel, HINGE, None),
        "IronSightFront": (sight_front, (0, front_y, RIB_TOP), "Barrel"),
        "Round": (rnd, (0, BY0, BZ), "Barrel"),
        "CellHolo": (holo, (0, BY0, BZ), "Barrel"),
        "Cell": (cell, (0, 0.045, BZ), "Barrel"),
        "Hammer": (hammer, HAMMER_PIN, None),
        "Trigger": (trig_parts, trig_pin, None),
        "Latch": (build_latch(M), (-FRAME_W / 2 - 0.002, -0.03, 0.036), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    empties = {
        "Muzzle": ((0, BY1 + 0.006, BZ), "Barrel"),
        "SightPoint": ((0, rear_y, z_line), None),
        "SightMount": ((0, 0.075, RIB_TOP), None),
        "EjectPoint": ((0, BY0 - 0.004, BZ), "Barrel"),
        "VentPoint": ((0, BY1, BZ + BR), "Barrel"),
        "Chamber": ((0, BY0, BZ), "Barrel"),
        "CharmPoint": (charm_point, None),
    }
    add_hand(groups, empties, hand_r, "GripMain", "Shell")
    add_hand(groups, empties, hand_l, "GripUpper", "Barrel")
    finish("flare_fun", groups, empties)


if __name__ == "__main__":
    build_flare_fun()
