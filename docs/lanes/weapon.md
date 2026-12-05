## Weapon lane: {{NAME}} (`{{ID}}`)

**Design:** {{DESIGN}}

### Build

1. Clone the closest weapon: `python3 tools/dev/clone.py weapon {{FROM}} {{ID}} --name "{{NAME}}" --prefix {{PREFIX}} --level {{LEVEL}}`.
   It copies the data, mode, view, reload, model script and sound pack, and writes
   `art/blender/audit_entries/{{ID}}.py`, `audio/mix.d/{{ID}}.tres` and, if needed,
   `tools/balance_plugins/{{ID}}.py`.
2. Model: rework `art/blender/build_weapons_{{ID}}.py`, then `bpy art/blender/build_weapons_{{ID}}.py`.
   Follow the node contract at the top of `art/blender/weapon_kit.py`. Hands come from
   `art/blender/hand_kit.py` `grip_hand(...)` (human scale 0.8). See "Hands" below.
3. Behaviour in the mode script, motion in the view script, the reload in the reload
   script (see `docs/CONTENT_GUIDE.md` Weapons). A special inspect uses the view's
   `inspect_*` hooks; a rare one is welcome.
4. Sounds: rework `tools/audio_packs/{{ID}}.py`, then `python3 tools/gen_audio.py {{ID}}`;
   keep them in the house loudness band (`python3 tools/sound_audit.py`).
5. Numbers: compare with the weapons unlocked near level {{LEVEL}} in
   `python3 tools/balance_report.py`; if the mode changes the maths, model it in
   `tools/balance_plugins/{{ID}}.py`.
6. Unlock: the `.tres` requirement. A level-gated weapon takes that level's current reward:
   find it (`grep -rn "amount = {{LEVEL}}" data/cosmetics/progression`), move it to the Shop
   (price per `docs/ECONOMY.md`, remove its level requirement) and report its id for the
   lead's `MovedRewards` batch.

### Hands (the most common rework)

- The forearm runs from the wrist back toward the player's elbow, never away from the camera.
- Fingers close round the grip without cutting into it; the thumb sits on the far side.
- Check four angles (`check.py` makes the `hands` sheet) and crop each hand at full size.
- Held straight: the barrel (or arrow) points at the crosshair at rest and aimed; keep
  `view_rotation_degrees` small. Look at it at field of view 60 and 100 as well.

### Done when

`python3 tools/dev/check.py weapon={{ID}}` passes (sights, Arsenal, bot clears on Standard,
balance row) and you have looked at the fp, hands and reload sheets, an inspect strip
(`scripts/dev/inspect_strip.gd`) and the gimmick in action at full size.
README row for the lead: `| {{NAME}} | <slot> | <niche> | <unlock> | <notes> |`.
