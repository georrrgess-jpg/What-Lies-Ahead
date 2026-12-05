"""Clockwork Tower loadout station and exit portal (World 17, The Gearworks).

    clock_station.glb      "The Repair Bench": a clockmaker's walnut cabinet (5 x 3 m,
                           1.75 m to the rim) on iron feet, brass corners and gear
                           inlays, under a sign arch on fluted brass posts with a small
                           clock face on top (~7.5 m).
        Station        the cabinet and the sign arch (static)
        Shutter        the lid, pivot on its back hinge, exported closed; the scene
                       opens it to -100 degrees (it stands up behind the cabinet)
        OpenDressing   the goods (energy cells, an ammo tin, an oil can, spare gears)
                       and the lit OPEN flag (open only)
        ClosedSign     the "CLOSED" tag hanging on the latch (closed only)
    clock_portal_arch.glb  the exit: the shared portal doorway framed by pillars of
                           stacked gears, a brass arch with a clock face and an EXIT board.

    python art/blender/build_clock_station.py [station] [portal]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_world_portals as wp  # noqa: E402

W, D = 5.0, 3.0         # cabinet body
FEET = 0.25
RIM = 1.75              # top of the body
LID_T = 0.4
HINGE = (0.0, D / 2, RIM)
SIGN_Z = 5.6

CLOCK = {
    "Walnut": "#5a3322",
    "WalnutDark": "#3a1f16",
    "Brass": "#d9a441",
    "Copper": "#b8683a",
    "Iron": "#3a3d42",
    "Teal": "#3fa697",
    "Dial": "#efe6cf",
    "Ink": "#1c1a1a",
    "Red": "#c23a2e",
}


def cm(name, rough=0.5, metal=0.0):
    """Material 'Clock<name>' in the palette colour `name`."""
    return mat("Clock" + name, CLOCK[name], rough=rough, metal=metal)


def brass():
    return cm("Brass", rough=0.3, metal=0.7)


def gear(name, outer, inner, teeth, depth, loc=(0, 0, 0), rot=(0, 0, 0), m=None):
    """A spur gear as a prism (faces -Y before `rot`)."""
    pts = []
    for k in range(teeth):
        a0 = math.tau * k / teeth
        step = math.tau / teeth
        for f, r in ((0.0, inner), (0.18, outer), (0.5, outer), (0.68, inner)):
            a = a0 + f * step
            pts.append((math.cos(a) * r, math.sin(a) * r))
    return prism(name, pts, depth, loc, rot, m)


def cabinet():
    wood, dark, iron, teal = cm("Walnut", 0.6), cm("WalnutDark", 0.7), cm("Iron", 0.45, 0.6), cm("Teal", 0.5)
    br = brass()
    h = RIM - FEET
    t = 0.22
    p = [box("Front", (W, t, h), (0, -D / 2 + t / 2, FEET + h / 2), bevel=0.05, m=wood),
         box("Back", (W, t, h), (0, D / 2 - t / 2, FEET + h / 2), bevel=0.05, m=wood),
         box("SideL", (t, D, h), (-W / 2 + t / 2, 0, FEET + h / 2), bevel=0.05, m=wood),
         box("SideR", (t, D, h), (W / 2 - t / 2, 0, FEET + h / 2), bevel=0.05, m=wood),
         box("Floor", (W - 0.1, D - 0.1, 0.2), (0, 0, FEET + 0.1), bevel=0.03, m=wood),
         box("Lining", (W - 2 * t, D - 2 * t, 0.04), (0, 0, FEET + 0.62), bevel=0.0, m=teal),
         box("Plinth", (W + 0.16, D + 0.16, 0.22), (0, 0, FEET + 0.11), bevel=0.05, m=dark),
         box("RimBand", (W + 0.12, D + 0.12, 0.12), (0, 0, RIM - 0.06), bevel=0.03, m=br)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(cyl(f"Foot{sx}{sy}", 0.2, FEET, (sx * (W / 2 - 0.35), sy * (D / 2 - 0.35), FEET / 2), segs=10, bevel=0.03, m=iron))
            p.append(box(f"Corner{sx}{sy}", (0.26, 0.26, h + 0.04), (sx * (W / 2 - 0.07), sy * (D / 2 - 0.07), FEET + h / 2), bevel=0.05, m=br))
    # Front: a sunk panel with three brass gear inlays and the latch plate.
    p.append(box("Panel", (W - 0.9, 0.06, h - 0.5), (0, -D / 2 - 0.02, FEET + h / 2 + 0.03), bevel=0.03, m=dark))
    for k, x in enumerate((-1.45, 0.0, 1.45)):
        r = 0.42 if k == 1 else 0.3
        p.append(gear(f"Inlay{k}", r, r * 0.8, 10 if k == 1 else 8, 0.06, (x, -D / 2 - 0.07, FEET + h / 2 + 0.03), m=br))
        p.append(cyl(f"InlayHub{k}", r * 0.3, 0.08, (x, -D / 2 - 0.1, FEET + h / 2 + 0.03), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.0, m=iron))
    p.append(box("Latch", (0.36, 0.08, 0.4), (0, -D / 2 - 0.05, RIM - 0.24), bevel=0.04, m=br))
    for s in (-1, 1):
        p.append(gear(f"SideGear{s}", 0.5, 0.4, 12, 0.06, (s * (W / 2 + 0.03), 0, FEET + h / 2), rot=(0, 0, math.pi / 2), m=br))
    return p


def sign_arch():
    br, wood, iron = brass(), cm("Walnut", 0.6), cm("Iron", 0.45, 0.6)
    dial, ink = cm("Dial", 0.6), cm("Ink", 0.5)
    p = []
    for s in (-1, 1):
        x = s * (W / 2 + 0.25)
        p.append(cyl(f"Post{s}", 0.16, SIGN_Z + 0.4, (x, D / 2 - 0.1, (SIGN_Z + 0.4) / 2), segs=12, bevel=0.02, m=br))
        for k in range(4):
            p.append(cyl(f"Collar{s}{k}", 0.22, 0.12, (x, D / 2 - 0.1, 0.6 + k * 1.5), segs=12, bevel=0.02, m=iron))
        p.append(gear(f"PostGear{s}", 0.42, 0.33, 10, 0.1, (x, D / 2 - 0.1, SIGN_Z + 0.85), m=br))
    p += [box("Board", (W + 0.3, 0.2, 1.1), (0, D / 2 - 0.1, SIGN_Z), bevel=0.06, m=wood),
          box("BoardTrim", (W + 0.5, 0.14, 1.3), (0, D / 2 - 0.05, SIGN_Z), bevel=0.05, m=br),
          text("BoardText", "REPAIR BENCH", 0.5, 0.08, (0, D / 2 - 0.25, SIGN_Z - 0.02), m=cm("Dial", 0.4))]
    # A little clock face crowning the board.
    cz = SIGN_Z + 1.35
    p += [cyl("ClockRim", 0.78, 0.22, (0, D / 2 - 0.1, cz), rot=(math.pi / 2, 0, 0), segs=32, bevel=0.03, m=br),
          cyl("ClockFace", 0.66, 0.06, (0, D / 2 - 0.23, cz), rot=(math.pi / 2, 0, 0), segs=32, bevel=0.0, m=dial)]
    for k in range(12):
        a = math.tau * k / 12
        p.append(box(f"Tick{k}", (0.05, 0.02, 0.14 if k % 3 == 0 else 0.08),
                     (math.sin(a) * 0.54, D / 2 - 0.27, cz + math.cos(a) * 0.54), rot=(0, a, 0), bevel=0.0, m=ink))
    p += [box("HourHand", (0.06, 0.02, 0.36), (0.12, D / 2 - 0.29, cz + 0.1), rot=(0, math.radians(50), 0), bevel=0.0, m=ink),
          box("MinuteHand", (0.04, 0.02, 0.52), (-0.06, D / 2 - 0.3, cz + 0.24), rot=(0, math.radians(-15), 0), bevel=0.0, m=ink)]
    bulb_m = glow("ClockMarquee", "#ffd98a", 3.0)
    for k in range(11):
        x = -W / 2 + k * W / 10
        p.append(bulb(f"Bulb{k}", 0.07, (x, D / 2 - 0.22, SIGN_Z + 0.68), bulb_m))
    return p


def lid():
    wood, br = cm("Walnut", 0.6), brass()
    L = D + 0.2
    p = [box("LidTop", (W + 0.2, L, LID_T), (0, -L / 2 + 0.1, LID_T / 2), bevel=0.08, m=wood),
         box("LidBand", (W + 0.24, L + 0.04, 0.1), (0, -L / 2 + 0.1, 0.08), bevel=0.03, m=br),
         box("LidInner", (W - 0.4, L - 0.5, 0.04), (0, -L / 2 + 0.1, -0.01), bevel=0.0, m=cm("Teal", 0.5)),
         gear("LidGear", 0.85, 0.7, 14, 0.08, (0, -L / 2 + 0.1, LID_T + 0.03), rot=(math.pi / 2, 0, 0), m=br),
         cyl("LidHub", 0.25, 0.12, (0, -L / 2 + 0.1, LID_T + 0.06), segs=12, bevel=0.02, m=cm("Iron", 0.45, 0.6)),
         box("Hasp", (0.3, 0.1, 0.36), (0, -L + 0.12, 0.05), bevel=0.03, m=br)]
    for s in (-1, 1):
        p.append(cyl(f"Hinge{s}", 0.1, 0.5, (s * 1.6, 0.05, 0.0), rot=(0, math.pi / 2, 0), segs=10, bevel=0.02, m=br))
    ob = merge("Shutter", p, pivot=(0, 0, 0))
    ob.location = HINGE
    return ob


def open_dressing():
    cell = glow("ClockCellGlow", "#7ff0d8", 2.6)
    neon = glow("ClockNeonOpen", "#ffd98a", 3.2)
    br, iron = brass(), cm("Iron", 0.45, 0.6)
    z = FEET + 0.66
    p = [box("AmmoTin", (1.0, 0.7, 0.6), (-1.4, -0.3, z + 0.3), bevel=0.06, m=iron),
         box("AmmoStripe", (1.02, 0.72, 0.12), (-1.4, -0.3, z + 0.38), bevel=0.02, m=br),
         cyl("OilCan", 0.3, 0.5, (1.1, -0.35, z + 0.25), segs=14, bevel=0.04, m=cm("Copper", 0.35, 0.6)),
         cyl("OilCanTop", 0.3, 0.2, (1.1, -0.35, z + 0.6), segs=14, bevel=0.04, m=br, radius_top=0.08),
         tube("OilSpout", [(1.1, -0.35, z + 0.7), (1.35, -0.45, z + 0.95), (1.55, -0.5, z + 1.05)], 0.03, m=br, segs=6)]
    for k in range(3):
        p.append(gear(f"Spare{k}", 0.3 - k * 0.06, 0.24 - k * 0.05, 9, 0.06, (1.5 - k * 0.3, 0.45, z + 0.04 + k * 0.07),
                      rot=(math.pi / 2, 0, 0.4 * k), m=br))
    for k in range(4):
        p.append(cyl(f"Cell{k}", 0.13, 0.55, (-0.5 + k * 0.32, 0.4, z + 0.28), segs=10, bevel=0.03, m=cell))
    p += [cyl("FlagStick", 0.05, 2.0, (0, 0.6, z + 1.0), segs=6, bevel=0.0, m=br),
          box("FlagBoard", (1.6, 0.1, 0.6), (0, 0.55, z + 1.85), bevel=0.05, m=cm("WalnutDark", 0.6)),
          text("FlagText", "OPEN", 0.42, 0.04, (0, 0.48, z + 1.84), m=neon)]
    return merge("OpenDressing", p)


def closed_sign():
    p = [tube("Loop", [(-0.12, -D / 2 - 0.1, RIM - 0.25), (0, -D / 2 - 0.12, RIM - 0.55), (0.12, -D / 2 - 0.1, RIM - 0.25)], 0.02,
              m=cm("Ink"), segs=4),
         box("Tag", (1.3, 0.05, 0.42), (0, -D / 2 - 0.13, RIM - 0.78), bevel=0.03, m=cm("Dial")),
         text("TagText", "CLOSED", 0.24, 0.02, (0, -D / 2 - 0.16, RIM - 0.79), m=cm("Red"))]
    return merge("ClosedSign", p)


def build_station():
    reset_scene()
    station = merge("Station", cabinet() + sign_arch())
    save("clock_station", [station, lid(), open_dressing(), closed_sign()])


def build_portal():
    reset_scene()
    br, iron, wood = brass(), cm("Iron", 0.45, 0.6), cm("Walnut", 0.6)
    dial, ink = cm("Dial", 0.6), cm("Ink", 0.5)
    p = []
    ph = 2.2
    for s in (-1, 1):
        x = s * (wp.OPEN_W + 0.75)
        p.append(box(f"Pillar{s}", (1.0, 1.0, ph), (x, 0, ph / 2), bevel=0.06, m=wood))
        p.append(box(f"Cap{s}", (1.2, 1.2, 0.16), (x, 0, ph + 0.08), bevel=0.04, m=br))
        p.append(box(f"Base{s}", (1.2, 1.2, 0.2), (x, 0, 0.1), bevel=0.04, m=iron))
        for k, z in enumerate((0.7, 1.55)):
            p.append(gear(f"PGear{s}{k}", 0.42, 0.34, 10, 0.08, (x, -0.52, z), rot=(0, 0, 0), m=br if k == 0 else cm("Copper", 0.35, 0.6)))
            p.append(cyl(f"PHub{s}{k}", 0.12, 0.1, (x, -0.58, z), rot=(math.pi / 2, 0, 0), segs=10, bevel=0.0, m=iron))
    for k, m in enumerate((br, iron)):
        hw = wp.OPEN_W + 0.3 + k * 0.42
        p.append(tube(f"Arc{k}", wp.arc_only(hw, wp.OPEN_RISE + 0.3 + k * 0.42, steps=28, spring=ph), 0.2, m=m, segs=10))
    top = ph + wp.OPEN_RISE + 0.3 + 0.42
    cz = top + 0.9
    p += [cyl("ClockRim", 0.95, 0.3, (0, 0, cz), rot=(math.pi / 2, 0, 0), segs=36, bevel=0.03, m=br),
          cyl("ClockFace", 0.82, 0.06, (0, -0.17, cz), rot=(math.pi / 2, 0, 0), segs=36, bevel=0.0, m=dial)]
    for k in range(12):
        a = math.tau * k / 12
        p.append(box(f"Tick{k}", (0.06, 0.02, 0.16 if k % 3 == 0 else 0.09),
                     (math.sin(a) * 0.68, -0.21, cz + math.cos(a) * 0.68), rot=(0, a, 0), bevel=0.0, m=ink))
    # Hands at twelve: time is up.
    p += [box("HourHand", (0.08, 0.02, 0.42), (0, -0.23, cz + 0.2), bevel=0.0, m=ink),
          box("MinuteHand", (0.05, 0.02, 0.62), (0, -0.25, cz + 0.3), bevel=0.0, m=cm("Red", 0.5)),
          box("Board", (1.4, 0.12, 0.45), (0, -0.35, top - 0.25), bevel=0.04, m=wood),
          text("BoardText", "EXIT", 0.32, 0.03, (0, -0.42, top - 0.27), m=glow("ClockExitText", "#7ff0d8", 2.4))]
    p.append(wp.backing("Back", cm("Ink")))
    save("clock_portal_arch", [merge("PortalArch", p)])


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["station", "portal"]
    if "station" in wanted:
        build_station()
    if "portal" in wanted:
        build_portal()
