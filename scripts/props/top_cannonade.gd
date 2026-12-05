extends "res://scripts/props/cove_barrage.gd"
## The Grand Ring's twist ("cannonade", the Cannonade wave): the circus
## cannons on the north and south galleries open up on the rings. It works
## like Skull Harbor's Broadside (each shot is marked by a growing ring, the
## gun booms and the ball arcs in as the ring fills; see cove_barrage.gd),
## with the Big Top's own call to start it.

const CANNONADE := &"cannonade"


func _init() -> void:
	# The circus cannons fire a little slower and lighter than the galleon's
	# guns: the Cannonade wave has Cannon Clowns in it too.
	interval = Vector2(3.2, 4.4)
	damage = 4.0


func _on_wave_started(_number: int, _total: int, _banner: String) -> void:
	var wave := _director.current_wave()
	_active = wave != null and wave.twist == CANNONADE
	_cool = 2.5
	if _active:
		Sfx.play(&"top_cannonade_call")

