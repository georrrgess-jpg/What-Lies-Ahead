## Cosmetics lane: {{NAME}}

**Design:** {{DESIGN}}

An item is a `.tres` in `data/cosmetics/<folder>/`, found by folder scan. Only a new *look*
needs a shared file (a pattern number, an effect name, a reticle, a charm mesh, an operator
model), so lanes are split by slot, never by theme: you own the registries of your slots
({{SLOTS}}) and no others.

### Build, per slot

Copy the nearest existing item, give it its id, name, rarity, `sort_order` (your range:
{{SORT}}), requirement or price, and a description that says what moves when it is Epic or
above. Then, for a new look:

- **Finish:** a recipe in `params` (flat paint, `shader` + `shader_params`, `sheen`,
  `pulse`). A new shader includes `finish_common.gdshaderinc`, computes
  `lp = print_xform(VERTEX)` and ends with `PRINT_LAYER` (Prize Prints print on it), and is
  listed in `scripts/cosmetics/rarity_code.gd` (`PATTERN_MOTION`, `STILL_SHADERS` or
  `SHADER_MOTION`). Empty `colors` on a shader finish keep each weapon's own colours.
  Sheet: `gdx --resolution 1440x810 --script res://tools/finish_sheet.gd -- <out.png> --finishes=a,b --weapons=x,y [--time --dark --zoom]`.
- **Title:** the `.tres` only. **Banner:** an existing `style` or `pattern` with new colours,
  or a new `style` case in a banner shader (`scripts/cosmetics/banner_view.gd` ranges).
  Sheet: `gdx --script res://tools/fx_gallery.gd -- --mode=banners`.
- **Cell:** `animate` or `fx`; a new fx is a number in `CELL_FX`
  (`scripts/player/weapon_cosmetics.gd`) and a case in `art/shaders/cell_fx.gdshaderinc`.
- **Charm, decal:** a function in `art/blender/build_cosmetics.py` (`CHARMS`) or a sticker in
  `art/blender/decal_art.py` (`ART_STICKERS`) plus its emblem; `bpy art/blender/build_cosmetics.py`,
  `gd --import`; charms must pass `gd --script res://tools/weapon_charm_stress.gd`.
- **Sight:** an existing optic with a new reticle (`PATTERNS` in
  `scripts/weapons/sights/weapon_sights.gd`, a case in `art/shaders/sight_reticle.gdshaderinc`);
  check with `tools/ads_audit.gd -- --sights=<id>`. New optics and new glove kit shapes
  rebuild every weapon model: not in a lane that runs beside weapon lanes.
- **Gloves:** the 12 kits and the patterns in `weapon_cosmetics.gd` (`PATTERNS`) and
  `art/shaders/skin_glove.gdshader`.
- **Kill effect:** a name in `EFFECTS` (`scripts/cosmetics/kill_effects.gd`), its function,
  an icon case in `scripts/cosmetics/icons/kill_effect_art.gd`, its sound in your own
  `tools/audio_packs/<pack>.py` with `audio/mix.d/<pack>.tres`.
- **Tracer:** a name in `PATTERNS` (`scripts/cosmetics/tracer_styles.gd`), a case in
  `art/shaders/tracer_pattern.gdshader`, an icon case in `icons/tracer_art.gd`.
- **Operator:** a builder in your own file imported by `art/blender/build_operators.py`;
  `bpy art/blender/build_operators.py <id>` and `--audit`; `tools/operator_sheet.gd` lineup
  and clips; the first-person arms at four angles.

### Rarity is a promise (`docs/CONTENT_GUIDE.md`, the Rarity Code)

Rare is a still design; Epic moves; Legendary moves and reacts to kills; Mythic is a
showpiece. `python3 tools/dev/check.py rarity` enforces it. A showpiece that does not earn
its rarity on a full-size sheet is cut to the rarity it does earn.

### Done when

`python3 tools/dev/check.py boot ui economy rarity` passes (`sound` too if you added
sounds), and you have looked at every new item at full size: finishes on a pistol, a long
gun and a melee weapon, lit and dark, at two times; cards for every slot
(`scripts/dev/rarity_card_sheet.gd`); icons (`tools/icon_gallery.gd`); effects in motion
(`tools/fx_gallery.gd`). Report the item list (id, name, slot, rarity, how it is earned).
