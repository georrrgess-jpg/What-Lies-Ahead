class_name StarTurnMoon
extends Node3D
## A Star Turn planet that struck a zombie and stayed as its moon
## (StarTurnPlanet._strike).
##
## The one rule: the moon circles its host for ORBIT_TIME at RADII[0] metres,
## one lap every LAP_TIME, and strikes every other zombie it sweeps through
## for STRIKE_DAMAGE (HEAVY_SCALE of it on heavies and bosses), each at most
## once a lap. It never strikes its host, so a lone zombie gets nothing from it.
##
##   three a host   a host carries up to MAX_PER_HOST moons, the second and
##                  third on the wider RADII and spaced round the lap; a
##                  fourth planet takes the oldest one's place
##   shared pace    all the moons on one host together strike any given zombie
##                  at most once per SHARED_COOLDOWN
##   six out        a player has at most MAX_MOONS out: one more retires the oldest
##   the host falls its moons swing to the nearest zombie within HOP_RANGE and
##                  circle it for HOP_ORBIT_TIME (at most MAX_HOPS hops each);
##                  with none to go to, or no hops left, the moon flies off
##                  straight for FLY_RANGE as a piercing shot of FLY_DAMAGE
##   walls          a moon never passes scenery: where its orbit would, it is
##                  held on the host's side of the wall (and drawn smaller),
##                  so it cannot strike through cover
##   the camera     within NEAR_FADE of the camera the moon and its trail fade out
##
## Moons are the level's nodes, not the weapon mode's, so they stay out when
## the player switches weapon (as Jack Pot boxes do). Their hits go through
## the WeaponController like any shot (confirms, kills and mastery for the
## Star Turn, boss_damage_scale on a boss).
## tools/balance_plugins/star_turn.py reads these constants.

const MASK_WORLD := 1
const MAX_MOONS := 6
const MAX_PER_HOST := 3
const MAX_HOPS := 2
## Seconds a moon circles the zombie it struck, and a zombie it hopped to.
const ORBIT_TIME := 5.0
const HOP_ORBIT_TIME := 3.0
const LAP_TIME := 0.8
## Orbit radius (m) of a host's first, second and third moon.
const RADII: Array[float] = [2.0, 2.5, 3.0]
const STRIKE_DAMAGE := 45.0
const HEAVY_SCALE := 0.5
const STRIKE_PUSH := 1.2
const SHARED_COOLDOWN := 0.75
const HOP_RANGE := 8.0
const FLY_RANGE := 12.0
const FLY_DAMAGE := 60.0
const FLY_SPEED := 26.0
const FLY_PUSH := 2.5
## The orbit sits at this height on the host (m, times its body scale) and
## leans by LEAN (rise per metre of radius).
const CHEST := 1.05
const LEAN := 0.1
## How fast a moon settles onto its radius (1/s), its top speed on the way
## (m/s), and how hard it corrects its place round the lap (share of its speed).
const SETTLE := 5.0
const MAX_SPEED := 26.0
const SPACING := 0.3
## A zombie is swept when the moon passes within its body plus REACH (m).
const REACH := 0.25
## The moon is held this far (m) off a wall; squeezed under MIN_SQUEEZE of
## its radius it does not strike.
const WALL_GAP := 0.3
const MIN_SQUEEZE := 0.3
## Camera distance (m) at which the moon is gone, and where it is whole again.
const NEAR_FADE := Vector2(1.0, 1.9)
const BODY_RADIUS := 0.12
const FADE_TIME := 0.25
## The trail: points kept (one per physics frame), width at the moon and at
## the tail (m), opacity.
const TRAIL := 34
const TRAIL_WIDTH := Vector2(0.15, 0.03)
const TRAIL_ALPHA := 0.75
## One pitch per moon for the lap's whum and the knock: the six planets'
## notes (tools/audio_packs/star_turn.py PHRASE: 0, 4, 7, 2, 9, 12 semitones).
const PITCHES: Array[float] = [1.0, 1.26, 1.498, 1.122, 1.682, 2.0]
const LAP_SOUND := &"stt_whum"
const KNOCK_SOUND := &"stt_knock"
const ZING_SOUND := &"stt_zing"
const BREAK_SOUND := &"stt_break"

enum Phase { ORBIT, FLY, FADE }

var weapon: WeaponData
var controller: WeaponController
## Which of the six planets this was (0-5): its look and its pitch.
var index := 0
var host: Zombie
## The moon's place on its host (0-2: which of RADII).
var slot := 0
var hops := 0
var phase := Phase.ORBIT
var _life := 0.0
var _angle := 0.0
var _r := 0.5
var _lift := 0.0
var _lap := 0.0
var _centre := Vector3.ZERO
var _heading := Vector3.FORWARD
var _squeeze := 1.0
var _flown := 0.0
var _fade := 0.0
var _host_id := 0
## Zombie instance id -> physics second this moon last struck it.
var _struck := {}
var _body: StarTurnBody
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
## Trail points relative to _trail_origin (the orbit's centre while circling,
## so the arc travels with the host).
var _points := PackedVector3Array()
var _trail_origin := Vector3.ZERO

static var _live: Array[StarTurnMoon] = []
## Host instance id -> {zombie instance id -> physics second any of that
## host's moons last struck it}.
static var _shared := {}


## The planet `planet_index` of `w` struck `struck` at `at` flying along
## `dir`: it becomes a moon of that zombie, or, if the hit killed it, of the
## nearest zombie round `around` (where the struck one stood), or flies on.
static func capture(owner_controller: WeaponController, w: WeaponData, struck: Zombie, at: Vector3, around: Vector3, dir: Vector3,
		planet_index: int) -> void:
	var level := owner_controller.player.get_parent()
	if level == null:
		return
	var mine := live(owner_controller)
	if mine.size() >= MAX_MOONS:
		mine[0].retire()
	var m := StarTurnMoon.new()
	m.weapon = w
	m.controller = owner_controller
	m.index = planet_index
	var flat := Vector3(dir.x, 0.0, dir.z)
	m._heading = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD
	level.add_child(m)
	m.global_position = at
	m._centre = around + Vector3.UP * CHEST
	m._trail_origin = m._centre
	_live.append(m)
	if is_instance_valid(struck) and not struck.is_dead():
		m._join(struck, ORBIT_TIME)
	else:
		m._host_lost(struck if is_instance_valid(struck) else null)


## `owner_controller`'s moons still out, oldest first.
static func live(owner_controller: WeaponController) -> Array[StarTurnMoon]:
	var out: Array[StarTurnMoon] = []
	for m in _live.duplicate():
		if not is_instance_valid(m):
			_live.erase(m)
		elif m.controller == owner_controller and m.phase != Phase.FADE:
			out.append(m)
	return out


## The moons circling `z`, oldest first.
static func on_host(z: Zombie) -> Array[StarTurnMoon]:
	var out: Array[StarTurnMoon] = []
	for m in _live:
		if is_instance_valid(m) and m.phase == Phase.ORBIT and m.host == z:
			out.append(m)
	return out


func _ready() -> void:
	_body = StarTurnBody.make(index, BODY_RADIUS)
	add_child(_body)
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY


func _exit_tree() -> void:
	_leave_host()
	_live.erase(self)


## Lets the moon go at once (a seventh moon, a fourth on one host, its time up).
func retire() -> void:
	if phase == Phase.FADE:
		return
	_leave_host()
	phase = Phase.FADE
	_fade = 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(controller) or not is_instance_valid(controller.player):
		queue_free()
		return
	match phase:
		Phase.ORBIT:
			_orbit(delta)
		Phase.FLY:
			_fly(delta)
		Phase.FADE:
			_fade += delta
			if _fade >= FADE_TIME:
				queue_free()
				return
	_points.insert(0, global_position - _trail_origin)
	if _points.size() > TRAIL:
		_points.resize(TRAIL)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := _near(cam, global_position)
	var gone := 1.0 - _fade / FADE_TIME if phase == Phase.FADE else 1.0
	_body.fade = near * gone
	_body.size = lerpf(0.5, 1.0, smoothstep(MIN_SQUEEZE, 1.0, _squeeze)) * lerpf(0.4, 1.0, gone)
	_draw_trail(cam, gone)


# --- the orbit ------------------------------------------------------------------

## Takes its place round `z` for `seconds`, from wherever it is now.
func _join(z: Zombie, seconds: float) -> void:
	var place := _free_slot(z)
	if place < 0:
		# Three already: the oldest gives up its place.
		var oldest: StarTurnMoon = on_host(z)[0]
		place = oldest.slot
		oldest.retire()
	host = z
	_host_id = z.get_instance_id()
	slot = place
	phase = Phase.ORBIT
	_life = seconds
	_lap = 0.0
	var centre := _chest(z)
	# The trail drawn so far stays where it is in the world.
	for i in _points.size():
		_points[i] += _trail_origin - centre
	_trail_origin = centre
	_centre = centre
	var off := global_position - centre
	_r = maxf(0.3, Vector2(off.x, off.z).length())
	_lift = off.y
	# A planet that has just struck starts on the far side of the shot, in step
	# with the moons already there; one that swings in keeps its bearing.
	var others := on_host(z)
	_angle = atan2(off.z, off.x)
	if hops == 0 and others.size() > 1:
		_angle = _spaced_angle(others)


## The lowest place round `z` no moon holds (-1 = all three taken).
func _free_slot(z: Zombie) -> int:
	var taken := {}
	for m in on_host(z):
		if m != self:
			taken[m.slot] = true
	for k in MAX_PER_HOST:
		if not taken.has(k):
			return k
	return -1


## Where this moon belongs round the lap: a third of a turn per place after
## the host's first moon.
func _spaced_angle(others: Array[StarTurnMoon]) -> float:
	var lead := others[0]
	for m in others:
		if m.slot < lead.slot:
			lead = m
	if lead == self:
		return _angle
	return lead._angle + TAU * float(slot - lead.slot) / MAX_PER_HOST


func _orbit(delta: float) -> void:
	if not is_instance_valid(host) or host.is_dead():
		_host_lost(host if is_instance_valid(host) else null)
		return
	_life -= delta
	if _life <= 0.0:
		retire()
		return
	var centre := _chest(host)
	# The trail's points ride with the host, so the arc stays a ring round it.
	_centre = centre
	_trail_origin = centre
	_r = lerpf(_r, RADII[slot], 1.0 - exp(-SETTLE * delta))
	_lift = lerpf(_lift, 0.0, 1.0 - exp(-SETTLE * delta))
	var speed := minf(TAU / LAP_TIME, MAX_SPEED / maxf(_r, 0.1))
	var others := on_host(host)
	if others.size() > 1:
		speed += clampf(wrapf(_spaced_angle(others) - _angle, -PI, PI) * 2.0, -SPACING, SPACING) * speed
	_angle += speed * delta
	_lap += speed * delta
	if _lap >= TAU:
		_lap -= TAU
		Sfx.play_at(LAP_SOUND, global_position, -11.0, PITCHES[index], 7.0)
	var lean := 0.0 if Settings.reduce_motion() else sin(_angle + float(slot) * 2.1) * LEAN * _r
	var want := centre + Vector3(cos(_angle), 0.0, sin(_angle)) * _r + Vector3.UP * (_lift + lean)
	# Scenery between the host and the moon's place holds the moon on the host's side.
	var from := global_position
	var to := want
	_squeeze = 1.0
	var wall := _ray(centre, want)
	if not wall.is_empty():
		var reach := centre.distance_to(want)
		var keep := maxf(0.0, centre.distance_to(wall["position"]) - WALL_GAP)
		_squeeze = keep / maxf(0.01, reach)
		to = centre + (want - centre) * _squeeze
	global_position = to
	var moved := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if moved.length() > 0.001:
		_heading = moved.normalized()
	if _squeeze >= MIN_SQUEEZE and _r <= RADII[MAX_PER_HOST - 1] + 0.5:
		_sweep(from, to)


## Strikes the zombies the moon passed through between `from` and `to`.
func _sweep(from: Vector3, to: Vector3) -> void:
	var now := _now()
	if not _shared.has(_host_id):
		_shared[_host_id] = {}
	var shared: Dictionary = _shared[_host_id]
	for z in _swept(from, to):
		var id := z.get_instance_id()
		if now - float(_struck.get(id, -10.0)) < LAP_TIME * 0.9 or now - float(shared.get(id, -10.0)) < SHARED_COOLDOWN:
			continue
		_struck[id] = now
		shared[id] = now
		var heavy := z.data.heavy or z.rank == Zombie.RANK_BOSS
		_knock(z, to, STRIKE_DAMAGE * (HEAVY_SCALE if heavy else 1.0), STRIKE_PUSH)


## The live zombies (never the host) whose bodies the path from `from` to `to` crosses.
func _swept(from: Vector3, to: Vector3) -> Array[Zombie]:
	var out: Array[Zombie] = []
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z == host or z.is_dead():
			continue
		var foot := z.global_position
		if to.y < foot.y - 0.3 or to.y > foot.y + z.data.capsule_height * z.data.body_scale + 0.3:
			continue
		var a := Vector2(from.x, from.z)
		var b := Vector2(to.x, to.z)
		var p := Vector2(foot.x, foot.z)
		var nearest := Geometry2D.get_closest_point_to_segment(p, a, b) if a.distance_squared_to(b) > 0.000001 else a
		if nearest.distance_to(p) <= z.data.capsule_radius * z.data.body_scale + REACH:
			out.append(z)
	return out


## One strike on `z` as the moon passes at `at`.
func _knock(z: Zombie, at: Vector3, dmg: float, push: float) -> void:
	var axis := Vector3(z.global_position.x, at.y, z.global_position.z)
	var point := axis.move_toward(at, z.data.capsule_radius * z.data.body_scale)
	controller.melee_hit(weapon, z, point, _heading, dmg, push)
	Sfx.play_at(KNOCK_SOUND, point, -5.0, PITCHES[index] * randf_range(0.97, 1.03), 11.0)
	var look: Array = StarTurnBody.LOOKS[index]
	var amount := roundi(lerpf(3.0, 7.0, Settings.flash_scale()))
	WeaponFx.burst(get_parent(), point, _heading, [look[2], Color.WHITE, look[0]], amount, 3.0, 0.22, 0.03, 60.0)


# --- the host falls ----------------------------------------------------------------

## The host is gone: swing to the nearest zombie in reach, or fly off.
func _host_lost(gone: Zombie) -> void:
	_leave_host()
	Sfx.play_at(ZING_SOUND, global_position, -5.0, PITCHES[index], 13.0)
	var next := _hop_target(gone) if hops < MAX_HOPS else null
	if next:
		hops += 1
		_join(next, HOP_ORBIT_TIME)
		return
	host = null
	phase = Phase.FLY
	_flown = 0.0
	_squeeze = 1.0
	_struck.clear()


## The nearest live zombie within HOP_RANGE of where the host stood that has
## room for a moon and a clear line from here.
func _hop_target(gone: Zombie) -> Zombie:
	var around := _centre
	var best: Zombie = null
	var best_d := HOP_RANGE
	for node in get_tree().get_nodes_in_group("zombies"):
		var z := node as Zombie
		if z == null or z == gone or z.is_dead():
			continue
		var d := Vector2(z.global_position.x - around.x, z.global_position.z - around.z).length()
		if d >= best_d or absf(z.global_position.y + CHEST - around.y) > 3.0:
			continue
		if _free_slot(z) < 0 or not _ray(global_position, _chest(z)).is_empty():
			continue
		best = z
		best_d = d
	return best


func _fly(delta: float) -> void:
	var from := global_position
	var step := minf(FLY_SPEED * delta, FLY_RANGE - _flown)
	var to := from + _heading * step
	var wall := _ray(from, to)
	if not wall.is_empty():
		_shatter(wall["position"], wall["normal"])
		return
	global_position = to
	_flown += step
	for z in _swept(from, to):
		var id := z.get_instance_id()
		if _struck.has(id):
			continue
		_struck[id] = _now()
		_knock(z, to, FLY_DAMAGE, FLY_PUSH)
	if _flown >= FLY_RANGE - 0.001:
		retire()


## Broken on scenery in flight.
func _shatter(at: Vector3, normal: Vector3) -> void:
	var look: Array = StarTurnBody.LOOKS[index]
	WeaponFx.burst(get_parent(), at + normal * 0.05, normal, [look[2], look[0], Color.WHITE], 8, 3.0, 0.3, 0.035, 70.0)
	Sfx.play_at(BREAK_SOUND, at, -7.0, randf_range(0.95, 1.06), 12.0)
	queue_free()


# --- helpers ----------------------------------------------------------------------

## Forgets the host; its shared strike times go with its last moon.
func _leave_host() -> void:
	if _host_id == 0:
		return
	var id := _host_id
	_host_id = 0
	for m in _live:
		if is_instance_valid(m) and m != self and m._host_id == id:
			return
	_shared.erase(id)


func _chest(z: Zombie) -> Vector3:
	return z.global_position + Vector3.UP * CHEST * z.data.body_scale


## The first scenery between `from` and `to` ({} when the line is clear).
func _ray(from: Vector3, to: Vector3) -> Dictionary:
	if from.distance_squared_to(to) < 0.0001:
		return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, MASK_WORLD))


## Seconds of physics time (strike pacing).
static func _now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


## 0 within NEAR_FADE.x of the camera, 1 from NEAR_FADE.y on.
static func _near(cam: Camera3D, at: Vector3) -> float:
	return smoothstep(NEAR_FADE.x, NEAR_FADE.y, cam.global_position.distance_to(at)) if cam else 1.0


# --- drawing ----------------------------------------------------------------------

## The ribbon of light behind the moon: most of a lap, so it reads as a ring
## round the host.
func _draw_trail(cam: Camera3D, gone: float) -> void:
	var world := PackedVector3Array()
	world.resize(_points.size())
	for i in _points.size():
		world[i] = _trail_origin + _points[i]
	var c := StarTurnBody.light(index)
	c.a = TRAIL_ALPHA * gone * lerpf(0.6, 1.0, Settings.flash_scale()) if cam else 0.0
	StarTurnBody.draw_trail(_trail_mesh, world, TRAIL_WIDTH, c, cam.global_position if cam else Vector3.ZERO, NEAR_FADE)
