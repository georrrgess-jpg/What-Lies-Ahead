"""Clockwork Tower zombies (The Gearworks): the shared rig (build_zombie.py),
three outfits, and the glowing winding key in the Automaton's back.

    Outfit_Automaton  Tin Automaton: a squat, broad clockwork soldier of riveted
                      tin. A great curved breastplate covers its whole front (the
                      armour), with a brass porthole and rivets; round pauldrons,
                      plated skirt and iron boots. A domed helm with a visor slit
                      and a gear crest (Acc_Automaton_Helm); a chimney stack on one
                      shoulder (Acc_Automaton_Stack). Its weak point, the winding
                      key, is clock_key.glb (the behaviour mounts it on the Spine).
    Outfit_Cuckoo     Cuckoo: a thin, hunched carved-wood bird out of a cuckoo
                      clock: painted waistcoat ("Shirt"), a coiled spring for a
                      neck, feathered wing blades along the forearms
                      (Acc_Cuckoo_Wings), a long beak and a crest of carved
                      feathers (Acc_Cuckoo_Beak), a tail fan (Acc_Cuckoo_Tail).
    Outfit_Timekeeper The Timekeeper (the alpha): a towering clock-keeper in a long
                      verdigris frock coat ("Shirt") whose chest is a glowing clock
                      dial with hands; a tall top hat ringed with gears and a
                      lantern (Acc_Timekeeper_Hat) and a great brass minute hand
                      carried like a halberd (Acc_Timekeeper_Hand).
    clock_key.glb     the Automaton's winding key: a brass shaft along -Z from its
                      origin, a double bow, and a glowing amber core (the weak spot)

Faces: two presets per outfit (Face_<Outfit>_<Preset>).

Clips (clock_clips below): the shared set; the Automaton's stiff clockwork
stomp ("_Tin": Idle, Walk, Run, Attack, Stagger, Emerge); the Cuckoo's hunched
skitter (Walk), its sprint (Run), the dart wind-up (Crouch) and the dart itself
(Dart); the Timekeeper's heavy set ("_Heavy": stomp, charge, slam), Roar and
Throw.

    python art/blender/build_clock_zombies.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wla_common import *  # noqa: F401,F403
import build_zombie as bz  # noqa: E402
import zombie_anim  # noqa: E402
import zombie_anim as za  # noqa: E402
from zombie_kit import (HEAD_Y, arm, band, base_materials, blob, face_y, faces, head, head_band,  # noqa: E402
                        hips, leg, neck, patch, torso)


def materials():
    m = base_materials("clock", skin="#aeb6c0", skin_dark="#6f7884", dark="#1d1a20", white="#f3ede0", eye=("#ffc35a", 3.0))
    m.update(
        shirt=mat("Shirt", "#3f8f84", rough=0.5),
        tin=mat("ClockZTin", "#b9c2cf", rough=0.35, metal=0.7),
        tin_dark=mat("ClockZTinDark", "#5e6878", rough=0.45, metal=0.6),
        brass=mat("ClockZBrass", "#c99a44", rough=0.3, metal=0.75),
        copper=mat("ClockZCopper", "#b8693a", rough=0.35, metal=0.7),
        iron=mat("ClockZIron", "#2c2f36", rough=0.5, metal=0.5),
        rivet=mat("ClockZRivet", "#e0c27a", rough=0.3, metal=0.8),
        wood=mat("ClockZWood", "#8a5a34", rough=0.6),
        wood_light=mat("ClockZWoodLight", "#d9b07a", rough=0.55),
        cream=mat("ClockZCream", "#efe2c4", rough=0.6),
        red=mat("ClockZRed", "#b8322c", rough=0.5),
        coat=mat("ClockZCoat", "#1f2a2c", rough=0.7),
        dial=mat("ClockZDial", "#e8f3f0", rough=0.3, emit=1.6),
        glow=mat("ClockZGlow", "#ffb347", rough=0.3, emit=3.5),
        cyan=mat("ClockZCyan", "#7ff0e0", rough=0.3, emit=2.5),
        hat=mat("ClockZHat", "#15181c", rough=0.6),
    )
    return m


# ---------------------------------------------------------------------------
# Tin Automaton
# ---------------------------------------------------------------------------

def automaton(m):
    p = "A_"
    w = 0.62
    parts = head(p, m, w, ears=False, marks=False)
    tor, body = torso(p, m["tin"], w=0.9, d=0.62, z0=0.86, z1=1.46, waist=0.9, belly=0.1, hunch=0.02, chest=1.05, n=3.6)
    parts += tor
    parts += neck(p, m["iron"], 0.3, z1=1.48)
    t = tor[0]
    # The breastplate: a thick curved shield over the whole front, rimmed in
    # brass, with a porthole and rows of rivets.
    plate = [patch(p + "Breast", t, (0, body.front(0, 1.16), 1.16), (0.78, 0.06, 0.6), m["tin_dark"], bevel=0.04, offset=0.01),
             cyl(p + "Porthole", 0.11, 0.06, (0, body.front(0, 1.22) - 0.06, 1.22), rot=rad(90, 0, 0), segs=18, bevel=0.015, m=m["brass"]),
             cyl(p + "PortGlass", 0.08, 0.03, (0, body.front(0, 1.22) - 0.09, 1.22), rot=rad(90, 0, 0), segs=18, bevel=0.0, m=m["glow"])]
    for k in range(5):
        x = -0.3 + k * 0.15
        for z in (0.92, 1.42):
            plate.append(sphere(f"{p}Rivet{k}_{int(z * 100)}", 0.022, (x, body.front(x, z) - 0.06, z), m=m["rivet"], segs=8, rings=5))
    plate.append(band(p + "BreastRim", (0, 0, 0.94), (0, 0, 0.88), 0.46, 0.34, m["brass"], n=3.6, thick=0.03, segs=24))
    # Back plate: a riveted hatch round the key socket.
    plate += [patch(p + "BackHatch", t, (0, 0.3, 1.2), (0.34, 0.04, 0.34), m["brass"], bevel=0.02),
              cyl(p + "Socket", 0.07, 0.06, (0, 0.33, 1.22), rot=rad(90, 0, 0), segs=14, bevel=0.01, m=m["iron"])]
    parts += bz.bind("Spine", plate)
    parts += hips(p, m["tin_dark"], w=0.8, d=0.56, z0=0.7, belt=m["brass"], buckle=m["brass"])
    skirt = []
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        skirt.append(box(f"{p}Tasset{k}", (0.2, 0.04, 0.26), (math.sin(a) * 0.38, -math.cos(a) * 0.3, 0.72), rot=(0.25 * math.cos(a), 0.25 * math.sin(a), -a),
                         bevel=0.012, m=m["tin"]))
    parts += bz.bind("Hips", skirt)
    for side in (1, -1):
        parts += arm(p, side, m, w=0.26, sleeve=m["tin"], sleeve_len="long", cuff=m["brass"], glove=m["iron"], hand=0.08, out=0.1, curl=0.7,
                     seed=81, pad=m["tin_dark"])
        parts += leg(p, side, m, w=0.28, pants=m["tin"], pants_len="long", hem=m["brass"], foot="boot", shoe=m["iron"], sole=m["iron"],
                     knee_m=m["brass"], tear=0, boot_h=0.34)
    return parts


def automaton_accessories(m):
    p = "AA_"
    w = 0.62
    helm = [blob(p + "Dome", (0, HEAD_Y + 0.02, 1.72), (0, HEAD_Y + 0.02, 2.06), [(0, 0.37, 0.36), (0.5, 0.34, 0.33), (1, 0.12, 0.12)], m["tin"],
                 n=2.2, r0=0.02, r1=0.06, segs=24, mid=4),
            box(p + "Visor", (0.5, 0.05, 0.07), (0, face_y(w, 1.66) - 0.06, 1.66), bevel=0.02, m=m["iron"]),
            box(p + "VisorGlow", (0.42, 0.02, 0.03), (0, face_y(w, 1.66) - 0.09, 1.66), bevel=0.0, m=m["glow"]),
            head_band(p + "Rim", w, 1.76, 1.72, m["brass"], off=0.05, thick=0.025)]
    # A gear for a crest, standing fore-and-aft on the dome.
    teeth = 10
    for k in range(teeth):
        a = math.tau * k / teeth
        helm.append(box(f"{p}Tooth{k}", (0.03, 0.06, 0.06), (0, HEAD_Y + math.cos(a) * 0.16, 2.1 + math.sin(a) * 0.16), rot=(a, 0, 0), bevel=0.0,
                        m=m["brass"]))
    helm.append(cyl(p + "Crest", 0.15, 0.03, (0, HEAD_Y, 2.1), rot=rad(0, 90, 0), segs=20, bevel=0.0, m=m["brass"]))
    stack = [cyl(p + "Stack", 0.07, 0.36, (0.3, 0.16, 1.62), segs=12, bevel=0.01, m=m["iron"]),
             cyl(p + "StackRim", 0.09, 0.05, (0.3, 0.16, 1.8), segs=12, bevel=0.01, m=m["brass"])]
    acc = {
        "Acc_Automaton_Helm": bz.bind("Head", helm),
        "Acc_Automaton_Stack": bz.bind("Spine", stack),
    }
    acc.update(faces("Automaton", m, w, ("Clench", "Snarl"), tongue=m["iron"], lid=m["tin_dark"], brow=m["iron"]))
    return acc


# ---------------------------------------------------------------------------
# Cuckoo
# ---------------------------------------------------------------------------

def cuckoo(m):
    p = "C_"
    w = 0.5
    wood = {**m, "skin": m["skin"], "skin_dark": m["skin_dark"]}
    parts = head(p, wood, w, ears=False, nose=False, marks=False)
    tor, body = torso(p, m["shirt"], w=0.5, d=0.36, z0=0.92, z1=1.4, waist=0.82, hunch=0.12, n=2.8)
    parts += tor
    t = tor[0]
    vest = [patch(p + "Bib", t, (0, body.front(0, 1.18), 1.18), (0.26, 0.03, 0.4), m["cream"], bevel=0.02)]
    for k in range(4):
        z = 1.32 - k * 0.1
        vest.append(sphere(f"{p}Btn{k}", 0.02, (0.0, body.front(0, z) - 0.02, z), m=m["brass"], segs=8, rings=5))
    # Carved feather scallops down the back.
    for k in range(3):
        for s in (-1, 0, 1):
            vest.append(sphere(f"{p}Scale{k}{s}", 0.08, (s * 0.12, 0.16, 1.32 - k * 0.14), scale=(1, 0.4, 1.2), m=m["wood"], segs=10, rings=6))
    parts += bz.bind("Spine", vest)
    # The spring neck: stacked coils.
    coil = [torus(f"{p}Coil{k}", 0.11, 0.022, (0, HEAD_Y * 0.6, 1.38 + k * 0.035), m=m["brass"], major_segs=16, minor_segs=5) for k in range(4)]
    parts += bz.bind("Spine", coil)
    parts += hips(p, m["wood"], w=0.46, d=0.34, z0=0.76, belt=m["red"])
    for side in (1, -1):
        parts += arm(p, side, wood, w=0.12, sleeve=m["shirt"], sleeve_len="short", cuff=m["red"], curl=0.9, seed=83, fingers=3)
        parts += leg(p, side, wood, w=0.13, pants=m["wood"], pants_len="shorts", hem=m["red"], foot="bare", tear=0)
    return parts


def cuckoo_accessories(m):
    p = "CA_"
    w = 0.5
    beak = [blob(p + "Beak", (0, face_y(w, 1.53) + 0.02, 1.53), (0, face_y(w, 1.53) - 0.34, 1.5), [(0, 0.09, 0.07), (0.6, 0.05, 0.045), (1, 0.008, 0.008)],
                 m["copper"], n=2.2, r0=0.0, r1=0.0, segs=12, mid=3),
            box(p + "BeakLine", (0.14, 0.2, 0.008), (0, face_y(w, 1.52) - 0.1, 1.52), rot=(0.1, 0, 0), bevel=0.0, m=m["dark"])]
    for k in range(5):
        a = math.radians(-50 + k * 25)
        beak.append(blob(f"{p}Crest{k}", (0, HEAD_Y + 0.08, 1.9), (math.sin(a) * 0.08, HEAD_Y + 0.25, 2.12 + math.cos(a) * 0.06),
                         [(0, 0.03, 0.04), (0.5, 0.05, 0.02), (1, 0.005, 0.01)], m["red"] if k % 2 else m["wood"], n=2.2, r0=0.0, r1=0.0, segs=8, mid=2))
    wings = {}
    for side, s in ((1, "L"), (-1, "R")):
        feathers = []
        for k in range(4):
            z = 0.95 - k * 0.09
            feathers.append(blob(f"{p}Wing{s}{k}", (side * 0.44, 0.04, z), (side * (0.6 + k * 0.02), 0.22 + k * 0.03, z - 0.18),
                                 [(0, 0.03, 0.08), (0.5, 0.02, 0.07), (1, 0.004, 0.02)], m["wood"] if k % 2 else m["wood_light"], n=2.0, r0=0.0, r1=0.0,
                                 segs=8, mid=2))
        wings[s] = bz.bind(f"ForeArm.{s}", feathers)
    tail = [blob(f"{p}Tail{k}", (0, 0.16, 0.86), (math.sin(math.radians(-30 + k * 30)) * 0.18, 0.5, 0.7), [(0, 0.04, 0.03), (0.7, 0.07, 0.012), (1, 0.01, 0.01)],
                 m["wood"] if k != 1 else m["red"], n=2.0, r0=0.0, r1=0.0, segs=8, mid=2) for k in range(3)]
    acc = {
        "Acc_Cuckoo_Beak": bz.bind("Head", beak),
        "Acc_Cuckoo_Wings": wings["L"] + wings["R"],
        "Acc_Cuckoo_Tail": bz.bind("Hips", tail),
    }
    acc.update(faces("Cuckoo", m, w, ("Gape", "Snarl"), tongue=m["red"], lid=m["wood"], brow=m["wood"]))
    return acc


# ---------------------------------------------------------------------------
# The Timekeeper (the alpha)
# ---------------------------------------------------------------------------

def timekeeper(m):
    p = "T_"
    w = 0.6
    parts = head(p, m, w)
    tor, body = torso(p, m["shirt"], w=0.86, d=0.56, z0=0.84, z1=1.48, waist=0.84, hunch=0.1, chest=1.04, n=3.0)
    parts += tor
    parts += neck(p, m["skin"], 0.34, z1=1.5)
    t = tor[0]
    coat = [patch(p + "Waistcoat", t, (0, body.front(0, 1.15), 1.15), (0.46, 0.03, 0.56), m["coat"], bevel=0.02)]
    # The dial on the chest, glowing, with its hands and twelve brass studs.
    fy = body.front(0, 1.2) - 0.05
    coat += [cyl(p + "DialRim", 0.22, 0.05, (0, fy, 1.2), rot=rad(90, 0, 0), segs=28, bevel=0.015, m=m["brass"]),
             cyl(p + "Dial", 0.19, 0.02, (0, fy - 0.03, 1.2), rot=rad(90, 0, 0), segs=28, bevel=0.0, m=m["dial"]),
             box(p + "HandH", (0.02, 0.01, 0.12), (0.03, fy - 0.045, 1.24), rot=(0, 0.6, 0), bevel=0.0, m=m["dark"]),
             box(p + "HandM", (0.016, 0.01, 0.17), (-0.04, fy - 0.05, 1.26), rot=(0, -0.45, 0), bevel=0.0, m=m["dark"])]
    for k in range(12):
        a = math.tau * k / 12
        coat.append(sphere(f"{p}Stud{k}", 0.014, (math.cos(a) * 0.165, fy - 0.045, 1.2 + math.sin(a) * 0.165), m=m["brass"], segs=6, rings=4))
    for s in (1, -1):
        coat.append(patch(f"{p}Lapel{s}", t, (s * 0.26, body.front(s * 0.26, 1.3), 1.3), (0.14, 0.03, 0.36), m["shirt"], rot=(0, s * 0.3, 0), bevel=0.02))
        coat.append(cyl(f"{p}Chain{s}", 0.012, 0.3, (s * 0.15, body.front(s * 0.15, 1.02) - 0.03, 1.02), rot=rad(0, 70 * s, 0), segs=6, bevel=0.0,
                        m=m["brass"]))
    parts += bz.bind("Spine", coat)
    # Long coat tails to the knees.
    parts += bz.bind("Hips", [blob(p + "CoatTail", (0, 0.04, 0.32), (0, 0.04, 0.92), [(0, 0.5, 0.36), (0.6, 0.48, 0.34), (1, 0.46, 0.33)],
                                   m["shirt"], n=2.6, r0=0.03, r1=0.03, segs=22, mid=4)])
    parts += hips(p, m["coat"], w=0.78, d=0.54, z0=0.7, belt=m["brass"], buckle=m["brass"])
    # Mutton-chop whiskers and heavy brows.
    whisk = [sphere(f"{p}Chop{s}", 0.09, (s * 0.26, face_y(w, 1.48) + 0.08, 1.48), scale=(0.6, 0.8, 1.5), m=m["cream"], segs=10, rings=6) for s in (1, -1)]
    parts += bz.bind("Head", whisk)
    for side in (1, -1):
        parts += arm(p, side, m, w=0.24, sleeve=m["shirt"], sleeve_len="long", cuff=m["brass"], glove=m["coat"], hand=0.1, out=0.1, curl=0.8, seed=87)
        parts += leg(p, side, m, w=0.26, pants=m["coat"], pants_len="long", foot="boot", shoe=m["coat"], sole=m["iron"], tear=0)
    return parts


def timekeeper_accessories(m):
    p = "TA_"
    w = 0.6
    hat = [cyl(p + "Brim", 0.4, 0.04, (0, HEAD_Y, 1.86), segs=26, bevel=0.01, m=m["hat"]),
           cyl(p + "Crown", 0.27, 0.6, (0, HEAD_Y, 2.18), segs=26, bevel=0.02, m=m["hat"], radius_top=0.3),
           cyl(p + "HatBand", 0.28, 0.08, (0, HEAD_Y, 1.94), segs=26, bevel=0.0, m=m["brass"])]
    for k, (a, r) in enumerate(((0.0, 0.13), (2.3, 0.1), (4.0, 0.08))):
        cx, cy = math.cos(a) * 0.29, HEAD_Y + math.sin(a) * 0.29
        hat.append(cyl(f"{p}HatGear{k}", r, 0.03, (cx, cy, 2.12 + k * 0.1), rot=(0, math.radians(90), a), segs=16, bevel=0.0, m=m["brass"]))
        for j in range(8):
            ta = math.tau * j / 8
            hat.append(box(f"{p}HatTooth{k}_{j}", (0.025, 0.035, 0.03), (cx + math.cos(a) * 0.015, cy + math.sin(a) * 0.015 + math.cos(ta) * (r + 0.01),
                                                                     2.12 + k * 0.1 + math.sin(ta) * (r + 0.01)), rot=(ta, 0, a), bevel=0.0, m=m["brass"]))
    hat.append(sphere(p + "Lamp", 0.06, (0, HEAD_Y - 0.28, 2.0), m=m["cyan"], segs=10, rings=6))
    hat.append(head_band(p + "Goggle", w, 1.72, 1.66, m["coat"], off=0.03, thick=0.02))
    hand = [cyl(p + "Shaft", 0.035, 1.9, (-0.6, -0.3, 0.75), segs=10, bevel=0.01, m=m["brass"]),
            prism(p + "Blade", [(-0.12, 0.0), (0.0, 0.62), (0.12, 0.0), (0.0, -0.08)], 0.05, (-0.6, -0.3, 1.7), rot=rad(90, 0, 0), m=m["brass"]),
            sphere(p + "Pommel", 0.07, (-0.6, -0.3, -0.2), m=m["cyan"], segs=10, rings=6),
            torus(p + "Ring", 0.12, 0.025, (-0.6, -0.3, 1.66), rot=rad(90, 0, 0), m=m["brass"], major_segs=18, minor_segs=5)]
    acc = {
        "Acc_Timekeeper_Hat": bz.bind("Head", hat),
        "Acc_Timekeeper_Hand": bz.bind("ForeArm.R", hand),
    }
    acc.update(faces("Timekeeper", m, w, ("Snarl", "Clench"), tongue=m["red"], lid=m["skin_dark"], brow=m["cream"]))
    return acc


# ---------------------------------------------------------------------------
# The winding key (static; the Automaton's behaviour spins it)
# ---------------------------------------------------------------------------

def build_key():
    reset_scene()
    brass = mat("ClockKeyBrass", "#c99a44", rough=0.3, metal=0.75)
    core = mat("ClockKeyCore", "#ffb347", rough=0.3, emit=4.0)
    # Blender: shaft along +Y (exported as -Z in Godot) from the origin.
    p = [cyl("Shaft", 0.04, 0.34, (0, 0.17, 0), rot=rad(90, 0, 0), segs=10, bevel=0.01, m=brass),
         cyl("Collar", 0.075, 0.06, (0, 0.04, 0), rot=rad(90, 0, 0), segs=14, bevel=0.01, m=brass),
         sphere("Core", 0.09, (0, 0.38, 0), m=core, segs=14, rings=8)]
    for s in (1, -1):
        p.append(torus(f"Bow{s}", 0.13, 0.035, (s * 0.17, 0.4, 0), rot=rad(90, 0, 0), m=brass, major_segs=18, minor_segs=6))
        p.append(sphere(f"BowCore{s}", 0.07, (s * 0.17, 0.4, 0), m=core, segs=10, rings=6))
    save("clock_key", [merge("Key", p)])


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def tin_stomp():
    """The Automaton's clockwork stomp: upright and stiff, short heavy steps,
    arms swinging straight from the shoulder like pistons."""
    d = 0.64

    def arms_fn(ph):
        c, _ = za._cs(ph)
        return za.arms(-22 + 24 * c, -14, -22 - 24 * c, -14, spread=18)
    return za.Gait(0.9, d, 0.72, 0.1, za.walker(d, lean=3, hips_pitch=2, yaw=3, roll=2, sway=0.04, twist=0.4, head=-2, loll=0,
                                                arms_fn=arms_fn), front=0.5, width=0.06, bob=0.06, bob_style="stomp")


def skitter():
    """The Cuckoo's hunched skitter: quick short steps, head bobbing forward,
    wings half-spread."""
    d = 0.55

    def arms_fn(ph):
        c, _ = za._cs(ph)
        return za.arms(18 + 10 * c, -40, 18 - 10 * c, -40, spread=34)
    return za.Gait(0.46, d, 0.7, 0.12, za.walker(d, lean=30, hips_pitch=14, yaw=6, roll=3, sway=0.02, head=-34, loll=4, arms_fn=arms_fn),
                   front=0.45, bob=0.04, crouch=0.06)


def dart():
    """The Cuckoo's dart: flat out, body almost level, wings swept back."""
    def arms_fn(ph):
        c, _ = za._cs(ph)
        return za.arms(60 + 6 * c, -10, 60 - 6 * c, -10, spread=30)
    return za.Gait(0.36, 0.34, 1.0, 0.16, za.runner(lean=42, hips_pitch=20, yaw=5, head=-52, arms_fn=arms_fn), front=0.2, bob=0.03, bob_style="run")


def clock_clips(rig):
    """clock_zombies.glb: Automaton (style "Tin"), Cuckoo (Walk skitter, Run,
    Crouch, Dart), Timekeeper (style "Heavy": stomp, charge, slam, Roar, Throw)."""
    tin = [za.idle(rig, "Idle_Tin", heavy=True), za.gait(rig, "Walk_Tin", tin_stomp()), za.gait(rig, "Run_Tin", za.charge()), za.attack_heavy(rig, "Attack_Tin"),
           za.stagger(rig, "Stagger_Tin", heavy=True), za.emerge(rig, "Emerge_Tin", heavy=True)]
    cuckoo = [za.idle(rig), za.gait(rig, "Walk", skitter()), za.gait(rig, "Run", za.flail_sprint()), za.gait(rig, "Dart", dart()),
              za.crouch(rig), za.attack(rig)]
    heavy = [za.idle(rig, "Idle_Heavy", heavy=True), za.gait(rig, "Walk_Heavy", za.stomp()), za.gait(rig, "Run_Heavy", za.charge()),
             za.attack_heavy(rig), za.throw(rig), za.roar(rig)]
    return tin + cuckoo + heavy + za._common(rig, heavy=True)


def build():
    scene = reset_scene()
    scene.render.fps = bz.FPS
    m = materials()
    armature = bz.build_armature()
    meshes = [
        bz.skin("Outfit_Automaton", automaton(m), armature),
        bz.skin("Outfit_Cuckoo", cuckoo(m), armature),
        bz.skin("Outfit_Timekeeper", timekeeper(m), armature),
    ]
    accessories = {}
    accessories.update(automaton_accessories(m))
    accessories.update(cuckoo_accessories(m))
    accessories.update(timekeeper_accessories(m))
    for name, parts in accessories.items():
        meshes.append(bz.skin(name, parts, armature))
    zombie_anim.bake(armature, clock_clips, "clock_zombies")
    bz.save_zombie("clock_zombies", [armature] + meshes)


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["zombies", "key"]
    if "zombies" in wanted:
        build()
    if "key" in wanted:
        build_key()
