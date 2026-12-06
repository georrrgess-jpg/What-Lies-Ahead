"""The Big Wheel (update 25 primary, unlocked by clearing The Grand Ring): a
midnight-blue three-round burst rifle whose magazine is a little Ferris wheel
standing on the left flank. The wheel is cream lattice steel on a blue
A-frame stand with a boarding platform; its eighteen candy-coloured cars are
the rounds (each carries a glowing rider), and it turns one car per shot.
The stock is a cream truss like the wheel's stand, the muzzle a little
spoked wheel, and a neon-pink ring lights the hub port it feeds through.

art/models/big_wheel.glb, the first-person viewmodel. Same conventions and
node contract as build_weapons.py (documented at the top of weapon_kit.py):
origin at the top of the grip, pointing along +Y, its own palette (set before
weapon_mats, so every finish, cell, decal and charm works). Both hands are
hand_kit.py grip_hand hands at a human size. Moving parts, driven by
scripts/weapons/views/big_wheel_view.gd and
scripts/weapons/reloads/big_wheel_reload.gd:

  Mag         the magazine: the A-frame stand, boarding platform and the
              axle that seats in the receiver's hub port (pivot on the
              hub, its X the axle, turned YAW toward the player); the
              reload pulls it off along the axle and swaps it
  Wheel       the wheel: rims, spokes, lattice, the hub and its star cap
              (child of Mag, same pivot; turns one car a shot about its X)
  Car0..17    the cars (children of Wheel, pivot on each car's pin, car 0
              at the top); the view keeps them hanging level and swinging
  Rider0..17  each car's glowing round (child of its car): shown while loaded
  LightsA/B/C the rim bulbs in three chase phases (children of Wheel)
  MagHolo     the reload's hologram wheel and stand, on Mag's pivot
  Cell        the neon strips on the receiver and the hub port's ring

    python art/blender/build_weapons_big_wheel.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hand_kit import *  # noqa: F401,F403
from weapon_kit import _finish_part  # noqa: E402,F401
from mathutils import Matrix, Vector  # noqa: E402

## The wheel: hub centre (x, y, z), pin radius (where the cars hang), the
## rims' half spacing along the axle and the number of cars (= the magazine).
## The wheel is built with its axle along X, then the whole ride (stand,
## wheel, cars, hologram) is turned YAW degrees about the vertical through
## the hub, so its face looks back toward the player's eye; the axle stub
## runs in at that angle to a port on the receiver's flank.
HUB = (-0.112, 0.12, -0.024)
YAW = 38.0
TURN = Matrix.Rotation(math.radians(YAW), 3, "Z")
RIM_R = 0.076
INNER_R = 0.042
RIM_HALF = 0.0142
CARS = 18
## A car: how far below its pin the canopy, the rider and the tub sit.
CAR_ROOF = -0.0066
CAR_RIDER = -0.0126
CAR_TUB = -0.0178
## The stand: legs from the hub down to the platform, their spread along Y.
STAND_HALF = 0.027
PLATFORM_Z = HUB[2] - 0.113
LEG_SPREAD = 0.066
BORE_Z = 0.034
RAIL_TOP = 0.098
HANDGUARD_TOP = 0.072
## The flank the hub port sits in, and how far along the turned axle it is from the hub.
FLANK_X = -0.036
PORT_L = (FLANK_X - HUB[0]) / math.cos(math.radians(YAW))
## The vertical foregrip and the human-sized hands.
FORE = (0.0, 0.33, -0.058)
FORE_R = 0.0185
HAND_SCALE = 0.8
GRIP_LOC = (0.0, -0.036, -0.1)
GRIP_SIZE = (0.05, 0.07, 0.16)
GRIP_TILT = -14.0
MUZZLE_Y = 0.465
CAR_COLOURS = ("#e8323a", "#ffc93a", "#2fc4c0", "#9a5cf0", "#ff6fae", "#5fd36a")


def palette():
    """Midnight-blue body, cream lattice trim, silver steel, plum dark, candy red accents."""
    mat("Shell", "#1f2d63", rough=0.34)
    mat("Trim", "#f4e8cc", rough=0.32, metal=0.15)
    mat("GunDark", "#231a33", rough=0.45, metal=0.25)
    mat("GunSteel", "#c9cbd6", rough=0.22, metal=0.85)
    mat("GunPink", "#e8323a", rough=0.36)


def turned(p):
    """A point of the ride as built (axle along X) where it sits once turned."""
    return tuple(Vector(HUB) + TURN @ (Vector(p) - Vector(HUB)))


def turn_parts(parts):
    """Turns built parts about the hub's vertical by YAW."""
    bpy.context.view_layer.update()
    m = Matrix.Translation(HUB) @ TURN.to_4x4() @ Matrix.Translation(-Vector(HUB))
    for ob in parts:
        ob.matrix_world = m @ ob.matrix_world
    bpy.context.view_layer.update()


def frame(p):
    """A node frame at built point `p`, turned with the ride (its X is the axle)."""
    return Matrix.Translation(turned(p)) @ TURN.to_4x4()


def hub_point(angle, r, x):
    """A point on the wheel's plane x at `angle` (radians from +Y towards +Z) and radius r."""
    return (x, HUB[1] + math.cos(angle) * r, HUB[2] + math.sin(angle) * r)


def car_angle(i):
    """Car i's pin angle at rest: car 0 at the top, the rest following it
    round the way the wheel turns back (the wheel turns front-up)."""
    return math.pi / 2 - math.tau * i / CARS


def build_car(i, M, colour, rider_m, roof_m):
    """Car i hanging from its pin: a hanger yoke, a striped canopy on four
    posts, a rounded tub and its glowing rider. Returns (car parts, rider
    parts, pin location)."""
    hx = HUB[0]
    pin = hub_point(car_angle(i), RIM_R, hx)
    px, py, pz = pin
    parts = [
        xcyl(f"Car{i}Pin", 0.0019, RIM_HALF * 2 + 0.004, pin, m=M["steel"], segs=8, bevel=0.0),
        box(f"Car{i}Yoke", (0.005, 0.0036, abs(CAR_ROOF) + 0.001), (px, py, pz + CAR_ROOF / 2), bevel=0.0008, m=M["steel"]),
        box(f"Car{i}Roof", (0.0245, 0.0185, 0.003), (px, py, pz + CAR_ROOF), bevel=0.0013, m=roof_m),
        box(f"Car{i}RoofStripe", (0.025, 0.006, 0.0032), (px, py, pz + CAR_ROOF), bevel=0.001, m=colour),
        box(f"Car{i}Tub", (0.0235, 0.0162, 0.0094), (px, py, pz + CAR_TUB), bevel=0.003, m=colour),
        box(f"Car{i}Rim", (0.0248, 0.0174, 0.0018), (px, py, pz + CAR_TUB + 0.0047), bevel=0.0007, m=roof_m),
    ]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box(f"Car{i}Post{sx}{sy}", (0.0014, 0.0014, CAR_ROOF - CAR_TUB), (px + sx * 0.0104, py + sy * 0.007, pz + (CAR_ROOF + CAR_TUB) / 2),
                             bevel=0.0, m=M["steel"]))
    rider = [sphere(f"Rider{i}Ball", 0.0049, (px, py, pz + CAR_RIDER), m=rider_m, segs=10, rings=7)]
    return parts, rider, pin


def build_wheel(M, bulb_m):
    """The turning wheel: two rims with inner rings, spokes and zigzag lattice,
    cross ties at every pin, the hub drum and its star cap, and the rim bulbs
    in three chase phases. Returns (wheel parts, {LightsA/B/C: parts})."""
    hx, hy, hz = HUB
    cream = M["trim"]
    parts = []
    for sx in (-1, 1):
        x = hx + sx * RIM_HALF
        parts.append(torus(f"Rim{sx}", RIM_R, 0.0022, (x, hy, hz), rot=rad(0, 90, 0), m=cream, major_segs=72, minor_segs=6))
        parts.append(torus(f"InnerRing{sx}", INNER_R, 0.0014, (x, hy, hz), rot=rad(0, 90, 0), m=cream, major_segs=48, minor_segs=5))
        for k in range(CARS):
            a = car_angle(k)
            parts.append(tube(f"Spoke{sx}{k}", [hub_point(a, 0.009, x), hub_point(a, RIM_R, x)], 0.0008, m=cream, segs=5))
            # The lattice between the rings: a zigzag from this spoke to the next.
            b = car_angle(k + 0.5)
            parts.append(tube(f"Lattice{sx}{k}", [hub_point(a, INNER_R, x), hub_point(b, RIM_R, x), hub_point(car_angle(k + 1), INNER_R, x)],
                              0.0007, m=cream, segs=4))
    for k in range(CARS):
        a = car_angle(k + 0.5)
        parts.append(xcyl(f"Tie{k}", 0.0011, RIM_HALF * 2, hub_point(a, INNER_R, hx), m=cream, segs=6, bevel=0.0))
    # The hub: a drum between the rims, flanges and a star cap on the outer face.
    parts += [
        xcyl("HubDrum", 0.0095, RIM_HALF * 2 + 0.006, HUB, m=M["steel"], segs=20, bevel=0.0015),
        torus("HubFlangeO", 0.0105, 0.0016, (hx - RIM_HALF - 0.002, hy, hz), rot=rad(0, 90, 0), m=M["pink"], major_segs=24, minor_segs=5),
        torus("HubFlangeI", 0.0105, 0.0016, (hx + RIM_HALF + 0.002, hy, hz), rot=rad(0, 90, 0), m=M["pink"], major_segs=24, minor_segs=5),
        prism("HubStar", star_outline(0.0105, 0.0047), 0.0026, (hx - RIM_HALF - 0.0045, hy, hz), rot=rad(0, 0, 90), m=M["pink"]),
        xcyl("HubCap", 0.0035, 0.004, (hx - RIM_HALF - 0.006, hy, hz), m=cream, segs=12, bevel=0.001),
    ]
    lights = {"LightsA": [], "LightsB": [], "LightsC": []}
    names = ("LightsA", "LightsB", "LightsC")
    for k in range(CARS * 2):
        a = car_angle(k / 2 + 0.25)
        for sx in (-1, 1):
            p = hub_point(a, RIM_R + 0.0028, hx + sx * (RIM_HALF + 0.0012))
            lights[names[k % 3]].append(sphere(f"Bulb{sx}{k}", 0.0025, p, m=bulb_m, segs=8, rings=5))
    return parts, lights


def build_stand(M, deck_m):
    """The A-frame stand (outer and inner), the boarding platform with its
    bulb skirt and steps, the axle through the hub and the stub that seats
    in the receiver's port."""
    hx, hy, hz = HUB
    blue = M["shell"]
    cream = M["trim"]
    parts = []
    for sx in (-1, 1):
        x = hx + sx * STAND_HALF
        top = (x, hy, hz)
        for sy in (-1, 1):
            foot = (x, hy + sy * LEG_SPREAD, PLATFORM_Z + 0.004)
            parts.append(tube(f"Leg{sx}{sy}", [top, foot], 0.0032, m=blue, segs=8))
            parts.append(sphere(f"Foot{sx}{sy}", 0.0042, foot, m=cream, segs=10, rings=6))
        # Cross braces: a bar and an X between the legs.
        z1 = hz - 0.05
        w1 = LEG_SPREAD * 0.05 / 0.094
        parts.append(tube(f"Brace{sx}", [(x, hy - w1, z1), (x, hy + w1, z1)], 0.0019, m=cream, segs=6))
        zb = PLATFORM_Z + 0.006
        parts.append(tube(f"BraceX{sx}a", [(x, hy - w1, z1), (x, hy + LEG_SPREAD * 0.9, zb)], 0.0013, m=cream, segs=5))
        parts.append(tube(f"BraceX{sx}b", [(x, hy + w1, z1), (x, hy - LEG_SPREAD * 0.9, zb)], 0.0013, m=cream, segs=5))
        parts.append(xcyl(f"Bearing{sx}", 0.0062, 0.006, top, m=M["steel"], segs=14, bevel=0.001))
    # The axle through the hub, long enough to reach the receiver's port.
    port_len = PORT_L - STAND_HALF + 0.003
    port_x = hx + PORT_L
    parts += [
        xcyl("Axle", 0.0042, STAND_HALF * 2 + 0.008, HUB, m=M["steel"], segs=12, bevel=0.0008),
        xcyl("PortStub", 0.0078, port_len, ((port_x + hx + STAND_HALF) / 2 + 0.0015, hy, hz), m=M["steel"], segs=16, bevel=0.0015),
        torus("PortStubBand", 0.0082, 0.0014, (port_x - 0.012, hy, hz), rot=rad(0, 90, 0), m=M["pink"], major_segs=18, minor_segs=4),
        torus("PortStubBandOut", 0.0082, 0.0014, (hx + STAND_HALF + 0.01, hy, hz), rot=rad(0, 90, 0), m=M["pink"], major_segs=18, minor_segs=4),
    ]
    # The boarding platform: a deck, a cream skirt, little steps, a bulb row.
    pz = PLATFORM_Z
    parts += [
        box("Deck", (STAND_HALF * 2 + 0.014, LEG_SPREAD * 2 + 0.026, 0.0052), (hx, hy, pz), bevel=0.0018, m=deck_m),
        box("Skirt", (STAND_HALF * 2 + 0.018, LEG_SPREAD * 2 + 0.03, 0.0052), (hx, hy, pz - 0.0048), bevel=0.0018, m=blue),
        box("StepRear", (0.022, 0.008, 0.003), (hx, hy - LEG_SPREAD - 0.019, pz - 0.006), bevel=0.001, m=cream),
        box("StepFront", (0.022, 0.008, 0.003), (hx, hy + LEG_SPREAD + 0.019, pz - 0.006), bevel=0.001, m=cream),
    ]
    for k in range(9):
        y = hy - LEG_SPREAD - 0.008 + k * (LEG_SPREAD * 2 + 0.016) / 8
        parts.append(sphere(f"Skirt{k}", 0.0017, (hx - STAND_HALF - 0.0092, y, pz - 0.0048), m=M["cell"], segs=6, rings=4))
    return parts


def build_big_wheel():
    reset_scene()
    palette()
    M = weapon_mats("#ff4fc8", emit=2.3)
    cream = M["trim"]
    steel = M["steel"]
    blue = M["shell"]
    bulb_m = mat("WheelBulb", "#fff1c4", rough=0.25, emit=4.2)
    rider_m = M["cell"]
    deck_m = mat("WheelDeck", "#c23b3b", rough=0.5)
    car_mats = [mat(f"Car{i}", c, rough=0.3) for i, c in enumerate(CAR_COLOURS)]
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
    grip_parts.append(tube("Guard", guard, 0.005, m=M["dark"], segs=8))
    grip_parts.append(sphere("GuardSpur", 0.0062, (0, GUARD_Y0, GUARD_Z + 0.004), m=M["pink"], segs=10, rings=6))
    z_line = RAIL_TOP + SIGHT_HEIGHT
    hx, hy, hz = HUB

    shell = grip_parts + [
        # The receiver: midnight blue, a cream pinstripe, a plum belly.
        loft("Body", [(-0.15, 0.031, 0.034, 0.03, 0.013), (-0.118, 0.036, 0.042, 0.032, 0.016), (0.13, 0.036, 0.042, 0.032, 0.016),
                      (0.17, 0.032, 0.036, 0.034, 0.014)], blue),
        box("Pinstripe", (0.0745, 0.26, 0.004), (0, 0.0, 0.05), bevel=0.0012, m=cream),
        box("Belly", (0.062, 0.24, 0.014), (0, 0.02, -0.008), bevel=0.005, m=M["dark"]),
        box("RailRiser", (0.03, 0.2, 0.014), (0, -0.01, RAIL_TOP - 0.016), bevel=0.003, m=M["dark"]),
        # The handguard: blue, cream bands, round vents like little wheels.
        loft("Handguard", [(0.165, 0.03, 0.036, 0.036, 0.014), (0.2, 0.031, 0.037, 0.036, 0.015), (0.36, 0.029, 0.035, 0.036, 0.014),
                           (0.38, 0.025, 0.03, 0.036, 0.012)], blue),
        ring("GuardBand0", 0.0345, 0.003, 0.2, z=0.036, m=cream, segs=28),
        ring("GuardBand1", 0.0335, 0.003, 0.355, z=0.036, m=cream, segs=28),
        # The barrel out of the handguard and the spoked-wheel muzzle.
        ycyl("Barrel", 0.0115, 0.1, 0.42, z=BORE_Z, m=M["dark"], segs=18),
        ring("BarrelCollar", 0.0135, 0.0035, 0.386, z=BORE_Z, m=steel, segs=18),
        ring("MuzzleRim", 0.024, 0.0026, MUZZLE_Y - 0.006, z=BORE_Z, m=cream, segs=36),
        ycyl("MuzzleHub", 0.0135, 0.022, MUZZLE_Y - 0.006, z=BORE_Z, m=steel, segs=20, bevel=0.002),
        ring("MuzzleLip", 0.0128, 0.0022, MUZZLE_Y + 0.005, z=BORE_Z, m=M["pink"], segs=20),
        # The vertical foregrip: blue, cream bands, a candy-red ball end.
        box("ForegripMount", (0.04, 0.05, 0.026), (0, FORE[1], -0.004), bevel=0.007, m=M["dark"]),
        cyl("Foregrip", FORE_R, 0.1, FORE, segs=20, bevel=0.006, m=blue),
        torus("ForegripBand", FORE_R + 0.0005, 0.0026, (0, FORE[1], FORE[2] + 0.036), m=cream, major_segs=20, minor_segs=5),
        sphere("ForegripKnob", 0.021, (0, FORE[1], FORE[2] - 0.056), scale=(1, 1, 0.72), m=M["pink"], segs=16, rings=10),
        # The truss stock: cream top and bottom chords, a zigzag web, a blue butt plate.
        box("StockRoot", (0.05, 0.03, 0.06), (0, -0.16, 0.026), bevel=0.008, m=blue),
        box("ButtPlate", (0.05, 0.014, 0.108), (0, -0.3, 0.006), bevel=0.006, m=blue),
        box("ButtPad", (0.044, 0.01, 0.096), (0, -0.31, 0.006), bevel=0.004, m=M["dark"]),
    ]
    # The stock's chords and web, on both sides.
    top_a, top_b = (-0.17, 0.05), (-0.295, 0.052)
    bot_a, bot_b = (-0.17, 0.0), (-0.295, -0.04)
    for sx in (-1, 1):
        x = sx * 0.017
        shell.append(tube(f"StockTop{sx}", [(x, top_a[0], top_a[1]), (x, top_b[0], top_b[1])], 0.0048, m=cream, segs=10))
        shell.append(tube(f"StockBot{sx}", [(x, bot_a[0], bot_a[1]), (x, bot_b[0], bot_b[1])], 0.0048, m=cream, segs=10))
        web = []
        for k in range(6):
            t = k / 5
            y = top_a[0] + (top_b[0] - top_a[0]) * t
            zt = top_a[1] + (top_b[1] - top_a[1]) * t
            zb = bot_a[1] + (bot_b[1] - bot_a[1]) * t
            web.append((x, y, zt if k % 2 == 0 else zb))
        shell.append(tube(f"StockWeb{sx}", web, 0.0028, m=cream, segs=6))
    # The sign on the left flank above the wheel: cream plate, pink letters, a bulb at each end.
    sign_y = 0.045
    shell.append(box("SignPlate", (0.004, 0.118, 0.022), (-0.0372, sign_y, 0.05), bevel=0.0015, m=cream))
    shell.append(box("SignRim", (0.003, 0.124, 0.027), (-0.0362, sign_y, 0.05), bevel=0.0012, m=M["pink"]))
    shell.append(text("SignText", "BIG WHEEL", 0.0135, 0.0016, (-0.0397, sign_y, 0.0455), rot=(0.0, 0.0, math.radians(-90)), m=M["shell"]))
    for k, y in enumerate((sign_y - 0.066, sign_y + 0.066)):
        shell.append(sphere(f"SignBulb{k}", 0.0034, (-0.039, y, 0.05), m=bulb_m, segs=8, rings=5))
    shell.append(xcyl("StockTieTop", 0.0026, 0.034, (0, -0.235, 0.051), m=steel, segs=8))
    shell.append(xcyl("StockTieBot", 0.0026, 0.034, (0, -0.235, -0.02), m=steel, segs=8))
    # Little lit bulbs along the top of the left flank (the marquee) and screws.
    for k in range(5):
        shell.append(xcyl(f"FlankSeat{k}", 0.0042, 0.003, (-0.0372, -0.1 + k * 0.022, 0.06), m=steel, segs=10))
        shell.append(sphere(f"FlankBulb{k}", 0.0032, (-0.039, -0.1 + k * 0.022, 0.06), m=bulb_m, segs=8, rings=5))
    shell += bolts("Pin", [(0.037, -0.11, 0.0), (0.037, 0.11, 0.0), (-0.037, -0.12, 0.0)], steel, radius=0.0045, height=0.004)
    shell += top_rail("TopRail", -0.105, 0.06, RAIL_TOP, M, width=0.028)
    sight_rear, sight_front = sights_ghost_ring(0.0, -0.11, 0.33, RAIL_TOP, HANDGUARD_TOP, z_line, M, radius=0.016)
    # The charm lug on the right flank of the receiver's rear (the wheel owns the left).
    lug, charm_point = charm_lug(0.036, -0.13, 0.03, M, out=1.0)
    shell += lug

    # The hub port on the left flank, square to the turned axle: a steel boss
    # in a blue web and a cream collar, with a lit ring.
    port_x = hx + PORT_L
    port = [
        xcyl("PortBoss", 0.016, 0.012, (port_x - 0.002, hy, hz), m=steel, segs=24, bevel=0.002),
        box("PortWeb", (0.016, 0.036, 0.022), (port_x + 0.006, hy, hz + 0.006), bevel=0.004, m=blue),
        torus("PortCollar", 0.0165, 0.0022, (port_x - 0.008, hy, hz), rot=rad(0, 90, 0), m=cream, major_segs=28, minor_segs=5),
    ]
    port_cell = [torus("CellPortRing", 0.0112, 0.0017, (port_x - 0.0085, hy, hz), rot=rad(0, 90, 0), m=M["cell"], major_segs=24, minor_segs=5)]
    turn_parts(port + port_cell)
    shell += port
    cell = [box("CellStripL", (0.004, 0.1, 0.006), (-0.0368, -0.02, 0.012), bevel=0.001, m=M["cell"]),
            box("CellStripR", (0.004, 0.16, 0.006), (0.0368, 0.0, 0.012), bevel=0.001, m=M["cell"])] + port_cell

    stand = build_stand(M, deck_m)
    wheel, lights = build_wheel(M, bulb_m)
    cars, riders = {}, {}
    for i in range(CARS):
        c_parts, r_parts, pin = build_car(i, M, car_mats[i % len(car_mats)], rider_m, cream)
        cars[i] = (c_parts, pin)
        riders[i] = (r_parts, pin)
    turn_parts(stand + wheel + [p for parts in lights.values() for p in parts]
               + [p for i in range(CARS) for p in cars[i][0] + riders[i][0]])
    holo_src = stand + wheel + [p for i in range(CARS) for p in cars[i][0]]
    holo = holo_copy(holo_src)

    emblem = star_outline(0.014, 0.006)
    decal = [side_emblem("Emblem", emblem, -0.0315, -0.128, 0.03, M["decal"])]

    groups = {
        "Shell": (shell, (0, 0, 0), None),
        "Cell": (cell, (0, 0, 0), None),
        "IronSightRear": (sight_rear, (0, -0.11, RAIL_TOP), None),
        "IronSightFront": (sight_front, (0, 0.33, HANDGUARD_TOP), None),
        "Mag": (stand, frame(HUB), None),
        "Wheel": (wheel, frame(HUB), "Mag"),
        "MagHolo": (holo, frame(HUB), None),
        "Decal": (decal, (0, 0, 0), None),
    }
    for name, parts in lights.items():
        groups[name] = (parts, frame(HUB), "Wheel")
    for i in range(CARS):
        groups[f"Car{i}"] = (cars[i][0], frame(cars[i][1]), "Wheel")
        groups[f"Rider{i}"] = (riders[i][0], frame(riders[i][1]), f"Car{i}")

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
    # fingers; the forearm drops steeply back and down to the left elbow,
    # under the wheel so it never hides it.
    fore_sdf = cylinder_sdf(FORE, (0, 0, 1), FORE_R)
    centre_l = (FORE[0], FORE[1], FORE[2] + 0.004)
    hand_l = grip_hand("L", centre_l, (0.0, 0.12, 1.0), L_FOREARM, M, [fore_sdf], scale=HAND_SCALE, squeeze=0.25, roll=L_ROLL, thumb_len=0.85)

    empties = {
        "Muzzle": ((0, MUZZLE_Y + 0.008, BORE_Z), None),
        "SightPoint": ((0, -0.11, z_line), None),
        "SightMount": ((0, -0.025, RAIL_TOP), None),
        "EjectPoint": ((0.04, 0.03, 0.05), None),
        "VentPoint": ((0.03, 0.27, 0.04), None),
        "CharmPoint": (charm_point, None),
        "FeedPoint": (turned(hub_point(math.pi / 2, RIM_R - 0.01, hx)), "Mag"),
    }
    add_hand(groups, empties, hand_r, "GripMain", "Shell")
    add_hand(groups, empties, hand_l, "GripFore", "Shell")
    finish("big_wheel", groups, empties)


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
    build_big_wheel()
