extends RefCounted
## Stills of the throwables in a real level, for looking at full size: run by
## the screenshot harness in a staged wave with the reference zombies,
##
##   godot --path . --resolution 1600x900 -- --shot=/tmp/live.png --shot-scene=level \
##       --shot-run=res://scripts/dev/throw_live.gd [--shot-items=a,b]
##
## For each throwable (fresh zombies each time) it holds THROW at the crowd and
## saves <shot>_<id>_windup.png (the HUD card, the arc and its landing ring, the
## gun dipped), lets go and saves <id>_throw.png mid-animation, then the effect
## as it plays: <id>_effect.png (and the decoy's crowd, <id>_lure.png). Last,
## at the open station, <shot>_refill.png (the refill notice), and off it,
## <shot>_refilled.png (the card back with its charges).

## Where the staged crowd stands (screenshot.gd's reference zombies).
const CROWD := Vector3(1.6, 0.0, 8.4)
## The staged zombies walk at this speed for the snare and the decoy.
const WALK := 1.6

var _shot: Node
var _director: RunDirector
var _player: Player


func run(shot: Node, director: RunDirector) -> void:
	_shot = shot
	_director = director
	_player = director.player
	_player.set_physics_process(true)
	_player.controls_enabled = true
	var ctrl := _player.get_node("ThrowController") as ThrowController
	var wanted := String(shot._arg("items", "")).split(",", false)
	for t in ThrowableCatalog.all():
		if not wanted.is_empty() and not String(t.id) in wanted:
			continue
		await _one(ctrl, t)
	_shot._stage_station(_director, _player, true)
	await _shot._snap("refill", 20)
	# Walked off: the card is back with its pips full.
	_shot._stage_station(_director, _player, false)
	await _shot._snap("refilled", 30)


func _one(ctrl: ThrowController, t: ThrowableData) -> void:
	for z in _director.alive_enemies():
		if is_instance_valid(z):
			z.queue_free()
	_director._alive.clear()
	await _shot._wait(2)
	_shot._stage_zombies(_director, _player)
	var walkers := t.effect == ThrowableData.Effect.SNARE or t.effect == ThrowableData.Effect.DECOY
	for z in _director.alive_enemies():
		var anim := z.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and walkers:
			anim.play()
		z.speed = WALK if walkers else 0.0
	ctrl.set_throwable(t)
	_player.health = 100.0
	_player.health_changed.emit(100.0, 100.0)
	var target := CROWD
	if t.effect == ThrowableData.Effect.DECOY:
		# A decoy lands behind the crowd, in view, so it turns and walks to it.
		target = CROWD + Vector3(0.3, 0.0, 3.0)
	_aim(t, target)
	if not await _press(ctrl):
		push_error("throw_live: %s never started a throw" % t.id)
		return
	await _seconds(ThrowView.DRAW_TIME + ThrowView.WIND_TIME + 0.15)
	_aim(t, target)
	await _shot._snap("%s_windup" % t.id, 1)
	Input.action_release(ThrowController.ACTION)
	# Mid-animation: the arm whipping through, the item about to leave the hand.
	await _seconds(0.03)
	await _shot._snap("%s_throw" % t.id, 0)
	# The item leaves the hand a moment later; then the effect as it plays out.
	# Counted in physics steps (game time): a slow software renderer runs
	# fewer of them per second of wall time.
	var steps := 0
	while not _flying() and steps < 120:
		await _shot.get_tree().physics_frame
		steps += 1
	while _flying() and steps < 900:
		if t.effect == ThrowableData.Effect.DECOY and _lured() >= 2:
			await _seconds(1.2)
			await _shot._snap("%s_lure" % t.id, 0)
			break
		await _shot.get_tree().physics_frame
		steps += 1
	while _flying() and steps < 900:
		await _shot.get_tree().physics_frame
		steps += 1
	# The blast at its peak; the snare once it has set; the stun once the flash
	# has faded, so the stunned crowd and its marks show.
	var after := {ThrowableData.Effect.SNARE: 1.2, ThrowableData.Effect.FLASH: 0.5}
	await _seconds(after.get(t.effect, 0.12))
	await _shot._snap("%s_effect" % t.id, 0)
	await _seconds(0.8)


## Looks at `target` with the pitch that lands a full throw on it.
func _aim(t: ThrowableData, target: Vector3) -> void:
	var to := target - _player.camera.global_position
	var flat := Vector2(to.x, to.z).length()
	var pitch := ThrowBot._pitch_for(t, flat, to.y) - deg_to_rad(t.throw_lift)
	_player.set_look(atan2(-to.x, -to.z), pitch)


## Presses THROW on a physics step (where the controller reads it) until the
## hold has begun; false when it never does.
func _press(ctrl: ThrowController) -> bool:
	for attempt in 10:
		await _shot.get_tree().physics_frame
		Input.action_press(ThrowController.ACTION)
		for i in 6:
			await _shot.get_tree().physics_frame
			if ctrl.busy():
				return true
		Input.action_release(ThrowController.ACTION)
	return false


func _flying() -> bool:
	for n in _player.get_parent().get_children():
		if n is ThrownItem:
			return true
	return false


func _lured() -> int:
	var count := 0
	for z in _director.alive_enemies():
		var s := z.get_node_or_null(ThrowStatus.NODE_NAME) as ThrowStatus
		if s and s.lure_target != null:
			count += 1
	return count


## Waits `s` seconds of game time (physics steps: the throw's hold, its flight
## and its fuse all run on them).
func _seconds(s: float) -> void:
	for i in ceili(s * Engine.physics_ticks_per_second):
		await _shot.get_tree().physics_frame
