class_name ClockSpinner
extends Node3D
## A piece of the Clockwork Tower's works that turns steadily about one of its
## own axes: the ceiling gears, the clock face's hands, the escapement wheel.
## Purely visual (no collision). The hour chime speeds the works up through
## `pace` (group "clock_gear").

@export var axis := Vector3.UP
@export var degrees_per_second := 6.0
## Start angle (degrees), so neighbouring gears mesh.
@export var start_degrees := 0.0

## Multiplier on the turning rate (the chime raises and reverses it).
var pace := 1.0
var _target := 1.0
var _base := Basis()
var _angle := 0.0


func _ready() -> void:
	add_to_group("clock_gear")
	_base = basis
	_angle = start_degrees


## Eases the turning rate to `multiplier` x the normal rate.
func drive(multiplier: float) -> void:
	_target = multiplier


func _process(delta: float) -> void:
	pace = move_toward(pace, _target, 1.25 * delta)
	_angle = fposmod(_angle + degrees_per_second * pace * delta, 360.0)
	basis = _base * Basis(axis.normalized(), deg_to_rad(_angle))
