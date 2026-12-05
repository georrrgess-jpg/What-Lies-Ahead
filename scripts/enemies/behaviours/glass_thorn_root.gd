class_name GlassThornRootBehaviour
extends EnemyBehaviour
## Thorn Shambler (Night Conservatory): a claw that lands drives briars up
## round the player's feet and roots them for `root_seconds` (GlassSnare.root).
## A short grace follows every root, so a pack can hurt but never chain the
## player in place.

@export var root_seconds := 0.7


func on_attack(z: Zombie, hit_player: bool) -> void:
	if hit_player:
		GlassSnare.root(z.target, root_seconds)
