## System lane: {{NAME}}

**Design:** {{DESIGN}}

### Build

- Find the system's neighbours first (`docs/CONTENT_GUIDE.md`, the autoloads in
  `scripts/autoload/`, the run director in `scripts/run/`) and extend them; data goes in
  resources under `data/`, discovered by folder scan, not hard-coded lists.
- Saves: new profile data lives in `Profile.section("<name>")` (JSON types only); old
  saves must load unchanged (test with `tools/fixtures/profiles/fresh.json` and
  `level40.json`).
- Input actions go in `project.godot` with keyboard, mouse and pad bindings, and appear in
  the controls list in settings.
- Add a bot or probe path that exercises the system headless (see `scripts/dev/dev_driver.gd`
  for the bot, `tools/*_probe.gd` for probes) and wire it into `tools/dev/check.py` as a suite.

### Done when

`python3 tools/dev/check.py boot ui economy` passes, the system's own probe passes, a bot
clear of Prize Pier on Standard passes with it in use, and you have looked at it in game at
full size (HUD, feedback, menus).
