"""First-person model of the String Theory (string_theory), the melee-slot
festoon whip: the ringmaster's whip made from a string of fairground lights.
A stage-plug handle (red body, chrome bands, a ribbed cable gland, a little
brass knife switch and a braided wrist loop) and CORD_LEN metres of black
festoon cable carrying BULBS glass bulbs in fairground order (warm white,
red, yellow, green, blue; large by the handle, smaller towards the tip),
ending in a gold tinsel cracker. At rest the cable hangs in coils from the
chrome ring on the handle's far side.

Melee contract (melee_kit.py): origin at the centre of the fist on the
handle, the handle along +Y. The model is laid out as it hangs on a wall hook
(handle level, the coils hanging down -Z), so the Arsenal, Locker and
thumbnails show the handle side-on over its coil of lights. The viewmodel
(scripts/weapons/views/string_theory_view.gd) poses the cable, the bulbs and
the cracker itself every frame from a simulated rope, so each is its own node
(none a child of another):

  Handle        the plug handle, gland, coil ring, wrist loop (static)
  Switch        the knife switch's blade and knob, pivot at its hinge
  Cord00..NN    CORD_SEGS pieces of cable, pivot at each piece's start, the
                piece running along +Y (SEG long; the view stretches it)
  Bulb0..13     a lamp holder and its unlit glass, pivot on the cable, the
                cable along +Y through it and the lamp hanging down -Z
  Bulb<i>Lit    the lit glass (emissive, a little larger), child of Bulb<i>:
                the view shows and hides it (and dims its own copy of the
                material) for the chaser
  Cracker       the tinsel tuft, pivot at the cable's end, along +Y
  ArmR          the fist round the grip (hand_kit grip_hand, ElbowR, GripMain)

Empties: CordAnchor (where the cable leaves the gland), CoilHook (the ring
the coils hang in), BladeTip, Muzzle and SwingPoint (on the Cracker: its far
end, and its root), CharmPoint (a lug by the pommel, left side).

The lamp colours are their own materials (FestoonLit0..4, FestoonDim0..4), so
a weapon finish recolours the handle and leaves the lights alone.

    python art/blender/build_weapons_string_theory.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from melee_kit import *  # noqa: F401,F403
from weapon_kit import _aim, _finish_part  # noqa: E402

STICK_R = 0.02
## The hand at a human size against the handle (hand_kit grip_hand scale).
HAND_SCALE = 0.8
## A firm grip: the fingers press this share of their radius into the handle.
GRIP_SQUEEZE = 0.3
## The thumb's lie before it wraps (hand space): across the near side of the
## handle, leaning towards the head, as on a club.
THUMB_LIE = (1.0, -0.8, -0.4)
## The thumb at a human length.
THUMB_LEN_SCALE = 0.78
HANDLE_Y0 = -0.085
WRAP_Y0 = -0.08
WRAP_Y1 = 0.07
## The plug body above the grip, and the gland the cable leaves by.
PLUG_Y0 = 0.086
PLUG_Y1 = 0.176
PLUG_R = 0.0275
GLAND_Y1 = 0.236
## Where the cable leaves the gland, and the ring the coils hang in.
ANCHOR = (0.0, GLAND_Y1, 0.0)
HOOK = (-0.05, 0.196, -0.062)
## The cable (StringTheoryView and StringTheoryRope use the same numbers).
CORD_LEN = 3.2
CORD_SEGS = 64
SEG = CORD_LEN / CORD_SEGS
CORD_R = (0.0048, 0.0032)
## The lamps: how many, where the first and the last sit along the cable, and
## their glass radius from the handle end to the tip.
BULBS = 14
BULB_FROM = 0.42
BULB_TO = 3.1
BULB_R = (0.021, 0.0145)
## The lit glass against the unlit one.
LIT_SCALE = 1.07
## Fairground order from the tip back to the handle (the tip lamp is warm white).
COLOURS = [
    ("#fff1c4", "#8f8468"),   # warm white
    ("#ff3b38", "#7a2422"),   # red
    ("#ffcf2e", "#80661c"),   # yellow
    ("#3fe36a", "#1f6b34"),   # green
    ("#3f8cff", "#213f7d"),   # blue
]
## The rest coil: the cable from the gland to the ring, the coils'
## circumferences, their fan about the hang line (degrees), and the tail.
LEAD = 0.12
LOOPS = (0.98, 0.92, 0.86)
LOOP_FAN = (-26.0, 0.0, 26.0)
## A coil's width against its height, and how sharply it pinches at the ring.
LOOP_RATIO = 0.6
LOOP_PINCH = 0.5
CRACKER_LEN = 0.13


def palette():
    """The shared weapon materials in the whip's colours (weapon_mats reuses them)."""
    mat("Shell", "#d3262f", rough=0.34)
    mat("Trim", "#f6e7c1", rough=0.4)
    mat("GunDark", "#17151d", rough=0.6, metal=0.05)
    mat("GunSteel", "#dfe3ea", rough=0.16, metal=0.9)
    mat("GunPink", "#f0b23c", rough=0.3, metal=0.75)


def loop_table(circumference, steps=240):
    """A hanging coil as (arc length, across, down) samples: a teardrop pinched
    at the ring, scaled so its outline is `circumference` long."""
    xs, ys = [], []
    for i in range(steps + 1):
        th = math.tau * i / steps
        xs.append(0.5 * LOOP_RATIO * math.sin(th) * math.sin(th / 2.0) ** LOOP_PINCH)
        ys.append((1.0 - math.cos(th)) / 2.0)
    s = [0.0]
    for i in range(steps):
        s.append(s[-1] + math.hypot(xs[i + 1] - xs[i], ys[i + 1] - ys[i]))
    k = circumference / s[-1]
    return [v * k for v in s], [v * k for v in xs], [v * k for v in ys]


def _interp(s, table, values):
    for i in range(1, len(table)):
        if s <= table[i]:
            u = (s - table[i - 1]) / max(1e-9, table[i] - table[i - 1])
            return values[i - 1] + (values[i] - values[i - 1]) * u
    return values[-1]


class Coil:
    """The cable at rest: P(s) for s metres from the gland."""

    def __init__(self, anchor, hook, down, across):
        self.anchor, self.hook = Vector(anchor), Vector(hook)
        self.down, self.across = Vector(down).normalized(), Vector(across).normalized()
        self.tables = [loop_table(c) for c in LOOPS]

    def point(self, s):
        if s <= LEAD:
            t = s / LEAD
            mid = (self.anchor + self.hook) * 0.5 + Vector((-0.012, 0.03, -0.012))
            return self.anchor * (1 - t) ** 2 + mid * (2 * t * (1 - t)) + self.hook * (t * t)
        s -= LEAD
        for k, c in enumerate(LOOPS):
            if s <= c:
                table, xs, ys = self.tables[k]
                a = math.radians(LOOP_FAN[k])
                side = self.across * math.cos(a) + self.down.cross(self.across) * math.sin(a)
                return self.hook + self.down * _interp(s, table, ys) + side * _interp(s, table, xs)
            s -= c
        return self.hook + self.down * s + self.across * (0.014 * math.sin(s * 11.0))

    def tangent(self, s, h=0.004):
        d = self.point(min(CORD_LEN, s + h)) - self.point(max(0.0, s - h))
        return d.normalized() if d.length > 1e-9 else Vector((0, 1, 0))


def _node_matrix(origin, along, hang):
    """A node at `origin` whose +Y runs along `along` and whose -Z is as near `hang` as it can be."""
    y = Vector(along).normalized()
    z = -Vector(hang)
    z = z - y * z.dot(y)
    if z.length < 1e-5:
        z = y.orthogonal()
    z.normalize()
    x = y.cross(z)
    o = Vector(origin)
    return Matrix(((x.x, y.x, z.x, o.x), (x.y, y.y, z.y, o.y), (x.z, y.z, z.z, o.z), (0, 0, 0, 1)))


def _placed(parts, world):
    """Moves parts built about the origin to `world` (matrix_basis: a new part's matrix_world is not yet evaluated)."""
    for ob in parts:
        ob.matrix_world = world @ ob.matrix_basis
    return parts


def cord_piece(name, radius, M):
    """One piece of cable from the origin along +Y, with a ball at its start (the joint)."""
    return [
        ycyl(name, radius, SEG * 1.04, SEG * 0.5, m=M["dark"], segs=7, bevel=0.0),
        sphere(name + "Joint", radius * 1.02, (0, 0, 0), m=M["dark"], segs=7, rings=5),
    ]


def lamp(prefix, radius, m_dim, m_lit, M):
    """A festoon lamp on the cable (the cable along +Y through the origin, the
    lamp hanging down -Z): a rubber saddle, a holder with a chrome collar, the
    unlit glass, and (returned apart) the lit glass."""
    drop = 0.021
    centre = (0, 0, -drop - radius * 0.86)
    holder = [
        obox(prefix + "Saddle", (0.014, 0.022, 0.013), (0, 0, 0), (1, 0, 0), (0, 1, 0), bevel=0.004, m=M["dark"]),
        cyl(prefix + "Holder", 0.0092, drop, (0, 0, -drop * 0.5 - 0.002), segs=12, bevel=0.002, m=M["dark"]),
        torus(prefix + "Collar", 0.0096, 0.0022, (0, 0, -drop), m=M["steel"], major_segs=14, minor_segs=5),
        sphere(prefix + "Glass", radius, centre, scale=(1, 1, 1.12), m=m_dim, segs=14, rings=9),
    ]
    lit = [sphere(prefix + "LitGlass", radius * LIT_SCALE, centre, scale=(1, 1, 1.12), m=m_lit, segs=16, rings=10)]
    return holder, lit


def cracker(M, m_tinsel, m_tinsel_b):
    """The tinsel cracker from the origin along +Y: a chrome ferrule and a tuft
    of thin gold and silver strips fanning out."""
    parts = [
        ycyl("Ferrule", 0.0052, 0.022, 0.011, m=M["steel"], segs=10, bevel=0.0015),
        ring("FerruleBand", 0.0056, 0.0014, 0.02, m=M["pink"], segs=10),
    ]
    n = 11
    for i in range(n):
        a = math.tau * i / n + 0.3
        lean = math.radians(7.0 + 9.0 * ((i * 7) % 5) / 4.0)
        d = Vector((math.cos(a) * math.sin(lean), math.cos(lean), math.sin(a) * math.sin(lean)))
        length = CRACKER_LEN * (0.72 + 0.28 * ((i * 3) % 4) / 3.0) - 0.02
        w = 0.0042
        pts = [(-w, 0.0), (w, 0.0), (w * 0.25, length), (-w * 0.25, length)]
        bm = bmesh.new()
        t = 0.0007
        top = [bm.verts.new((x, y, t)) for x, y in pts]
        bot = [bm.verts.new((x, y, -t)) for x, y in pts]
        bm.faces.new(top)
        bm.faces.new(list(reversed(bot)))
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((top[k], top[j], bot[j], bot[k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        strip = _finish_part(f"Tinsel{i}", bm, m_tinsel if i % 3 else m_tinsel_b)
        for p in strip.data.polygons:
            p.use_smooth = False
        # The strip's own +Y along d, its flat turned about d so the tuft catches the light all round.
        strip.matrix_world = _node_matrix((0, 0.02, 0), d, Vector((math.cos(a + 1.1), 0, math.sin(a + 1.1))))
        parts.append(strip)
    return parts


def knife_switch(M, m_base):
    """The knife switch on the handle's near side (+Z): a cream base, two
    brass clips and (returned apart, pivot at the hinge) the copper blade with
    its knob. Returns (static parts, blade parts, hinge point)."""
    z = PLUG_R + 0.0015
    y0, y1 = 0.104, 0.158
    hinge = (0.0, y0, z + 0.0085)
    static = [
        box("SwitchBase", (0.021, 0.068, 0.005), (0, (y0 + y1) / 2, z), bevel=0.002, m=m_base),
    ]
    for i, y in enumerate((y0, y1)):
        for sx in (-1, 1):
            static.append(box(f"Clip{i}{sx}", (0.0022, 0.009, 0.011), (sx * 0.0042, y, z + 0.007), bevel=0.0008, m=M["pink"]))
        static.append(cyl(f"Post{i}", 0.0034, 0.004, (0.0, y - 0.011 if i == 0 else y + 0.011, z + 0.004), segs=10, bevel=0.001, m=M["steel"]))
    blade = [
        box("Blade", (0.0036, y1 - y0 + 0.012, 0.0062), (0, (y0 + y1) / 2 + 0.004, z + 0.0085), bevel=0.001, m=M["pink"]),
        xcyl("HingePin", 0.0024, 0.013, hinge, m=M["steel"], segs=8, bevel=0.0006),
        cyl("KnobStem", 0.0026, 0.012, (0, y1 + 0.006, z + 0.0155), segs=8, bevel=0.0008, m=M["steel"]),
        sphere("Knob", 0.0078, (0, y1 + 0.006, z + 0.026), scale=(1, 1, 0.9), m=M["shell"], segs=14, rings=8),
    ]
    return static, blade, hinge


def wrist_loop(M, m_a, m_b):
    """The braided wrist loop: two cords twisted round one another in a long
    loop hanging off the pommel's eye, down and back (clear of the forearm)."""
    root = Vector((0, HANDLE_Y0 - 0.036, -0.004))
    down = Vector((0.0, -0.86, -0.5)).normalized()
    side = Vector((1.0, 0.0, 0.0))
    length, width = 0.118, 0.04
    centre = []
    steps = 56
    for i in range(steps + 1):
        th = math.tau * i / steps
        across = 0.5 * width * math.sin(th) * math.sin(th / 2.0) ** 0.6
        along = length * (1.0 - math.cos(th)) / 2.0
        centre.append(root + down * along + side * across)
    parts = []
    for strand, m in ((0, m_a), (1, m_b)):
        pts = []
        for i, c in enumerate(centre):
            t = (centre[min(i + 1, steps)] - centre[max(i - 1, 0)]).normalized()
            n = t.orthogonal().normalized()
            b = t.cross(n)
            a = math.tau * 9.0 * i / steps + math.pi * strand
            pts.append(c + (n * math.cos(a) + b * math.sin(a)) * 0.0019)
        parts.append(tube(f"Braid{strand}", pts, 0.0021, m=m, segs=6))
    parts.append(sphere("BraidKnot", 0.0052, root + down * length, m=M["pink"], segs=10, rings=6))
    return parts


def handle_parts(M, cream):
    """The stage-plug handle along +Y round the origin (the fist)."""
    parts = [
        ycyl("Core", STICK_R - 0.0008, PLUG_Y0 - HANDLE_Y0, (HANDLE_Y0 + PLUG_Y0) / 2, m=M["dark"], segs=20, bevel=0.002),
        ycyl("Wrap", STICK_R + 0.0028, WRAP_Y1 - WRAP_Y0, (WRAP_Y0 + WRAP_Y1) / 2, m=M["shell"], segs=22, bevel=0.002),
        ring("WrapEnd0", STICK_R + 0.0034, 0.0036, WRAP_Y1, m=M["steel"], segs=22),
        ring("WrapEnd1", STICK_R + 0.0034, 0.0036, WRAP_Y0, m=M["steel"], segs=22),
    ]
    for k in range(9):
        parts.append(ring(f"WrapRib{k}", STICK_R + 0.0031, 0.0012, WRAP_Y0 + 0.012 + k * 0.0155, m=M["dark"], segs=20))
    # Pommel: a chrome cap, a brass button and the eye the wrist loop hangs in.
    parts += [
        ycyl("PommelCollar", STICK_R + 0.0045, 0.012, HANDLE_Y0 - 0.002, m=M["steel"], segs=22, bevel=0.003),
        sphere("PommelCap", 0.0255, (0, HANDLE_Y0 - 0.012, 0), scale=(1, 0.62, 1), m=M["steel"], segs=20, rings=10),
        ycyl("PommelButton", 0.011, 0.008, HANDLE_Y0 - 0.029, m=M["pink"], segs=14, bevel=0.002),
    ]
    parts.append(torus("PommelEye", 0.0072, 0.0022, (0, HANDLE_Y0 - 0.036, -0.004), rot=rad(0, 90, 0), m=M["steel"], major_segs=14, minor_segs=6))
    # The plug body: a red barrel between two chrome bands, cream label plates on its flanks.
    parts += [
        ycyl("BandLow", PLUG_R - 0.001, 0.012, PLUG_Y0 - 0.006, m=M["steel"], segs=24, bevel=0.003),
        ycyl("PlugFoot", PLUG_R - 0.004, 0.012, PLUG_Y0 + 0.006, m=M["shell"], segs=24, bevel=0.002, radius_top=PLUG_R),
        ycyl("PlugBody", PLUG_R, PLUG_Y1 - PLUG_Y0 - 0.024, (PLUG_Y0 + PLUG_Y1) / 2, m=M["shell"], segs=24, bevel=0.002),
        ycyl("PlugShoulder", PLUG_R, 0.012, PLUG_Y1 - 0.006, m=M["shell"], segs=24, bevel=0.002, radius_top=PLUG_R - 0.004),
        ycyl("BandHigh", PLUG_R - 0.0015, 0.011, PLUG_Y1 + 0.0055, m=M["steel"], segs=24, bevel=0.003),
    ]
    for k in range(3):
        parts.append(ring(f"PlugRib{k}", PLUG_R + 0.0004, 0.0013, PLUG_Y0 + 0.02 + k * 0.025, m=M["dark"], segs=24))
    for sx in (-1, 1):
        parts.append(box(f"Label{sx}", (0.004, 0.05, 0.022), (sx * (PLUG_R - 0.0006), (PLUG_Y0 + PLUG_Y1) / 2, 0.004), bevel=0.0015, m=cream))
        parts.append(star(f"LabelStar{sx}", 0.0075, 0.003, loc=(sx * (PLUG_R + 0.0012), (PLUG_Y0 + PLUG_Y1) / 2, 0.004), rot=rad(0, 90, 0),
                          m=M["pink"], inner=0.0032))
    for k in range(4):
        parts.append(sphere(f"BandRivet{k}", 0.0026, (math.cos(math.tau * (k + 0.5) / 4) * (PLUG_R - 0.0012), PLUG_Y1 + 0.0055,
                                                       math.sin(math.tau * (k + 0.5) / 4) * (PLUG_R - 0.0012)), m=M["pink"], segs=8, rings=5))
    # The cable gland: ribbed rubber tapering to the cable.
    g0 = PLUG_Y1 + 0.011
    parts.append(ycyl("Gland", 0.0185, GLAND_Y1 - g0, (g0 + GLAND_Y1) / 2, m=M["dark"], segs=18, bevel=0.002, radius_top=0.0075))
    for k in range(5):
        t = (k + 0.5) / 5.0
        parts.append(ring(f"GlandRib{k}", 0.0185 + (0.0075 - 0.0185) * t + 0.0012, 0.0017, g0 + (GLAND_Y1 - g0) * t, m=M["dark"], segs=18))
    parts.append(ring("GlandLip", 0.0066, 0.002, GLAND_Y1, m=M["steel"], segs=14))
    # The coil hook: a chrome arm off the top band, out to the far left, ending in the open
    # hook the coils hang in (open towards the tip, so a swing flicks them off).
    hook = Vector(HOOK)
    foot = Vector((-0.017, PLUG_Y1 + 0.004, -0.02))
    parts.append(tube("HookArm", [foot, foot.lerp(hook, 0.45) + Vector((0, 0.012, 0)), hook + Vector((0.004, 0.012, 0.006))], 0.0036, m=M["steel"], segs=8))
    parts.append(sphere("HookFoot", 0.0062, foot, m=M["steel"], segs=10, rings=6))
    parts.append(_aim(torus("HookRing", 0.0125, 0.003, m=M["steel"], major_segs=18, minor_segs=7, arc=math.tau * 0.74, start=math.tau * 0.38),
                      hook + Vector((0, 0, 0.0125)), (0.75, 0.3, 0.55), (0.0, 0.0, 1.0)))
    parts.append(sphere("HookTip", 0.0046, hook + Vector((0.0, 0.0125, 0.0125)), m=M["pink"], segs=8, rings=6))
    return parts


def build_string_theory():
    reset_scene()
    palette()
    M = weapon_mats("#ffd257", emit=2.2)
    cream = M["trim"]
    braid_b = mat("Braid", "#b7262c", rough=0.7)
    tinsel = mat("Tinsel", "#ffcf4a", rough=0.24, metal=0.85, emit=0.5)
    tinsel_b = mat("TinselSilver", "#eef2ff", rough=0.2, metal=0.9, emit=0.35)
    # Lit at a strength that keeps each colour on a pedestal (no glow, no tone
    # mapping); the view (string_theory_view.gd EMIT) drives it brighter in play.
    lit = [mat(f"FestoonLit{i}", c[0], rough=0.25, emit=1.2) for i, c in enumerate(COLOURS)]
    dim = [mat(f"FestoonDim{i}", c[1], rough=0.16, metal=0.15) for i, c in enumerate(COLOURS)]

    handle = handle_parts(M, cream)
    switch_static, blade, hinge = knife_switch(M, cream)
    handle += switch_static
    handle += wrist_loop(M, cream, braid_b)
    lug, charm_point = melee_lug(-STICK_R - 0.004, HANDLE_Y0 + 0.004, 0.0, M)
    handle += lug
    groups = {"Handle": (handle, (0, 0, 0), None), "Switch": (blade, hinge, "Handle")}

    # The cable at rest: from the gland into the ring, three coils hanging down, and the tail.
    coil = Coil(ANCHOR, HOOK, (0, 0, -1), (0, 1, 0))
    for i in range(CORD_SEGS):
        s = i * SEG
        a, b = coil.point(s), coil.point(s + SEG)
        r = CORD_R[0] + (CORD_R[1] - CORD_R[0]) * (i / (CORD_SEGS - 1))
        world = _node_matrix(a, b - a, (0, 0, -1) if abs((b - a).normalized().z) < 0.95 else (1, 0, 0))
        groups[f"Cord{i:02d}"] = (_placed(cord_piece(f"CordMesh{i:02d}", r, M), world), world, None)

    # The lamps, hanging outwards round each coil (straight down on the tail).
    for i in range(BULBS):
        s = BULB_FROM + (BULB_TO - BULB_FROM) * i / (BULBS - 1)
        at, along = coil.point(s), coil.tangent(s)
        out = at - (Vector(HOOK) + Vector((0, 0, -0.17)))
        hang = out.normalized() * 0.7 + Vector((0, 0, -1))
        world = _node_matrix(at, along, hang)
        colour = (BULBS - 1 - i) % len(COLOURS)
        radius = BULB_R[0] + (BULB_R[1] - BULB_R[0]) * i / (BULBS - 1)
        holder, glass = lamp(f"Lamp{i}", radius, dim[colour], lit[colour], M)
        groups[f"Bulb{i}"] = (_placed(holder, world), world, None)
        groups[f"Bulb{i}Lit"] = (_placed(glass, world), world, f"Bulb{i}")

    end, end_dir = coil.point(CORD_LEN), coil.tangent(CORD_LEN)
    tip_world = _node_matrix(end, end_dir, (1, 0, 0))
    groups["Cracker"] = (_placed(cracker(M, tinsel, tinsel_b), tip_world), tip_world, None)

    # The articulated hand closed round the grip wrap (hand_kit.py), at a human size,
    # exactly as the Jinglestar and the Swirl Smasher: the hold (string_theory.tres:
    # 0.34, -0.27, -0.62 at 62, 14, -18 degrees) with the right elbow at 0.68, -0.42,
    # -0.08 in view space puts the forearm back towards the camera, down and to the
    # right (130 degrees to the handle). The thumb wraps the near side, the
    # fingertips the far side.
    grip = [cylinder_sdf((0, 0, 0), (0, 1, 0), STICK_R + 0.0028 + 0.0012)]
    hand = grip_hand("R", (0, 0, 0), (0, 1, 0), (0.070, -0.636, 0.768), M, grip, scale=HAND_SCALE, squeeze=GRIP_SQUEEZE,
                     thumb_wrap=True, thumb_dir=THUMB_LIE, thumb_len=THUMB_LEN_SCALE)
    far = tip_world @ Vector((0, CRACKER_LEN, 0))
    empties = {
        "Muzzle": (far, "Cracker"),
        "BladeTip": (far, "Cracker"),
        "SwingPoint": (end, "Cracker"),
        "CordAnchor": (ANCHOR, "Handle"),
        "CoilHook": (HOOK, "Handle"),
        "CharmPoint": (charm_point, "Handle"),
    }
    add_hand(groups, empties, hand, "GripMain", "Handle")
    finish("string_theory", groups, empties)


if __name__ == "__main__":
    build_string_theory()
