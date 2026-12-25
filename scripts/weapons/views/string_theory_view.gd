extends MeleeView
## String Theory viewmodel (art/models/string_theory.glb): the festoon whip.
## The handle is posed like any melee weapon; the cable, its fourteen lamps
## and the tinsel cracker are laid along a StringTheoryRope every frame.
##
##   idle    the cable hangs in three coils from the handle's hook, lower
##           right, swaying with the hand and the eye; a slow chaser runs
##           along the lamps
##   light   the hand cocks back and throws: the cable trails behind, a loop
##           rolls out along it and it lands in one arc over on to the target,
##           tip first, at the contact moment (alternating sides). The lamps
##           light one after another from the handle, the last one, at the
##           tip, on the contact frame: the crack. The tip lamp then stays
##           dark for TIP_DARK seconds (its glass went with the crack)
##   windup  the hand rises and whirls the cable on a cone overhead, faster
##           as it charges; the lamps light up along the cable with the charge
##   heavy   brought over the top and cracked straight down the lane, every
##           lamp lit; three lamps pop one after another from the tip
##   equip   the knife switch is thrown, the lamps come on one by one in
##           the coils, which drop off the hook and are flicked out in a test
##           crack
##
## After a lash the cable falls slack and is gathered back on to the hook.
## The lash is thrown at StringTheoryMode.lash_point: the tip lands on the
## line from the eye to the zombie it cracks on (the view is drawn at a fifth
## of its size about the eye, so a point on that line covers the zombie), so
## what the player sees and what the mode strikes agree. Lamps and cable are
## drawn a little larger the further out they are, so the far end still reads.
##
## Every lamp leaves a ribbon of its own colour while it moves fast (the
## melee smear, one per lamp) and carries a soft halo (bulb_halo.gdshader), so
## it glows with the glow post-process off too. Reduce motion: the whirl
## slows, the coils stop swaying with the eye, the ribbons shorten and dim and
## the chaser holds steady; flashes follow Settings.flash_scale(). Menus and
## stills without a player keep the model's coiled rest layout, every lamp lit.
## Inspect: StringTheoryTricks.

## The light lash (right to left, mirrored on every other one): cocked up
## and back, thrown at the target, followed through.
const WHIP_LIGHT_KEYS := [
	[0.0, Vector3.ZERO, Vector3.ZERO],
	[0.15, Vector3(0.07, 0.1, 0.07), Vector3(20.0, -8.0, -18.0)],
	[LIGHT_CONTACT, Vector3(-0.05, 0.0, -0.2), Vector3(-24.0, 8.0, 14.0)],
	[0.54, Vector3(-0.06, -0.05, -0.14), Vector3(-28.0, 10.0, 18.0)],
	[1.0, Vector3.ZERO, Vector3.ZERO],
]
## The heavy, from the wind-up (raised, whirling) through the crack down the lane.
const WHIP_HEAVY_KEYS := [
	[0.0, Vector3(-0.02, 0.1, 0.02), Vector3(24.0, -4.0, -8.0)],
	[HEAVY_CONTACT, Vector3(-0.04, -0.06, -0.2), Vector3(-30.0, 6.0, 10.0)],
	[0.4, Vector3(-0.05, -0.1, -0.12), Vector3(-34.0, 8.0, 12.0)],
	[1.0, Vector3.ZERO, Vector3.ZERO],
]
## Contact moments (share of the light lash, of the heavy): the tip lands.
const LIGHT_CONTACT := 0.36
const HEAVY_CONTACT := 0.22
## A lash: the share of it the hand is still cocking (the cable only trails),
## how the loop gathers speed along the cable, the shares after the contact
## the cable stays on the target, and how far back it trails (degrees from
## the throw: light, heavy).
const COCK := 0.12
const ROLL_EASE := 1.6
const LIGHT_HOLD := 0.1
const HEAVY_HOLD := 0.09
const TRAIL_BACK := Vector2(160.0, 150.0)
## The plane of a lash leans this far (degrees) off upright towards the side
## it comes from: the forehand, the backhand (which crosses the screen), the heavy.
const LASH_LEAN := Vector3(35.0, 18.0, 7.0)
## How fast (1/s) the cable takes the lash's shape: as the hand cocks, at the contact.
const LASH_FOLLOW := Vector2(26.0, 700.0)
## Where a lash is thrown: its tip sits this share of the way out to the
## zombie it cracks on (on the eye's line to it), between these depths
## (metres); with no zombie to crack on, at FREE_TIP (light) or LANE_TIP
## (heavy) in the eye's frame, or past the zombie the cord lands on, at CORD_DEPTH.
const TIP_SHARE := 0.8
const TIP_DEPTH := Vector2(2.3, 3.7)
const FREE_TIP := Vector3(0.0, -0.14, -3.6)
const LANE_TIP := Vector3(0.0, -0.62, -3.6)
const CORD_DEPTH := 3.3
## Slack: metres from the hand down to the ground, how fast (1/s) the near
## and the far end drop, and the seconds at rest before the cable is gathered.
const SLACK_DROP := 1.35
const SLACK_FOLLOW := Vector2(15.0, 6.5)
const GATHER_WAIT := 0.28
const GATHER_TIME := 0.55
## How fast (1/s) the near and the far end of the cable settle into the coils.
const COIL_FOLLOW := Vector2(24.0, 13.0)
## The whirl: its axis in the view (up, leaning forward and a little left), the
## cone (degrees), how far the far end trails (radians), the turn rate (rad/s)
## from no charge to full, and the rate with Reduce motion.
const WHIRL_AXIS := Vector3(-0.1, 0.93, -0.36)
const WHIRL_CONE := 66.0
const WHIRL_LAG := 1.3
const WHIRL_SPIN := Vector2(7.0, 13.0)
const WHIRL_CALM := 4.5
const WHIRL_FOLLOW := Vector2(30.0, 22.0)
## The hand's own little circle while it whirls (view units).
const WHIRL_WRIST := 0.014
## The coils' sway: a weight hanging SWAY_ARM below the hook on a spring
## (stiffness, damping), carried by this share of the eye's own motion, never
## further than SWAY_MAX from rest.
const SWAY_ARM := 0.25
const SWAY_SPRING := Vector2(58.0, 5.5)
const SWAY_CARRY := 0.3
const SWAY_MAX := 0.16
## The equip (seconds after the weapon is taken): the switch is thrown and
## the lamps come on one by one in the coils as they rise into view, the
## coils drop, the test crack is thrown and lands, and the cable is let go.
const EQUIP_SWITCH := 0.12
const EQUIP_DROP := 0.56
const EQUIP_CRACK := Vector2(0.62, 0.86)
const EQUIP_END := 0.96
const EQUIP_TIP := Vector3(0.06, -0.4, -2.5)
## Degrees the knife switch stands open before it is thrown.
const SWITCH_OPEN := 58.0
## The cable (art/blender/build_weapons_string_theory.py).
const CORD_PIECES := 64
const PIECE := StringTheoryRope.LENGTH / CORD_PIECES
const BULBS := 14
const BULB_FROM := 0.42
const BULB_TO := 3.1
## The glass of a lamp: its radius at the first and the last lamp, and how far
## below the cable its centre hangs (a fixed drop plus this share of the radius).
const GLASS := Vector2(0.021, 0.0145)
const GLASS_DROP := 0.021
const GLASS_HANG := 0.86
## Lamps and cable grow by this much a metre beyond FAT_FROM metres from the eye.
const BULB_FAT := 0.3
const CORD_FAT := 0.5
const FAT_FROM := 0.8
## How fast (1/s) a lamp swings to hang, and how far its own speed throws it back (s).
const HANG_FOLLOW := 12.0
const HANG_DRAG := 0.05
## The lamp colours, tip first (FestoonLit0..4), and the gold of the rare inspect.
const LAMPS := [Color(1.0, 0.9, 0.66), Color(1.0, 0.17, 0.15), Color(1.0, 0.74, 0.1), Color(0.16, 0.9, 0.36), Color(0.2, 0.5, 1.0)]
const GOLD := Color(1.0, 0.78, 0.2)
## The chaser at rest: lamps a second, the pulse's width (lamps), the glow
## of a lamp out of the pulse, and the steady glow with Reduce motion.
const CHASE_RATE := 4.0
const CHASE_WIDTH := 2.2
const REST_GLOW := 0.55
const CALM_GLOW := 0.75
## A lamp not yet reached by a lash's chaser.
const UNLIT_GLOW := 0.2
## How fast (1/s) a lamp's glow follows what it is asked for.
const GLOW_FOLLOW := 22.0
## Seconds the tip lamp stays dark after a crack, and the seconds between the heavy's three pops.
const TIP_DARK := 0.5
const POP_GAP := 0.075
## A lit lamp's emission energy in play (at no glow, at full; in menus the
## model keeps its own, which holds its colour on a pedestal), its halo's
## size against its glass (at no glow, at full) and strength at full glow.
const EMIT := Vector2(0.92, 2.5)
const HALO_SIZE := Vector2(3.6, 6.4)
const HALO_STRENGTH := 0.42
## A crack's burst of light at the tip: how much bigger and stronger the tip's halo gets, and its fade (1/s).
const CRACK_HALO := 3.2
const CRACK_FADE := 9.0
## The ribbons: samples kept for each lamp (one every StringTheoryRope.STEP), the
## lamp speeds (view units a second) at which a ribbon starts and is fully lit,
## its width against the glass, and its brightness.
const RIBBON_SAMPLES := 18
const RIBBON_SPEED := Vector2(3.0, 11.0)
const RIBBON_WIDTH := 3.0
const RIBBON_ALPHA := 0.8
## Seconds between the faint buzzes and clinks at rest.
const IDLE_SOUND := Vector2(5.0, 10.0)

var rope := StringTheoryRope.new()
var tricks := StringTheoryTricks.new()
var _arms := ArmAim.new()
var _view: WeaponView
var _handle: Node3D
var _switch: Node3D
var _switch_rest := Transform3D.IDENTITY
var _anchor: Node3D
var _hook: Node3D
var _cracker: Node3D
var _cords: Array[Node3D] = []
var _bulbs: Array[Node3D] = []
var _lit: Array[MeshInstance3D] = []
var _lit_mats: Array[StandardMaterial3D] = []
var _lit_energy: Array[float] = []
var _halos: Array[MeshInstance3D] = []
var _halo_mats: Array[ShaderMaterial] = []
var _ribbons: MeshInstance3D
var _ribbon_mesh: ImmediateMesh
## Each lamp's glass centre in the view's space, its recent path (newest first), hang direction and speed.
var _glass: PackedVector3Array = []
var _paths: Array[PackedVector3Array] = []
var _hang: PackedVector3Array = []
var _speed: PackedFloat32Array = []
## Each lamp's glow now (0 dark to 1), and what it is asked for.
var _glow: PackedFloat32Array = []
var _want: PackedFloat32Array = []
var _live := false
var _fresh := true
var _last_view := Transform3D.IDENTITY
## The sway's weight (view space) and its speed.
var _bob := Vector3.ZERO
var _bob_vel := Vector3.ZERO
var _whirl := 0.0
## Seconds at rest since the last lash, and 0-1 gathered back on to the hook.
var _rested := 10.0
var _gathered := 1.0
var _chase := 0.0
var _cracks_seen := 0
var _tip_dark := 0.0
var _crack_glow := 0.0
## Seconds since the heavy cracked (its three pops), negative when it has not.
var _pops := -1.0
var _idle_wait := 6.0
## True while every lamp burns gold (the rare inspect).
var gold := false
## A lamp held dark by a trick (-1: none).
var dead_lamp := -1


func setup(view: WeaponView) -> void:
	super.setup(view)
	_view = view
	var model := view.model
	_handle = model.find_child("Handle", true, false) as Node3D
	_switch = model.find_child("Switch", true, false) as Node3D
	_anchor = model.find_child("CordAnchor", true, false) as Node3D
	_hook = model.find_child("CoilHook", true, false) as Node3D
	_cracker = model.find_child("Cracker", true, false) as Node3D
	if _switch:
		_switch_rest = _switch.transform
	_cords.clear()
	for i in CORD_PIECES:
		var c := model.find_child("Cord%02d" % i, true, false) as Node3D
		if c:
			_cords.append(c)
	_bulbs.clear()
	_lit.clear()
	_lit_mats.clear()
	_lit_energy.clear()
	for i in BULBS:
		var b := model.find_child("Bulb%d" % i, true, false) as Node3D
		var l := model.find_child("Bulb%dLit" % i, true, false) as MeshInstance3D
		if b == null or l == null:
			continue
		_bulbs.append(b)
		_lit.append(l)
		# Each lamp dims on its own copy of the lit glass.
		var m := l.get_active_material(0).duplicate() as StandardMaterial3D
		l.set_surface_override_material(0, m)
		_lit_mats.append(m)
		_lit_energy.append(m.emission_energy_multiplier if m else 1.0)
	var whole := _cords.size() == CORD_PIECES and _bulbs.size() == BULBS and _anchor != null and _hook != null and _cracker != null and _handle != null
	_live = view.player != null and whole
	_fresh = true
	_glow.resize(BULBS)
	_want.resize(BULBS)
	_glass.resize(BULBS)
	_hang.resize(BULBS)
	_speed.resize(BULBS)
	_glow.fill(0.0 if _live else 1.0)
	_want.fill(1.0)
	_hang.fill(Vector3.DOWN)
	_speed.fill(0.0)
	_arms.setup(view)
	tricks.setup(view, self)
	var mode := _mode(view) as StringTheoryMode
	if mode:
		_cracks_seen = mode.cracks + mode.air_cracks
	if _live:
		_build_halos(view)


func light_keys() -> Array:
	return WHIP_LIGHT_KEYS


func heavy_keys() -> Array:
	return WHIP_HEAVY_KEYS


func contact_at(heavy: bool) -> float:
	return HEAVY_CONTACT if heavy else LIGHT_CONTACT


## Raised, the wrist circling with the whirl.
func windup_pose(charge: float) -> Array:
	var pose := super.windup_pose(charge)
	var k := minf(1.0, charge * 4.0)
	pose[0] += Vector3(cos(_whirl), 0.0, sin(_whirl)) * WHIRL_WRIST * k
	return pose


## The draw: brought up from the lower right.
func equip_pose(view: WeaponView, t: float) -> Array:
	var length := maxf(0.1, view.data.equip_time + 0.15)
	if t >= length:
		return [Vector3.ZERO, Vector3.ZERO]
	var k := 1.0 - ease_out(t / length)
	return [Vector3(0.06 * k, -0.16 * k, 0.0), Vector3(-34.0 * k, 0.0, -22.0 * k)]


## A breathing sway with a slow rock of the wrist, so the coils swing a little at rest.
func idle_pose(t: float) -> Array:
	return [Vector3(0.003 * sin(t * 0.9), sin(t * 1.6) * 0.005, 0.0), Vector3(sin(t * 1.1) * 1.4, sin(t * 0.7) * 1.8, sin(t * 0.85) * 2.2)]


func part_motion(view: WeaponView, mode: MeleeMode, delta: float) -> void:
	if _live and view.is_inspecting():
		tricks.apply(view)
	_arms.update(view, delta)
	_throw_switch()
	if not _live:
		_rest_lights(delta)
		_show_lights()
		return
	if not _running(view):
		return
	var to_view := view.global_transform.affine_inverse()
	var anchor := to_view * _anchor.global_position
	var hook := to_view * _hook.global_position
	var down := (to_view.basis * Vector3.DOWN).normalized()
	var whip := mode as StringTheoryMode
	_sway(to_view, hook, down, delta)
	var rates := _lay(view, whip, anchor, hook, down, delta)
	if _fresh:
		_fresh = false
		rope.snap()
		for i in BULBS:
			_glass[i] = rope.at(_bulb_at(i))
		_paths.clear()
	rope.follow(delta, rates.x, rates.y, _sample_lamps.bind(down))
	_last_view = view.global_transform
	_lights(view, whip, delta)
	_pose(view)
	_show_lights()
	_idle_sounds(view, whip, delta)


## False while the weapon itself is paused (stills freeze the cable with the swing).
func _running(view: WeaponView) -> bool:
	return view.player.weapons == null or view.player.weapons.is_physics_processing()


## The knife switch: open while the weapon comes up, thrown shut at EQUIP_SWITCH.
func _throw_switch() -> void:
	if _switch == null:
		return
	var k := 1.0 - ease_out((_equip - EQUIP_SWITCH) / 0.1) if _live else 0.0
	_switch.transform = _switch_rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(SWITCH_OPEN) * k), Vector3.ZERO)


## The coils' sway: a weight under the hook that the eye's own motion leaves behind.
func _sway(to_view: Transform3D, hook: Vector3, down: Vector3, delta: float) -> void:
	var rest := hook + down * SWAY_ARM
	if _fresh:
		_bob = rest
		_bob_vel = Vector3.ZERO
		_last_view = _view.global_transform
		return
	if Settings.reduce_motion():
		_bob = rest
		_bob_vel = Vector3.ZERO
		return
	var carried := to_view * _last_view * _bob
	_bob = _bob.lerp(carried, SWAY_CARRY)
	var steps := clampi(ceili(delta / StringTheoryRope.STEP), 1, StringTheoryRope.MAX_STEPS)
	var dt := delta / steps
	for i in steps:
		_bob_vel += ((rest - _bob) * SWAY_SPRING.x - _bob_vel * SWAY_SPRING.y) * dt
		_bob += _bob_vel * dt
	var off := _bob - rest
	if off.length() > SWAY_MAX:
		_bob = rest + off.normalized() * SWAY_MAX


## Lays the guide for this frame; returns how fast (1/s) the near and the far end follow it.
func _lay(view: WeaponView, mode: StringTheoryMode, anchor: Vector3, hook: Vector3, down: Vector3, delta: float) -> Vector2:
	var phase := mode.phase if mode else MeleeMode.Phase.IDLE
	var ahead := Vector3.FORWARD - down * Vector3.FORWARD.dot(down)
	ahead = ahead.normalized() if ahead.length() > 0.05 else Vector3.UP
	var side := ahead.cross(-down)
	match phase:
		MeleeMode.Phase.LIGHT:
			_rested = 0.0
			_gathered = 0.0
			var t := _lash_time(mode, LIGHT_CONTACT)
			if t > LIGHT_CONTACT + LIGHT_HOLD:
				rope.lay_slack(anchor, down, ahead, side, SLACK_DROP)
				return SLACK_FOLLOW
			var right := 1.0 if mode.swing_index % 2 == 1 else -1.0
			var lean := deg_to_rad(LASH_LEAN.x if right > 0.0 else LASH_LEAN.y)
			var u := clampf((t - COCK) / (LIGHT_CONTACT - COCK), 0.0, 1.0)
			rope.lay_roll(anchor, _tip_target(view, mode, anchor, false), -down * cos(lean) + side * right * sin(lean),
					(1.0 + StringTheoryRope.ROLL_WIDTH) * pow(u, ROLL_EASE), deg_to_rad(TRAIL_BACK.x))
			var rate := lerpf(LASH_FOLLOW.x, LASH_FOLLOW.y, u * u)
			return Vector2(rate, rate)
		MeleeMode.Phase.HEAVY:
			_rested = 0.0
			_gathered = 0.0
			var t := _lash_time(mode, HEAVY_CONTACT)
			if t > HEAVY_CONTACT + HEAVY_HOLD:
				rope.lay_slack(anchor, down, ahead, side, SLACK_DROP)
				return SLACK_FOLLOW
			var lean := deg_to_rad(LASH_LEAN.z)
			var u := clampf(t / HEAVY_CONTACT, 0.0, 1.0)
			rope.lay_roll(anchor, _tip_target(view, mode, anchor, true), -down * cos(lean) + side * sin(lean),
					(1.0 + StringTheoryRope.ROLL_WIDTH) * pow(u, ROLL_EASE), deg_to_rad(TRAIL_BACK.y))
			var rate := lerpf(LASH_FOLLOW.x * 1.5, LASH_FOLLOW.y, u * u)
			return Vector2(rate, rate)
		MeleeMode.Phase.WINDUP:
			_rested = 0.0
			_gathered = 0.0
			_whirl += (WHIRL_CALM if Settings.reduce_motion() else lerpf(WHIRL_SPIN.x, WHIRL_SPIN.y, mode.charge)) * delta
			rope.lay_whirl(anchor, WHIRL_AXIS.normalized(), _whirl, deg_to_rad(WHIRL_CONE), WHIRL_LAG)
			return WHIRL_FOLLOW
	if view.is_inspecting():
		var trick := tricks.lay(rope, anchor)
		if trick != Vector2.ZERO:
			# Let go by the trick, the cable is gathered straight back on to the hook.
			_rested = GATHER_WAIT
			_gathered = 0.0
			return trick
	# At rest: the equip's drop and test crack, then slack until the cable is gathered on to the hook.
	if _equip < EQUIP_END and not view.is_inspecting():
		_rested = 0.0
		if _equip < EQUIP_DROP:
			_gathered = 1.0
		elif _equip < EQUIP_CRACK.x or _equip > EQUIP_CRACK.y + 0.04:
			_gathered = 0.0
			rope.lay_slack(anchor, down, ahead, side, SLACK_DROP)
			return SLACK_FOLLOW
		else:
			_gathered = 0.0
			var u := clampf((_equip - EQUIP_CRACK.x) / (EQUIP_CRACK.y - EQUIP_CRACK.x), 0.0, 1.0)
			var lean := deg_to_rad(LASH_LEAN.x)
			rope.lay_roll(anchor, EQUIP_TIP, -down * cos(lean) + side * sin(lean), (1.0 + StringTheoryRope.ROLL_WIDTH) * pow(u, ROLL_EASE), deg_to_rad(TRAIL_BACK.x))
			var rate := lerpf(LASH_FOLLOW.x, LASH_FOLLOW.y * 0.5, u * u)
			return Vector2(rate, rate)
	else:
		_rested += delta
	if _rested < GATHER_WAIT and _gathered < 1.0:
		rope.lay_slack(anchor, down, ahead, side, SLACK_DROP)
		return SLACK_FOLLOW
	_gathered = minf(1.0, _gathered + delta / GATHER_TIME)
	var hang := (_bob - hook).normalized()
	var across := hang.cross(-hook.normalized()).normalized()
	rope.lay_coil(anchor, hook, hang, across, (anchor - _handle_point(view)).normalized() * 0.035)
	var k := ease_in_out(_gathered)
	return Vector2(lerpf(7.0, COIL_FOLLOW.x, k), lerpf(3.5, COIL_FOLLOW.y, k))


## How far through its lash the cable is: the swing's own time held back by
## the hit-stop, but never to before the contact once the mode has struck
## (the tip is on the target on the frame the crack shows).
func _lash_time(mode: MeleeMode, contact: float) -> float:
	var t := maxf(0.0, mode.progress() - _lag)
	return maxf(t, contact) if mode.progress() >= contact else t


## The middle of the grip in the view's space.
func _handle_point(view: WeaponView) -> Vector3:
	return view.global_transform.affine_inverse() * _handle.global_position


## Lamp `i`'s glass in the model's own space (where a trick's sparks start).
func lamp_point(view: WeaponView, i: int) -> Vector3:
	return view.model.global_transform.affine_inverse() * (view.global_transform * _glass[i])


## Where the lash in progress lands its tip (the view's space).
func _tip_target(view: WeaponView, mode: StringTheoryMode, anchor: Vector3, heavy: bool) -> Vector3:
	var tip := LANE_TIP if heavy else FREE_TIP
	if mode != null and mode.lash_point != Vector3.INF:
		# The zombie in the eye's frame, in metres: the view is a fifth of its size about the eye.
		var seen := view.global_transform.affine_inverse() * mode.lash_point * WeaponView.VIEW_SCALE
		var far := seen.length()
		if far > 0.3 and seen.z < 0.0:
			var depth := clampf(far * TIP_SHARE, TIP_DEPTH.x, TIP_DEPTH.y) if mode.lash_cracks else maxf(CORD_DEPTH, far + 0.5)
			tip = seen / far * minf(depth, TIP_DEPTH.y)
	# Never further than the cable reaches.
	var reach := StringTheoryRope.TOTAL * 0.985
	for i in 8:
		if (tip - anchor).length() <= reach:
			break
		tip *= 0.95
	return tip


func _bulb_at(i: int) -> float:
	return BULB_FROM + (BULB_TO - BULB_FROM) * i / (BULBS - 1)


func _glass_radius(i: int) -> float:
	return lerpf(GLASS.x, GLASS.y, float(i) / (BULBS - 1))


## How much bigger something `at` (the view's space) is drawn: the far end of the cable still has to read.
static func _fat(at: Vector3, rate: float) -> float:
	return 1.0 + rate * clampf(-at.z - FAT_FROM, 0.0, 3.2)


## After every step of the cable: where each lamp's glass is, how it hangs, and its path for the ribbons.
func _sample_lamps(dt: float, down: Vector3) -> void:
	if _paths.size() != BULBS:
		_paths.clear()
		for i in BULBS:
			_paths.append(PackedVector3Array())
	var hang_k := 1.0 - exp(-HANG_FOLLOW * dt)
	for i in BULBS:
		var s := _bulb_at(i)
		var on_cord := rope.at(s)
		var along := rope.tangent(s)
		var radius := _glass_radius(i)
		var before := _glass[i]
		var want := down - (on_cord - (before - _hang[i] * (GLASS_DROP + radius * GLASS_HANG))) / dt * HANG_DRAG
		want -= along * want.dot(along)
		if want.length() < 0.05:
			want = _hang[i]
		var hang := _hang[i].lerp(want.normalized(), hang_k)
		hang -= along * hang.dot(along)
		_hang[i] = hang.normalized() if hang.length() > 0.01 else along.cross(Vector3.RIGHT).normalized()
		var centre := on_cord + _hang[i] * (GLASS_DROP + radius * GLASS_HANG) * _fat(on_cord, BULB_FAT)
		_speed[i] = lerpf(_speed[i], (centre - before).length() / dt, 0.5)
		_glass[i] = centre
		var path := _paths[i]
		path.insert(0, centre)
		if path.size() > RIBBON_SAMPLES:
			path.resize(RIBBON_SAMPLES)
		_paths[i] = path


## Every piece of cable, every lamp and the cracker on to the rope.
func _pose(view: WeaponView) -> void:
	var g := view.global_transform
	var side := Vector3.RIGHT
	var from := rope.at(0.0)
	for i in CORD_PIECES:
		var to := rope.at((i + 1) * PIECE)
		var basis := _along(to - from, side)
		side = basis.x
		var fat := _fat(from, CORD_FAT)
		_cords[i].global_transform = g * Transform3D(Basis(basis.x * fat, basis.y * fat, basis.z * ((to - from).length() / PIECE)), from)
		from = to
	for i in BULBS:
		var s := _bulb_at(i)
		var on_cord := rope.at(s)
		var along := rope.tangent(s)
		# The lamp hangs along its own -Y, the cable runs through it along -Z.
		var y := -_hang[i]
		var x := y.cross(-along).normalized()
		_bulbs[i].global_transform = g * Transform3D(Basis(x, y, x.cross(y)) * _fat(on_cord, BULB_FAT), on_cord)
	var end := rope.end()
	var out := rope.tangent(StringTheoryRope.LENGTH)
	_cracker.global_transform = g * Transform3D(_along(out, side) * _fat(end, BULB_FAT), end)


## A basis whose -Z runs along `dir`, its X as near `side` as it can be.
static func _along(dir: Vector3, side: Vector3) -> Basis:
	var z := -dir.normalized() if dir.length() > 1e-6 else Vector3.BACK
	var x := side - z * side.dot(z)
	if x.length() < 1e-4:
		x = z.cross(Vector3.UP)
		if x.length() < 1e-4:
			x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)


# --- the lamps --------------------------------------------------------------------------

## The chaser at rest (also in menus): a pulse running from the handle to the tip.
func _rest_lights(delta: float) -> void:
	if Settings.reduce_motion():
		_want.fill(CALM_GLOW)
		return
	_chase = fmod(_chase + CHASE_RATE * delta, BULBS + CHASE_WIDTH * 2.0)
	for i in BULBS:
		var near := 1.0 - clampf(absf(float(i) - (_chase - CHASE_WIDTH)) / CHASE_WIDTH, 0.0, 1.0)
		_want[i] = REST_GLOW + (1.0 - REST_GLOW) * near * near


## What every lamp is asked for this frame, by what the whip is doing.
func _lights(view: WeaponView, mode: StringTheoryMode, delta: float) -> void:
	var phase := mode.phase if mode else MeleeMode.Phase.IDLE
	_tip_dark = maxf(0.0, _tip_dark - delta)
	_crack_glow *= exp(-CRACK_FADE * delta)
	if _pops >= 0.0:
		_pops += delta
		if _pops > POP_GAP * 3.0 + TIP_DARK:
			_pops = -1.0
	var cracks := mode.cracks + mode.air_cracks if mode else 0
	if mode != null and cracks != _cracks_seen:
		_cracks_seen = cracks
		_tip_dark = TIP_DARK
		_crack_glow = 1.0
		if mode.crack_heavy:
			_pops = 0.0
	match phase:
		MeleeMode.Phase.LIGHT:
			# Lit one after another from the handle: the last, at the tip, on the contact frame.
			var t := _lash_time(mode, LIGHT_CONTACT)
			var reached := BULBS * pow(clampf(t / LIGHT_CONTACT, 0.0, 1.0), 1.4)
			for i in BULBS:
				_want[i] = 1.0 if float(i) < reached else UNLIT_GLOW
			if t >= LIGHT_CONTACT:
				_want.fill(1.0)
		MeleeMode.Phase.WINDUP:
			# The charge runs out along the cable; at full it shimmers.
			var reached := BULBS * mode.charge
			var shimmer := 0.12 * sin(_time * 9.0) if mode.charge >= 1.0 and not Settings.reduce_motion() else 0.0
			for i in BULBS:
				_want[i] = 0.88 + shimmer if float(i) < reached else UNLIT_GLOW
		MeleeMode.Phase.HEAVY:
			_want.fill(1.0)
		_:
			if _equip < EQUIP_END and not view.is_inspecting():
				# Dark until the switch is thrown, then on one by one, handle to tip.
				var reached := BULBS * clampf((_equip - EQUIP_SWITCH) / (EQUIP_CRACK.x - EQUIP_SWITCH), 0.0, 1.0)
				for i in BULBS:
					_want[i] = 1.0 if float(i) < reached else 0.0
				if absf(_equip - EQUIP_CRACK.y) < delta * 0.75:
					_crack_glow = 0.6
			else:
				_rest_lights(delta * (tricks.chase if view.is_inspecting() else 1.0))
	if _tip_dark > 0.0:
		_want[BULBS - 1] = 0.0
	# The heavy's pops: the tip lamp, then two more back along the cable, flare and go dark.
	if _pops >= 0.0:
		for k in 3:
			var since := _pops - POP_GAP * k
			if since >= 0.0:
				_want[BULBS - 1 - k * 3] = 0.0
	if dead_lamp >= 0 and dead_lamp < BULBS:
		_want[dead_lamp] = 0.0
	var follow := 1.0 - exp(-GLOW_FOLLOW * delta)
	for i in BULBS:
		_glow[i] = lerpf(_glow[i], _want[i], follow)


## Shows every lamp at its glow: the lit glass, its emission, its halo.
func _show_lights() -> void:
	var flash := Settings.flash_scale()
	for i in _lit.size():
		var k := _glow[i] if _live else _want[i]
		_lit[i].visible = k > 0.1
		var colour: Color = GOLD if gold else LAMPS[(BULBS - 1 - i) % LAMPS.size()]
		var m := _lit_mats[i]
		if m:
			m.emission_energy_multiplier = lerpf(EMIT.x, EMIT.y, k) if _live else _lit_energy[i]
			if gold or m.emission != colour:
				m.emission = colour
				m.albedo_color = colour
		if i >= _halos.size():
			continue
		var halo := _halos[i]
		halo.visible = k > 0.1
		if not halo.visible:
			continue
		var burst := _crack_glow * flash if i == BULBS - 1 else 0.0
		var centre := _glass[i]
		var radius := _glass_radius(i) * _fat(centre, BULB_FAT)
		var to_eye := -centre.normalized()
		var x := Vector3.UP.cross(to_eye).normalized()
		var size := radius * lerpf(HALO_SIZE.x, HALO_SIZE.y, k) * (1.0 + burst * CRACK_HALO)
		halo.transform = Transform3D(Basis(x, to_eye.cross(x), to_eye) * size, centre + to_eye * radius * 1.25)
		_halo_mats[i].set_shader_parameter("glow_color", Vector3(colour.r, colour.g, colour.b).lerp(Vector3.ONE, burst * 0.6))
		_halo_mats[i].set_shader_parameter("strength", HALO_STRENGTH * k * (1.0 + burst))


## A soft halo for every lamp, under the view (they face the eye, not the lamp).
func _build_halos(view: WeaponView) -> void:
	_halos.clear()
	_halo_mats.clear()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var shader := load("res://art/shaders/bulb_halo.gdshader") as Shader
	for i in BULBS:
		var m := ShaderMaterial.new()
		m.shader = shader
		var h := MeshInstance3D.new()
		h.name = "LampHalo%d" % i
		h.mesh = quad
		h.material_override = m
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.visible = false
		view.add_child(h)
		view.model.tree_exiting.connect(h.queue_free)
		_halos.append(h)
		_halo_mats.append(m)


# --- the ribbons (the melee smear, one for each lamp) ---------------------------------------

func _build_trail(view: WeaponView) -> void:
	_ribbon_mesh = ImmediateMesh.new()
	_ribbons = MeshInstance3D.new()
	_ribbons.name = "LampRibbons"
	_ribbons.mesh = _ribbon_mesh
	_ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(_ribbons)
	view.model.tree_exiting.connect(_ribbons.queue_free)


func _update_trail(view: WeaponView, _delta: float, _swinging: bool) -> void:
	if _ribbons == null or not is_instance_valid(_ribbons) or not _live or not _running(view):
		return
	var calm := Settings.reduce_motion()
	var keep := RIBBON_SAMPLES / 2 if calm else RIBBON_SAMPLES
	var bright := RIBBON_ALPHA * (0.5 if calm else 1.0)
	WeaponFx.begin_ribbons(_ribbon_mesh, WeaponFx.ribbon_material())
	for i in mini(BULBS, _paths.size()):
		var path := _paths[i]
		var strength := smoothstep(RIBBON_SPEED.x, RIBBON_SPEED.y, _speed[i]) * _glow[i]
		if strength < 0.03 or path.size() < 3:
			continue
		var colour: Color = GOLD if gold else LAMPS[(BULBS - 1 - i) % LAMPS.size()]
		var width := _glass_radius(i) * _fat(path[0], BULB_FAT) * RIBBON_WIDTH
		_strip(path, mini(keep, path.size()), width, Color(colour, bright * strength))
	WeaponFx.end_ribbons(_ribbon_mesh)


## One lamp's ribbon: a strip facing the eye through `path` (newest first),
## narrowing and fading out towards its tail.
func _strip(path: PackedVector3Array, count: int, width: float, colour: Color) -> void:
	var last_l := Vector3.ZERO
	var last_r := Vector3.ZERO
	var last_c := colour
	var along := 0.0
	var last_u := 0.0
	for i in count:
		var at := path[i]
		var age := float(i) / (count - 1)
		var dir := (path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]).normalized()
		var across := dir.cross(-at).normalized() * width * 0.5 * (1.0 - 0.6 * age)
		var c := Color(colour, colour.a * (1.0 - age) * (1.0 - age))
		if i > 0:
			along += at.distance_to(path[i - 1])
			for v: Array in [[last_l, last_u, 0.0, last_c], [last_r, last_u, 1.0, last_c], [at + across, along, 1.0, c],
					[last_l, last_u, 0.0, last_c], [at + across, along, 1.0, c], [at - across, along, 0.0, c]]:
				_ribbon_mesh.surface_set_color(v[3])
				_ribbon_mesh.surface_set_uv(Vector2(v[1], v[2]))
				_ribbon_mesh.surface_add_vertex(v[0])
		last_l = at - across
		last_r = at + across
		last_c = c
		last_u = along


# --- sounds ---------------------------------------------------------------------------------

## A faint buzz and a clink of glass now and then while the whip hangs at rest.
func _idle_sounds(view: WeaponView, mode: StringTheoryMode, delta: float) -> void:
	if mode == null or mode.phase != MeleeMode.Phase.IDLE or _gathered < 1.0 or not view.is_visible_in_tree():
		_idle_wait = maxf(_idle_wait, 2.0)
		return
	_idle_wait -= delta
	if _idle_wait <= 0.0:
		_idle_wait = randf_range(IDLE_SOUND.x, IDLE_SOUND.y)
		Sfx.play(&"st_idle", -9.0, randf_range(0.94, 1.08))


# --- inspect: StringTheoryTricks ------------------------------------------------------------

func inspect_length() -> float:
	return tricks.choose()


func inspect_poses() -> Array:
	return tricks.poses()


func inspect_start(v: WeaponView) -> void:
	tricks.start(v)


func inspect(v: WeaponView, t: float) -> void:
	tricks.play(v, t)


func inspect_end(v: WeaponView) -> void:
	tricks.stop(v)
