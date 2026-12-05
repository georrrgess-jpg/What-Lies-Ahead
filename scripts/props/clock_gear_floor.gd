class_name ClockGearFloor
extends AnimatableBody3D
## A turning gear floor in the Gearworks (Clockwork Tower): a flat toothed disc
## set flush into the floor that turns about its own upright axis, carrying
## whoever stands on it round with it. It has no walls or lip, so it can only
## carry, never push: a body it carries into a pillar slides along the pillar
## as usual. Its footprint never changes, so the navigation mesh baked over it
## stays true. The hour chime (ClockChime) speeds the gears up and reverses
## them; `pace` eases toward the new rate so nothing is jerked about.

@export var degrees_per_second := 4.0
## Seconds for `pace` to swing fully round (from 1 to -1).
@export var ease_seconds := 1.6

## Multiplier on the turning rate (negative turns the other way).
var pace := 1.0
var _target := 1.0


func _ready() -> void:
	add_to_group("clock_gear")
	sync_to_physics = true


## Eases the turning rate to `multiplier` x the normal rate.
func drive(multiplier: float) -> void:
	_target = multiplier


func _physics_process(delta: float) -> void:
	pace = move_toward(pace, _target, 2.0 / ease_seconds * delta)
	rotate_y(deg_to_rad(degrees_per_second * pace) * delta)
