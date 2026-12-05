## Monster lane: {{NAME}} (`{{ID}}`)

**Design:** {{DESIGN}}

### Build

1. Data: `python3 tools/dev/clone.py enemy {{FROM}} {{WORLD}}/{{ID}} --name "{{NAME}}"`, then set
   its health, speed, damage, score, tickets and xp against the enemies of the same world.
2. Look: a model on the shared 11-bone zombie rig, built like the world casts
   (`art/blender/zombie_kit.py` bodies, faces and accessories; clips from
   `art/blender/zombie_anim.py` `bake()`), see `docs/CONTENT_GUIDE.md` Enemies. A silhouette
   that reads at 20 m is the first requirement.
3. Behaviour: an `EnemyBehaviour` script (`scripts/enemies/behaviours/`) with the hooks it
   needs; a wind-up must report `is_winding_up()` so the HUD warns about it, and a ranged
   attack uses `EnemyProjectile.launch(...)` (slow, dodgeable).
4. Sounds: voice, attack and telegraph in a pack under the `enemy_*` mix categories
   (`audio/mix.d/<pack>.tres`).
5. Bosses: the alpha and boss-rank code (`scripts/enemies/behaviours/alpha_boss.gd`,
   `boss_*`), with phases, weak points and a clear tell before each big attack.

### Done when

It appears in a wave set, a bot clear of that level passes (`check.py level=<level>`), and
you have looked at it at full size: idle, walking, attacking, its tell, dying, and a crowd
of it in game.
