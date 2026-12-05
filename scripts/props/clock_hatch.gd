class_name ClockHatch
extends Node3D
## A cuckoo hatch in the Gearworks' walls: a little carved house front with
## two doors. Cuckoos (ClockCuckooBehaviour) pick a hatch near the player and
## burst out of it; the doors fly open with a call, then swing shut. The node
## stands on the floor in front of the wall, facing into the room (+Z).

@export var call_sound: StringName = &"clock_cuckoo_call"
## Seconds the doors stay open.
@export var open_seconds := 1.4

var _doors: Array[Node3D] = []
var _tween: Tween
## Msec time of the last pop, so two cuckoos do not share a hatch at once.
var last_pop := -100000


func _ready() -> void:
	add_to_group("clock_hatch")
	for name_ in ["DoorL", "DoorR"]:
		var d := find_child(name_, true, false) as Node3D
		if d:
			_doors.append(d)


## True when no cuckoo has used this hatch in the last `seconds`.
func is_free(seconds: float) -> bool:
	return Time.get_ticks_msec() - last_pop > int(seconds * 1000.0)


## Throws the doors open (a cuckoo comes out), then shuts them.
func pop() -> void:
	last_pop = Time.get_ticks_msec()
	Sfx.play_at(call_sound, global_position + Vector3.UP * 2.0, 2.0, randf_range(0.95, 1.08), 30.0)
	if _doors.size() < 2:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel()
	_tween.tween_property(_doors[0], "rotation:y", deg_to_rad(-110.0), 0.12)
	_tween.tween_property(_doors[1], "rotation:y", deg_to_rad(110.0), 0.12)
	_tween.chain().tween_interval(open_seconds)
	_tween.chain().tween_property(_doors[0], "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_doors[1], "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
