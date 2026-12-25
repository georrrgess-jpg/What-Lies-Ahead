# Content guide: extending What Lies Ahead

Everything below can be added **without editing shared lists**. Content is
discovered by scanning folders at startup (`scripts/autoload/game_data.gd`).
Start new content from the closest existing piece with `python3 tools/dev/clone.py`
and check it with `python3 tools/dev/check.py weapon=<id>` / `level=<id>` (see
`CLAUDE.md` for all the developer tools). A new piece registers in its own files,
never the shared tables: `art/blender/audit_entries/<id>.py` (weapon model audit),
`audio/mix.d/<pack>.tres` (sound categories), `tools/balance_plugins/<id>.py`
(balance maths).

## Folders that are scanned

| Folder | Type | Notes |
| --- | --- | --- |
| `data/weapons/*.tres` | `WeaponData` | Sorted by `sort_order`. `unlock` (Requirement) gates it. `slot_class` picks its loadout slot. |
| `data/enemies/**/*.tres` | `EnemyData` | Use a subfolder per world, e.g. `data/enemies/neon_rooftops/`. |
| `data/worlds/*.tres` | `WorldData` | Sorted by `sort_order`; lists its `LevelData`s. `requirement` gates the world. |
| `data/cosmetics/**/*.tres` | `CosmeticItem` | Skins, finishes, gloves, kill effects, banners, titles... |
| `data/ui/*.tres` | `UiExtension` | Menu pages, HUD widgets, results-screen sections. |
| `data/throwables/*.tres` | `ThrowableData` | The throwable slot (G, pad LB). Sorted by `sort_order`. See Throwables below. |

Stable IDs (`id` fields) are saved in player profiles. Never rename one once
it exists.

## Unlocks: `Requirement`

`scripts/data/requirement.gd`. Kinds: `PLAYER_LEVEL`, `LEVEL_CLEARED`,
`WEAPON_RANK` (an empty `target` means "the weapon this item is equipped
on"), `TOTAL_KILLS`, `BEST_SCORE`, `GRANTED`, `CHALLENGE`, plus `all_of` to chain.
`is_met()` and `describe()` ("Reach player level 5") are all most UIs need.
`WEAPON_ASCENSION` (a weapon's Ascension stars) and `TOTAL_ASCENSIONS` (stars
across all weapons) gate star rewards: see [ASCENSION.md](ASCENSION.md).

## Profile data

`Profile.section("my_system")` returns a dictionary saved with the profile
(JSON types only). Call `Profile.save_profile()` after changes. Existing
sections: `cosmetics` (equipped, seen), `progression` (xp), `unlocks` (granted),
`tallies` (the kill tally of Legendary and Mythic cosmetics, by item id: `KillTally`).

## Events

`Events` autoload: `run_started(director)`, `enemy_killed(enemy, weapon_id,
headshot, points)`, `wave_cleared(wave, total)`, `run_finished(result)`.
`run_finished` fires once per run, including when a run is abandoned from the
pause menu (`result["abandoned"] == true`). `result` is `RunDirector.result()`.

## Progression and mastery

* `Progression` autoload: `level()`, `xp()`, `level_progress()`, `add_xp()`,
  signal `level_up`. Account XP lives in `Profile.section("progression")`.
* `Mastery` autoload: per-weapon `xp/rank/kills`, `total_kills()`,
  `rewards(weapon_id)` (cosmetics gated on that weapon's rank), `grant()`.
  Ranks (10, in Bronze/Silver/Gold/Diamond/Prismatic tiers) come from the shared
  curve in `data/progression/mastery_curve.tres`, copied into every weapon's
  `rank_xp` at startup, so new weapons need no rank table of their own.
  A weapon at rank 10 can be ascended (five stars, [ASCENSION.md](ASCENSION.md)):
  draw a weapon's rank from `Mastery.lap_rank()` / `Mastery.standing()`, with
  `TierMeter`, `RankBadge` and `StarRow`, never from `rank()` (which stays 10).
* Account XP rules (per kill, wave, clear, first clear) and the level curve are in
  `data/progression/rules.tres`; Arcade Tokens payouts and shop prices in
  `data/progression/economy.tres`; contracts are `.tres` files in
  `data/progression/contracts/` and milestones in `data/progression/challenges/`.
  The whole economy, its numbers and the `Wallet` / `ShopCatalog` API are in
  [ECONOMY.md](ECONOMY.md); check a change with `python3 tools/economy_model.py`.

## Cosmetics

* `CosmeticItem` (`scripts/data/cosmetic_item.gd`): `id`, `display_name`,
  `slot`, `weapon_id` (empty = fits all), `rarity`, `requirement`, `colors`,
  `params`, `price` (Arcade Tokens; above 0 puts it in the Shop, and then `requirement`
  only gates the purchase).
* Slots in use: `weapon_finish`, `weapon_cell`, `weapon_decal`, `weapon_charm`,
  `weapon_sight` (per weapon; a sight's model is a glb built by
  `art/blender/build_sights.py`, its reticle and zoom in `params`) and `gloves`, `kill_effect`, `tracer`, `banner`, `title`,
  `avatar` (global). New slots can be added.
* `Cosmetics` autoload: `items_for(slot, weapon_id)`, `is_owned`, `equip`,
  `equipped`, `weapon_loadout(weapon_id)`, `check_new_unlocks()`.
* Weapon models are recoloured by `scripts/player/weapon_cosmetics.gd` via
  their material names: `Shell`, `Trim`, `Cell`, `GunDark`, `GunSteel`,
  `GunPink`, and arms `Glove`, `GloveTip` (finger tips), `GlovePlate`, `Cuff`, `Sleeve`.
  The arms also carry hidden glove shapes (`ArmRKit<Shape>` / `ArmLKit<Shape>`, built by
  `weapon_kit.py` `GLOVE_KITS`: Gauntlet, Fingerless, Tape, Mitten, Circuit, Wraps, Fins, Studs,
  Crystal, Claws, Bell, Frill); a gloves item or operator shows them with `params.kit` (a name or
  a list) and bares the finger tips with `params.fingerless` (`params.skin` colour).
* **The Rarity Code** (`scripts/cosmetics/rarity_code.gd`, `docs/ECONOMY.md`): a rarity
  says what the item does. Common PAINT is still and plain; Rare PATTERN is still, with a
  pattern or a special material (chrome, pearl, glitter); Epic ALIVE moves; Legendary
  REACTIVE moves, reacts to kills and keeps a tally; Mastery EARNED is never sold; Mythic is
  above all. The description says what moves. Ways to make an item move:
  a finish with a moving shader (any shader that reads `TIME`), or `params.sheen` (a colour:
  a band of light travels along the weapon) with `params.sheen_text` (what it looks like,
  for the signboard); a cell with `params.animate` or `params.fx`; a charm with
  `params.twirl` (degrees a second) or a spin; a sight with `params.reticle_motion`
  (`breathe`, `turn`, `glint`); a decal with `params.foil` or the `art/shaders/decal_glint.gdshader`
  shader; gloves and operators with `params.flow` (a speed) and `params.flow_color`.
  Legendary items react on their own (`RarityReaction`); a finish shader with a `pulse`
  uniform can react itself with `params.pulse`. `python3 tools/dev/check.py rarity` audits
  every item against the code: new content must keep it at 0 violations.
* Drawn icons (kill effects, tracers, cells, sights; `CosmeticIcon`) are glossy illustrations
  built with `IconPaint` (`scripts/cosmetics/icon_paint.gd`: outlined gradient shapes with a
  highlight and drop shadow, plus additive glows, flares and beams). A new kill effect or
  tracer style gets its picture as a case in `scripts/cosmetics/icons/kill_effect_art.gd` or
  `tracer_art.gd`: a focal prop caught mid-moment, its motion read from `p.t` (only Epic and
  above move). Cells are the glass tube of `art/shaders/cell_icon.gdshader` (its `params.fx`
  pattern in the liquid); sights are `SightPreview`. Look at every one on the contact sheet:
  `gdx --resolution 1416x1000 --script res://tools/icon_gallery.gd -- --slot=kill_effect --out=/tmp/x.png`.

## UI extensions (`data/ui/*.tres`, type `UiExtension`)

* `MENU_PAGE`: `script_ref` extends `MenuPage` (signals `back`, `open_page(id)`,
  method `refresh()`). Gets a title-screen button when `show_on_title`.
* `HUD_WIDGET`: a `Control` script with `bind(director: RunDirector, player: Player)`.
  Added full-screen on top of the HUD; position yourself with anchors.
* `RESULTS_SECTION`: a script with `static func build(result: Dictionary) -> Control`.

UI style lives in `UiKit` (`scripts/ui/ui_kit.gd`): palette constants,
`label`, `arcade_label`, `button`, `soft_button`, `box`, `progress`.

## Enemies

* `EnemyData.model_scene`: custom model on the shared 11-bone zombie rig. Build
  it like the world casts do: bodies, faces and accessories from
  `art/blender/zombie_kit.py` (body mesh `Outfit_<outfit>`, faces
  `Face_<Outfit>_<Preset>`, accessories `Acc_*` picked through
  `accessory_slots`) and all clips from `art/blender/zombie_anim.py`
  (`zombie_anim.bake()`: Idle, Walk, Run, Attack, Stagger, `Die_*` variants
  including the headshot `Die_HeadPop`, Emerge, plus special clips). `bake()`
  also writes `<model>_clips.tres` with each clip's ground speed and event
  times, which the game uses to match the walk to real speed.
* Look and motion fields: `clip_style` (gait family), `heavy` (heavy deaths,
  attacks and flinch), `head_hit_scale` and `head_guard_mesh` (the head
  hitbox is a capsule on the head bone sized from the head and face meshes),
  `world_outfits` (`EnemyLook` per world: the Tourist and Lifeguard dress for
  each world).
* `EnemyData.behaviours`: `EnemyBehaviour` resources (`scripts/enemies/enemy_behaviour.gd`)
  with hooks `on_ready`, `on_physics` (return true to take over movement),
  `on_hit` (return damage to take), `on_attack`, `on_death`, and optional
  `is_winding_up()` so the HUD threat ring warns about it, and `interrupt()`
  (cancel a windup that has not been released yet; called by a cryo freeze or
  a heavy shotgun stagger through `Zombie.interrupt()`). Example:
  `scripts/enemies/behaviours/ranged_spit.gd`.
* `EnemyProjectile.launch(parent, from, target_pos, speed, damage, color, arc, size, shooter)`
  for slow, dodgeable projectiles.
* Per-enemy tuning: `score`, `tickets`, `xp`, `mass`, `flank_degrees`,
  `enrage_radius`, charge settings, `lunge_speed`.

## Weapons

* `WeaponData` holds all tuning, aiming (`ads_*`), reticle style, recoil,
  viewmodel placement and `reload_style` / `reload_script`.
* `slot_class` is `"primary"` (rifles, shotguns, launchers, beams: loadout slot 1)
  or `"secondary"` (pistols and other sidearms: slot 2). A slot only takes its own
  class (`Loadout.set_slot`), the Arsenal lists each class in its own section
  (PRIMARIES / SECONDARIES), the loadout station cycles only the held slot's
  class, and `--weapon=<id>` puts the weapon in its class's slot and starts with
  it in hand. A new weapon file needs nothing else; the starters are
  `Loadout.STARTERS` (Ion Carbine + Pulse Pistol). Saves with a weapon in the
  wrong slot are repaired when the loadout is read (`Loadout.resolve`).
* Melee weapons (`slot_class = "melee"`, loadout slot 3, `Loadout.MELEE`) swing
  instead of shooting: `MeleeMode` (`scripts/weapons/modes/melee_mode.gd`) is used
  when `mode_script` is empty, or extended by a weapon's own mode (hooks
  `hit_scale`, `struck_zombie`). `damage` / `fire_interval` / `max_range` /
  `knockback` are the light swing; the Melee group (`melee_heavy_damage`,
  `melee_charge_time`, `melee_heavy_time`, `melee_arc_degrees`,
  `melee_max_targets`, `melee_recovery`, `melee_heavy_target_scale`,
  `melee_backstab_scale`, the three sounds) the rest; `move_speed_scale` is its
  mobility, `charge_move_scale` the speed while winding up. Give it
  `magazine_size = 1`, `reserve_start = reserve_max = 0`. Its `view_script`
  extends `MeleeView` (`scripts/weapons/views/melee_view.gd`: swing keys in view
  space, the wind-up, hit shake, the smear from `BladeTip` to `SwingPoint`, an
  equip flourish; `part_motion` for its own parts). Model it laid down like a gun
  (blade or head along +Y, see `art/blender/build_weapons_glow_blade.py`) so the
  Arsenal, Locker and thumbnails show it side-on; no sights, cell or decal (the
  Locker hides those tabs for melee). The Glow Blade is the reference.
* A viewmodel `.glb` follows the node contract documented at the top of
  `art/blender/build_weapons.py` and `art/blender/weapon_kit.py` (Shell, Cell,
  CellHolo, ArmL/ArmR, Muzzle, SightPoint, EjectPoint, VentPoint...). For aiming:
  a `SightMount` empty on the top rail where an optic's base sits, a `SightPoint`
  empty on the eye line of the built-in sights, built-in sight parts named
  `IronSight*` (hidden when an optic is fitted), a `CharmPoint`, and nothing else
  rising into the sight line. `tools/ads_audit.gd` checks every weapon × sight.
* Custom reloads: `reload_script` with `func play(view: WeaponView, d: float)`
  using `view.track / at / glow_ramp / holo_build / solidify / burst /
  hide_part / register_part` (see `weapon_view.gd`).
  A track interpolates transforms the short way round: turn a part a full turn or
  more with `ReloadKeys.spin()` (`scripts/weapons/reloads/reload_keys.gd`).
* Own behaviour: `mode_script`, a script extending `WeaponMode`
  (`scripts/weapons/modes/weapon_mode.gd`): hold the trigger back (spin-up), fly
  its own rounds (`launch`, damage through `WeaponController.strike`), reshape a
  shot's hits (`shape_hits`) and slow the player (`move_scale`). The viewmodel's
  own parts move in its `view_script` (`scripts/weapons/views/`), which can read
  the held weapon's mode (`WeaponController.mode`).

## Throwables

A throwable is a `ThrowableData` (`scripts/data/throwable_data.gd`, a
`WeaponData` with `slot_class = "throwable"`, so the Arsenal's cards, preview
and token purchase work unchanged) in `data/throwables/`. `effect` picks what
it does (`scripts/throwables/throw_effects.gd`: BLAST, SNARE, FLASH, DECOY),
`style` its throw (`ThrowView.POSES`: OVERHAND, LOB, UNDERHAND); `charges`,
`fuse`, `cookable`, `throw_speed` and the effect numbers tune it, and
`stat_tiles` fills the Arsenal's six tiles. One that is bought sets
`token_price` and an `unlock` of kind GRANTED (never a level reward).

The model comes from `art/blender/build_throwables.py`: the item (`Item`) in
a right hand from `hand_kit.grip_hand` at scale 0.8, and `GripShape*` empties
that describe the item's grip (sphere, capsule or ellipsoid). Check every new
one with `python3 tools/dev/check.py throwables`: the grip audit
(`tools/throw_grip_audit.gd`) must pass every pose, and look at the grip
sheets and frame strips it writes.

## Levels

A level scene needs: a baked `NavigationRegion3D`; a `Marker3D` in group
`player_spawn`; `Marker3D`s in group `enemy_spawn`; a loadout station (any
scene using `scripts/props/prize_kiosk.gd` with `Zone`, `Body`, optional
`OpenGlow` nodes, e.g. `scenes/props/kiosk.tscn`); an exit portal
(`scenes/props/portal.tscn`); and a `Node` named `RunDirector` with
`scripts/run/run_director.gd`. Give the root `scripts/run/level_environment.gd`
and add a `WorldEnvironment` and `DirectionalLight3D` named `Sun`. Physics
layers: 1 world, 2 player, 3 enemies, 4 triggers, 5 player-only walls.
The easiest start is a generator like `tools/build_prize_pier.gd`. Run
generators **with a renderer** (`xvfb-run -a godot --rendering-driver opengl3
--path . --script res://tools/<generator>.gd`), never `--headless`: the
headless renderer keeps no MultiMesh instance data, so every MultiMesh in the
saved scene would be empty.

`LevelData` sets the scene, wave set, music (`music` plus a `music_final` loop
for the final wave and extraction), ambience, accent colour, heal item name,
menu camera, loading tips and unlock requirement. After a level's look
changes, re-render its key art with `tools/capture_keyart.gd`.

The wave set (`WaveSet`, `data/levels/<level>_waves.tres`) also holds the
station economy: prices, heal amount, break refill, starting tickets,
overshield (`Player.set_shield`) and damage boost prices and amounts, and the
score paid per leftover ticket.

## Audio

Add a pack file in `tools/audio_packs/` (see the README there) and run
`python tools/gen_audio.py <pack>`. Name sounds with a prefix, and give each
new sound (or prefix) a category in its own mix fragment, `audio/mix.d/<pack>.tres`
(merged over `audio/mix.tres` at startup): the category sets its gain and bus. Categories `impact`, `confirm`, `kill_effect` and `weapon` play
flat even through `Sfx.play_at` (distance falloff worked out once), because
many short 3D players race Godot 4.7's audio mixer; enemy sounds stay 3D.
Check levels with `python3 tools/audio_mix_report.py`.

## Verification tools

`python3 tools/dev/check.py` runs the checks below (and more) in parallel and
prints one PASS/FAIL line each; `--list` shows its suites.

* `godot --headless --path . --fixed-fps 60 -- --autoplay=clear --weapon=<id>`:
  bot plays the first level with that weapon in hand (a secondary rides in slot 2
  and is drawn at the start). Add `--level=<level_id>` for other levels.
* `godot --path . -- --shot=out.png [--shot-level=<id>] [--shot-pos=x,y,z --shot-yaw=deg ...]`:
  staged screenshots (see `scripts/dev/screenshot.gd`).
* `godot --path . --script res://tools/preview_model.gd -- out.png <model>`:
  model contact sheet.
