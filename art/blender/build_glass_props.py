"""Glasshouse (World 16, Night Conservatory) props.

    glass_station.glb      "The Wardian Case": a glass plant case in an iron frame on a
                           cast-iron table, under a lettered arch with a gas lantern.
        Station        the table, the case and the arch (static)
        Shutter        the case's glass lid, pivot on its back hinge, exported closed
        OpenDressing   ammo, energy cells, a watering can and a lit OPEN plaque
        ClosedSign     a "CLOSED" label tied to the case
    glass_portal_arch.glb  the exit: the shared portal doorway in a cast-iron arch grown
                           over with vines and moonflowers, an EXIT plaque on top.
    glass_flytrap.glb      a giant potted flytrap: Pot (pot, stem and leaves) and the two
                           jaws, JawTop and JawBottom, pivoted on their hinge (the
                           hazard script opens and snaps them).
    glass_lily_pad.glb     a giant water-lily pad with an upturned rim (some with a bloom).
    glass_pitcher.glb      a clump of pitcher plants.
    glass_urn.glb          a stone garden urn (1.3 m).
    glass_bench.glb        a cast-iron and slatted-wood garden bench.
    glass_lamp.glb         a gas lamp standard with a glowing lantern (3.6 m).
    glass_exit_lily.glb    a glowing lily lantern on a stake (the exit trail; its
                           "ToyExitGlow" surface is driven by toy_exit_star.gd).

    python art/blender/build_glass_props.py [name ...]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_world_portals as wp  # noqa: E402
from sky_common import lathe  # noqa: E402

IRON = "#25342f"
IRON_DARK = "#141b1a"


def m_iron():
    return mat("GlassIron", IRON, rough=0.45, metal=0.5)


def m_iron_dark():
    return mat("GlassIronDark", IRON_DARK, rough=0.5, metal=0.4)


def m_brass():
    return mat("GlassBrass", "#d8a84e", rough=0.3, metal=0.7)


def m_pane():
    """Opaque 'glass': a dark sea-green reflective sheet (cheap: nothing to sort)."""
    return mat("GlassPane", "#365a58", rough=0.06, metal=0.7)


def m_leaf():
    return mat("GlassLeaf", "#3e7a3a", rough=0.7)


def m_leaf_dark():
    return mat("GlassLeafDark", "#2a5530", rough=0.75)


# ---------------------------------------------------------------------------
# Station
# ---------------------------------------------------------------------------

W, D = 4.6, 2.6
TABLE = 1.0
CASE_H = 1.1
RIM = TABLE + CASE_H


def station_body():
    iron, dark, brass, pane, wood = m_iron(), m_iron_dark(), m_brass(), m_pane(), mat("GlassWood", "#6b4a30", rough=0.7)
    p = [box("TableTop", (W + 0.3, D + 0.3, 0.16), (0, 0, TABLE - 0.08), bevel=0.04, m=wood)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(cyl(f"Leg{sx}{sy}", 0.09, TABLE - 0.16, (sx * (W / 2 - 0.1), sy * (D / 2 - 0.1), (TABLE - 0.16) / 2), segs=10, bevel=0.02, m=dark))
            p.append(sphere(f"Foot{sx}{sy}", 0.14, (sx * (W / 2 - 0.1), sy * (D / 2 - 0.1), 0.08), m=dark, segs=10, rings=6))
    p.append(box("Shelf", (W - 0.2, D - 0.2, 0.08), (0, 0, 0.3), bevel=0.02, m=dark))
    for k, x in enumerate((-1.6, -0.5, 0.6, 1.6)):
        p.append(cyl(f"Pot{k}", 0.2, 0.32, (x, 0.0, 0.5), segs=12, bevel=0.03, m=mat("GlassTerracotta", "#a8563a", rough=0.8), radius_top=0.26))
    # The case: iron frame and opaque glass panes, open at the top (the lid closes it).
    t = 0.06
    z0 = TABLE
    p += [box("PaneF", (W, 0.03, CASE_H), (0, -D / 2, z0 + CASE_H / 2), bevel=0.0, m=pane),
          box("PaneB", (W, 0.03, CASE_H), (0, D / 2, z0 + CASE_H / 2), bevel=0.0, m=pane),
          box("PaneL", (0.03, D, CASE_H), (-W / 2, 0, z0 + CASE_H / 2), bevel=0.0, m=pane),
          box("PaneR", (0.03, D, CASE_H), (W / 2, 0, z0 + CASE_H / 2), bevel=0.0, m=pane),
          box("Floor", (W, D, 0.06), (0, 0, z0 + 0.03), bevel=0.0, m=mat("GlassSoilDark", "#2a1d14", rough=0.95))]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(box(f"Post{sx}{sy}", (t * 1.6, t * 1.6, CASE_H), (sx * W / 2, sy * D / 2, z0 + CASE_H / 2), bevel=0.01, m=iron))
    for z in (z0 + 0.04, RIM - 0.03):
        p += [box(f"RailF{z:.1f}", (W, t, t), (0, -D / 2, z), bevel=0.01, m=iron), box(f"RailB{z:.1f}", (W, t, t), (0, D / 2, z), bevel=0.01, m=iron),
              box(f"RailL{z:.1f}", (t, D, t), (-W / 2, 0, z), bevel=0.01, m=iron), box(f"RailR{z:.1f}", (t, D, t), (W / 2, 0, z), bevel=0.01, m=iron)]
    for k in range(1, 4):
        x = -W / 2 + k * W / 4
        p += [box(f"MullF{k}", (0.04, 0.05, CASE_H), (x, -D / 2 - 0.01, z0 + CASE_H / 2), bevel=0.0, m=iron)]
    # Ferns inside the case (seen through the lid when open).
    for k in range(5):
        a = k * 1.3
        p.append(sphere(f"Fern{k}", 0.38, (-1.6 + k * 0.8, 0.5 * math.sin(a), z0 + 0.3), scale=(1, 1, 0.6), m=m_leaf(), segs=10, rings=6))
    # The arch behind: two iron posts, a scrolled arch, a lettered board, a lantern.
    arch_y = D / 2 + 0.3
    for sx in (-1, 1):
        p.append(cyl(f"ArchPost{sx}", 0.09, 4.6, (sx * (W / 2 + 0.3), arch_y, 2.3), segs=10, bevel=0.02, m=iron))
        p.append(sphere(f"ArchFinial{sx}", 0.14, (sx * (W / 2 + 0.3), arch_y, 4.7), m=brass, segs=10, rings=6))
    p.append(tube("ArchCurve", arc_points(W / 2 + 0.3, 0, 180, 24, centre=(0, arch_y, 4.4)), 0.07, m=iron, segs=8))
    for k in range(9):
        a = math.radians(10 + k * 20)
        r = W / 2 + 0.3
        p.append(torus(f"Scroll{k}", 0.16, 0.025, (math.cos(a) * r * 0.78, arch_y, 4.4 + math.sin(a) * r * 0.78), rot=(math.pi / 2, 0, 0), m=iron,
                       major_segs=14, minor_segs=4))
    p += [box("Board", (3.6, 0.1, 0.62), (0, arch_y, 4.2), bevel=0.04, m=mat("GlassBoard", "#173a34", rough=0.6)),
          box("BoardTrim", (3.75, 0.08, 0.75), (0, arch_y + 0.04, 4.2), bevel=0.03, m=brass),
          text("BoardText", "WARDIAN CASE", 0.34, 0.04, (0, arch_y - 0.08, 4.18), m=mat("GlassGilt", "#f1d48a", rough=0.3, metal=0.6)),
          cyl("LanternCap", 0.22, 0.2, (0, arch_y, 6.95), segs=8, bevel=0.02, m=iron, radius_top=0.05),
          box("LanternGlass", (0.3, 0.3, 0.42), (0, arch_y, 6.65), bevel=0.02, m=glow("GlassLanternGlow", "#ffd8a0", 3.0)),
          cyl("LanternStem", 0.03, 0.5, (0, arch_y, 6.2), segs=6, bevel=0.0, m=iron)]
    return p


def station_lid():
    iron, pane = m_iron(), m_pane()
    L = D + 0.06
    p = [box("LidPane", (W, L, 0.03), (0, -L / 2, 0.0), bevel=0.0, m=pane),
         box("LidFrameF", (W + 0.06, 0.07, 0.07), (0, -L, 0.0), bevel=0.01, m=iron),
         box("LidFrameB", (W + 0.06, 0.07, 0.07), (0, 0, 0.0), bevel=0.01, m=iron),
         box("LidFrameL", (0.07, L, 0.07), (-W / 2, -L / 2, 0.0), bevel=0.01, m=iron),
         box("LidFrameR", (0.07, L, 0.07), (W / 2, -L / 2, 0.0), bevel=0.01, m=iron),
         sphere("LidKnob", 0.07, (0, -L - 0.05, 0.03), m=m_brass(), segs=8, rings=5)]
    for k in range(1, 4):
        p.append(box(f"LidBar{k}", (0.04, L, 0.05), (-W / 2 + k * W / 4, -L / 2, 0.01), bevel=0.0, m=iron))
    ob = merge("Shutter", p, pivot=(0, 0, 0))
    ob.location = (0, D / 2, RIM)
    return ob


def station_open():
    cell = glow("GlassCellGlow", "#8ff0c8", 2.6)
    z = TABLE + 0.08
    p = [box("AmmoTin", (0.9, 0.6, 0.5), (-1.5, -0.4, z + 0.25), bevel=0.05, m=mat("GlassAmmo", "#4a5a3a", rough=0.5)),
         box("AmmoBand", (0.92, 0.62, 0.1), (-1.5, -0.4, z + 0.32), bevel=0.02, m=m_brass()),
         cyl("Can", 0.2, 0.45, (1.3, -0.3, z + 0.23), segs=12, bevel=0.03, m=mat("GlassZinc", "#8a9a98", rough=0.4, metal=0.6)),
         tube("Spout", [(1.45, -0.3, z + 0.2), (1.8, -0.3, z + 0.5)], 0.03, m=mat("GlassZinc"), segs=6)]
    for k in range(4):
        p.append(cyl(f"Cell{k}", 0.11, 0.5, (-0.5 + k * 0.3, 0.35, z + 0.25), segs=10, bevel=0.03, m=cell))
    p += [cyl("PlaqueStick", 0.03, 1.4, (0, 0.6, z + 0.7), segs=6, bevel=0.0, m=m_iron()),
          box("Plaque", (1.3, 0.06, 0.45), (0, 0.58, z + 1.45), bevel=0.04, m=mat("GlassBoard", "#173a34")),
          text("PlaqueText", "OPEN", 0.32, 0.03, (0, 0.53, z + 1.44), m=glow("GlassOpenGlow", "#a8ffd8", 3.0))]
    return merge("OpenDressing", p)


def station_closed():
    p = [tube("Tie", [(-0.1, -D / 2 - 0.03, RIM - 0.05), (0, -D / 2 - 0.05, RIM - 0.25), (0.1, -D / 2 - 0.03, RIM - 0.05)], 0.015,
              m=mat("GlassTwine", "#c8b48a"), segs=4),
         box("Label", (1.1, 0.04, 0.36), (0, -D / 2 - 0.06, RIM - 0.45), bevel=0.02, m=mat("GlassLabel", "#eae0c4")),
         text("LabelText", "CLOSED", 0.2, 0.02, (0, -D / 2 - 0.09, RIM - 0.46), m=mat("GlassInk", "#5a1a2a"))]
    return merge("ClosedSign", p)


def build_station():
    reset_scene()
    save("glass_station", [merge("Station", station_body()), station_lid(), station_open(), station_closed()])


# ---------------------------------------------------------------------------
# Portal
# ---------------------------------------------------------------------------

def build_portal():
    reset_scene()
    iron, brass = m_iron(), m_brass()
    leaf, flower = m_leaf(), glow("GlassMoonflower", "#e8f4ff", 1.6)
    p = []
    for s in (-1, 1):
        x = s * (wp.OPEN_W + 0.3)
        p += [box(f"Jamb{s}", (0.5, 0.5, wp.OPEN_SPRING + 0.2), (x, 0, (wp.OPEN_SPRING + 0.2) / 2), bevel=0.04, m=iron),
              box(f"Plinth{s}", (0.8, 0.8, 0.4), (x, 0, 0.2), bevel=0.05, m=mat("GlassStone", "#8a877c", rough=0.8)),
              sphere(f"Finial{s}", 0.2, (x, 0, wp.OPEN_SPRING + 2.3), m=brass, segs=10, rings=6),
              cyl(f"Spire{s}", 0.08, 2.0, (x, 0, wp.OPEN_SPRING + 1.2), segs=8, bevel=0.0, m=iron)]
    for k in range(2):
        hw = wp.OPEN_W + 0.15 + k * 0.32
        p.append(tube(f"Arc{k}", wp.arc_only(hw, wp.OPEN_RISE + 0.15 + k * 0.32, steps=28), 0.1 - k * 0.03, m=iron, segs=8))
    # Vines up both jambs and over the arch, with moonflowers.
    for s in (-1, 1):
        pts = []
        for i in range(14):
            t = i / 13
            z = 0.2 + t * (wp.OPEN_SPRING + 1.2)
            pts.append((s * (wp.OPEN_W + 0.3) + 0.3 * math.sin(t * 9.0), -0.3, z))
        p.append(tube(f"Vine{s}", pts, 0.05, m=mat("GlassVine", "#3a5a2a", rough=0.8), segs=6))
        for i in range(6):
            t = (i + 0.5) / 6
            z = 0.4 + t * (wp.OPEN_SPRING + 1.0)
            p.append(sphere(f"Leaf{s}{i}", 0.2, (s * (wp.OPEN_W + 0.3) + 0.3 * math.sin(t * 9.0 + 0.4), -0.38, z), scale=(1, 0.3, 0.6), m=leaf,
                            segs=8, rings=5))
            if i % 2 == 0:
                p.append(sphere(f"Bloom{s}{i}", 0.13, (s * (wp.OPEN_W + 0.3) + 0.3 * math.sin(t * 9.0 + 0.9), -0.45, z + 0.12), m=flower, segs=8, rings=5))
    top = wp.OPEN_SPRING + wp.OPEN_RISE + 0.6
    p += [box("Board", (1.5, 0.12, 0.5), (0, -0.2, top + 0.2), bevel=0.04, m=mat("GlassBoard", "#173a34")),
          box("BoardTrim", (1.62, 0.1, 0.6), (0, -0.16, top + 0.2), bevel=0.03, m=brass),
          text("BoardText", "EXIT", 0.32, 0.03, (0, -0.28, top + 0.18), m=glow("GlassExitText", "#a8ffd8", 2.6))]
    p.append(wp.backing("Back", m_iron_dark()))
    save("glass_portal_arch", [merge("PortalArch", p)])


# ---------------------------------------------------------------------------
# Flytrap
# ---------------------------------------------------------------------------

HINGE = (0.0, 0.32, 1.75)


def jaw(name, up):
    """One lobe of the trap: a shallow shell from the hinge forward (-Y), teeth along its rim."""
    s = 1 if up else -1
    green, red = mat("GlassTrapGreen", "#5e9a3a", rough=0.6), mat("GlassTrapRed", "#b8324a", rough=0.5)
    inner = glow("GlassTrapMaw", "#ff5a8a", 1.2)
    hx, hy, hz = HINGE
    p = [sphere(name + "Shell", 0.52, (hx, hy - 0.5, hz + s * 0.12), scale=(0.95, 1.05, 0.32), m=green, segs=16, rings=10),
         sphere(name + "Inner", 0.46, (hx, hy - 0.5, hz + s * 0.06), scale=(0.9, 0.98, 0.12), m=inner, segs=16, rings=8),
         torus(name + "Lip", 0.5, 0.04, (hx, hy - 0.5, hz + s * 0.02), m=red, major_segs=24, minor_segs=5)]
    for k in range(13):
        a = math.radians(-160 + k * 25)
        x, y = math.cos(a) * 0.5, math.sin(a) * 0.52
        if y > 0.25:
            continue
        p.append(cyl(f"{name}Tooth{k}", 0.035, 0.28, (hx + x, hy - 0.5 + y, hz + s * 0.12), rot=(0, 0, 0), segs=5, bevel=0.0,
                     m=mat("GlassTooth", "#e8e4b8", rough=0.4), radius_top=0.002))
    ob = merge(name, p, pivot=HINGE)
    return ob


def build_flytrap():
    reset_scene()
    terracotta = mat("GlassTerracotta", "#a8563a", rough=0.8)
    pot = lathe("PotBody", [(0.55, 0.0), (0.62, 0.1), (0.7, 0.75), (0.78, 0.82), (0.78, 0.95), (0.66, 0.95)], [terracotta], segs=20)
    p = [pot, cyl("Soil", 0.66, 0.05, (0, 0, 0.9), segs=20, bevel=0.0, m=mat("GlassSoilDark", "#2a1d14", rough=0.95)),
         tube("Stem", [(0, 0.05, 0.9), (0.05, 0.15, 1.25), (0, 0.3, 1.6), (0, 0.34, 1.72)], 0.09, m=mat("GlassVine", "#3a5a2a", rough=0.8), segs=8)]
    for k in range(6):
        a = k * math.tau / 6
        p.append(sphere(f"Leaf{k}", 0.35, (math.cos(a) * 0.55, math.sin(a) * 0.55, 1.0), scale=(1.0, 0.35, 0.1), rot=(0, -0.4, a), m=m_leaf(),
                        segs=10, rings=5))
    save("glass_flytrap", [merge("Pot", p), jaw("JawTop", True), jaw("JawBottom", False)])


# ---------------------------------------------------------------------------
# Small props
# ---------------------------------------------------------------------------

def build_lily_pad():
    reset_scene()
    pad = lathe("Pad", [(0.0, 0.0), (1.0, 0.0), (1.05, 0.08), (1.02, 0.13)], [mat("GlassPad", "#3f7a3e", rough=0.55)], segs=32, cap_top=False)
    rib = mat("GlassPadRib", "#5a9a48", rough=0.6)
    p = [pad]
    for k in range(10):
        a = k * math.tau / 10
        p.append(box(f"Rib{k}", (0.9, 0.03, 0.02), (math.cos(a) * 0.46, math.sin(a) * 0.46, 0.012), rot=(0, 0, a), bevel=0.0, m=rib))
    save("glass_lily_pad", [merge("LilyPad", p)])


def build_pitcher():
    reset_scene()
    green, red = mat("GlassPitcher", "#7aa040", rough=0.6), mat("GlassPitcherLip", "#9a2a3a", rough=0.5)
    p = []
    for k, (x, y, h) in enumerate(((0, 0, 0.8), (0.3, 0.15, 0.6), (-0.25, 0.2, 0.7), (0.1, -0.3, 0.55), (-0.3, -0.2, 0.5))):
        p.append(lathe(f"Tube{k}", [(0.05, 0.0), (0.12, h * 0.3), (0.13, h * 0.8), (0.16, h)], [green], segs=10, cap_top=False))
        p[-1].location = (x, y, 0)
        p.append(torus(f"Lip{k}", 0.16, 0.025, (x, y, h), m=red, major_segs=12, minor_segs=4))
    save("glass_pitcher", [merge("Pitcher", p)])


def build_urn():
    reset_scene()
    stone = mat("GlassStone", "#8a877c", rough=0.8)
    urn = lathe("Urn", [(0.55, 0.0), (0.55, 0.15), (0.25, 0.25), (0.22, 0.5), (0.5, 0.65), (0.72, 1.0), (0.78, 1.2), (0.7, 1.3), (0.0, 1.25)], [stone], segs=24)
    save("glass_urn", [merge("Urn", [urn])])


def build_bench():
    reset_scene()
    iron, wood = m_iron_dark(), mat("GlassWood", "#6b4a30", rough=0.7)
    p = []
    for s in (-1, 1):
        x = s * 1.1
        p += [tube(f"Side{s}", [(x, 0.35, 0.0), (x, 0.2, 0.45), (x, -0.3, 0.45), (x, -0.4, 0.0)], 0.04, m=iron, segs=6),
              tube(f"Back{s}", [(x, 0.25, 0.45), (x, 0.4, 0.95)], 0.04, m=iron, segs=6)]
    for k in range(5):
        p.append(box(f"Seat{k}", (2.4, 0.1, 0.04), (0, -0.25 + k * 0.12, 0.47), bevel=0.01, m=wood))
    for k in range(3):
        p.append(box(f"BackSlat{k}", (2.4, 0.04, 0.1), (0, 0.29 + k * 0.035, 0.6 + k * 0.14), rot=(-0.3, 0, 0), bevel=0.01, m=wood))
    save("glass_bench", [merge("Bench", p)])


def build_lamp():
    reset_scene()
    iron, brass = m_iron_dark(), m_brass()
    p = [cyl("Base", 0.22, 0.4, (0, 0, 0.2), segs=8, bevel=0.03, m=iron, radius_top=0.15),
         cyl("Post", 0.07, 2.8, (0, 0, 1.8), segs=8, bevel=0.0, m=iron),
         torus("Collar", 0.1, 0.03, (0, 0, 3.1), m=brass, major_segs=10, minor_segs=4),
         box("Lantern", (0.34, 0.34, 0.45), (0, 0, 3.38), bevel=0.02, m=glow("GlassGasGlow", "#ffcf8a", 3.0)),
         cyl("Cap", 0.3, 0.22, (0, 0, 3.72), segs=4, bevel=0.01, m=iron, radius_top=0.04, rot=(0, 0, math.pi / 4)),
         sphere("Finial", 0.06, (0, 0, 3.88), m=brass, segs=8, rings=5)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(box(f"Frame{sx}{sy}", (0.03, 0.03, 0.47), (sx * 0.17, sy * 0.17, 3.38), bevel=0.0, m=iron))
    save("glass_lamp", [merge("Lamp", p)])


def build_exit_lily():
    reset_scene()
    p = [cyl("Stake", 0.03, 0.8, (0, 0, 0.4), segs=6, bevel=0.0, m=m_iron_dark())]
    petal = glow("ToyExitGlow", "#a8ffd8", 1.0)
    for k in range(6):
        a = k * math.tau / 6
        p.append(sphere(f"Petal{k}", 0.13, (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.88), scale=(1.0, 0.45, 0.35), rot=(0.5, 0, a + math.pi / 2), m=petal,
                        segs=8, rings=5))
    p.append(sphere("Heart", 0.06, (0, 0, 0.9), m=m_brass(), segs=8, rings=5))
    save("glass_exit_lily", [merge("ExitLily", p)])


BUILDERS = {"station": build_station, "portal": build_portal, "flytrap": build_flytrap, "lily_pad": build_lily_pad, "pitcher": build_pitcher,
            "urn": build_urn, "bench": build_bench, "lamp": build_lamp, "exit_lily": build_exit_lily}

if __name__ == "__main__":
    for name in sys.argv[1:] or list(BUILDERS):
        BUILDERS[name]()
