#!/usr/bin/env python3
"""Starts new content from the closest existing piece: copies its source files
under new names (ids, CamelCase class names, display names and sound prefixes
renamed throughout), so a lane starts from something that already loads,
plays and passes the checks, and spends its time on what is new.

    python3 tools/dev/clone.py weapon claw_grabber net_launcher --name "Net Launcher" --prefix netl [--level 36]
    python3 tools/dev/clone.py level lava_lagoon glacier_gate --name "Glacier Gate" --world frost_fortress --world-name "Frost Fortress"
    python3 tools/dev/clone.py enemy volcano_isle/lava_fire_dancer frost_fortress/ice_skater --name "Ice Skater"
    add --dry-run to list what would be written.

weapon  copies data/weapons/<src>.tres, every script named after it (mode, view,
        reload and helpers under scripts/), its Blender build script and sound
        pack, and writes starters for the conflict-free registries:
        art/blender/audit_entries/<dst>.py, audio/mix.d/<dst>.tres and (when the
        source has its own maths) tools/balance_plugins/<dst>.py. Models and
        sounds are not copied: build them with the copied scripts.
level   copies the generator tools/build_<src>.gd, data/levels/<src>.tres and
        its wave set, and (with --world) the source's world as a new world and
        its enemies folder (new ids, still on the source's models until you
        build new ones). Run the generator to make scenes/levels/<dst>.tscn.
enemy   copies one EnemyData file under a new id and name.

Generated files (.glb, .blend, .wav, .tscn, .import, .uid) are never copied, and
resource uids are dropped from copied .tres files so they point at the new
files by path. Nothing existing is overwritten. The last lines say what to do next.
"""
import argparse
import glob
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SKIP_EXT = (".glb", ".blend", ".blend1", ".wav", ".ogg", ".png", ".jpg", ".tscn", ".import", ".uid")


def camel(snake):
    return "".join(p[:1].upper() + p[1:] for p in snake.split("_"))


def title(snake):
    return " ".join(p[:1].upper() + p[1:] for p in snake.split("_"))


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


class Plan:
    def __init__(self, dry):
        self.dry, self.files, self.notes = dry, [], []

    def write(self, rel, text):
        full = os.path.join(ROOT, rel)
        if os.path.exists(full):
            sys.exit(f"clone: {rel} already exists; nothing written")
        self.files.append((rel, text))

    def commit(self):
        for rel, text in self.files:
            print(("would write " if self.dry else "wrote ") + rel)
            if not self.dry:
                full = os.path.join(ROOT, rel)
                os.makedirs(os.path.dirname(full), exist_ok=True)
                with open(full, "w", encoding="utf-8") as f:
                    f.write(text)
        if self.notes:
            print("\nNext:\n  " + "\n  ".join(self.notes))


def renamer(pairs):
    """Replaces every (old, new) pair, longest old first, in one pass."""
    pairs = [(a, b) for a, b in pairs if a and a != b]
    pairs.sort(key=lambda p: -len(p[0]))
    rx = re.compile("|".join(re.escape(a) for a, _ in pairs)) if pairs else None
    table = dict(pairs)

    def go(text):
        text = re.sub(r' uid="uid://[^"]*"', "", text)
        return rx.sub(lambda m: table[m.group(0)], text) if rx else text
    return go


def sound_prefix(tres_text):
    for key in ("fire_sound", "melee_swing_sound", "reload_sound", "equip_sound"):
        m = re.search(rf'^{key} = &"([a-z0-9]+)_', tres_text, re.M)
        if m:
            return m.group(1)
    return None


def clone_weapon(a, plan):
    src, dst = a.src, a.dst
    tres = f"data/weapons/{src}.tres"
    if not os.path.exists(os.path.join(ROOT, tres)):
        sys.exit(f"clone: no {tres}")
    text = read(tres)
    old_name = re.search(r'^display_name = "([^"]*)"', text, re.M).group(1)
    old_prefix = sound_prefix(text)
    new_prefix = a.prefix or dst.split("_")[0][:5]
    pairs = [(src, dst), (camel(src), camel(dst)), (old_name, a.name or title(dst)), (old_name.upper(), (a.name or title(dst)).upper())]
    if old_prefix:
        pairs += [(f'&"{old_prefix}_', f'&"{new_prefix}_'), (f'"{old_prefix}_', f'"{new_prefix}_')]
    base = renamer(pairs)

    def go(t):
        t = base(t)
        # Sound names everywhere (def clw_fire() in the pack, "clw_" rules, &"clw_grab" calls).
        return re.sub(rf"\b{old_prefix}_", f"{new_prefix}_", t) if old_prefix else t
    new = go(text)
    if a.level:
        new = re.sub(r"(\[sub_resource[^\]]*\]\nscript = [^\n]*\nkind = )\d+\namount = \d+",
                     lambda m: f"{m.group(1)}1\namount = {a.level}", new, count=1)
    m = re.search(r"^sort_order = (\d+)", new, re.M)
    if m:
        new = new.replace(m.group(0), f"sort_order = {int(m.group(1)) + 1}", 1)
    plan.write(f"data/weapons/{dst}.tres", new)
    # Every script and helper named after the weapon.
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "**", f"*{src}*"), recursive=True)) + \
            sorted(glob.glob(os.path.join(ROOT, "art", "blender", f"build_weapons_{src}*.py"))) + \
            sorted(glob.glob(os.path.join(ROOT, "tools", "audio_packs", f"{src}*.py"))):
        rel = os.path.relpath(path, ROOT)
        if rel.endswith(SKIP_EXT) or os.path.isdir(path):
            continue
        out = os.path.join(os.path.dirname(rel), os.path.basename(rel).replace(src, dst))
        plan.write(out, go(read(rel)))
    # Starters for the conflict-free registries.
    audit_src = read("art/blender/audit_weapons.py")
    block = re.findall(rf'^(?:WEAPONS\.append\("{src}"\)|(?:CELLS|JOINTS|HOLDS|SIGHT_TUBE)\["{src}"\] = .*?)(?=\n[A-Z#]|\n\n)', audit_src, re.M | re.S)
    entry = f'# The {a.name or title(dst)} (cloned from {src}): fix JOINTS / HOLDS to the new model\'s parts.\nWEAPONS.append("{dst}")\n'
    entry += "\n".join(go(b) for b in block if not b.startswith("WEAPONS.append")) + "\n"
    plan.write(f"art/blender/audit_entries/{dst}.py", entry)
    plan.write(f"audio/mix.d/{dst}.tres",
               '[gd_resource type="Resource" script_class="SoundMix" load_steps=2 format=3]\n\n'
               '[ext_resource type="Script" path="res://scripts/data/sound_mix.gd" id="1"]\n\n[resource]\n'
               'script = ExtResource("1")\nsound_category = Dictionary[StringName, StringName]({\n'
               f'&"{new_prefix}_": &"weapon"\n}})\nsound_trim_db = Dictionary[StringName, float]({{\n}})\n')
    if re.search(rf'"{src}"|{src.upper()}|mode_kind\(w\) == "', read("tools/balance_report.py")) and src in read("tools/balance_report.py"):
        plan.write(f"tools/balance_plugins/{dst}.py",
                   f'"""Balance model of the {a.name or title(dst)} (see README.md). The source weapon ({src}) has its own\n'
                   'branch in tools/balance_report.py: write this weapon\'s maths here."""\n\n\ndef notes(w, br):\n'
                   f'\treturn None\n')
    plan.notes += [
        f"bpy art/blender/build_weapons_{dst}.py          # build art/models/{dst}.glb (then rework the model)",
        f"python3 tools/gen_audio.py {dst}                    # the sound pack (sounds named {new_prefix}_*)",
        f"python3 tools/dev/check.py weapon={dst}             # sights, arsenal, bot clears, sheets",
        "Set its unlock, sort_order, role text and numbers in the .tres; the lead adds the README row.",
    ]


def find_world(level_id):
    for path in glob.glob(os.path.join(ROOT, "data", "worlds", "*.tres")):
        if f"data/levels/{level_id}.tres" in read(os.path.relpath(path, ROOT)):
            return os.path.splitext(os.path.basename(path))[0]
    return None


def clone_level(a, plan):
    src, dst = a.src, a.dst
    lv = f"data/levels/{src}.tres"
    if not os.path.exists(os.path.join(ROOT, lv)):
        sys.exit(f"clone: no {lv} (Endless maps: clone their generator by hand, see docs/ENDLESS.md)")
    old_name = re.search(r'^display_name = "([^"]*)"', read(lv), re.M).group(1)
    pairs = [(src, dst), (camel(src), camel(dst)), (old_name, a.name or title(dst))]
    src_world = find_world(src)
    if a.world:
        if not src_world:
            sys.exit(f"clone: no world lists {src}")
        wtext = read(f"data/worlds/{src_world}.tres")
        old_wname = re.search(r'^display_name = "([^"]*)"', wtext, re.M).group(1)
        pairs += [(src_world, a.world), (old_wname, a.world_name or title(a.world))]
        # New enemy ids (the wave sets name enemies by id).
        prefix = a.enemy_prefix or a.world.split("_")[0][:5]
        enemy_ids = {}
        for path in sorted(glob.glob(os.path.join(ROOT, "data", "enemies", src_world, "*.tres"))):
            eid = os.path.splitext(os.path.basename(path))[0]
            head, _, rest = eid.partition("_")
            enemy_ids[eid] = f"alpha_{prefix}" if head == "alpha" else f"{prefix}_{rest or eid}"
        pairs += list(enemy_ids.items())
    go = renamer(pairs)
    for rel in (f"tools/build_{src}.gd", lv, f"data/levels/{src}_waves.tres"):
        if os.path.exists(os.path.join(ROOT, rel)):
            plan.write(rel.replace(src, dst), go(read(rel)))
    if a.world:
        w = go(read(f"data/worlds/{src_world}.tres"))
        m = re.search(r"^sort_order = (\d+)", w, re.M)
        if m:
            w = w.replace(m.group(0), f"sort_order = {int(m.group(1)) + 5}", 1)
        plan.write(f"data/worlds/{a.world}.tres", w)
        for eid, new_id in enemy_ids.items():
            plan.write(f"data/enemies/{a.world}/{new_id}.tres", go(read(f"data/enemies/{src_world}/{eid}.tres")))
        plan.notes.append(f"The enemies in data/enemies/{a.world}/ still use the source models: build new ones (art/blender/build_*_zombies.py) and point model_scene at them.")
    plan.notes += [
        f"xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_{dst}.gd   # writes scenes/levels/{dst}.tscn (with a renderer, never --headless)",
        f"python3 tools/dev/check.py level={dst}              # spawns, stuck walkers, a bot clear, a screenshot",
        "Then make it new: layout, props, palette, music, loading tips, key art (tools/capture_keyart.gd).",
    ]


def clone_enemy(a, plan):
    src_rel = f"data/enemies/{a.src}.tres"
    if not os.path.exists(os.path.join(ROOT, src_rel)):
        sys.exit(f"clone: no {src_rel}")
    sid = os.path.basename(a.src)
    did = os.path.basename(a.dst)
    text = read(src_rel)
    old_name = re.search(r'^display_name = "([^"]*)"', text, re.M)
    pairs = [(sid, did)] + ([(old_name.group(1), a.name or title(did))] if old_name else [])
    plan.write(f"data/enemies/{a.dst}.tres", renamer(pairs)(text))
    plan.notes.append(f"Give it its own look (model_scene / outfit) and behaviours; then python3 tools/dev/check.py boot")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("kind", choices=["weapon", "level", "enemy"])
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--name")
    ap.add_argument("--prefix", help="weapon: the new sound prefix (default: the id's first word)")
    ap.add_argument("--level", type=int, help="weapon: unlock at this player level")
    ap.add_argument("--world", help="level: also clone the source's world as this new world id")
    ap.add_argument("--world-name")
    ap.add_argument("--enemy-prefix", help="level --world: prefix of the new enemy ids")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    for v in (a.dst,):
        if not re.fullmatch(r"[a-z0-9_/]+", v):
            sys.exit("clone: ids are lower_snake_case")
    plan = Plan(a.dry_run)
    {"weapon": clone_weapon, "level": clone_level, "enemy": clone_enemy}[a.kind](a, plan)
    plan.commit()


if __name__ == "__main__":
    main()
