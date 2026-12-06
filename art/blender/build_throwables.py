"""First-person models of the throwables (data/throwables/*.tres): each item
in the right hand, the hand closed round it by hand_kit.grip_hand (a human
hand's size, HAND_SCALE). One file per item, art/models/throw_<id>.glb.

Node contract (scripts/throwables/throw_view.gd, tools/throw_grip_audit.gd):

  Item        the throwable (origin = its centre). The game moves it under the
              palm at load, so it rides the hand through the throw; the
              Arsenal and the flying item show it alone (Arm* hidden).
  ArmR        the articulated right hand (ArmRHand, ArmR<Finger>1..3,
              ArmRThumbBase, ArmRThumb1..3, ArmRGrip, ElbowR, the tips).
              The arm's origin is the grip centre; ElbowR lies down the forearm.
  GripShape*  empties under Item that describe what the hand holds, for the
              grip audit: GripShapeSphere (scale = radius), GripShapeCapsule
              (from its origin along local +Y for scale.y, radius scale.x),
              GripShapeEllipsoid (scale = the three semi-axes). Godot axes.
  FuseTip     (Cherry Bomb) the burning end of the fuse, for its sparks.
  Vanes       (Pinwheel Flash) the pinwheel head; spins about its local Y
              (Blender -Y, the stick's normal towards the player).

Items are modelled at real size in the hold's frame (Blender: +Y forward,
+Z up, the hand on the item's right). The game re-aims the whole arm for
each moment of the throw, so only the hand-to-item fit is fixed here.

    python art/blender/build_throwables.py [id ...]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from melee_kit import *  # noqa: F401,F403

HAND_SCALE = 0.8
## How firmly each hand closes (share of a finger's radius pressed in).
SQUEEZE = 0.12


def ellipsoid_sdf(centre, radii):
    """A (slightly conservative) signed distance to an axis-aligned ellipsoid."""
    c = Vector(centre)
    r = Vector(radii)
    least = min(r)

    def sdf(p):
        d = Vector(p) - c
        k = Vector((d.x / r.x, d.y / r.y, d.z / r.z)).length
        return (k - 1.0) * least
    return sdf


def sphere_sdf(centre, radius):
    c = Vector(centre)
    return lambda p: (Vector(p) - c).length - radius


def shape_empty(kind, loc, scale, parent="Item"):
    """A GripShape empty at `loc` scaled by the shape's semi-axes (Blender X, Y, Z;
    the export turns them into Godot's X, Z and Y)."""
    m = Matrix.Translation(Vector(loc)) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    return {"GripShape" + kind: (m, parent)}


def capsule_empty(a, b, radius, parent="Item"):
    """GripShapeCapsule from a to b (Blender points): local +Y (Godot) along it."""
    a, b = Vector(a), Vector(b)
    d = b - a
    y = d.normalized()
    x = y.orthogonal().normalized()
    z = x.cross(y)
    # Godot's +Y is Blender's +Z: the empty's local Z (Blender) carries the length.
    m = Matrix.Identity(4)
    for i in range(3):
        m[i][0], m[i][1], m[i][2], m[i][3] = x[i] * radius, -z[i] * radius, y[i] * d.length, a[i]
    return {"GripShapeCapsule": (m, parent)}


def hand_on(groups, empties, M, item_parts, handle, axis, forearm, extra=(), **kw):
    hand = grip_hand("R", (0, 0, 0), axis, forearm, M, handle, scale=HAND_SCALE, squeeze=kw.pop("squeeze", SQUEEZE),
                     extra_obstacles=list(extra), **kw)
    groups["Item"] = (item_parts, (0, 0, 0), None)
    groups.update(hand["groups"])
    empties.update(hand["empties"])
    empties["GripMain"] = (hand["anchor"], "Item")


# ---------------------------------------------------------------------------
# Cherry Bomb: a glossy cherry-red bomb with a candy-stripe band, a gold cap,
# a leaf and a burning fuse; held in the palm like a ball.
# ---------------------------------------------------------------------------

CB_R = 0.044


def build_cherry_bomb():
    reset_scene()
    M = weapon_mats("#ff8a2a", emit=2.4)
    red = mat("CherryRed", "#d4142e", rough=0.22)
    deep = mat("CherryDeep", "#8e0a22", rough=0.3)
    cream = mat("CandyCream", "#fff1dc", rough=0.3)
    gold = mat("CapGold", "#f2b43a", rough=0.25, metal=0.85)
    leaf = mat("LeafGreen", "#3fae3a", rough=0.45)
    fuse_m = mat("Fuse", "#3a2a1c", rough=0.8)
    spark = mat("FuseSpark", "#ffcf4a", rough=0.2, emit=6.0)
    top = Vector((-0.004, 0.006, CB_R))
    fuse = [top + Vector(p) for p in ((0, 0, 0.004), (-0.002, 0.004, 0.014), (-0.006, 0.010, 0.024), (-0.012, 0.018, 0.030), (-0.019, 0.025, 0.032))]
    parts = [
        sphere("Bomb", CB_R, (0, 0, 0), m=red, segs=28, rings=18),
        # Two candy-stripe bands and the darker cherry crease between them.
        torus("BandA", CB_R * 0.985, 0.0028, (0, 0, 0.006), m=cream, major_segs=40, minor_segs=6),
        torus("BandB", CB_R * 0.985, 0.0028, (0, 0, -0.006), m=cream, major_segs=40, minor_segs=6),
        torus("Crease", CB_R * 0.99, 0.0016, (0, 0, 0.0), m=deep, major_segs=40, minor_segs=5),
        sphere("Shine", 0.008, (-0.016, -0.02, 0.018), scale=(1.0, 0.45, 0.8), m=mat("Shine", "#ffd6dc", rough=0.1, emit=0.6), segs=10, rings=6),
        # Gold cap, its rim and the leaf.
        cyl("Cap", 0.0105, 0.008, tuple(top), m=gold, segs=18, bevel=0.002),
        torus("CapRim", 0.0105, 0.0016, tuple(top + Vector((0, 0, -0.003))), m=gold, major_segs=18, minor_segs=5),
        sphere("Leaf", 0.011, tuple(top + Vector((0.011, -0.006, 0.001))), scale=(1.0, 0.45, 0.18), rot=rad(0, -20, 30), m=leaf, segs=12, rings=6),
        tube("FuseCord", fuse, 0.0024, m=fuse_m, segs=8),
        sphere("FuseEmber", 0.0042, tuple(fuse[-1]), m=spark, segs=10, rings=6),
    ]
    groups, empties = {}, {}
    handle = [sphere_sdf((0, 0, 0), CB_R + 0.001)]
    cap = [capsule_sdf(top, top + Vector((0, 0, 0.008)), 0.012), capsule_sdf(fuse[0], fuse[-1], 0.004)]
    # A ball defeats the solver's straight knuckle line at the edges: the index
    # and little fingers' first joints are set (they cup round the curve).
    hand_on(groups, empties, M, parts, handle, (0.0, 0.0, 1.0), (0.2, -0.9, -0.3), extra=cap, thumb_dir=(0.25, -0.75, -0.6),
            contact_y=0.07, tilt=0.0, squeeze=0.05, finger_flex={"Index": [45.0, None, None], "Pinky": [40.0, None, None]})
    empties["FuseTip"] = (tuple(fuse[-1]), "Item")
    empties.update(shape_empty("Sphere", (0, 0, 0), (CB_R, CB_R, CB_R)))
    finish("throw_cherry_bomb", groups, empties)


# ---------------------------------------------------------------------------
# Taffy Snare: a fat glob of pink-and-white pulled taffy in a twisted wax
# wrapper; held round its middle like a candy bar.
# ---------------------------------------------------------------------------

TS_R = 0.025
TS_HALF = 0.03


def build_taffy_snare():
    reset_scene()
    M = weapon_mats("#ff5fc8", emit=2.2)
    taffy = mat("TaffyPink", "#ff7cc4", rough=0.35)
    white = mat("TaffyWhite", "#fff4fa", rough=0.3)
    wrap = mat("WaxWrap", "#bff3ff", rough=0.2, emit=0.25)
    twist = mat("WrapTwist", "#59d8ff", rough=0.3)
    parts = [
        tube("Glob", [(0, 0, -TS_HALF), (0, 0, 0), (0, 0, TS_HALF)], TS_R, m=taffy, segs=24),
        sphere("GlobTop", TS_R, (0, 0, TS_HALF), m=taffy, segs=24, rings=12),
        sphere("GlobBottom", TS_R, (0, 0, -TS_HALF), m=taffy, segs=24, rings=12),
    ]
    # Two white pulls spiralling round the glob.
    for k in range(2):
        pts = []
        for i in range(25):
            t = i / 24
            a = math.tau * 1.2 * t + k * math.pi
            pts.append((math.cos(a) * (TS_R + 0.0004), math.sin(a) * (TS_R + 0.0004), -TS_HALF - 0.006 + (2 * TS_HALF + 0.012) * t))
        parts.append(tube(f"Pull{k}", pts, 0.0032, m=white, segs=8))
    # The wrapper: pinched twists at both ends fanning out into frilled ears.
    for side, tag in ((1, "Top"), (-1, "Bottom")):
        z0 = side * (TS_HALF + TS_R * 0.75)
        parts.append(cyl(f"Twist{tag}", 0.007, 0.014, (0, 0, z0 + side * 0.006), m=twist, segs=12, bevel=0.002, radius_top=0.0055))
        for i in range(5):
            a = math.tau * i / 5 + (0.3 if side > 0 else 0.0)
            tip = Vector((math.cos(a) * 0.016, math.sin(a) * 0.016, z0 + side * 0.03))
            base = Vector((0, 0, z0 + side * 0.012))
            parts.append(tube(f"Ear{tag}{i}", [base, base.lerp(tip, 0.5) + Vector((0, 0, side * 0.002)), tip], 0.0042, m=wrap, segs=6, radius_end=0.0016))
    groups, empties = {}, {}
    handle = [capsule_sdf((0, 0, -TS_HALF), (0, 0, TS_HALF), TS_R + 0.0008)]
    ends = [capsule_sdf((0, 0, TS_HALF + 0.01), (0, 0, TS_HALF + 0.05), 0.012), capsule_sdf((0, 0, -TS_HALF - 0.01), (0, 0, -TS_HALF - 0.05), 0.012)]
    hand_on(groups, empties, M, parts, handle, (0.0, 0.2, 1.0), (0.2, -0.9, -0.3), extra=ends, tilt=0.0, thumb_dir=(0.2, -0.86, -0.46))
    empties.update(capsule_empty((0, 0, -TS_HALF), (0, 0, TS_HALF), TS_R))
    finish("throw_taffy_snare", groups, empties)


# ---------------------------------------------------------------------------
# Pinwheel Flash: a firework pinwheel on a striped stick, four rockets at its
# vane tips; held by the foam grip on the stick.
# ---------------------------------------------------------------------------

PW_STICK = 0.0075
PW_FOAM = 0.0125
PW_FOAM_Z = (-0.045, 0.045)
PW_HEAD_Z = 0.105
PW_VANE = 0.052


def build_pinwheel_flash():
    reset_scene()
    M = weapon_mats("#7ff6ff", emit=2.6)
    stick_m = mat("StickWhite", "#f4f0ff", rough=0.35)
    stripe = mat("StickStripe", "#3a7bff", rough=0.35)
    foam = mat("FoamGrip", "#2b2a46", rough=0.85)
    hub = mat("HubGold", "#ffc93a", rough=0.25, metal=0.8)
    vane_colours = ["#ff3f6c", "#ffd23f", "#3fe0ff", "#7d5cff"]
    rocket = mat("Rocket", "#ff4fd8", rough=0.35)
    nozzle = mat("RocketGlow", "#ffe36a", rough=0.2, emit=4.0)
    parts = [
        cyl("Stick", PW_STICK, PW_HEAD_Z + 0.075, (0, 0, (PW_HEAD_Z - 0.075) / 2), m=stick_m, segs=14, bevel=0.002),
        cyl("Foam", PW_FOAM, PW_FOAM_Z[1] - PW_FOAM_Z[0], (0, 0, sum(PW_FOAM_Z) / 2), m=foam, segs=20, bevel=0.004),
        sphere("Butt", PW_STICK * 1.5, (0, 0, -0.075), m=hub, segs=12, rings=8),
    ]
    for i in range(4):
        parts.append(torus(f"Stripe{i}", PW_STICK + 0.0004, 0.0013, (0, 0, PW_FOAM_Z[1] + 0.008 + i * 0.013), m=stripe, major_segs=14, minor_segs=5))
    for i in range(3):
        parts.append(torus(f"FoamRib{i}", PW_FOAM + 0.0002, 0.0012, (0, 0, PW_FOAM_Z[0] + 0.02 + i * 0.025), m=stripe, major_segs=20, minor_segs=5))
    H = Vector((0, 0, PW_HEAD_Z))
    vanes = [sphere("Hub", 0.011, tuple(H), scale=(1, 0.8, 1), m=hub, segs=16, rings=10),
             cyl("Axle", 0.004, 0.026, tuple(H + Vector((0, -0.006, 0))), rot=rad(90, 0, 0), m=hub, segs=10, bevel=0.001)]
    for i in range(4):
        a = math.tau * i / 4
        c, s = math.cos(a), math.sin(a)
        # A vane: a curled triangle in the XZ plane (facing the player), its outer corner bent forward.
        out = Vector((c, 0, s))
        side = Vector((-s, 0, c))
        p0 = H + out * 0.008
        p1 = H + out * PW_VANE
        p2 = H + out * PW_VANE * 0.55 + side * PW_VANE * 0.55
        m_v = mat(f"Vane{i}", vane_colours[i], rough=0.4)
        vanes.append(prism_tri(f"Vane{i}", [p0, p1, p2], 0.0022, m_v))
        tip_dir = (p2 - p1).normalized()
        r0 = p1 + Vector((0, 0.004, 0))
        vanes.append(tube(f"Rocket{i}", [r0, r0 + tip_dir * 0.02], 0.0042, m=rocket, segs=8))
        vanes.append(sphere(f"RocketGlow{i}", 0.0034, tuple(r0 - tip_dir * 0.001), m=nozzle, segs=8, rings=5))
    groups, empties = {}, {}
    handle = [capsule_sdf((0, 0, PW_FOAM_Z[0]), (0, 0, PW_FOAM_Z[1]), PW_FOAM + 0.0006)]
    head = [sphere_sdf((0, 0, PW_HEAD_Z), PW_VANE + 0.006)]
    hand_on(groups, empties, M, parts, handle, (0.0, 0.15, 1.0), (0.2, -0.9, -0.3), extra=head, thumb_wrap=True, tilt=0.0)
    groups["Vanes"] = (vanes, (0, 0, PW_HEAD_Z), "Item")
    empties.update(capsule_empty((0, 0, PW_FOAM_Z[0]), (0, 0, PW_FOAM_Z[1]), PW_FOAM))
    finish("throw_pinwheel_flash", groups, empties)


def prism_tri(name, pts, depth, m):
    """A flat triangle `depth` thick (extruded along Blender Y) with rounded feel."""
    import bmesh
    bm = bmesh.new()
    front = [bm.verts.new(Vector(p) + Vector((0, -depth / 2, 0))) for p in pts]
    back = [bm.verts.new(Vector(p) + Vector((0, depth / 2, 0))) for p in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    from wla_common import _finish as _fin
    return _fin(name, bm, m, (0, 0, 0), (0, 0, 0), smooth=False)


# ---------------------------------------------------------------------------
# Decoy Duck: a squeaky yellow rubber duck with a wind-up key in its back;
# held round its belly.
# ---------------------------------------------------------------------------

DD_BODY = (0.036, 0.05, 0.032)


def build_decoy_duck():
    reset_scene()
    M = weapon_mats("#ffe04a", emit=2.0)
    yellow = mat("DuckYellow", "#ffd21f", rough=0.32)
    orange = mat("DuckBeak", "#ff8a1a", rough=0.3)
    eye = mat("DuckEye", "#141019", rough=0.2)
    white = mat("DuckWhite", "#ffffff", rough=0.2, emit=0.4)
    key = mat("KeyBrass", "#d9a63a", rough=0.25, metal=0.85)
    bow = mat("BowRed", "#ff3a5a", rough=0.35)
    head_c = Vector((0, 0.034, 0.042))
    parts = [
        sphere("Body", 1.0, (0, -0.004, 0), scale=DD_BODY, m=yellow, segs=28, rings=16),
        sphere("Breast", 0.027, (0, 0.025, 0.007), scale=(1.1, 1.0, 1.0), m=yellow, segs=20, rings=12),
        sphere("Head", 0.024, tuple(head_c), m=yellow, segs=22, rings=14),
        sphere("Beak", 0.012, tuple(head_c + Vector((0, 0.023, -0.004))), scale=(1.2, 1.1, 0.55), m=orange, segs=14, rings=8),
        sphere("Tail", 0.013, (0, -0.052, 0.018), scale=(0.8, 1.0, 1.3), rot=rad(-35, 0, 0), m=yellow, segs=12, rings=8),
        sphere("WingR", 0.018, (0.031, -0.007, 0.007), scale=(0.4, 1.4, 0.8), rot=rad(-15, 0, 0), m=yellow, segs=12, rings=8),
        sphere("WingL", 0.018, (-0.031, -0.007, 0.007), scale=(0.4, 1.4, 0.8), rot=rad(-15, 0, 0), m=yellow, segs=12, rings=8),
        torus("Bow", 0.0065, 0.0024, tuple(head_c + Vector((0, -0.013, -0.018))), rot=rad(90, 0, 0), m=bow, major_segs=12, minor_segs=5),
    ]
    for side in (1, -1):
        e = head_c + Vector((side * 0.019, 0.012, 0.006))
        parts.append(sphere(f"Eye{side}", 0.0042, tuple(e), m=eye, segs=10, rings=6))
        parts.append(sphere(f"Glint{side}", 0.0014, tuple(e + Vector((side * 0.002, 0.003, 0.0018))), m=white, segs=6, rings=4))
    # The wind-up key in the back: a shaft and a two-loop bow.
    k0 = Vector((0, -0.028, 0.026))
    parts += [
        cyl("KeyShaft", 0.0028, 0.018, tuple(k0 + Vector((0, -0.004, 0.006))), rot=rad(-35, 0, 0), m=key, segs=10, bevel=0.0008),
        torus("KeyLoopR", 0.0085, 0.0026, tuple(k0 + Vector((0.009, -0.011, 0.016))), rot=rad(-35, 90, 0), m=key, major_segs=16, minor_segs=6),
        torus("KeyLoopL", 0.0085, 0.0026, tuple(k0 + Vector((-0.009, -0.011, 0.016))), rot=rad(-35, 90, 0), m=key, major_segs=16, minor_segs=6),
    ]
    groups, empties = {}, {}
    handle = [ellipsoid_sdf((0, -0.004, 0), DD_BODY)]
    extra = [sphere_sdf(head_c, 0.025), capsule_sdf(k0, k0 + Vector((0, -0.02, 0.02)), 0.012), sphere_sdf((0, -0.052, 0.018), 0.015)]
    hand_on(groups, empties, M, parts, handle, (0.0, 1.0, 0.15), (0.9, -0.1, -0.4), extra=extra, thumb_dir=(0.3, -0.7, -0.6), contact_y=0.08, tilt=0.0)
    empties.update(shape_empty("Ellipsoid", (0, -0.004, 0), DD_BODY))
    finish("throw_decoy_duck", groups, empties)


BUILDS = {"cherry_bomb": build_cherry_bomb, "taffy_snare": build_taffy_snare, "pinwheel_flash": build_pinwheel_flash, "decoy_duck": build_decoy_duck}

if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if a in BUILDS] or list(BUILDS)
    for name in wanted:
        BUILDS[name]()
