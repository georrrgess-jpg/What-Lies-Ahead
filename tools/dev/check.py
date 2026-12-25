#!/usr/bin/env python3
"""One command for the project's checks: runs them in parallel (each Godot or
Blender process waits for a free slot in tools/dev/slot_run.sh) and prints one
PASS / FAIL line per check, with the log of every check kept on disk.

    python3 tools/dev/check.py                       # the core suite: boot, ui, economy
    python3 tools/dev/check.py boot ui               # named suites
    python3 tools/dev/check.py weapon=ringmaster     # one weapon (sights, arsenal, bot clears, sheets)
    python3 tools/dev/check.py level=endless_studio  # one level (spawns, stuck walkers, a bot run)
    python3 tools/dev/check.py release               # everything a release needs
    python3 tools/dev/check.py --list                # what each suite runs

Options: --out DIR (default /tmp/wla-check/<time>), --difficulty ID (bot runs,
default standard), --bot-levels a,b (weapon bot levels, default
prize_pier,lava_lagoon), --endless-wave N (an Endless bot run passes at wave N,
default 10), --no-import (skip the import step; use it only right after one).

Exit status 0 when every check passed. Suites:
  boot      import the project, then boot the menu and play a level for a few
            seconds: any SCRIPT ERROR or parse error fails it
  ui        the menu layout probe (every screen at five sizes) and the Arsenal probe
  economy   economy_probe and print_probe
  sound     the sound audit of every pack (tools/sound_audit.py)
  weapon=ID ads_audit of the weapon with every sight, its balance-report row,
            bot clears with it on --bot-levels, and contact sheets (fp, hands,
            reload) to look at
  level=ID  spawn probe, stuck probe, the invisible-wall scan (colliders with
            nothing drawn on them, listed for review), a bot run (clear, or
            Endless to --endless-wave) and a screenshot
  release   boot, ui, economy, ascension, sound and a bot clear of Prize Pier on Standard
  ascension the Ascension rules (tools/ascension_probe.gd) on a fresh save, a
            level-40 save and a save that holds stars, Star Power through the
            real hit path (scripts/dev/ascension_run_probe.gd) and a bot clear
            of Prize Pier on Standard with five stars (--ascension=5)
  throwables  the grip audit of every throwable and pose (tools/throw_grip_audit.gd),
            the frame strips and grip sheets to look at (tools/throw_sheet.gd,
            then sheet.py), and a bot clear of Prize Pier on Standard throwing
            every throwable in turn (--throws=all)
  cap       the level cap of 100: each test profile (fresh, level50, veteran,
            level40) from load to menu with scripts/dev/cap_probe.gd (its level,
            the Tokens the cap rise pays once, the LEVEL CAP 100 card, the
            Career road in chapters), the layout probe part way up the road
            (level 69) and a bot clear of Prize Pier that levels up to 70
"""
import argparse
import datetime
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import threading
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEV = os.path.join(ROOT, "tools", "dev")
PROFILES = os.path.join(ROOT, "tools", "fixtures", "profiles")


def env():
    """GODOT / BPY wrappers and the real programs, as tools/dev/env.sh finds them."""
    out = subprocess.run(["bash", "-c", f"source '{DEV}/env.sh' >/dev/null 2>&1; echo \"$GODOT_REAL|$BPY_REAL\""],
                         capture_output=True, text=True).stdout.strip().split("|")
    if not out[0]:
        sys.exit("check: Godot not found. Run: bash tools/dev/setup.sh (or set GODOT_REAL)")
    e = dict(os.environ)
    e["GODOT_REAL"], e["BPY_REAL"] = out[0], out[1] if len(out) > 1 else ""
    return e


class Check:
    """One process to run and how to read its log."""

    def __init__(self, name, cmd, passed, timeout=1500, render=False, profile=None, info=None, after=None):
        self.name, self.cmd, self.passed, self.timeout = name, cmd, passed, timeout
        self.render, self.profile, self.info, self.after = render, profile, info, after
        self.result, self.detail, self.seconds, self.log = None, "", 0.0, ""


def godot(args, render=False, fixed_fps=None, resolution=None):
    cmd = [os.path.join(DEV, "godot_slot.sh"), "--audio-driver", "Dummy", "--path", ROOT]
    if render:
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24"] + cmd + ["--rendering-driver", "opengl3"]
    else:
        cmd.insert(1, "--headless")
    if fixed_fps:
        cmd += ["--fixed-fps", str(fixed_fps)]
    if resolution:
        cmd += ["--resolution", resolution]
    return cmd + args


def has(pattern, group_check=None):
    """A pass test: the last line matching `pattern`; optional check on its groups."""
    rx = re.compile(pattern)

    def test(log):
        m = None
        for line in log.splitlines():
            mm = rx.search(line)
            if mm:
                m = mm
        if not m:
            return False, "no result line"
        ok = group_check(m) if group_check else True
        return ok, m.group(0)[:160]
    return test


def no_script_errors(log):
    errors = [l for l in log.splitlines() if "SCRIPT ERROR" in l or "Parse Error" in l or "Failed to load script" in l]
    return (not errors, errors[0][:160] if errors else "no script errors")


# --- lane whip ---
def _is_melee(weapon_id):
    """True for a weapon whose data says slot_class = "melee"."""
    with open(os.path.join(ROOT, "data", "weapons", weapon_id + ".tres")) as f:
        return re.search(r'^slot_class\s*=\s*"melee"', f.read(), re.M) is not None
# --- end lane whip ---


def level_file(level_id):
    for p in (f"data/levels/{level_id}.tres", f"data/endless/{level_id}.tres"):
        if os.path.exists(os.path.join(ROOT, p)):
            return p
    return None


def suites(args, out):
    s = {}
    imp = Check("import", godot(["--import"]), lambda log: (True, "imported"), timeout=1200)
    s["boot"] = [
        Check("boot menu", godot(["--quit-after", "600"]), no_script_errors, timeout=600, profile="veteran"),
        Check("boot level", godot(["--fixed-fps", "60", "--", "--autoplay=clear", "--level=prize_pier", "--max-seconds=20"]),
              no_script_errors, timeout=600, profile="level40"),
    ]
    s["ui"] = [
        Check("layout probe", godot(["--", "--shot=" + os.path.join(out, "layout.png"), "--shot-scene=menu",
                                     "--shot-run=res://scripts/dev/ui_layout_probe.gd"]),
              has(r"\[layout\] DONE (\d+) screens, (\d+) problems", lambda m: m.group(2) == "0"), timeout=2400, profile="level40"),
        Check("arsenal probe", godot(["--", "--shot=" + os.path.join(out, "arsenal.png"), "--shot-scene=arsenal",
                                      "--shot-run=res://scripts/dev/arsenal_probe.gd"]),
              has(r"\[arsenal\] DONE (\d+) checks, (\d+) failed", lambda m: m.group(2) == "0"), timeout=1500, profile="fresh"),
    ]
    s["economy"] = [
        Check("economy probe", godot(["--script", "res://tools/economy_probe.gd"]), has(r"\[probe\] (ALL PASSED|.*FAIL.*)", lambda m: "ALL PASSED" in m.group(0)), timeout=600),
        Check("print probe", godot(["--script", "res://tools/print_probe.gd"]), has(r"\[prints\] (ALL PASSED|.*FAIL.*)", lambda m: "ALL PASSED" in m.group(0)), timeout=600),
    ]
    s["sound"] = [
        Check("sound audit", [sys.executable, os.path.join(ROOT, "tools", "sound_audit.py")], _sound_summary, timeout=900,
              info="flagged sounds are advice: compare with the last release"),
    ]

    def bot(level, weapon, difficulty, name):
        a = ["--", "--autoplay=clear", f"--level={level}", f"--difficulty={difficulty}"]
        if weapon:
            a.append(f"--weapon={weapon}")
        return Check(name, godot(["--fixed-fps", "60"] + a),
                     has(r"\[dev\] RESULT victory=(\w+).*?min_hp=(\d+)", lambda m: m.group(1) == "true"), timeout=1500, profile="level40")

    sheets = os.path.join(out, "throw_sheets")
    compose = []
    for item in sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "data", "throwables")) if f.endswith(".tres")):
        d = os.path.join(sheets, item)
        compose.append(shlex.join([sys.executable, os.path.join(DEV, "sheet.py"), os.path.join(sheets, f"grip_{item}.png"),
                                   os.path.join(d, "grip_*.png"), "--cols", "3", "--width", "2160"]))
        for fov in (60, 72, 100):
            compose.append(shlex.join([sys.executable, os.path.join(DEV, "sheet.py"), os.path.join(sheets, f"strip_{item}_fov{fov}.png"),
                                       os.path.join(d, f"fov{fov}_*.png"), "--cols", "5", "--width", "2400"]))
    s["throwables"] = [
        Check("throwables: grip audit", godot(["--script", "res://tools/throw_grip_audit.gd"], render=True),
              has(r"\[grip\] RESULT (\d+) checks, (\d+) failed", lambda m: m.group(2) == "0"), timeout=900),
        Check("throwables: sheets", ["bash", "-c", shlex.join(godot(["--resolution", "960x540", "--script", "res://tools/throw_sheet.gd", "--", sheets], render=True))
                                     + " && " + " && ".join(compose) + " && echo " + shlex.quote(f"[throwsheet] SHEETS {sheets}")],
              has(r"\[throwsheet\] SHEETS (.+)"), timeout=1500, info="look at them (grip_<id>.png, strip_<id>_fov<N>.png)"),
        Check("throwables: bot prize_pier", godot(["--fixed-fps", "60", "--", "--autoplay=clear", "--level=prize_pier", "--difficulty=standard", "--throws=all"]),
              _throw_bot, timeout=1500, profile="level40"),
    ]
    wear = "fin_jackpot,cell_prism,charm_crown,sightx_gemcut,decal_holo_heart,glove_golden"
    s["rarity"] = [
        Check("rarity audit", godot(["--script", "res://tools/rarity_audit.gd"]),
              has(r"\[rarity\] RESULT (\d+) items, (\d+) violations", lambda m: m.group(2) == "0"), timeout=600),
        Check("rarity: bot prize_pier (Legendary kit)", godot(["--fixed-fps", "60", "--", "--autoplay=clear", "--level=prize_pier",
                                                                "--difficulty=standard", "--wear=" + wear]),
              _rarity_bot, timeout=1500, profile="level40"),
    ]
    # The level cap of 100 (update 30): each test profile from load to menu
    # (level, Tokens paid once, the LEVEL CAP 100 card, the Career road), the
    # menus laid out part way up the road, and a clear that levels up past 50.
    s["cap"] = [
        Check(f"cap: {name} loads at {level}", godot(["--", "--shot=" + os.path.join(out, f"cap_{name}.png"), "--shot-scene=menu",
                                                      "--shot-run=res://scripts/dev/cap_probe.gd", f"--shot-fixture={name}",
                                                      f"--shot-expect={level},{paid},{card}"]),
              has(r"\[cap\] DONE (\d+) checks, (\d+) failed", lambda m: m.group(2) == "0"), timeout=1500, profile=name)
        for name, level, paid, card in (("fresh", 1, 0, 0), ("level50", 50, 0, 1), ("veteran", 69, 6950, 1), ("level40", 100, 22375, 1))
    ] + [
        Check("cap: layout probe at level 69", s["ui"][0].cmd, s["ui"][0].passed, timeout=2400, profile="veteran"),
        Check("cap: bot prize_pier levels up to 70", godot(["--fixed-fps", "60", "--", "--autoplay=clear", "--level=prize_pier", "--difficulty=standard"]),
              has(r"\[dev\] RESULT victory=(\w+).*? level=(\d+)", lambda m: m.group(1) == "true" and int(m.group(2)) >= 70), timeout=1500, profile="veteran"),
    ]
    # Ascension (docs/ASCENSION.md): the rules on an old save, a level-40 save and a save
    # that holds stars; Star Power through the real hit path; a bot clear with five stars.
    def ascension_rules(profile):
        return Check(f"ascension: rules ({profile} save)", godot(["--script", "res://tools/ascension_probe.gd"]),
                     has(r"\[ascension\] DONE (\d+) checks, (\d+) failed", lambda m: m.group(2) == "0"), timeout=600, profile=profile)
    s["ascension"] = [
        ascension_rules("fresh"), ascension_rules("level40"), ascension_rules("mastered"),
        Check("ascension: star power (hit path)", godot(["--fixed-fps", "60", "--", "--shot=" + os.path.join(out, "starpower.png"), "--shot-scene=level",
                                                         "--shot-zombies=0", "--shot-run=res://scripts/dev/ascension_run_probe.gd"]),
              has(r"\[starpower\] DONE (\d+) checks, (\d+) failed", lambda m: m.group(2) == "0"), timeout=900, profile="level40"),
        Check("ascension: bot prize_pier (5 stars)", godot(["--fixed-fps", "60", "--", "--autoplay=clear", "--level=prize_pier", "--difficulty=standard",
                                                            "--weapon=ion_carbine", "--ascension=5"]),
              _ascension_bot, timeout=1500, profile="level40"),
    ]
    s["release"] = s["boot"] + s["ui"] + s["economy"] + s["ascension"] + s["sound"] + [bot("prize_pier", None, "standard", "bot prize_pier")]
    for item in args.suites:
        if item.startswith("weapon="):
            w = item.split("=", 1)[1]
            if not os.path.exists(os.path.join(ROOT, "data", "weapons", w + ".tres")):
                sys.exit(f"check: no data/weapons/{w}.tres")
            sheets = os.path.join(out, "sheets_" + w)
            lst = [
                Check(f"{w}: sights (ads_audit)", godot(["--script", "res://tools/ads_audit.gd", "--", f"--out={out}/ads_{w}", f"--weapons={w}"],
                                                         render=True, fixed_fps=60, resolution="960x540"),
                      has(r"\[ads\] (\d+) combinations, (\d+) failed", lambda m: m.group(2) == "0"), timeout=1800),
                Check(f"{w}: balance row", [sys.executable, os.path.join(ROOT, "tools", "balance_report.py")],
                      lambda log, w=w: _balance_row(log, w), timeout=120),
                Check(f"{w}: arsenal probe", s["ui"][1].cmd, s["ui"][1].passed, timeout=1500, profile="fresh"),
            ]
            # --- lane whip: a melee weapon carries no sight (the Locker offers it none) ---
            if _is_melee(w):
                lst[0] = Check(f"{w}: sights (ads_audit)", [sys.executable, "-c", "print('[ads] skipped')"],
                               lambda log: (True, "skipped: a melee weapon carries no sight"), timeout=60)
            # --- end lane whip ---
            for lv in args.bot_levels.split(","):
                lst.append(bot(lv, w, args.difficulty, f"{w}: bot {lv} {args.difficulty}"))
            for mode in ("fp", "hands", "reload"):
                lst.append(Check(f"{w}: sheet {mode}", godot(["--script", "res://tools/weapon_sheet.gd", "--", sheets, f"--mode={mode}", f"--weapons={w}"]
                                                              + (["--tile=640x540"] if mode == "reload" else []), render=True,
                                                              resolution={"fp": "960x540", "hands": "960x540", "reload": "1920x1080"}[mode]),
                                 lambda log, p=os.path.join(sheets, f"{mode}_{w}.png"): (os.path.exists(p), p), timeout=900, info="look at it"))
            s[item] = lst
        elif item.startswith("level="):
            lv = item.split("=", 1)[1]
            lf = level_file(lv)
            if not lf:
                sys.exit(f"check: no data/levels/{lv}.tres or data/endless/{lv}.tres")
            endless = lf.startswith("data/endless/")
            lst = [
                Check(f"{lv}: spawn probe", godot(["--script", "res://tools/spawn_probe.gd", "--", lv]),
                      has(r"\[probe\] done: (\d+) BAD", lambda m: m.group(1) == "0"), timeout=900),
                Check(f"{lv}: stuck probe", godot(["--fixed-fps", "60", "--script", "res://tools/stuck_probe.gd", "--", f"--level={lv}"]),
                      has(r"\[stuck\] RESULT (\d+) walkers, (\d+) stuck", lambda m: m.group(2) == "0"), timeout=1500),
            ]
            lst.append(Check(f"{lv}: invisible walls", godot(["--script", "res://tools/ghost_walls.gd", "--", f"res://scenes/levels/{lv}.tscn", f"{out}/ghost_{lv}.json"], render=True),
                             has(r"\[ghost\] RESULT colliders checked: (\d+), flagged: (\d+)"), timeout=900,
                             info="review: tools/ghost_shots.gd shows each flagged collider"))
            if endless:
                lst.append(Check(f"{lv}: endless bot", godot(["--fixed-fps", "60", "--", "--autoplay=endless", f"--level={lv}", "--weapon=ion_carbine",
                                                              f"--difficulty={args.difficulty}", "--aim-error=2.5", "--max-seconds=900"]),
                                 has(r"ENDLESS RESULT wave=(\d+)", lambda m: int(m.group(1)) >= args.endless_wave), timeout=1500, profile="level40"))
            else:
                lst.append(bot(lv, "ion_carbine", args.difficulty, f"{lv}: bot clear {args.difficulty}"))
            lst.append(Check(f"{lv}: screenshot", godot(["--", f"--shot={out}/shot_{lv}.png", f"--shot-level={lv}", "--shot-frames=45"], render=True, resolution="1600x900"),
                             lambda log, p=f"{out}/shot_{lv}.png": (os.path.exists(p), p), timeout=600, info="look at it", profile="level40"))
            s[item] = lst
    return imp, s


def _rarity_bot(log):
    """A bot clear wearing Legendary items: a victory, and every worn item counted the kills."""
    ok, detail = has(r"\[dev\] RESULT victory=(\w+).*?min_hp=(\d+)", lambda m: m.group(1) == "true")(log)
    tally = re.findall(r"\[dev\] TALLY (.*)", log)
    counts = re.findall(r"(\w+)=(\d+)", tally[-1]) if tally else []
    counted = bool(counts) and all(int(n) > 0 for _, n in counts)
    return ok and counted, (detail[:90] + "  tally " + (tally[-1] if tally else "missing"))[:200]


def _ascension_bot(log):
    """A bot clear with five Ascension stars: a victory, and the weapons held the stars."""
    ok, detail = has(r"\[dev\] RESULT victory=(\w+).*?min_hp=(\d+)", lambda m: m.group(1) == "true")(log)
    held = re.findall(r"\[dev\] ASCENSION stars=(\d+) scale=x([\d.]+)", log)
    return ok and bool(held) and held[-1][0] == "5", (detail[:110] + "  " + (f"stars={held[-1][0]} x{held[-1][1]}" if held else "no ASCENSION line"))[:200]


def _throw_bot(log):
    """A bot clear that won with throws made."""
    won = re.findall(r"\[dev\] RESULT victory=(\w+)", log)
    throws = re.findall(r"\[dev\] throws=(\d+).*", log)
    if not won:
        return False, "no result line"
    count = int(throws[-1]) if throws else 0
    return won[-1] == "true" and count > 0, f"victory={won[-1]} throws={count}"


def _sound_summary(log):
    """The audit ranks sounds against their family; flags are advice, so it passes when it runs."""
    flagged = 0
    families = 0
    for line in log.splitlines():
        m = re.match(r"^([a-z_]+)\s+(\d+)\s+-?[\d.]+\s+[\d.]+\s+\d+\s+[\d.]+\s+[\d.]+\s+(\d+)$", line.strip())
        if m:
            families += 1
            flagged += int(m.group(3))
    return (families > 0, f"{families} families, {flagged} sounds flagged (see log)")


def _balance_row(log, w):
    name = None
    try:
        for line in open(os.path.join(ROOT, "data", "weapons", w + ".tres")):
            if line.startswith("display_name = "):
                name = line.split("=", 1)[1].strip().strip('"')
    except OSError:
        pass
    rows = [l for l in log.splitlines() if name and l.startswith(f"| {name} |")]
    return (bool(rows), " / ".join(r[:110] for r in rows[:2]) if rows else f"no row for {name}")


def run(check, env_vars, out):
    check.log = os.path.join(out, re.sub(r"[^a-z0-9]+", "_", check.name.lower()).strip("_") + ".log")
    cmd = list(check.cmd)
    if check.profile:
        copy = os.path.join(out, "profile_" + re.sub(r"[^a-z0-9]+", "_", check.name.lower()) + ".json")
        shutil.copy(os.path.join(PROFILES, check.profile + ".json"), copy)
        if "--" in cmd:
            cmd.insert(cmd.index("--") + 1, f"--profile={copy}")
        else:
            cmd += ["--", f"--profile={copy}"]
    t0 = time.time()
    try:
        p = subprocess.run(cmd, cwd=ROOT, env=env_vars, capture_output=True, text=True, timeout=check.timeout)
        text = p.stdout + p.stderr
    except subprocess.TimeoutExpired as e:
        text = (e.stdout or b"").decode(errors="replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        text += f"\n[check] TIMED OUT after {check.timeout} s"
    check.seconds = time.time() - t0
    open(check.log, "w").write(text)
    ok, detail = check.passed(text)
    if "[check] TIMED OUT" in text:
        ok, detail = False, f"timed out after {check.timeout} s"
    check.result, check.detail = ok, detail


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suites", nargs="*", default=["boot", "ui", "economy"])
    ap.add_argument("--out", default=None)
    ap.add_argument("--difficulty", default="standard")
    ap.add_argument("--bot-levels", default="prize_pier,lava_lagoon")
    ap.add_argument("--endless-wave", type=int, default=10)
    ap.add_argument("--no-import", action="store_true")
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args()
    out = args.out or os.path.join("/tmp/wla-check", datetime.datetime.now().strftime("%m%d-%H%M%S"))
    os.makedirs(out, exist_ok=True)
    imp, s = suites(args, out)
    if args.list:
        for k, v in s.items():
            print(k + ":", ", ".join(c.name for c in v))
        return 0
    unknown = [x for x in args.suites if x not in s]
    if unknown:
        sys.exit(f"check: unknown suite {unknown}; known: {sorted(s)} plus weapon=ID, level=ID")
    checks, seen = [], set()
    for name in args.suites:
        for c in s[name]:
            if c.name not in seen:
                seen.add(c.name)
                checks.append(c)
    env_vars = env()
    started = time.time()
    if not args.no_import:
        run(imp, env_vars, out)
        print(f"{'PASS' if imp.result else 'FAIL'}  import  ({imp.seconds:.0f} s)", flush=True)
    lock = threading.Lock()

    def worker(c):
        run(c, env_vars, out)
        with lock:
            print(f"{'PASS' if c.result else 'FAIL'}  {c.name}  ({c.seconds:.0f} s)  {c.detail}", flush=True)
    threads = [threading.Thread(target=worker, args=(c,)) for c in checks]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    failed = [c for c in checks if not c.result]
    print(f"\n{len(checks) - len(failed)} of {len(checks)} checks passed in {time.time() - started:.0f} s. Logs: {out}")
    for c in failed:
        print(f"  FAILED {c.name}: {c.detail}  (log {c.log})")
    looks = [f"{c.name}: {c.detail}  ({c.info})" for c in checks if c.info and c.result]
    if looks:
        print("To review by eye:\n  " + "\n  ".join(looks))
    json.dump([{"name": c.name, "passed": c.result, "detail": c.detail, "seconds": round(c.seconds), "log": c.log} for c in checks],
              open(os.path.join(out, "summary.json"), "w"), indent=1)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
