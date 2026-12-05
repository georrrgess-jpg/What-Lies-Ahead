## Map lane: {{NAME}} (`{{ID}}`)

**Design:** {{DESIGN}}

### Build

1. Clone the closest level (and its world, for a new world):
   `python3 tools/dev/clone.py level {{FROM}} {{ID}} --name "{{NAME}}" --world {{WORLD}} --world-name "{{WORLD_NAME}}"`.
   Endless maps: start from `tools/build_endless_studio.gd` by hand (see `docs/ENDLESS.md`).
2. Make the layout and look new in `tools/build_{{ID}}.gd`, then run it with a renderer:
   `gdx --script res://tools/build_{{ID}}.gd` (never `--headless`: MultiMeshes come out empty).
   Batch repeated props (MultiMesh / `Batch.compound`) and keep draw calls near the existing
   maps' (the bot log prints fps; `tools/perf_probe.gd` for detail).
3. Colliders must match what is drawn. Fit props' colliders to their models
   (`_fitted_collider` in `tools/build_endless_city.gd` is the reference), and wherever an
   invisible player-only wall stops the player, draw why (a railing, a cordon, tape).
4. Waves (`data/levels/{{ID}}_waves.tres`), music and ambience (`tools/audio_packs/`),
   loading tips, heal item, menu camera and key art (`tools/capture_keyart.gd`).
5. New monsters: see the monster section of `docs/lanes/enemy.md`.

### Done when

`python3 tools/dev/check.py level={{ID}}` passes (spawns, stuck walkers, a bot clear on
Standard) and its invisible-wall scan lists nothing you have not checked with
`tools/ghost_shots.gd`. Look at a full-size screenshot from the player's eye in every area,
an overview, each gate, and the Play page entry.
