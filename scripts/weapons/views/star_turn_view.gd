class_name StarTurnView
extends RefCounted
## Star Turn viewmodel motion (WeaponData.view_script): the orrery.
##
## At rest the three brass rings (RingA/B/C) turn slowly, each about its own
## normal and each tumbling about a different axis of the rifle, round the
## sun (Cell). The six planets (Planet0..5) ride them; the planets the
## magazine has spent are gone, so the rings are the ammunition counter.
##
##   the gate    the next planet to fire leaves its ring, swings round the
##               sun and waits, glowing, in the gate at the barrel's root
##   a shot      that planet streaks down the slot between the barrel's two
##               rails, the sun flares, the zodiac collar clicks on one tile
##               (Zodiac, ZodiacLit0..11) and the moon ball (MoonBall) turns
##               a phase; the sun dims as the magazine empties
##   aiming      the rings fall into one flat plane under the sight line
##               with the planets in a row along the bore, and brighten
##   the reload  scripts/weapons/reloads/star_turn_reload.gd drives reload_frame:
##               the latch flips, the rings fan open toward the eye, the
##               missing planets are born as holograms that spiral out of the
##               sun onto their rings, the rings whirl once and shut
##   inspect     the rifle is laid on its side, the left forefinger flicks
##               the outer ring and all three whirl like a gyroscope while the
##               sun throws a dome of star points; a fingertip stills it. One
##               time in RARE_CHANCE it is the Eclipse: a dark moon slides
##               across the sun, the rifle darkens to a thin corona ring, and
##               a diamond-ring flash relights the star inlays.
##
## The sun's corona and the planets' halos are small additive cards
## (art/shaders/star_turn_corona.gdshader) tinted from the Cell material, so
## a cell cosmetic recolours them and they read with the glow effect off.
## Lights are lit parts toggled or dimmed here (the zodiac tiles, the star
## inlays StarsA/B/C); nothing blinks faster than a slow twinkle.

const RINGS: Array[String] = ["RingA", "RingB", "RingC"]
const PLANETS := 6
## Each ring's own turn about its normal and the tumble of its plane about a
## rifle axis (radians a second), and that axis.
const SPIN: Array[float] = [0.5, -0.72, 0.95]
const TUMBLE: Array[float] = [0.2, -0.27, 0.34]
const TUMBLE_AXES: Array[Vector3] = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)]
## The ring plane when aiming: normal up, the planets along the bore.
const AIM_BASIS := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
## The reload fans the rings open into one plane that faces the eye, tipped
## up a little so they keep their depth; each ring is turned in that plane by
## its own angle so the six planets stand apart like an orrery seen from above.
const FAN_TIP := 0.22
const FAN_TURN: Array[float] = [0.0, TAU / 6.0, TAU / 3.0]
## Where the eye is from the rifle when there is no camera to ask (model space).
const EYE := Vector3(-1.0, 1.25, 2.25)
## The next planet's way to the gate: seconds for the trip, the radius it
## swings round the sun at (model units), and the pause after a shot.
const GATE_TIME := 0.34
const GATE_SWING := 0.058
const GATE_DELAY := 0.1
## The fired planet's streak down the barrel (seconds) and its stretch along it.
const STREAK_TIME := 0.07
const STREAK_STRETCH := 2.6
## The sun: its flare per shot (extra size, extra glow, seconds), how dim it
## gets on an empty magazine, and the brightening when aimed.
const FLARE_SIZE := 0.18
const FLARE_GLOW := 1.6
const FLARE_TIME := 0.32
const EMPTY_GLOW := 0.38
const AIM_GLOW := 0.35
## The corona card and the planets' halo cards (model units across), and how
## strong the halos are at rest, aimed and waiting in the gate.
const CORONA_SIZE := 0.125
const HALO_SIZE := 0.03
const HALO_REST := 0.22
const HALO_AIM := 0.5
const HALO_GATE := 0.95
## The zodiac collar: tiles, seconds one click takes.
const TILES := 12
const CLICK_TIME := 0.12
## The moon ball turns half round over a magazine (seconds to settle a phase).
const MOON_TIME := 0.25
## The latch's throw (degrees about its pin) and the trigger's pull.
const LATCH_DEG := 115.0
const TRIGGER_PULL := -14.0
## Star inlays: how far they dim in a twinkle and how fast (radians a second per set).
const TWINKLE := 0.5
const TWINKLE_RATE: Array[float] = [2.1, 2.9, 3.6]
## Reload: seconds the latch and the fan take, the whirl and the shutting at
## the end (a short top-up gives each at most this share of its length).
const RELOAD_OPEN := 0.42
const RELOAD_CLOSE := 0.34
const RELOAD_SHARE := 0.3
## Seconds the planets of a finished reload are shown before the magazine reports them.
const MADE_GRACE := 0.3
## A hologram planet spirals out of the sun this many turns; a new planet pops this much bigger.
const BIRTH_TURNS := 1.25
const BIRTH_POP := 0.35
const CHIME_SOUND := &"stt_chime"
const LATCH_SOUND := &"stt_latch"
const GATE_SOUND := &"stt_gate"
const AIM_SOUND := &"stt_aim"
## Inspect.
const INSPECT_LENGTH := 4.4
const RARE_CHANCE := 1.0 / 15.0
## The flick (seconds into the inspect), the whirl it gives each ring (radians
## a second), how it dies away, and when the fingertip stills it.
const FLICK_AT := 1.0
const WHIRL: Array[float] = [19.0, -15.0, 24.0]
const WHIRL_FADE := 0.55
const STILL_AT := 3.0
const STILL_TIME := 0.25
## The left hand's reach to the outer ring: when it leaves the forend; the
## fingertip's place on the ring's sphere (direction from the sun, model
## space: the side of it that faces the eye's lower left while the rifle
## lies over); where the fingers point and the back of the hand faces there
## (the arm is one rigid piece, so these also say where its forearm runs:
## back, down and out to the left elbow); the stroke of the flick along the
## ring; and how far the hand swings out on its way round the rifle.
const REACH_AT := 0.45
const REACH_TIME := 0.4
const TOUCH_DIR := Vector3(-0.468, -0.851, 0.237)
const TOUCH_RADIUS := 0.0595
const TOUCH_FINGERS := Vector3(0.696, 0.528, -0.487)
const TOUCH_BACK := Vector3(-0.136, -0.569, -0.811)
const FLICK_STROKE := Vector3(-0.022, 0.015, 0.008)
const REACH_ARC := Vector3(-0.04, -0.04, 0.0)
## The inspect's poses (WeaponInspect.POSES form): the muzzle swings left and
## the rifle rolls onto its right side, so its left flank and the whole
## armillary in its hoop face the eye.
const INSPECT_POSES := [
	[0.0, Vector3(0.14, -0.14, -0.62), Vector3(2.0, 14.0, -4.0)],
	[0.16, Vector3(0.05, -0.1, -0.56), Vector3(6.0, 44.0, -26.0)],
	[0.3, Vector3(0.03, -0.1, -0.54), Vector3(8.0, 55.0, -35.0)],
	[0.72, Vector3(0.03, -0.1, -0.54), Vector3(8.0, 57.0, -37.0)],
	[0.86, Vector3(0.08, -0.13, -0.58), Vector3(6.0, 24.0, -12.0)],
	[1.0, Vector3(0.14, -0.15, -0.62), Vector3(3.0, 0.0, 0.0)],
]
## The dome of star points the sun throws: how many, its radius (model units).
const DOME_STARS := 70
const DOME_RADIUS := 0.105
## The Eclipse: when the dark moon starts across the sun, how long totality
## lasts, and when the diamond ring flashes (seconds into the inspect).
const ECLIPSE_AT := 1.1
const TOTALITY_AT := 1.9
const DIAMOND_AT := 2.9
const ECLIPSE_END := 3.5
const ECLIPSE_DARK := 0.2
const ECLIPSE_SOUND := &"stt_eclipse"
const DIAMOND_SOUND := &"stt_diamond"
const WHIRL_SOUND := &"stt_whirl"
const STILL_SOUND := &"stt_still"
const CORONA_SHADER := "res://art/shaders/star_turn_corona.gdshader"
const DOME_SHADER := "res://art/shaders/star_turn_dome.gdshader"
const HOLO_SHADER := "res://art/shaders/holo.gdshader"

var _rings: Array[Node3D] = []
var _ring_rest: Array[Transform3D] = []
var _planets: Array[Node3D] = []
var _planet_rest: Array[Transform3D] = []
var _holos: Array[Node3D] = []
var _holo_mats: Array[ShaderMaterial] = []
var _halos: Array[MeshInstance3D] = []
var _halo_mats: Array[ShaderMaterial] = []
var _sun: Node3D
var _sun_rest := Transform3D.IDENTITY
var _sun_mats: Array[StandardMaterial3D] = []
var _sun_energy := 2.4
var _corona: MeshInstance3D
var _corona_mat: ShaderMaterial
var _zodiac: Node3D
var _zodiac_rest := Transform3D.IDENTITY
var _tiles: Array[Node3D] = []
var _moon: Node3D
var _moon_rest := Transform3D.IDENTITY
var _latch: Node3D
var _latch_rest := Transform3D.IDENTITY
var _trigger: Node3D
var _trigger_rest := Transform3D.IDENTITY
var _stars: Array[StandardMaterial3D] = []
var _star_energy := 1.6
var _gate := Vector3.ZERO
var _muzzle := Vector3.ZERO
var _rig: HandRig
var _palm: Node3D
var _clock := 0.0
## The rings' turn about their normals and their planes' tumble (radians).
var _spin: Array[float] = [0.0, 0.0, 0.0]
var _tumble: Array[float] = [0.0, 0.0, 0.0]
## Each ring's aimed and fanned-open pose (chosen when the blend starts, to turn the short way).
var _aim_pose: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _open_pose: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _aim := 0.0
var _aim_set := false
var _open_set := false
## Planets in the magazine when there is no controller to ask (contact sheets).
var _own_mag := PLANETS
## Per planet: how far it is on its way to the gate (0 on its ring .. 1 in the gate).
var _to_gate: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## The planet streaking down the barrel (-1 none) and for how long.
var _streak := -1
var _streak_age := 0.0
var _since_shot := 10.0
var _flare := 0.0
var _steps := 0
var _turn := 0.0
var _phase := 0.0
var _was_reloading := false
## The reload (set by reload_frame): seconds in, its length, the planets it makes; -1 when none runs.
var _reload_t := -1.0
var _reload_length := 1.0
var _reload_planets := 0
var _reload_first := 0
var _chimed := 0
var _latched := false
## After a reload ends: the first planet it made, and how long (seconds) the
## planets it made are still shown before the magazine's count is trusted again.
var _made_from := 0
var _made_grace := 0.0
## Inspect.
var _inspecting := false
var _rare := false
var _whirl := 0.0
var _flicked := false
var _stilled := false
var _dome: MeshInstance3D
var _dome_mat: ShaderMaterial
var _dome_k := 0.0
var _arm_rest := Transform3D.IDENTITY
## How far the left hand has reached to the outer ring (0-1): the ring leans
## by as much to meet the fingertip.
var _touch := 0.0
var _left := HandRig.Pose.GRIP
## The Eclipse: the dark moon, how dark the rifle is (0-1), the materials dimmed for it.
var _shade: MeshInstance3D
var _dark := 0.0
var _dimmed: Array = []
var _eclipse_stage := 0
var _diamond := 0.0


func setup(v: WeaponView) -> void:
	for p in ["ArmL", "ArmR"]:
		v.register_part(p)
	v.model.set_meta(&"star_turn_view", self)
	for name in RINGS:
		var ring := v.model.find_child(name, true, false) as Node3D
		_rings.append(ring)
		_ring_rest.append(ring.transform)
	for k in PLANETS:
		var planet := v.model.find_child("Planet%d" % k, true, false) as Node3D
		_planets.append(planet)
		_planet_rest.append(planet.transform)
		_holos.append(v.model.find_child("Planet%dHolo" % k, true, false) as Node3D)
	_sun = v.model.find_child("Cell", true, false) as Node3D
	_sun_rest = _sun.transform
	_zodiac = v.model.find_child("Zodiac", true, false) as Node3D
	_zodiac_rest = _zodiac.transform
	for k in TILES:
		_tiles.append(v.model.find_child("ZodiacLit%d" % k, true, false) as Node3D)
	_moon = v.model.find_child("MoonBall", true, false) as Node3D
	_moon_rest = _moon.transform
	_latch = v.model.find_child("Latch", true, false) as Node3D
	_latch_rest = _latch.transform
	_trigger = v.model.find_child("Trigger", true, false) as Node3D
	_trigger_rest = _trigger.transform
	_gate = (v.model.find_child("Gate", true, false) as Node3D).position
	_muzzle = (v.model.find_child("Muzzle", true, false) as Node3D).position
	_rig = HandRig.of(v.model)
	_palm = v.model.find_child("ArmLHand", true, false) as Node3D
	_arm_rest = v.rest_transform("ArmL")
	# The parts stay on their built pose until the first update (the pose
	# audit reads it); the first planet then makes its way to the gate.
	_setup_lights(v)
	_rest_lights()


func fired(v: WeaponView) -> void:
	var c := _controller(v)
	if c == null:
		_own_mag = maxi(0, _own_mag - 1)
	# The planet that left: the one before the magazine's next.
	_streak = clampi(PLANETS - _mag(v) - 1, 0, PLANETS - 1)
	_streak_age = 0.0
	_to_gate[_streak] = 1.0
	_since_shot = 0.0
	_flare = 1.0
	_steps += 1


func event(_v: WeaponView, _name: StringName) -> void:
	pass


func update(v: WeaponView, delta: float) -> void:
	_clock += delta
	_since_shot += delta
	_made_grace = maxf(0.0, _made_grace - delta)
	_flare = maxf(0.0, _flare - delta / FLARE_TIME)
	if _streak >= 0:
		_streak_age += delta
		if _streak_age >= STREAK_TIME:
			_to_gate[_streak] = 0.0
			_streak = -1
	var reloading := v.is_reloading()
	if _was_reloading and not reloading:
		# A finished reload's planets stay until the magazine has counted them.
		if _reload_t >= _reload_length - 0.05:
			_made_from = _reload_first
			_made_grace = MADE_GRACE
		_reload_t = -1.0
		_own_mag = PLANETS
		left_pose(HandRig.Pose.GRIP, 0.12)
		place_left(v, Vector3.ZERO, Vector3.FORWARD, Vector3.UP, 0.0)
	_was_reloading = reloading
	var slow := 0.35 if Settings.reduce_motion() else 1.0
	for i in RINGS.size():
		var whirl := WHIRL[i] * _whirl
		_spin[i] += (SPIN[i] * slow + whirl) * delta
		_tumble[i] += (TUMBLE[i] * slow + whirl * 0.35) * delta
	_turn = move_toward(_turn, float(_steps), delta / CLICK_TIME)
	var phase := 1.0 - float(_mag(v)) / PLANETS
	_phase = move_toward(_phase, phase, delta / MOON_TIME)
	_update_aim(v)
	_update_gate(v, delta)
	_pose(v, delta)


# --- state ------------------------------------------------------------------------

func _controller(v: WeaponView) -> WeaponController:
	var p := v.player
	if p == null or p.weapons == null or p.weapons.current != v.data:
		return null
	return p.weapons


## Planets left in the magazine.
func _mag(v: WeaponView) -> int:
	var c := _controller(v)
	return clampi(c.magazine(), 0, PLANETS) if c else _own_mag


## The planet the magazine fires next (PLANETS when it is empty).
func _next(v: WeaponView) -> int:
	var next := PLANETS - _mag(v)
	if _made_grace > 0.0:
		if next <= _made_from:
			_made_grace = 0.0
		return mini(next, _made_from)
	return next


func _update_aim(v: WeaponView) -> void:
	var aim := v.player.aim_blend if v.player else v.staged_aim
	if aim > 0.01 and not _aim_set:
		_aim_set = true
		for i in RINGS.size():
			_aim_pose[i] = _nearest_flat(_free_pose(i), AIM_BASIS)
		if v.player:
			Sfx.play(AIM_SOUND, -12.0)
	elif aim <= 0.01:
		_aim_set = false
	_aim = aim


## The next planet makes its way to the gate; one a reload is about to remake goes home.
func _update_gate(v: WeaponView, delta: float) -> void:
	var next := _next(v)
	var hold := _reload_t >= 0.0 or _inspecting or _since_shot < GATE_DELAY
	for k in PLANETS:
		if k == _streak:
			continue
		var goal := 1.0 if k == next and not hold else 0.0
		var before := _to_gate[k]
		_to_gate[k] = move_toward(before, goal, delta / GATE_TIME)
		if before < 1.0 and _to_gate[k] >= 1.0 and v.player:
			Sfx.play(GATE_SOUND, -8.0, randf_range(0.97, 1.04))


## Ring i's free pose: its built pose, tumbled and turned about its normal.
func _free_pose(i: int) -> Quaternion:
	var b := Basis(TUMBLE_AXES[i], _tumble[i]) * _ring_rest[i].basis.orthonormalized() * Basis(Vector3.UP, _spin[i])
	return b.get_rotation_quaternion()


## The pose in plane `flat` nearest to `from`: the plane's two faces and its
## two ends are the same to a ring, so it never turns more than it must.
static func _nearest_flat(from: Quaternion, flat: Basis) -> Quaternion:
	var best := flat.get_rotation_quaternion()
	var best_angle := INF
	for turn in [Basis.IDENTITY, Basis(Vector3.UP, PI), Basis(Vector3.RIGHT, PI), Basis(Vector3.BACK, PI)]:
		var q := (flat * (turn as Basis)).get_rotation_quaternion()
		var angle := from.angle_to(q)
		if angle < best_angle:
			best_angle = angle
			best = q
	return best


## Pose `from` of a ring leaned the least it takes for the ring to pass
## through direction `toward` from the sun.
static func _through(from: Quaternion, toward: Vector3) -> Quaternion:
	var normal := from * Vector3.UP
	var flat := normal - toward * normal.dot(toward)
	if flat.length() < 0.001:
		return from
	return Quaternion(normal, flat.normalized()) * from


# --- posing -----------------------------------------------------------------------

## Poses every moving part from the state (called every frame, and by the
## reload's own frames).
func _pose(v: WeaponView, delta: float) -> void:
	var open := _reload_open()
	if open > 0.0:
		# The fan faces the eye, wherever the reload has turned the rifle.
		var normal := ((eye(v) - _sun_rest.origin).normalized() + Vector3.UP * FAN_TIP).normalized()
		var along := (Vector3.FORWARD - normal * Vector3.FORWARD.dot(normal)).normalized()
		var fan := Basis(along, normal, along.cross(normal).normalized())
		for i in RINGS.size():
			_open_pose[i] = _nearest_flat(_open_pose[i] if _open_set else _free_pose(i), fan)
		_open_set = true
	else:
		_open_set = false
	var scale := _ring_rest[0].basis.get_scale()
	for i in RINGS.size():
		var q := _free_pose(i)
		if _aim > 0.0:
			q = q.slerp(_aim_pose[i], smoothstep(0.0, 1.0, _aim))
		if open > 0.0:
			q = q.slerp(_open_pose[i] * Quaternion(Vector3.UP, FAN_TURN[i] + _reload_whirl() * (1.0 if i != 1 else -1.0)), smoothstep(0.0, 1.0, open))
		if i == 0 and _touch > 0.0:
			q = q.slerp(_through(q, TOUCH_DIR.normalized()), _touch)
		_rings[i].transform = Transform3D(Basis(q).scaled_local(scale), _ring_rest[i].origin)
	_pose_planets(v, delta)
	_pose_sun(v)
	_pose_small()


## Seconds a reload of `length` seconds spends unlatching and fanning the rings open.
static func open_time(length: float) -> float:
	return minf(RELOAD_OPEN, length * RELOAD_SHARE)


## Seconds a reload of `length` seconds spends whirling the rings shut.
static func close_time(length: float) -> float:
	return minf(RELOAD_CLOSE, length * RELOAD_SHARE)


## How far the reload has fanned the rings open (0-1): they open as the clasp flips.
func _reload_open() -> float:
	if _reload_t < 0.0:
		return 0.0
	var opened := open_time(_reload_length)
	return smoothstep(opened * 0.7, opened, _reload_t) * (1.0 - smoothstep(_reload_length - 0.2, _reload_length - 0.02, _reload_t))


## The rings' whirl at the end of the reload (radians: one full turn).
func _reload_whirl() -> float:
	if _reload_t < 0.0:
		return 0.0
	var u := smoothstep(_reload_length - close_time(_reload_length), _reload_length - 0.06, _reload_t)
	return TAU * u


## When planet k of the reload is born (0-1 through its trip; <0 not yet, >=1 glass).
func _birth(k: int) -> float:
	if _reload_t < 0.0 or k < _reload_first or k >= _reload_first + _reload_planets:
		return 1.0
	var opened := open_time(_reload_length)
	var window := maxf(0.05, _reload_length - opened - close_time(_reload_length))
	var each := window / maxf(1, _reload_planets)
	return (_reload_t - opened - float(k - _reload_first) * each) / (each * 0.85)


func _pose_planets(v: WeaponView, delta: float) -> void:
	var next := _next(v)
	var sun := _sun_rest.origin
	for k in PLANETS:
		var planet := _planets[k]
		var ring := _rings[k % RINGS.size()]
		var rest := _planet_rest[k]
		var holo := _holos[k]
		var born := _birth(k)
		var there := k >= next or k == _streak
		if _reload_t >= 0.0:
			there = k >= _reload_first + _reload_planets or (k >= _reload_first and born >= 1.0) or (k < _reload_first and k >= next)
		planet.visible = there
		if holo:
			holo.visible = _reload_t >= 0.0 and born >= 0.0 and born < 1.0
			if holo.visible:
				# The hologram spirals out of the sun round its ring's normal to the planet's place.
				var u := clampf(born, 0.0, 1.0)
				var swing := Basis(Vector3.UP, (1.0 - u) * TAU * BIRTH_TURNS)
				var at := swing * (rest.origin * pow(u, 0.7))
				holo.transform = Transform3D(rest.basis.scaled_local(Vector3.ONE * lerpf(0.35, 1.0, u)), at)
				_holo_mats[k].set_shader_parameter("materialize", clampf(u * 1.5, 0.0, 1.0))
		var size := 1.0
		if _reload_t >= 0.0 and born >= 1.0 and born < 1.0 + BIRTH_POP:
			size = 1.0 + 0.4 * (1.0 - (born - 1.0) / BIRTH_POP)
		var halo := HALO_REST + (HALO_AIM - HALO_REST) * _aim
		var g := _to_gate[k]
		if k == _streak:
			# Flung: from the gate down the slot to the muzzle, stretched along it.
			var u := clampf(_streak_age / STREAK_TIME, 0.0, 1.0)
			var at := _gate.lerp(_muzzle, pow(u, 0.8))
			var stretched := Basis.IDENTITY.scaled(Vector3(1.0, 1.0, STREAK_STRETCH))
			planet.transform = ring.transform.affine_inverse() * Transform3D(stretched, at)
			halo = 1.2
		elif g > 0.0:
			var from := ring.transform * rest.origin
			var at := _gate_path(from, sun, smoothstep(0.0, 1.0, g))
			var turned := (ring.transform.basis * rest.basis).orthonormalized().slerp(Basis(Vector3.BACK, _clock * 1.5), g)
			planet.transform = ring.transform.affine_inverse() * Transform3D(turned, at)
			halo = lerpf(halo, HALO_GATE, g)
		else:
			planet.transform = Transform3D(rest.basis.scaled_local(Vector3.ONE * size), rest.origin)
		_halo_mats[k].set_shader_parameter("strength", halo * (1.0 - _dark) * lerpf(0.5, 1.0, Settings.flash_scale()))
	if delta > 0.0 and _reload_t >= 0.0:
		_reload_sounds(v)


## Where a planet is on its way from its place `from` on its ring to the
## gate: it swings round the sun inside the rings, then slides out into the gate.
func _gate_path(from: Vector3, sun: Vector3, u: float) -> Vector3:
	var out := from - sun
	var r0 := out.length()
	var d0 := out / maxf(r0, 0.0001)
	var d1 := (_gate - sun).normalized()
	if d0.dot(d1) < -0.96:
		d0 = (d0 + Vector3.UP * 0.35).normalized()
	var d := d0.slerp(d1, smoothstep(0.0, 1.0, minf(1.0, u / 0.75)))
	var r := lerpf(r0, GATE_SWING, smoothstep(0.0, 0.5, u))
	r = lerpf(r, (_gate - sun).length(), smoothstep(0.7, 1.0, u))
	return sun + d * r


func _pose_sun(v: WeaponView) -> void:
	var full := float(_mag(v)) / PLANETS
	var pulse := _reload_pulse()
	var glow := lerpf(EMPTY_GLOW, 1.0, full) + FLARE_GLOW * _flare * _flare + AIM_GLOW * _aim + pulse * 0.9 + _dome_k * 0.5
	glow = lerpf(glow, 0.05, _dark) + _diamond * 2.5
	var size := 1.0 + FLARE_SIZE * _flare * _flare + 0.18 * pulse + 0.08 * _dome_k
	_sun.transform = Transform3D(_sun_rest.basis.scaled_local(Vector3.ONE * size) * Basis(Vector3.UP, _clock * 0.4), _sun_rest.origin)
	for m in _sun_mats:
		m.emission_energy_multiplier = _sun_energy * glow
	var tint := _sun_mats[0].emission if not _sun_mats.is_empty() else Color(1.0, 0.84, 0.37)
	var flashes := lerpf(0.5, 1.0, Settings.flash_scale())
	_corona_mat.set_shader_parameter("tint", tint)
	_corona_mat.set_shader_parameter("strength", (0.55 * glow + 0.25) * flashes)
	_corona_mat.set_shader_parameter("eclipse", _dark)
	_corona_mat.set_shader_parameter("diamond", _diamond)
	_corona.scale = Vector3.ONE * CORONA_SIZE * (1.0 + 0.5 * _flare * _flare + 0.25 * pulse + 0.6 * _diamond)
	for m in _holo_mats:
		m.set_shader_parameter("holo_color", tint.lerp(Color.WHITE, 0.25))


## The sun's pulse as each planet is born (0-1).
func _reload_pulse() -> float:
	if _reload_t < 0.0:
		return 0.0
	var best := 0.0
	for k in range(_reload_first, _reload_first + _reload_planets):
		var b := _birth(k)
		if b >= 0.0 and b < 0.6:
			best = maxf(best, sin(b / 0.6 * PI))
	return best


## The collar, the moon ball, the latch, the trigger and the star inlays.
func _pose_small() -> void:
	_zodiac.transform = _zodiac_rest * Transform3D(Basis(Vector3.BACK, -TAU * _turn / TILES), Vector3.ZERO)
	var lit := posmod(roundi(_turn), TILES)
	for k in TILES:
		_tiles[k].visible = k == lit and _dark < 0.5
	_moon.transform = _moon_rest * Transform3D(Basis(Vector3.UP, PI * _phase), Vector3.ZERO)
	var latch := 0.0
	if _reload_t >= 0.0:
		var opened := open_time(_reload_length)
		latch = smoothstep(opened * 0.62, opened * 0.9, _reload_t) * (1.0 - smoothstep(_reload_length - 0.14, _reload_length - 0.04, _reload_t))
	_latch.transform = _latch_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(LATCH_DEG * latch)), Vector3.ZERO)
	var pull := sin(clampf(_since_shot / 0.12, 0.0, 1.0) * PI)
	_trigger.transform = _trigger_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TRIGGER_PULL * pull)), Vector3.ZERO)
	for i in _stars.size():
		var twinkle := 1.0 - TWINKLE * (0.5 + 0.5 * sin(_clock * TWINKLE_RATE[i] + float(i) * 2.2))
		if Settings.reduce_motion():
			twinkle = 1.0 - TWINKLE * 0.4
		_stars[i].emission_energy_multiplier = _star_energy * (twinkle * (1.0 - _dark) + 2.2 * _diamond)
	if _dome:
		_dome.visible = _dome_k > 0.01
		_dome_mat.set_shader_parameter("strength", _dome_k * lerpf(0.5, 1.0, Settings.flash_scale()))
		_dome.transform = Transform3D(Basis(Vector3(0.3, 1.0, 0.2).normalized(), _clock * 0.5), _sun_rest.origin)
	_apply_dark()


# --- the reload (scripts/weapons/reloads/star_turn_reload.gd) -------------------------

## One frame of the reload, `t` seconds into its `length`: it makes `planets`
## planets (the ones before the magazine's next).
func reload_frame(v: WeaponView, t: float, length: float, planets: int) -> void:
	if _reload_t < 0.0:
		_chimed = 0
		_latched = false
		if _controller(v) == null:
			_own_mag = maxi(0, PLANETS - planets)
		# The rings show the planets they are missing being made (a magazine
		# made bigger than six gets its spare rounds unseen).
		var missing := _next(v)
		_reload_planets = mini(planets, missing)
		_reload_first = missing - _reload_planets
	_reload_t = t
	_reload_length = length
	_pose(v, 0.0)


## The reload's chimes (one rising note as each planet turns to glass) and the latch.
func _reload_sounds(v: WeaponView) -> void:
	for k in range(_reload_first, _reload_first + _reload_planets):
		var order := k - _reload_first
		if order == _chimed and _birth(k) >= 1.0:
			_chimed += 1
			Sfx.play(CHIME_SOUND, -5.0, pow(2.0, float([0, 2, 4, 7, 9, 12][order % 6]) / 12.0))
			v.spark_burst(_rings[k % RINGS.size()].transform * _planet_rest[k].origin, Vector3.UP,
				[StarTurnBody.light(k), Color.WHITE], 5, 0.25, 0.25, 0.004)
	if not _latched and _reload_t >= _reload_length - 0.12:
		_latched = true
		Sfx.play(LATCH_SOUND, -3.0)


# --- lights ------------------------------------------------------------------------

## The sun's own materials and corona, the planets' halos and holograms, the
## star inlays' materials and the dome of star points.
func _setup_lights(v: WeaponView) -> void:
	var cell := _sun as MeshInstance3D
	if cell:
		for i in cell.mesh.get_surface_count():
			var m := cell.get_surface_override_material(i) as StandardMaterial3D
			if m:
				_sun_mats.append(m)
				_sun_energy = m.emission_energy_multiplier
	_corona_mat = ShaderMaterial.new()
	_corona_mat.shader = load(CORONA_SHADER)
	_corona_mat.set_shader_parameter("rays", 1.0)
	_corona = _card(v.model, "CoronaHolo", _corona_mat)
	_corona.position = _sun_rest.origin
	for k in PLANETS:
		var m := ShaderMaterial.new()
		m.shader = load(CORONA_SHADER)
		m.set_shader_parameter("rays", 0.0)
		m.set_shader_parameter("tint", StarTurnBody.light(k))
		_halo_mats.append(m)
		var halo := _card(_planets[k], "HaloHolo", m)
		halo.scale = Vector3.ONE * HALO_SIZE
		_halos.append(halo)
		var holo := ShaderMaterial.new()
		holo.shader = load(HOLO_SHADER)
		holo.set_shader_parameter("span", 0.008)
		holo.set_shader_parameter("intensity", 1.6)
		_holo_mats.append(holo)
		var ghost := _holos[k] as MeshInstance3D
		if ghost:
			ghost.material_override = holo
			ghost.visible = false
	for set_name in ["StarsA", "StarsB", "StarsC"]:
		var stars := v.model.find_child(set_name, true, false) as MeshInstance3D
		if stars == null or stars.mesh.get_surface_count() == 0:
			continue
		var source := stars.mesh.surface_get_material(0) as StandardMaterial3D
		if source == null:
			continue
		var own: StandardMaterial3D = source.duplicate()
		_star_energy = own.emission_energy_multiplier
		for i in stars.mesh.get_surface_count():
			stars.set_surface_override_material(i, own)
		_stars.append(own)
	_build_dome(v)


## The lights before the first update (a contact sheet never runs one): the
## corona at its size, one zodiac tile lit, the planets' halos low.
func _rest_lights() -> void:
	_corona.scale = Vector3.ONE * CORONA_SIZE
	_corona_mat.set_shader_parameter("strength", 0.8)
	for k in TILES:
		_tiles[k].visible = k == 0
	for m in _halo_mats:
		m.set_shader_parameter("strength", HALO_REST)


## A camera-facing additive card under `parent`. Like the dome and the dark
## moon it is named as a hologram part ("...Holo"), so the sight's outline of
## the weapon, the cosmetics and the audits leave it out.
func _card(parent: Node3D, card_name: String, material: Material) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var card := MeshInstance3D.new()
	card.name = card_name
	card.mesh = quad
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(card)
	return card


## The dome of star points: fixed points on a sphere round the sun.
func _build_dome(v: WeaponView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i in DOME_STARS:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		points.append(dir * DOME_RADIUS * rng.randf_range(0.92, 1.08))
		colors.append(Color(1.0, rng.randf_range(0.85, 1.0), rng.randf_range(0.6, 1.0), rng.randf_range(0.35, 1.0)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	_dome_mat = ShaderMaterial.new()
	_dome_mat.shader = load(DOME_SHADER)
	_dome = MeshInstance3D.new()
	_dome.name = "DomeHolo"
	_dome.mesh = mesh
	_dome.material_override = _dome_mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.visible = false
	v.model.add_child(_dome)


# --- inspect -------------------------------------------------------------------

func inspect_length() -> float:
	return INSPECT_LENGTH


func inspect_poses() -> Array:
	return INSPECT_POSES


func inspect_start(v: WeaponView) -> void:
	_rare = v.inspect_rare(RARE_CHANCE)
	_inspecting = true
	_flicked = false
	_stilled = false
	_eclipse_stage = 0


func inspect(v: WeaponView, t: float) -> void:
	if _rare:
		_inspect_eclipse(v, t)
	else:
		_inspect_whirl(v, t)
	_pose(v, 0.0)


## The flick: the left hand comes off the forend, its forefinger flicks the
## outer ring, the rings whirl and the sun throws its dome of stars; then the
## fingertip comes back and stills them.
func _inspect_whirl(v: WeaponView, t: float) -> void:
	var out := smoothstep(REACH_AT, REACH_AT + REACH_TIME, t) * (1.0 - smoothstep(FLICK_AT + 0.12, FLICK_AT + 0.5, t))
	var back := smoothstep(STILL_AT - REACH_TIME, STILL_AT, t) * (1.0 - smoothstep(STILL_AT + STILL_TIME + 0.1, STILL_AT + STILL_TIME + 0.5, t))
	_touch = maxf(out, back)
	# The forefinger points while it reaches, the hand hangs open between, and closes on the forend again.
	var pose := HandRig.Pose.RELAXED
	if (t >= REACH_AT and t < FLICK_AT) or (t >= STILL_AT - REACH_TIME and t < STILL_AT + STILL_TIME + 0.1):
		pose = HandRig.Pose.POINT
	elif t < REACH_AT or t >= STILL_AT + STILL_TIME + 0.1:
		pose = HandRig.Pose.GRIP
	left_pose(pose, 0.2)
	if t >= FLICK_AT and not _flicked:
		_flicked = true
		Sfx.play(WHIRL_SOUND, -4.0)
	if t >= STILL_AT and not _stilled:
		_stilled = true
		Sfx.play(STILL_SOUND, -4.0)
	if _stilled:
		_whirl = (1.0 - WHIRL_FADE) * (1.0 - smoothstep(STILL_AT, STILL_AT + STILL_TIME, t))
		_dome_k = maxf(0.0, 1.0 - (t - STILL_AT) / 0.6)
	elif _flicked:
		_whirl = 1.0 - (t - FLICK_AT) / (STILL_AT - FLICK_AT) * WHIRL_FADE
		_dome_k = smoothstep(FLICK_AT, FLICK_AT + 0.5, t)
	var stroke := smoothstep(FLICK_AT - 0.06, FLICK_AT + 0.1, t) * (1.0 - smoothstep(FLICK_AT + 0.3, STILL_AT - REACH_TIME, t))
	place_left(v, _sun_rest.origin + TOUCH_DIR.normalized() * TOUCH_RADIUS + FLICK_STROKE * stroke, TOUCH_FINGERS, TOUCH_BACK, _touch, REACH_ARC)


## Blends the left hand's fingers to `pose` (only when it changes: a blend
## restarted every frame never arrives).
func left_pose(pose: HandRig.Pose, time: float) -> void:
	if pose == _left:
		return
	_left = pose
	_rig.set_pose(&"L", pose, time)


## Places the left arm so that its forefinger's tip is at `target` (model
## space) with the fingers pointing along `fingers` and the back of the hand
## facing `back`, `weight` of the way from its place on the forend. On the
## way it swings out by `arc`, so it goes round the rifle and not through it.
func place_left(v: WeaponView, target: Vector3, fingers: Vector3, back: Vector3, weight: float, arc := Vector3.ZERO) -> void:
	var arm := v.part("ArmL")
	if arm == null or _palm == null:
		return
	if weight <= 0.0:
		arm.transform = _arm_rest
		return
	var tip := _palm.global_transform.affine_inverse() * _rig.fingertip(&"L", &"Index")
	var turn := Basis.looking_at(fingers, back) * Basis.from_scale((_arm_rest * _palm.transform).basis.get_scale())
	var carry := Transform3D(turn, target - turn * tip) * _palm.transform.affine_inverse()
	arm.transform = _arm_rest.interpolate_with(carry, weight).translated(arc * (4.0 * weight * (1.0 - weight)))


## The eye in the model's space.
func eye(v: WeaponView) -> Vector3:
	var cam := v.get_viewport().get_camera_3d() if v.is_inside_tree() else null
	if cam == null:
		return EYE
	return v.model.global_transform.affine_inverse() * cam.global_position


## The Eclipse: a dark moon slides across the sun, the rifle darkens to a
## thin corona ring, then the diamond ring flashes and the lights come back.
func _inspect_eclipse(v: WeaponView, t: float) -> void:
	if _shade == null:
		_build_shade(v)
	var across := clampf((t - ECLIPSE_AT) / (ECLIPSE_END - ECLIPSE_AT), 0.0, 1.0)
	_shade.visible = t >= ECLIPSE_AT and t < ECLIPSE_END
	# The moon crosses between the eye and the sun, pausing over it for totality.
	var toward := (eye(v) - _sun_rest.origin).normalized()
	var side := toward.cross(Vector3.UP).normalized()
	var slide := lerpf(-1.0, 1.0, across)
	slide = signf(slide) * pow(absf(slide), 2.2)
	_shade.position = _sun_rest.origin + toward * 0.03 + side * slide * 0.07
	_dark = smoothstep(ECLIPSE_AT + 0.25, TOTALITY_AT, t) * (1.0 - smoothstep(DIAMOND_AT, DIAMOND_AT + 0.3, t))
	_diamond = smoothstep(DIAMOND_AT - 0.05, DIAMOND_AT + 0.08, t) * (1.0 - smoothstep(DIAMOND_AT + 0.12, DIAMOND_AT + 0.7, t))
	_diamond *= lerpf(0.4, 1.0, Settings.flash_scale())
	if _eclipse_stage == 0 and t >= ECLIPSE_AT:
		_eclipse_stage = 1
		_collect_dimmed(v)
		Sfx.play(ECLIPSE_SOUND, -5.0)
	if _eclipse_stage == 1 and t >= DIAMOND_AT:
		_eclipse_stage = 2
		Sfx.play(DIAMOND_SOUND, -7.0)


## The dark moon: an unlit ball a little wider than the sun.
func _build_shade(v: WeaponView) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.0225
	ball.height = 0.045
	ball.radial_segments = 24
	ball.rings = 12
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.02, 0.02, 0.05)
	_shade = MeshInstance3D.new()
	_shade.name = "ShadeHolo"
	_shade.mesh = ball
	_shade.material_override = m
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.visible = false
	v.model.add_child(_shade)


## Gives every plain material on the viewmodel (not the sun or the star
## inlays, which are dimmed on their own) a copy that can be dimmed.
func _collect_dimmed(v: WeaponView) -> void:
	_dimmed.clear()
	var copies := {}
	for node in v.model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.name.ends_with("Holo") or mi.material_override != null:
			continue
		for i in mi.mesh.get_surface_count():
			var now := mi.get_surface_override_material(i)
			var source := (now if now else mi.mesh.surface_get_material(i)) as StandardMaterial3D
			if source == null or _sun_mats.has(source) or _stars.has(source):
				continue
			if not copies.has(source):
				var copy: StandardMaterial3D = source.duplicate()
				copies[source] = copy
				_dimmed.append([copy, source.albedo_color, source.emission_energy_multiplier if source.emission_enabled else 0.0])
			_dimmed.append([mi, i, now])
			mi.set_surface_override_material(i, copies[source])


## Dims the collected materials by `_dark`.
func _apply_dark() -> void:
	for entry in _dimmed:
		if entry[0] is StandardMaterial3D:
			var m: StandardMaterial3D = entry[0]
			var base: Color = entry[1]
			var k := lerpf(1.0, ECLIPSE_DARK, _dark)
			m.albedo_color = Color(base.r * k, base.g * k, base.b * k, base.a)
			if m.emission_enabled:
				m.emission_energy_multiplier = float(entry[2]) * k


## Puts back the materials the Eclipse dimmed.
func _restore_dimmed() -> void:
	for entry in _dimmed:
		if entry[0] is MeshInstance3D and is_instance_valid(entry[0]):
			(entry[0] as MeshInstance3D).set_surface_override_material(entry[1], entry[2])
	_dimmed.clear()


func inspect_end(v: WeaponView) -> void:
	_inspecting = false
	_whirl = 0.0
	_dome_k = 0.0
	_dark = 0.0
	_diamond = 0.0
	_touch = 0.0
	_restore_dimmed()
	if _shade:
		_shade.visible = false
	left_pose(HandRig.Pose.GRIP, 0.15)
	var arm := v.part("ArmL")
	if arm:
		arm.transform = _arm_rest
	_pose(v, 0.0)
