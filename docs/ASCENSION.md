# Ascension ("Star Billing")

A weapon that has reached mastery rank 10 can be **ascended** in the Arsenal. The press is
free, takes nothing away and gives the weapon a star. A weapon holds up to five.

| Star | Billing | Lifetime XP it takes | Tokens on the press | Star Power |
| --- | --- | --- | --- | --- |
| I | Opening Act | 28,000 (rank 10) | 250 | +2% |
| II | Crowd Favourite | 56,000 | 500 | +4% |
| III | Main Attraction | 84,000 | 750 | +6% |
| IV | Showstopper | 112,000 | 1,000 | +8% |
| V | Five-Star Act | 140,000 | 1,250 | +10% |
| All-Time Great | prismatic stars | 168,000 (the lap after star V mastered) | none | +10% |

The game's fonts have no star or roman-numeral glyphs: stars are drawn (`StarRow`) and star
numbers are written with capital letters (I, II, III, IV, V).

## Rules

- **Nothing owned resets.** `mastery.<id>.xp` never goes down, `Mastery.rank()` stays 10,
  every `WEAPON_RANK` cosmetic stays owned and `rank_up` never fires again for that weapon.
- **Only the rank on screen starts again.** Every screen shows `Mastery.lap_rank()`: the rank
  of the lap after the stars, read from the lifetime XP less 28,000 per star. The pips, the
  progress bar and the rank chip follow it.
- **XP past the top counts.** A weapon with 31,250 XP ascends to star I and shows rank 3 at
  once (3,250 XP into the lap). A veteran with 140,000 XP can press five times in a row.
- **Star Power**: `+star_damage` per star (2%) on the weapon's hits. See "Star Power" below.
- **Tokens**: the press pays the star (250 / 500 / 750 / 1,000 / 1,250). A rank of a lap
  earned in play pays the usual rank Tokens; ranks that carried XP already covers at the
  press pay nothing.
- **All-Time Great**: five stars and the sixth lap mastered. The stars turn prismatic. There
  is no other reward and nothing more to press.
- The confirm dialog and the Arsenal say plainly that rank 10, every reward and all XP are kept.

## Numbers and where they live

| Number | Where |
| --- | --- |
| Lap length (28,000 XP) | the last entry of `rank_xp` in `data/progression/mastery_curve.tres` |
| Most stars (5) and the billing names | `star_names` in the same file (one name per star) |
| Star Power per star (0.02) | `star_damage` in the same file |
| Star colours | `star_color`, `star_highlight` in the same file |
| Tokens per star | `star_sparks` in `data/progression/economy.tres` (`EconomyRules.star_sparks_for`) |

`star_damage = 0` makes Ascension pure prestige with no other change: the Arsenal drops the
Star Power pill, the confirm dialog and the ceremony drop its line and card.

## Save format

One profile section, written only by the first press (reading never creates it, so an old
save loads unchanged and gains nothing; `SAVE_VERSION` is not bumped):

```json
"sections": {
  "ascension": {
    "stars": { "ion_carbine": 2, "pulse_pistol": 5 },
    "log": [ { "weapon": "ion_carbine", "star": 2, "date": "2026-12-25", "kills": 4310 } ]
  }
}
```

- `stars` is read as `clamp(saved, 0, min(5, xp / 28000))`: a count the weapon's XP does not
  pay for is ignored, so a lap is never negative.
- `log` keeps the last 60 presses: the weapon, the star, the date and the weapon's kills then.
- Weapon ids are stable ids: never rename one that has shipped.

## Code

| Piece | File |
| --- | --- |
| Rules, save, signals | `scripts/autoload/mastery.gd` (the "ascension" block) |
| Curve fields | `scripts/progression/mastery_curve.gd` |
| Requirement kinds 24 and 25 | `scripts/data/requirement.gd` |
| Tokens on the press | `scripts/autoload/wallet.gd` (`_on_ascended`) |
| Star Power on hits | `scripts/player/weapon_controller.gd` (`damage_scale_of`, `_apply_hits`) |
| The drawn star | `scripts/ui/kit/star_row.gd` (`StarRow`) |
| Mastery widget | `scripts/progression/ui/tier_meter.gd` (`TierMeter`), `rank_badge.gd` (`RankBadge`); `RankPips.make` and `TierBadge.new` are the old constructors, kept as wrappers |
| Arsenal | `scripts/ui/arsenal/arsenal_details.gd` (ASCEND, star line, pill), `arsenal_card.gd` (stars, ASCEND tag), `arsenal_stats.gd` (boosted figures), `scripts/ui/arsenal_page.gd` (G / pad X) |
| Confirm dialog | `scripts/ui/arsenal/ascension_confirm.gd` |
| Ceremony | `scripts/ui/arsenal/ascension_ceremony.gd` (signals `settled`, `finished`) |
| In a run | `scripts/ui/hud_widgets/progression_hud.gd` (toasts, award-feed line), `scripts/progression/ui/prog_toasts.gd`, `scripts/weapons/weapon_slots.gd` (chips), `scripts/ui/kill_popup.gd` (star), `scripts/cosmetics/ascension_plaque.gd` (inspect) |
| Results, Career, plates | `scripts/ui/results.gd`, `scripts/progression/ui/career_cards.gd`, `scripts/ui/career_page.gd`, `scripts/ui/menu_home.gd`, `scripts/ui/menu_play.gd`, `scripts/ui/locker_page.gd`, `scripts/cosmetics/player_card.gd` |
| Sounds | `tools/audio_packs/ascension.py`, `audio/mix.d/ascension.tres` (`prog_ascend_*`) |

`Mastery` API: `stars(id)`, `total_stars()`, `best_stars()`, `lap_xp(id)`, `lap_rank(id)`,
`lap_progress(id)`, `can_ascend(id)`, `ready_count()`, `is_all_time_great(id)`,
`damage_scale(id)`, `star_power_percent(n)`, `billing(star)`, `standing(id)`,
`plate_note(id)`, `star_rewards(id, star)`, `ascend(id)`.

Signals: `lap_rank_up(weapon, rank, stars)` (a rank of a lap after a star, in play),
`lap_mastered(weapon, stars)` (the shown rank reached the top in play: ready to ascend, or
All-Time Great when `stars` is 5), `ascended(weapon, stars)` (the press).

### Star Power

`WeaponController.damage_scale_of(data)` returns `Mastery.damage_scale(data.id)`
(1 + `star_damage` x stars) and `_apply_hits` multiplies the hit by it, so every weapon mode
that reports hits takes it, melee included. Area weapons that deal their own damage
(`lava_lampoon_puddle.gd`, `twister_vortex.gd`) read the same function. Burn and shatter
damage are not scaled. The Arsenal shows the boosted figures (the two damage tiles in gold)
and a gold `STAR POWER +N%` pill; `tools/balance_report.py --stars=N` prints the table as it
hits with N stars.

### Showing a weapon's mastery

Use the shown rank everywhere a rank is drawn:

```gdscript
var meter := TierMeter.make()          # ten pips in tier colours
meter.set_weapon(weapon.id)            # shown rank, progress and stars
var badge := RankBadge.for_weapon(weapon.id, 62.0)
var stars := StarRow.make(22.0, 0)     # 0: only the stars held; -1: five places
stars.set_weapon(weapon.id)
label.text = Mastery.standing(weapon.id)   # "Crowd Favourite · Rank 4"
```

## Adding a star reward

A star reward is a cosmetic with an Ascension requirement and no price. Nothing else is
registered: the confirm dialog counts it, the ceremony deals a card for it (with WEAR IT when
it can be worn), the Locker files it under Mastery and its card shows the star it takes.

1. Add the `.tres` under `data/cosmetics/` (the five billing titles are in
   `data/cosmetics/ascension/`).
2. Give it a requirement:
   - `kind = 24` (`WEAPON_ASCENSION`), `amount = <star>`:
     - `target = &"<weapon id>"`: that weapon at that star;
     - no target on a weapon-slot item (finish, charm, tracer...): each weapon earns it for
       itself at that star;
     - no target on a title or banner: earned once, by the first weapon to reach that star.
   - `kind = 25` (`TOTAL_ASCENSIONS`), `amount = <stars>`: that many stars across all weapons.
3. Leave `price = 0` (a priced item is bought in the Shop; its requirement only opens it).
4. Run `python3 tools/dev/check.py ascension economy`.

A level-gated or rank-gated reward is not a star reward: do not move one onto a star.

## Developer tools and checks

- Settings > developer menu > Weapons: **MASTER** (fills the weapon's lap through the real
  grant) and **STARS n** (steps its stars 0 to 5, raising XP to what the stars need).
- Bots: `--ascension=<0-5>` gives every weapon that many stars for the run (not saved).
- `tools/fixtures/profiles/mastered.json`: weapons ready to ascend, with one to five stars,
  and an All-Time Great. Always pass a copy with `--profile=`.
- `python3 tools/dev/check.py ascension` (also part of `release`): the rules on three saves
  (`tools/ascension_probe.gd`), Star Power through the real hit path
  (`scripts/dev/ascension_run_probe.gd`), and a bot clear of Prize Pier on Standard with
  five stars. The Arsenal probe (`check.py ui`) lays the ASCEND button out at every window
  size, and presses it, cancels, confirms, skips and closes the ceremony.
- Stills: `scripts/dev/ascension_tour.gd` (menus) and `scripts/dev/ascension_run_tour.gd`
  (a run), both through the screenshot harness with `--fixed-fps 30`.
