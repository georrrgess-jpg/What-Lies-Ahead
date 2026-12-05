class_name BossBarbellThrow
extends BossStrikeZones
## The Strongman's dumbbell toss: the usual pattern of telegraphed ground
## strikes (BossStrikeZones), each one an iron dumbbell hurled from his hand on
## a high arc that lands exactly as its ring fills. Read the rings, not the
## dumbbells.

## Where the dumbbell leaves his hand, in the model's space (before body_scale).
@export var hand := Vector3(-0.6, 2.1, 0.2)
@export var apex := 5.0


func _place(z: Zombie, i: int) -> void:
	super._place(z, i)
	var zone := z.get_parent().get_child(z.get_parent().get_child_count() - 1) as BossZone
	if zone == null:
		return
	var from := z.global_transform * (hand * z.data.body_scale)
	TopLobbed.throw(z.get_parent(), from, zone.global_position + Vector3.UP * 0.35, telegraph, apex, TopLobbed.Kind.DUMBBELL)
