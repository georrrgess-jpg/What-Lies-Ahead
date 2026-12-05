class_name ClockChime
extends Node3D
## The Gearworks' twist ("midnight_chime"): the tower strikes the hour. Every
## `interval` seconds of that wave the great bell tolls (a HUD call, the bell
## swings), every gear floor and the works overhead run backward at speed for
## `rush_seconds`, and the horde surges with the chime. Between tolls the
## tower runs as usual. Outside the twist the bell tolls once as each wave
## begins. Listens to the run director, so it stays calm behind the menu.

const TWIST := &"midnight_chime"

@export var interval := 15.0
@export var rush_seconds := 5.0
## Gear pace while the chime rushes them (negative = backward).
@export var gear_rush := -3.0
## Chase-speed multiplier for the horde while the chime rings.
@export var horde_rush := 1.3
@export var toll_sound: StringName = &"clock_bell_toll"

var _director: RunDirector
var _bell: Node3D
var _active := false
var _time := 0.0
var _rush := 0.0
var _swing := 0.0


func _process(delta: float) -> void:
	if _director == null:
		_director = get_tree().get_first_node_in_group("run_director") as RunDirector
		if _director:
			_director.wave_started.connect(_on_wave_started)
			_director.wave_cleared.connect(func(_n: int, _t: int) -> void: _set_active(false))
			_director.state_changed.connect(func(s: RunDirector.State) -> void:
				if s != RunDirector.State.WAVE:
					_set_active(false))
			_bell = get_parent().find_child("GreatBell", true, false) as Node3D
		return
	if _active:
		_time += delta
		if _time >= interval:
			_time = 0.0
			_toll(true)
	if _rush > 0.0:
		_rush -= delta
		if _rush <= 0.0:
			_drive(1.0)
	_swing = maxf(0.0, _swing - delta * 0.35)
	if _bell:
		_bell.rotation.x = deg_to_rad(14.0) * _swing * sin(Time.get_ticks_msec() * 0.004)


func _physics_process(_delta: float) -> void:
	if _director == null or _rush <= 0.0:
		return
	for z in _director.alive_enemies():
		if is_instance_valid(z) and z != _director.boss:
			z.speed_multiplier *= horde_rush


func _toll(rush: bool) -> void:
	Sfx.play(toll_sound, 0.0)
	_swing = 1.0
	if not rush:
		return
	_rush = rush_seconds
	_drive(gear_rush)
	_director.notice.emit("THE HOUR STRIKES — THE GEARS RUN BACKWARD", &"bad")


func _drive(multiplier: float) -> void:
	for node in get_tree().get_nodes_in_group("clock_gear"):
		if node.has_method("drive"):
			node.drive(multiplier)


func _set_active(on: bool) -> void:
	_active = on
	if not on and _rush > 0.0:
		_rush = 0.0
		_drive(1.0)


func _on_wave_started(_number: int, _total: int, _banner: String) -> void:
	var wave := _director.current_wave()
	_set_active(wave != null and wave.twist == TWIST)
	_time = interval * 0.4
	_toll(false)
