# Running a big update (the lead's playbook)

The lead plans, starts the lanes, merges, verifies and releases. Lanes build. Keep the
lead's own context small: read lane reports and check summaries, not lane files.

## 1. Plan (before any lane starts)

- Turn the request into pieces that do not share files: one lane per weapon, map, monster
  set, menu area or system. A system other lanes depend on (a new slot, a new mode) goes in
  the first wave on its own, and the lanes that use it start from its merged result.
- For each lane write the design in a few lines: what it is, what makes it special, its
  unlock, what "done" looks like. Pick the closest existing piece to clone from.
- Order the waves: at most 3 Godot or Blender processes run at once on a machine, so run
  4-6 lanes per wave; put map lanes (the heaviest renders and bot runs) across waves.

## 2. Start the lanes

```bash
python3 tools/dev/lanes.py new bow --brief weapon --set ID=bullseye_bow --set NAME="Bullseye Longbow" \
    --set FROM=rail_lancer --set PREFIX=bb --set LEVEL=41 --set DESIGN="..."
```

Give each lane agent its brief path (`/tmp/wla-lanes/<name>.brief.md`), the commit
attribution lines and a deadline. Model: the session's model at high effort; a lane that only
follows an existing pattern (cosmetics, data) can run on a smaller model.

## 3. While they run

`python3 tools/dev/lanes.py status` shows progress without reading any files. Answer lane
questions; do not do lane work yourself.

## 4. Merge and verify

```bash
python3 tools/dev/lanes.py merge bow claw ringmaster map1 ...
python3 tools/dev/check.py release weapon=bullseye_bow level=map1 ...   # every new piece
```

Then the lead's own edits: README rows, `scripts/economy/moved_rewards.gd` (a new batch for
moved level rewards), difficulty or economy changes. Look at each lane's key images yourself
at full size before release.

## 5. Release and clean up

```bash
git push -u origin <branch>
bash tools/dev/release.sh v0.25.0
python3 tools/dev/lanes.py clean bow claw ringmaster map1 ...
```

Report to the owner: what shipped, with links, what was checked, and what was not.
