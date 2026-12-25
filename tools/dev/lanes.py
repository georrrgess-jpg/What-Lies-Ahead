#!/usr/bin/env python3
"""Parallel lanes: one git worktree and branch per piece of an update, so
several agents build at once without touching each other's files.

    python3 tools/dev/lanes.py new bow --brief weapon --set ID=bullseye_bow --set NAME="Bullseye Longbow"
    python3 tools/dev/lanes.py new circus --brief map,enemy --set ...      # several templates, in order
    python3 tools/dev/lanes.py status
    python3 tools/dev/lanes.py merge bow claw        # into the current branch, in that order
    python3 tools/dev/lanes.py clean bow claw        # remove merged worktrees and branches

new    makes $WLA_LANES/<name> (default /tmp/wla-lanes) on a new branch
       lane-<name> from HEAD, and writes the lane's brief to
       $WLA_LANES/<name>.brief.md from docs/lanes/<brief>.md (common.md first),
       filling {{KEY}} with each --set KEY=value. Give the agent that brief path.
status one line per lane: commits ahead, files changed, uncommitted files,
       last commit.
merge  merges each lane with --no-ff. Conflicts in the append-only registries
       that still exist (audio/mix.tres dictionaries, Python lists and dicts that
       lanes add entries to) are resolved by keeping both sides; anything else
       stops the merge and is listed for you to resolve.
clean  removes a lane's worktree and deletes its branch (refuses an unmerged one
       unless --force).
"""
import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LANES = os.environ.get("WLA_LANES", "/tmp/wla-lanes")
BRIEFS = os.path.join(ROOT, "docs", "lanes")
# Files where both sides of a conflict are additions to keep (registries lanes append to).
KEEP_BOTH = ("audio/mix.tres", "tools/balance_report.py", "art/blender/audit_weapons.py", "README.md",
             "docs/ECONOMY.md", "tools/economy_probe.gd")


def git(*args, cwd=ROOT, check=True):
    p = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True)
    if check and p.returncode != 0:
        sys.exit(f"lanes: git {' '.join(args)} failed:\n{p.stderr.strip()}")
    return p.stdout.strip()


def cmd_new(a):
    path = os.path.join(LANES, a.name)
    if os.path.exists(path):
        sys.exit(f"lanes: {path} exists")
    os.makedirs(LANES, exist_ok=True)
    git("worktree", "add", "-b", f"lane-{a.name}", path, "HEAD")
    parts = []
    for f in ["common.md"] + [f"{b}.md" for b in (a.brief.split(",") if a.brief else [])]:
        fp = os.path.join(BRIEFS, f)
        if not os.path.exists(fp):
            sys.exit(f"lanes: no brief template {fp}")
        parts.append(open(fp, encoding="utf-8").read())
    text = "\n\n".join(parts)
    values = {"LANE": a.name, "WORKTREE": path, "BRANCH": f"lane-{a.name}"}
    for kv in a.set or []:
        k, _, v = kv.partition("=")
        values[k] = v
    text = re.sub(r"\{\{(\w+)\}\}", lambda m: values.get(m.group(1), m.group(0)), text)
    left = sorted(set(re.findall(r"\{\{(\w+)\}\}", text)))
    brief = os.path.join(LANES, f"{a.name}.brief.md")
    open(brief, "w", encoding="utf-8").write(text)
    print(f"lane {a.name}: worktree {path} on lane-{a.name}; brief {brief}")
    if left:
        print(f"  unfilled in the brief: {', '.join(left)} (edit it or pass --set)")


def lanes():
    out = []
    for line in git("worktree", "list", "--porcelain").split("\n\n"):
        m = re.search(r"^worktree (.+)$", line, re.M)
        b = re.search(r"^branch refs/heads/lane-(.+)$", line, re.M)
        if m and b:
            out.append((b.group(1), m.group(1)))
    return out


def cmd_status(_a):
    rows = lanes()
    if not rows:
        print("no lanes")
    for name, path in rows:
        ahead = git("rev-list", "--count", f"HEAD..lane-{name}")
        changed = len([l for l in git("diff", "--name-only", f"HEAD...lane-{name}").splitlines() if l])
        dirty = len([l for l in git("status", "--porcelain", cwd=path).splitlines() if l])
        last = git("log", "-1", "--format=%cr: %s", f"lane-{name}")[:90]
        print(f"{name:12} {ahead:>3} commits  {changed:>4} files  {dirty:>3} uncommitted  {last}")


def keep_both(path):
    full = os.path.join(ROOT, path)
    s = open(full, encoding="utf-8").read()

    def fix(m):
        a, b = m.group(1), m.group(2)
        if path.endswith(".tres"):
            a = a.rstrip("\n")
            if a and not a.rstrip().endswith(","):
                a = a.rstrip() + ","
            return a + "\n" + b
        return a + b
    s2 = re.sub(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", fix, s, flags=re.S)
    open(full, "w", encoding="utf-8").write(s2)
    return "<<<<<<<" not in s2


def cmd_merge(a):
    if git("status", "--porcelain", "--untracked-files=no"):
        sys.exit("lanes: commit or stash your changes before merging")
    for name in a.names:
        p = subprocess.run(["git", "merge", "--no-ff", f"lane-{name}", "-m", f"Merge lane {name}"], cwd=ROOT, capture_output=True, text=True)
        if p.returncode == 0:
            print(f"merged {name}")
            continue
        conflicted = git("diff", "--name-only", "--diff-filter=U").splitlines()
        rest = []
        for f in conflicted:
            if f in KEEP_BOTH and keep_both(f):
                git("add", f)
                print(f"  {name}: kept both sides in {f}")
            else:
                rest.append(f)
        if rest:
            print(f"lanes: merge of {name} stopped; resolve these, then git commit and merge the rest:\n  " + "\n  ".join(rest))
            sys.exit(1)
        git("commit", "--no-edit")
        print(f"merged {name} (registries resolved by keeping both sides; check them)")


def cmd_clean(a):
    for name in a.names:
        path = dict(lanes()).get(name)
        merged = name in [b.strip().lstrip("*+ ").removeprefix("lane-") for b in git("branch", "--merged").splitlines()]
        if not merged and not a.force:
            print(f"lanes: lane-{name} is not merged; --force to drop it")
            continue
        if path:
            git("worktree", "unlock", path, check=False)
            git("worktree", "remove", "--force", "--force", path)
        git("branch", "-D", f"lane-{name}")
        brief = os.path.join(LANES, f"{name}.brief.md")
        if os.path.exists(brief):
            os.remove(brief)
        print(f"cleaned {name}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    n = sub.add_parser("new")
    n.add_argument("name")
    n.add_argument("--brief", help="templates in docs/lanes, comma-separated (weapon, map, enemy, ui, system, cosmetics)")
    n.add_argument("--set", action="append", metavar="KEY=VALUE")
    sub.add_parser("status")
    m = sub.add_parser("merge")
    m.add_argument("names", nargs="+")
    c = sub.add_parser("clean")
    c.add_argument("names", nargs="+")
    c.add_argument("--force", action="store_true")
    a = ap.parse_args()
    {"new": cmd_new, "status": cmd_status, "merge": cmd_merge, "clean": cmd_clean}[a.cmd](a)


if __name__ == "__main__":
    main()
