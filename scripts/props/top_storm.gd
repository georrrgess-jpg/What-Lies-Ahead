class_name TopStorm
extends Node
## The Grand Ring's storm. Rain lashes the grounds all night (never inside the
## big top: the rain's shelters cover the tent) and lightning flickers over
## the canvas with thunder. In a wave whose twist is `downpour` the storm
## breaks: the rain sheets down, the fog closes in round the tent, the
## moonlight dims and the strikes come close together, so the yard and the
## alley turn into murk while the lit rings stay readable. It eases off once
## the wave is won. Listens to the run director, so it stays calm behind the
## main menu (light rain only).

const TWIST := &"downpour"

## Rain in normal waves and in the downpour (0..1, JungleRain amount).
@export var rain := 0.45
@export var downpour_rain := 1.0
## Seconds for the downpour to build or ease off.
@export var transition := 4.0
@export var downpour_fog_density := 0.022
@export var downpour_fog_color := Color(0.16, 0.17, 0.24)
@export var downpour_sun_energy := 0.35
## Seconds between lightning strikes (random in this range), normal and in the downpour.
@export var lightning_gap := Vector2(9.0, 18.0)
@export var downpour_lightning_gap := Vector2(3.5, 7.5)
@export var thunder_sound: StringName = &"jungle_thunder"

var _director: RunDirector
var _storm := 0.0
var _target := 0.0
var _environment: Environment
var _sun: DirectionalLight3D
var _base := {}
var _flash := 0.0
var _next_strike := 6.0
var _started := false


## Takes its own copy of the environment on the first frame, after the
## Cannonade has taken its copy (a shallow one, so the sky stays shared).
func _setup() -> void:
	var we := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		we.environment = we.environment.duplicate()
		_environment = we.environment
		_base["fog_density"] = _environment.fog_density
		_base["fog_color"] = _environment.fog_light_color
		_base["ambient"] = _environment.ambient_light_energy
	_sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	if _sun:
		_base["sun_energy"] = _sun.light_energy


func _process(delta: float) -> void:
	if not _started:
		_started = true
		_setup()
		_apply()
	if _director == null:
		_director = get_tree().get_first_node_in_group("run_director") as RunDirector
		if _director:
			_director.wave_started.connect(_on_wave_started)
			_director.wave_cleared.connect(func(_n: int, _t: int): _target = 0.0)
	var next := move_toward(_storm, _target, delta / transition)
	_flash = maxf(0.0, _flash - delta * 3.0)
	_next_strike -= delta
	if _next_strike <= 0.0:
		_strike()
	if next != _storm or _flash > 0.0:
		_storm = next
		_apply()


func _on_wave_started(_number: int, _total: int, _banner: String) -> void:
	var wave := _director.current_wave()
	_target = 1.0 if wave and wave.twist == TWIST else 0.0
	if _target > 0.0:
		_next_strike = 1.5


func _strike() -> void:
	var gap := lightning_gap.lerp(downpour_lightning_gap, _storm)
	_next_strike = randf_range(gap.x, gap.y)
	_flash = 1.0 if randf() < 0.5 + 0.4 * _storm else 0.6
	Sfx.play(thunder_sound, -4.0 + 3.0 * _storm, randf_range(0.86, 1.04))


func _apply() -> void:
	var k := ease(_storm, -1.6)
	var flash := _flash * _flash
	if _environment:
		_environment.fog_density = lerpf(_base["fog_density"], downpour_fog_density, k)
		_environment.fog_light_color = (_base["fog_color"] as Color).lerp(downpour_fog_color, k).lerp(Color(0.8, 0.86, 1.0), flash * 0.5)
		_environment.ambient_light_energy = _base["ambient"] + flash * 1.1
	if _sun:
		_sun.light_energy = lerpf(_base["sun_energy"], downpour_sun_energy, k) + flash * 1.6
	get_tree().call_group("jungle_rain", "set_amount", lerpf(rain, downpour_rain, k))
