# Lane {{LANE}}

You build one piece of an update in your own git worktree, `{{WORKTREE}}`
(branch `{{BRANCH}}`). Other lanes build other pieces at the same time; the lead
merges every lane, runs the release checks and publishes. Read `CLAUDE.md` at the
repository root first: it has the project's layout, conventions and tools.

## Setup (once)

```bash
cd {{WORKTREE}}
source tools/dev/env.sh                     # GODOT, BPY, gd/gdx/bpy helpers (all queue for a machine slot)
cp -r "$(git rev-parse --git-common-dir)/../.godot" . 2>/dev/null || true   # reuse the main import cache
python3 tools/dev/check.py boot             # imports and boots: must pass before you change anything
```

## How to work

- Start from the closest existing piece with `python3 tools/dev/clone.py ...` instead of
  writing from scratch, then make it new.
- Check with `python3 tools/dev/check.py <suites>` (it runs in parallel, prints PASS/FAIL per
  check and lists the images to look at). Do not run probes by hand unless a check fails
  and you need its log.
- Judge visuals on full-size images or crops (`python3 tools/dev/sheet.py` for sequences,
  `--crop` for hands and sights). Never sign anything off from a thumbnail.
- Stay in your own files. New weapons, sounds and audits go in their own registry files
  (`art/blender/audit_entries/`, `audio/mix.d/`, `tools/balance_plugins/`), never the shared
  tables. If you must touch a shared script, make a small additive change at the end of a
  section and list it in your report.
- Do not edit `README.md`, `scripts/run/difficulty.gd` or `scripts/economy/moved_rewards.gd`:
  give the lead the lines instead.
- Never install or download anything. Scratch files go in `/tmp/{{LANE}}/`; delete big ones.

## Commits

Commit in your worktree at each milestone (never `.godot/` or `build/`). Do not push or merge.
Messages end with exactly the attribution lines the lead gives you.

## Report (300 words at most)

Branch and last commit; what you built (files); each check's result (paste the
`check.py` summary); the images you looked at (paths); shared files touched; README rows
or other lines for the lead; what is not verified, stated plainly.
