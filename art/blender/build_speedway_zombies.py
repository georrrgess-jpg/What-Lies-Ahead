"""Thunder Speedway zombies (World 20, Demolition Derby): the shared rig
(build_zombie.py) and three outfits.

    Outfit_PitCrew   Pit Crew: a wiry pit-lane mechanic in a tintable one-piece
                     race suit ("Shirt") with white side stripes and a sponsor
                     patch, gloves, race boots; a radio headset with a boom mic
                     (Acc_Crew_Headset) or a backwards cap (Acc_Crew_Cap), and a
                     wheel gun in the right hand (Acc_Crew_WheelGun)
    Outfit_Grease    Grease Monkey: a stocky mechanic in oil-black dungarees
                     over a tintable vest ("Shirt"), grease smears, rolled
                     sleeves, welding goggles pushed up (Acc_Grease_Goggles), a
                     spare tyre slung over the shoulder (Acc_Grease_Tyre) and a
                     giant spanner on the belt (Acc_Grease_Spanner)
    Outfit_King      The Derby King (the alpha): a hulking champion driver in a
                     purple-and-gold race suit ("Shirt") with chequered
                     shoulders, a championship belt, a gold-crowned crash
                     helmet with the visor up (Acc_King_Helmet) and a laurel
                     sash (Acc_King_Sash)

Faces: two presets per outfit (Face_<Outfit>_<Preset>).

Clips: the shared set; the Pit Crew's sprint ("Run", "PowerWalk") and a crouched "Windup"
before its lunge; the Grease Monkey's swagger "Walk_Grease" and the Throw; the
King's heavy stomp, slam, roar, throw, charge ("Run") and "Drive" (seated at
the wheel of his kart, revving).

    python art/blender/build_speedway_zombies.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_zombie as bz  # noqa: E402
import zombie_anim  # noqa: E402
import zombie_anim as za  # noqa: E402
from zombie_kit import (HEAD_Y, SPARK_EYE, arm, band, base_materials, blob, cap_crown, face_y, faces, hair,  # noqa: E402
                        head, head_band, hips, leg, neck, patch, torso)


def materials():
    m = base_materials("speedway", skin="#9cc95a", skin_dark="#628f3c", dark="#1b1a22", white="#f3f1ec", eye=(SPARK_EYE, 2.8))
    m.update(
        shirt=mat("Shirt", "#e8742a", rough=0.5),
        white=mat("SpdZWhite", "#f3f1ec", rough=0.55),
        black=mat("SpdZBlack", "#18171d", rough=0.5),
        oil=mat("SpdZOil", "#26262e", rough=0.35, metal=0.2),
        denim=mat("SpdZDenim", "#2c3a52", rough=0.75),
        grease=mat("SpdZGrease", "#0f0f12", rough=0.25),
        steel=mat("SpdZSteel", "#9aa2ad", rough=0.3, metal=0.8),
        red=mat("SpdZRed", "#d8333a", rough=0.5),
        yellow=mat("SpdZYellow", "#f2c23a", rough=0.45),
        gold=mat("SpdZGold", "#e7b43a", rough=0.3, metal=0.7),
        purple=mat("SpdZPurple", "#5d2fa6", rough=0.5),
        rubber=mat("SpdZRubber", "#1c1b20", rough=0.9),
        lens=mat("SpdZLens", "#ffb84a", rough=0.1, emit=0.6),
        visor=mat("SpdZVisor", "#3a5a78", rough=0.1, metal=0.4),
        leaf=mat("SpdZLaurel", "#4f9a3a", rough=0.6),
    )
    return m


# ---------------------------------------------------------------------------
# Pit Crew
# ---------------------------------------------------------------------------

def pit_crew(m):
    p = "C_"
    w = 0.56
    suit = m["shirt"]
    parts = head(p, m, w)
    parts += hair(p, w, m["black"], "fringe", 31)
    tor, body = torso(p, suit, w=0.6, d=0.4, z0=0.9, hunch=0.06, n=3.0)
    parts += tor
    parts += neck(p, m["skin"], 0.24)
    t = tor[0]
    deco = [band(p + "Collar", (0, -0.01, 1.46), (0, -0.01, 1.38), 0.18, 0.16, m["black"], n=2.6, thick=0.025, flare=0.02, segs=20),
            patch(p + "Sponsor", t, (0, body.front(0, 1.22), 1.22), (0.3, 0.03, 0.12), m["white"], bevel=0.012),
            patch(p + "SponsorDot", t, (0.08, body.front(0.08, 1.22) - 0.012, 1.22), (0.08, 0.02, 0.08), m["red"], bevel=0.01),
            patch(p + "Zip", t, (-0.09, body.front(-0.09, 1.05), 1.05), (0.03, 0.03, 0.46), m["black"], bevel=0.008)]
    # Number on the back.
    deco.append(box(p + "BackPanel", (0.34, 0.03, 0.3), (0, 0.24, 1.2), bevel=0.02, m=m["white"]))
    deco.append(text(p + "BackNum", "7", 0.26, 0.02, (0, 0.26, 1.2), rot=(0, 0, math.pi), m=m["black"]))
    for s in (1, -1):
        deco.append(patch(f"{p}Side{s}", t, (s * 0.29, 0.0, 1.15), (0.03, 0.08, 0.5), m["white"], bevel=0.008))
    parts += bz.bind("Spine", deco)
    parts += hips(p, suit, w=0.56, d=0.4, belt=m["black"], buckle=m["steel"])
    for side in (1, -1):
        parts += arm(p, side, m, w=0.15, sleeve=suit, sleeve_len="long", cuff=m["white"], glove=m["black"], seed=41)
        parts += leg(p, side, m, w=0.17, pants=suit, pants_len="long", hem=m["white"], foot="boot", shoe=m["black"], sole=m["white"],
                     boot_h=0.2, seed=42)
    return parts


def pit_crew_accessories(m):
    p = "CA_"
    w = 0.56
    headset = [tube(p + "Band", [(-w * 0.5 - 0.06, HEAD_Y, 1.62), (-w * 0.5 - 0.02, HEAD_Y, 1.9), (0, HEAD_Y, 2.0),
                                 (w * 0.5 + 0.02, HEAD_Y, 1.9), (w * 0.5 + 0.06, HEAD_Y, 1.62)], 0.022, m=m["black"], segs=6)]
    for s in (1, -1):
        headset.append(cyl(f"{p}Cup{s}", 0.12, 0.1, (s * (w * 0.5 + 0.05), HEAD_Y, 1.6), rot=(0, math.pi / 2, 0), segs=16, bevel=0.03,
                           m=m["red"]))
    headset.append(tube(p + "Boom", [(w * 0.5 + 0.08, HEAD_Y - 0.02, 1.56), (w * 0.5 - 0.02, HEAD_Y - 0.22, 1.47), (0.12, face_y(w, 1.45) - 0.05, 1.45)],
                        0.012, m=m["black"], segs=5))
    headset.append(sphere(p + "Mic", 0.03, (0.12, face_y(w, 1.45) - 0.06, 1.45), m=m["black"], segs=8, rings=5))
    cap = [cap_crown(p + "Cap", w, m["red"], top=1.98),
           box(p + "Brim", (0.34, 0.24, 0.04), (0, HEAD_Y + 0.4, 1.765), rot=rad(-8, 0, 0), bevel=0.02, m=m["red"]),
           box(p + "CapLogo", (0.16, 0.04, 0.08), (0, HEAD_Y - 0.29, 1.86), rot=rad(-18, 0, 0), bevel=0.012, m=m["white"])]
    # The wheel gun: a pistol-grip impact wrench, socket forward.
    gun = [box(p + "GunBody", (0.12, 0.34, 0.14), (-0.42, -0.2, 0.2), bevel=0.03, m=m["yellow"]),
           box(p + "GunGrip", (0.08, 0.1, 0.18), (-0.42, -0.1, 0.07), rot=rad(-15, 0, 0), bevel=0.02, m=m["black"]),
           cyl(p + "GunSocket", 0.05, 0.16, (-0.42, -0.42, 0.2), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.01, m=m["steel"]),
           tube(p + "GunHose", [(-0.42, -0.04, 0.03), (-0.4, 0.05, -0.1), (-0.36, 0.1, -0.3)], 0.02, m=m["black"], segs=5)]
    acc = {
        "Acc_Crew_Headset": bz.bind("Head", headset),
        "Acc_Crew_Cap": bz.bind("Head", cap),
        "Acc_Crew_WheelGun": bz.bind("ForeArm.R", gun),
    }
    acc.update(faces("PitCrew", m, w, ("Grin", "Gape"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# Grease Monkey
# ---------------------------------------------------------------------------

def grease(m):
    p = "G_"
    w = 0.64
    parts = head(p, m, w)
    parts += hair(p, w, m["black"], "mop", 52)
    tor, body = torso(p, m["shirt"], w=0.86, d=0.58, z0=0.88, belly=0.12, hunch=0.08, n=2.8, chest=1.02)
    parts += tor
    parts += neck(p, m["skin"], 0.34)
    t = tor[0]
    # Dungarees bib with straps, grease smears, a tool pocket.
    bib = [patch(p + "Bib", t, (0, body.front(0, 1.1), 1.1), (0.46, 0.03, 0.4), m["denim"], bevel=0.02),
           box(p + "Pocket", (0.24, 0.05, 0.14), (0, body.front(0, 1.12) - 0.035, 1.12), bevel=0.02, m=m["denim"]),
           cyl(p + "Screwdriver", 0.016, 0.2, (0.07, body.front(0.07, 1.14) - 0.07, 1.2), segs=6, bevel=0.0, m=m["red"])]
    for s in (1, -1):
        bib += [patch(f"{p}Strap{s}", t, (s * 0.2, body.front(s * 0.2, 1.34), 1.34), (0.08, 0.03, 0.26), m["denim"], bevel=0.01),
                sphere(f"{p}Btn{s}", 0.035, (s * 0.2, body.front(s * 0.2, 1.26) - 0.02, 1.26), m=m["steel"], segs=8, rings=5)]
    for k, (x, z, sx) in enumerate(((-0.18, 1.0, 0.16), (0.2, 1.28, 0.12), (0.05, 0.95, 0.2))):
        bib.append(patch(f"{p}Smear{k}", t, (x, body.front(x, z) - 0.01, z), (sx, 0.02, 0.07), m["grease"], rot=(0, 0.4 * (k - 1), 0), bevel=0.02))
    parts += bz.bind("Spine", bib)
    parts += hips(p, m["denim"], w=0.84, d=0.58, z0=0.7, belt=m["black"], buckle=m["steel"])
    parts += bz.bind("Hips", [box(p + "Rag", (0.12, 0.03, 0.26), (-0.36, -0.22, 0.82), rot=rad(0, 12, 0), bevel=0.012, m=m["red"])])
    for side in (1, -1):
        parts += arm(p, side, m, w=0.24, sleeve=m["shirt"], sleeve_len="short", hand=0.06, out=0.08, glove=m["grease"], seed=53)
        parts += leg(p, side, m, w=0.26, pants=m["denim"], pants_len="long", foot="boot", shoe=m["black"], sole=m["black"], boot_h=0.24,
                     tear=1, seed=54)
    return parts


def grease_accessories(m):
    p = "GA_"
    w = 0.64
    goggles = [head_band(p + "Band", w, 1.9, 1.84, m["black"], off=0.03, thick=0.022)]
    for s in (1, -1):
        goggles += [cyl(f"{p}Goggle{s}", 0.09, 0.09, (s * 0.13, HEAD_Y - 0.3, 1.9), rot=(math.radians(70), 0, 0), segs=14, bevel=0.02, m=m["steel"]),
                    cyl(f"{p}Lens{s}", 0.07, 0.02, (s * 0.13, HEAD_Y - 0.345, 1.92), rot=(math.radians(70), 0, 0), segs=14, bevel=0.0, m=m["lens"])]
    # A spare tyre slung across the back from the left shoulder.
    tyre = [torus(p + "Tyre", 0.34, 0.12, (0.05, 0.34, 1.15), rot=(math.radians(90), math.radians(28), 0), m=m["rubber"], major_segs=22,
                  minor_segs=8),
            torus(p + "TyreStripe", 0.34, 0.03, (0.05, 0.43, 1.15), rot=(math.radians(90), math.radians(28), 0), m=m["white"], major_segs=22,
                  minor_segs=4)]
    spanner = [box(p + "SpannerShaft", (0.07, 0.05, 0.62), (0.4, -0.12, 0.66), rot=rad(0, -8, 0), bevel=0.015, m=m["steel"]),
               box(p + "SpannerJaw", (0.18, 0.06, 0.1), (0.42, -0.12, 0.98), bevel=0.02, m=m["steel"])]
    acc = {
        "Acc_Grease_Goggles": bz.bind("Head", goggles),
        "Acc_Grease_Tyre": bz.bind("Spine", tyre),
        "Acc_Grease_Spanner": bz.bind("Hips", spanner),
    }
    acc.update(faces("Grease", m, w, ("Snarl", "Grin"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# The Derby King (the alpha)
# ---------------------------------------------------------------------------

def king(m):
    p = "K_"
    w = 0.68
    parts = head(p, m, w)
    tor, body = torso(p, m["shirt"], w=1.02, d=0.68, z0=0.84, z1=1.48, waist=0.9, belly=0.14, hunch=0.12, chest=1.04, n=2.8)
    parts += tor
    parts += neck(p, m["shirt"], 0.42, z1=1.48)
    t = tor[0]
    deco = [band(p + "Collar", (0, -0.01, 1.48), (0, -0.01, 1.38), 0.27, 0.24, m["gold"], n=2.6, thick=0.03, flare=0.03, segs=22),
            patch(p + "Crest", t, (0, body.front(0, 1.2), 1.2), (0.34, 0.03, 0.3), m["gold"], bevel=0.03),
            text(p + "CrestNum", "1", 0.28, 0.03, (0, body.front(0, 1.2) - 0.035, 1.18), m=m["purple"])]
    # Chequered shoulder panels.
    for s in (1, -1):
        for i in range(3):
            for j in range(2):
                if (i + j) % 2 == 0:
                    deco.append(box(f"{p}Chk{s}{i}{j}", (0.09, 0.09, 0.03), (s * (0.24 + i * 0.09), -0.05 + j * 0.09, 1.47),
                                    bevel=0.0, m=m["white"]))
                else:
                    deco.append(box(f"{p}Chk{s}{i}{j}", (0.09, 0.09, 0.03), (s * (0.24 + i * 0.09), -0.05 + j * 0.09, 1.47),
                                    bevel=0.0, m=m["black"]))
        deco.append(patch(f"{p}Side{s}", t, (s * 0.49, 0.0, 1.14), (0.03, 0.12, 0.52), m["gold"], bevel=0.01))
    parts += bz.bind("Spine", deco)
    # Championship belt: a wide gold plate on a black strap.
    parts += hips(p, m["purple"], w=0.92, d=0.64, z0=0.7, belt=m["black"], buckle=None)
    parts += bz.bind("Hips", [box(p + "BeltPlate", (0.38, 0.05, 0.22), (0, -0.35, 0.97), bevel=0.04, m=m["gold"]),
                              sphere(p + "BeltGem", 0.05, (0, -0.39, 0.97), m=m["red"], segs=10, rings=6)])
    for side in (1, -1):
        parts += arm(p, side, m, w=0.32, sleeve=m["shirt"], sleeve_len="long", cuff=m["gold"], glove=m["black"], hand=0.11, out=0.15, curl=0.8,
                     seed=61)
        parts += leg(p, side, m, w=0.31, pants=m["shirt"], pants_len="long", hem=m["gold"], foot="boot", shoe=m["black"], sole=m["gold"],
                     boot_h=0.26, seed=62)
    return parts


def king_accessories(m):
    p = "KA_"
    w = 0.68
    # Open-face crash helmet with the visor flipped up and a gold crown on top.
    helmet = [cap_crown(p + "Shell", w, m["purple"], rim=1.5, top=2.06, off=0.05),
              head_band(p + "Rim", w, 1.56, 1.5, m["gold"], off=0.06, thick=0.025),
              box(p + "Visor", (0.56, 0.08, 0.16), (0, HEAD_Y - 0.33, 1.98), rot=rad(-58, 0, 0), bevel=0.04, m=m["visor"])]
    for k in range(5):
        a = math.tau * k / 5
        x, y = math.cos(a) * 0.2, HEAD_Y + math.sin(a) * 0.2
        helmet.append(cyl(f"{p}Spike{k}", 0.05, 0.18, (x, y, 2.12), segs=6, bevel=0.0, m=m["gold"], radius_top=0.01))
    helmet.append(cyl(p + "CrownBand", 0.24, 0.07, (0, HEAD_Y, 2.05), segs=20, bevel=0.01, m=m["gold"]))
    for k in range(5):
        a = math.tau * k / 5 + 0.6
        helmet.append(sphere(f"{p}Jewel{k}", 0.03, (math.cos(a) * 0.245, HEAD_Y + math.sin(a) * 0.245, 2.05), m=m["red"], segs=8, rings=5))
    # The laurel sash across the chest, a winner's wreath.
    sash = [tube(p + "Sash", [(0.42, -0.1, 1.5), (0.1, -0.38, 1.22), (-0.3, -0.34, 0.98), (-0.46, -0.05, 0.92)], 0.06, m=m["leaf"], segs=7)]
    for k in range(7):
        f = k / 6
        x = 0.42 - 0.86 * f
        z = 1.5 - 0.56 * f
        sash.append(sphere(f"{p}Leaf{k}", 0.07, (x, -0.38 + 0.12 * abs(f - 0.5), z), scale=(1.4, 0.5, 0.7), rot=(0, 0.6, 0), m=m["leaf"], segs=8,
                           rings=5))
    acc = {
        "Acc_King_Helmet": bz.bind("Head", helmet),
        "Acc_King_Sash": bz.bind("Spine", sash),
    }
    acc.update(faces("King", m, w, ("Snarl", "Grin"), tongue=m["red"]))
    return acc


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def drive(rig, name="Drive"):
    """Seated at the wheel of the kart: knees up, leaning back, both hands on
    the wheel, the whole body rumbling with the engine; a shove forward on the
    wheel every half second."""
    keys = []
    for i in range(7):
        ph = i / 6
        c, s = za._cs(ph)
        jolt = math.sin(math.tau * ph * 4)
        keys.append((i * 4, {"Hips": (-14 + 2 * jolt, 0, 2 * s), "Spine": (6 + 3 * c, 0, -3 * s), "Head": (-4 - 3 * c, 6 * s, 0),
                             "hips": (0, 0.06, -0.47 + 0.012 * jolt), **za._legs(-82, 88, -82, 88),
                             "hand.L": (0.24, 0.52 + 0.03 * c, 0.64 + 0.02 * jolt), "hand.R": (-0.24, 0.52 - 0.03 * c, 0.64 - 0.02 * jolt)}, "io"))
    return za.keyed(rig, name, keys, loop=True, plant=False)


def crew_ready(rig, name="Windup"):
    """Pit Crew's tell before its lunge: drops into a sprinter's crouch, wheel gun up."""
    st = {"Hips": (6, 0, 0), "Spine": (14, 0, 0), "Head": (-10, 0, 0), "hips": (0, 0, -0.03), **za.feet(0.2, 0.06, -0.06),
          **za.arms(-40, -20, -36, -20, spread=10)}
    low = {"Hips": (24, 0, 0), "Spine": (30, 0, 0), "Head": (-36, 0, 0), "hips": (0, 0.04, -0.26), **za.arms(30, -40, -90, -60, spread=18)}
    return za.keyed(rig, name, [(0, st), (6, low, "out"), (14, {"hips": (0, 0.05, -0.29)})])


def speedway_clips(rig):
    """speedway_zombies.glb: Pit Crew (Run sprint, Windup crouch, PowerWalk burst), Grease Monkey (style
    "Grease": swagger, throw), King (style "Heavy": stomp, slam, roar, throw,
    Run charge, Drive)."""
    return [za.idle(rig), za.gait(rig, "Walk", za.march()), za.gait(rig, "Run", za.flail_sprint()), crew_ready(rig),
            za.gait(rig, "PowerWalk", za.flail_sprint()), za.gait(rig, "Run_Heavy", za.charge()),
            za.gait(rig, "Walk_Grease", za.swagger()), za.idle(rig, "Idle_Grease"),
            za.idle(rig, "Idle_Heavy", heavy=True), za.gait(rig, "Walk_Heavy", za.stomp()), drive(rig),
            za.attack(rig), za.attack_heavy(rig), za.attack_overhead(rig, "Attack_Grease"), za.throw(rig), za.roar(rig),
            *za._common(rig, heavy=True)]


def build():
    scene = reset_scene()
    scene.render.fps = bz.FPS
    m = materials()
    armature = bz.build_armature()
    meshes = [
        bz.skin("Outfit_PitCrew", pit_crew(m), armature),
        bz.skin("Outfit_Grease", grease(m), armature),
        bz.skin("Outfit_King", king(m), armature),
    ]
    accessories = {}
    accessories.update(pit_crew_accessories(m))
    accessories.update(grease_accessories(m))
    accessories.update(king_accessories(m))
    for name, parts in accessories.items():
        meshes.append(bz.skin(name, parts, armature))
    zombie_anim.bake(armature, speedway_clips, "speedway_zombies")
    bz.save_zombie("speedway_zombies", [armature] + meshes)


if __name__ == "__main__":
    build()
