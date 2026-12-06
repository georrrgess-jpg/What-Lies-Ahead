"""Thunder Speedway props (World 20, Demolition Derby): a ruined night racetrack.

    speedway_car_a / _b    a battered demolition-derby stock car (orange #13 /
                           teal #88): crumpled panels, roll cage, painted roof
                           roundel; 4.6 x 2.0 x 1.4 m, front -Y
    speedway_car_burnt     a burnt-out shell on its rims (under the fires)
    speedway_tyre_stack    four racing tyres stacked with a white stripe, 1.05 m
    speedway_floodlight    a lattice floodlight mast, 16 m, lamp bank on top (+halo)
    speedway_hauler        a team transporter trailer, 12 x 2.6 x 3.8 m, livery
    speedway_kart          the Derby King's souped-up kart (front -Y): ram plow,
                           fat tyres, big-block engine, twin stacks, crown
    speedway_flag          a chequered exit flag on a pole (glowing pennant)

    python art/blender/build_speedway_props.py [name ...]
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
from wla_common import _finish  # noqa: F401,E402
from sky_common import truss  # noqa: E402
from build_world_portals import xform  # noqa: E402

SPD = {
    "Orange": "#e8742a",
    "Teal": "#23a39c",
    "Red": "#d8333a",
    "Yellow": "#f2c23a",
    "White": "#efece6",
    "Black": "#16161c",
    "Rubber": "#1d1c21",
    "Steel": "#7d8590",
    "SteelDark": "#3c4048",
    "Chrome": "#c9ced6",
    "Soot": "#2a2420",
    "Rust": "#7a3e22",
    "Glass": "#5f7d92",
    "Purple": "#6a3fb0",
    "Gold": "#e7b43a",
}


def smat(name, rough=0.55, metal=0.0, emit=0.0):
    return mat("Spd" + name, SPD[name], rough=rough, metal=metal, emit=emit)


def one(name, parts):
    save(name, [merge(name, parts)])
    reset_scene()


def wheel(prefix, loc, r=0.36, w=0.28, rim=None, tyre=None, rot_z=0.0):
    tyre = tyre or smat("Rubber", rough=0.9)
    rim = rim or smat("Steel", rough=0.35, metal=0.7)
    return [cyl(prefix + "Tyre", r, w, loc, rot=(0, math.pi / 2, rot_z), segs=18, bevel=0.06, m=tyre),
            cyl(prefix + "Rim", r * 0.58, w + 0.02, loc, rot=(0, math.pi / 2, rot_z), segs=12, bevel=0.02, m=rim)]


# ---------------------------------------------------------------------------
# Derby cars
# ---------------------------------------------------------------------------

def car(variant):
    rng = random.Random(7 if variant == "a" else 13)
    burnt = variant == "burnt"
    paint = smat({"a": "Orange", "b": "Teal"}.get(variant, "Soot"), rough=0.5 if not burnt else 0.95, metal=0.2 if not burnt else 0.0)
    trim = smat("White" if not burnt else "Rust", rough=0.6)
    soot = smat("Soot", rough=0.95)
    cage = smat("Steel" if not burnt else "Rust", rough=0.4, metal=0.6)
    glass = smat("Glass", rough=0.2, metal=0.3)
    L, W = 4.6, 1.9
    lift = 0.2 if burnt else 0.36
    p = []
    # Lower body: a long box, the bonnet crumpled down and skewed.
    p.append(box("Body", (W, L * 0.62, 0.62), (0, 0.25, lift + 0.36), rot=(0.0, rng.uniform(-0.03, 0.03), 0.0), bevel=0.1, m=paint))
    p.append(box("Bonnet", (W * 0.96, L * 0.34, 0.5), (0.05, -L * 0.3, lift + 0.3), rot=(math.radians(-9), math.radians(4), math.radians(5)),
                 bevel=0.12, m=paint))
    p.append(box("Bumper", (W * 1.02, 0.22, 0.24), (0.1, -L * 0.48, lift + 0.18), rot=(0, 0, math.radians(8)), bevel=0.06, m=trim))
    p.append(box("Boot", (W * 0.94, 0.5, 0.32), (0, L * 0.47, lift + 0.5), rot=(math.radians(6), 0, 0), bevel=0.08, m=paint))
    # The cabin: a tapering prism with the glass knocked out (dark openings).
    p.append(xform([prism("CabinShell", [(-0.84, 0.0), (0.84, 0.0), (0.64, 0.52), (-0.64, 0.52)], 1.8, m=paint)],
                   (0, 0.35, lift + 0.66), (0, 0, rng.uniform(-0.04, 0.04)))[0])
    if not burnt:
        p.append(box("Windscreen", (1.2, 0.06, 0.42), (0, -0.56, lift + 0.92), rot=(math.radians(-32), 0, 0), bevel=0.02, m=glass))
        for s in (1, -1):
            p.append(box(f"Window{s}", (0.04, 1.3, 0.34), (s * 0.76, 0.35, lift + 0.92), rot=(0, s * math.radians(14), 0), bevel=0.01, m=soot))
    # Roll cage hoops showing through.
    for y in (-0.4, 1.05):
        p.append(tube(f"Hoop{y}", [(-0.62, y + 0.35, lift + 0.62), (-0.55, y + 0.35, lift + 1.22), (0.55, y + 0.35, lift + 1.22), (0.62, y + 0.35, lift + 0.62)],
                      0.045, m=cage, segs=6))
    # Roof roundel with the racing number, side stripe.
    if not burnt:
        num = "13" if variant == "a" else "88"
        p.append(disc("Roundel", 0.42, (0, 0.35, lift + 1.19), m=trim, thickness=0.02))
        p.append(text("Number", num, 0.5, 0.03, (0, 0.33, lift + 1.21), rot=(-math.pi / 2, 0, 0), m=smat("Black", rough=0.5)))
        for s in (1, -1):
            p.append(box(f"Stripe{s}", (0.03, L * 0.6, 0.12), (s * (W / 2 + 0.005), 0.25, lift + 0.5), bevel=0.0, m=trim))
            p.append(disc(f"Door{s}", 0.32, (s * (W / 2 + 0.02), 0.3, lift + 0.42), m=trim, thickness=0.02))
            ob = p[-1]
            ob.rotation_euler = (0, s * math.pi / 2, 0)
            p.append(text(f"DoorNum{s}", num, 0.34, 0.02, (s * (W / 2 + 0.04), 0.3, lift + 0.42), rot=(0, 0, s * math.pi / 2),
                          m=smat("Black", rough=0.5)))
    # Soot and dents: dark blotches on the panels.
    for k in range(5 if not burnt else 2):
        x = rng.uniform(-0.6, 0.6)
        y = rng.uniform(-1.8, 1.6)
        p.append(sphere(f"Soot{k}", rng.uniform(0.25, 0.4), (x, y, lift + 0.66), scale=(1.0, 1.3, 0.16), m=soot, segs=10, rings=5))
    # Wheels (a burnt car sits on bare rims, one missing).
    for i, (x, y) in enumerate(((-0.92, -1.35), (0.92, -1.35), (-0.92, 1.45), (0.92, 1.45))):
        if burnt and i == 1:
            continue
        r = 0.36 if not burnt else 0.26
        p += wheel(f"W{i}", (x, y, r), r=r, w=0.26, tyre=smat("Rubber", rough=0.9) if not burnt else smat("Rust", rough=0.9))
    name = "speedway_car_" + variant
    one(name, p)


# ---------------------------------------------------------------------------
# Tyres, floodlight, hauler
# ---------------------------------------------------------------------------

def tyre_stack():
    rubber = smat("Rubber", rough=0.92)
    stripe = smat("White", rough=0.6)
    p = []
    for k in range(4):
        z = 0.13 + k * 0.26
        p.append(torus(f"T{k}", 0.3, 0.13, (0.01 * (k % 2), 0.01 * k, z), m=rubber, major_segs=20, minor_segs=8))
        p.append(torus(f"S{k}", 0.31, 0.04, (0.01 * (k % 2), 0.01 * k, z + 0.1), m=stripe, major_segs=20, minor_segs=4))
    one("speedway_tyre_stack", p)


def floodlight():
    steel = smat("SteelDark", rough=0.5, metal=0.6)
    lamp = glow("SpdLamp", "#fff3d2", strength=6.0)
    housing = smat("Steel", rough=0.4, metal=0.6)
    H = 16.0
    p = truss("Mast", (0, 0, 0.2), (0, 0, H), 0.9, steel, chord=0.07, web=0.03, panels=14)
    p.append(box("Foot", (1.6, 1.6, 0.4), (0, 0, 0.2), bevel=0.05, m=smat("SteelDark", rough=0.8)))
    p.append(box("Frame", (3.6, 0.3, 2.2), (0, -0.1, H + 0.9), bevel=0.04, m=steel))
    for i in range(3):
        for j in range(2):
            x = -1.15 + i * 1.15
            z = H + 0.35 + j * 1.1
            p.append(box(f"Housing{i}{j}", (0.95, 0.4, 0.9), (x, -0.4, z), rot=(math.radians(-18), 0, 0), bevel=0.04, m=housing))
            p.append(box(f"Lamp{i}{j}", (0.8, 0.05, 0.75), (x, -0.62, z - 0.06), rot=(math.radians(-18), 0, 0), bevel=0.01, m=lamp))
    p.append(bulb("Halo", 0.5, (0, -0.9, H + 0.9), m=lamp))
    one("speedway_floodlight", p)


def hauler():
    body = smat("Purple", rough=0.5, metal=0.2)
    stripe = smat("Yellow", rough=0.5)
    steel = smat("SteelDark", rough=0.6, metal=0.4)
    soot = smat("Soot", rough=0.95)
    L, W, H = 12.0, 2.6, 3.8
    p = [box("Box", (W, L, H - 1.0), (0, 0, 1.0 + (H - 1.0) / 2), bevel=0.08, m=body),
         box("Chassis", (W * 0.9, L * 0.98, 0.35), (0, 0, 0.82), bevel=0.04, m=steel)]
    for s in (1, -1):
        p.append(box(f"Stripe{s}", (0.03, L * 0.92, 0.36), (s * (W / 2 + 0.005), 0, 2.2), bevel=0.0, m=stripe))
        p.append(text(f"Team{s}", "THUNDER", 0.9, 0.03, (s * (W / 2 + 0.02), 0.6, 3.1), rot=(0, 0, s * math.pi / 2), m=stripe))
        for y in (3.6, 4.7):
            p += wheel(f"W{s}{y}", (s * 1.05, y, 0.5), r=0.5, w=0.36)
    for k in range(4):
        p.append(sphere(f"Soot{k}", 0.8, (W / 2 * (1 if k % 2 else -1), -4.0 + k * 2.4, 1.6 + 0.4 * (k % 3)), scale=(0.12, 1.4, 0.7), m=soot,
                        segs=10, rings=5))
    p.append(box("Landing", (W * 0.8, 0.3, 1.0), (0, -L / 2 + 1.2, 0.5), bevel=0.04, m=steel))
    # Side skirts down to the ground line (aero skirts between the axles).
    for s in (1, -1):
        p.append(box(f"Skirt{s}", (0.04, L * 0.62, 0.8), (s * (W / 2 - 0.04), -1.6, 0.62), bevel=0.01, m=body))
    one("speedway_hauler", p)


# ---------------------------------------------------------------------------
# The Derby King's kart
# ---------------------------------------------------------------------------

def kart():
    frame = smat("Red", rough=0.4, metal=0.3)
    steel = smat("SteelDark", rough=0.45, metal=0.7)
    chrome = smat("Chrome", rough=0.2, metal=0.9)
    gold = smat("Gold", rough=0.3, metal=0.7)
    white = smat("White", rough=0.5)
    black = smat("Black", rough=0.5)
    lamp = glow("SpdKartLamp", "#fff1b0", strength=4.0)
    p = []
    # Floor pan and side pods.
    p.append(box("Pan", (1.3, 2.5, 0.12), (0, 0.05, 0.3), bevel=0.04, m=steel))
    for s in (1, -1):
        p.append(box(f"Pod{s}", (0.28, 1.5, 0.34), (s * 0.66, 0.2, 0.45), bevel=0.08, m=frame))
        p.append(text(f"Num{s}", "1", 0.3, 0.02, (s * 0.81, 0.15, 0.47), rot=(0, 0, s * math.pi / 2), m=white))
    # Nose and the ram plow (a wide angled blade with teeth).
    p.append(box("Nose", (1.0, 0.7, 0.3), (0, -1.05, 0.42), rot=(math.radians(-8), 0, 0), bevel=0.08, m=frame))
    plow = [(-0.95, 0.0), (0.95, 0.0), (0.8, 0.55), (-0.8, 0.55)]
    p.append(xform([prism("Plow", plow, 0.12, m=chrome)], (0, -1.48, 0.12), (math.radians(-14), 0, 0))[0])
    for k in range(5):
        x = -0.72 + k * 0.36
        p.append(cyl(f"Tooth{k}", 0.07, 0.24, (x, -1.62, 0.42), rot=(math.radians(90), 0, 0), segs=6, bevel=0.0, m=chrome, radius_top=0.01))
    # Headlamps (the tell glows through these).
    for s in (1, -1):
        p.append(cyl(f"Lamp{s}", 0.11, 0.1, (s * 0.36, -1.36, 0.6), rot=(math.radians(90), 0, 0), segs=12, bevel=0.02, m=lamp))
    # Seat, steering wheel.
    p.append(box("Seat", (0.7, 0.55, 0.16), (0, 0.45, 0.42), bevel=0.06, m=black))
    p.append(box("SeatBack", (0.7, 0.14, 0.65), (0, 0.78, 0.72), rot=(math.radians(14), 0, 0), bevel=0.06, m=black))
    p.append(tube("Column", [(0, -0.6, 0.38), (0, -0.25, 0.78)], 0.035, m=steel, segs=6))
    p.append(torus("Wheel", 0.2, 0.03, (0, -0.22, 0.82), rot=(math.radians(60), 0, 0), m=black, major_segs=16, minor_segs=5))
    # Big-block engine behind the seat, blower, twin exhaust stacks.
    p.append(box("Engine", (0.75, 0.6, 0.5), (0, 1.15, 0.6), bevel=0.06, m=steel))
    p.append(box("Blower", (0.45, 0.4, 0.3), (0, 1.15, 0.98), bevel=0.05, m=chrome))
    p.append(box("Scoop", (0.36, 0.22, 0.22), (0, 1.08, 1.2), bevel=0.04, m=black))
    for s in (1, -1):
        p.append(tube(f"Stack{s}", [(s * 0.3, 1.25, 0.6), (s * 0.48, 1.45, 0.75), (s * 0.52, 1.55, 1.35)], 0.06, m=chrome, segs=8))
    # Roll hoop with a crown on top: the King's kart.
    p.append(tube("Hoop", [(-0.42, 0.85, 0.4), (-0.38, 0.9, 1.4), (0.38, 0.9, 1.4), (0.42, 0.85, 0.4)], 0.045, m=steel, segs=6))
    crown = [(-0.25, 0.0), (0.25, 0.0), (0.25, 0.18), (0.15, 0.1), (0.0, 0.24), (-0.15, 0.1), (-0.25, 0.18)]
    p.append(prism("Crown", crown, 0.06, (0, 0.9, 1.44), m=gold))
    # Fat tyres.
    for i, (x, y, r, w) in enumerate(((-0.82, -0.75, 0.3, 0.3), (0.82, -0.75, 0.3, 0.3), (-0.86, 0.95, 0.38, 0.42), (0.86, 0.95, 0.38, 0.42))):
        p += wheel(f"W{i}", (x, y, r), r=r, w=w, rim=gold)
    one("speedway_kart", p)


def flag():
    pole = smat("Chrome", rough=0.3, metal=0.8)
    p = [cyl("Pole", 0.05, 2.4, (0, 0, 1.2), segs=8, bevel=0.0, m=pole),
         box("Base", (0.5, 0.5, 0.12), (0, 0, 0.06), bevel=0.03, m=smat("SteelDark", rough=0.6))]
    w = mat("SpdExitGlow", "#f4f1e8", rough=0.4, emit=1.0)
    b = smat("Black", rough=0.5)
    for i in range(4):
        for j in range(3):
            p.append(box(f"Sq{i}{j}", (0.02, 0.22, 0.22), (0, 0.12 + i * 0.22, 2.2 - j * 0.22), bevel=0.0, m=w if (i + j) % 2 == 0 else b))
    one("speedway_flag", p)


ALL = {
    "cars": lambda: [car(v) for v in ("a", "b", "burnt")],
    "tyres": tyre_stack,
    "floodlight": floodlight,
    "hauler": hauler,
    "kart": kart,
    "flag": flag,
}


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(ALL)
    reset_scene()
    for key in wanted:
        ALL[key]()
