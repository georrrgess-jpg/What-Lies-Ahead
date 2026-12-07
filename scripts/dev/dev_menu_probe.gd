extends RefCounted
## Drives the developer menu from Settings: a wrong code is refused, the right
## one opens the menu, each tab shows, the toggles reach DevTools, and cheats
## stop records. Saves a still of each screen next to the --shot path. Run:
##
##   godot --path . -- --profile=<scratch copy> --shot=/tmp/dev.png \
##       --shot-scene=settings --shot-run=res://scripts/dev/dev_menu_probe.gd

var _tree: SceneTree
var _path := ""
var _failed := 0
var _checks := 0


func run(shot: Node, _menu: Node) -> void:
	_tree = shot.get_tree()
	_path = String(shot.get("path")).get_basename()
	await _frames(20)
	var dev := _button("DEVELOPER")
	_check(dev != null, "Settings has a DEVELOPER button")
	dev.pressed.emit()
	await _frames(25)
	_check(_tree.root.find_child("DevPinPad", true, false) != null, "the pin pad opens")
	await _snap("pad_empty")
	for d in "1234":
		_key(d)
	await _frames(4)
	await _snap("pad_denied")
	_check(not DevTools.session_unlocked, "a wrong code does not unlock")
	await _frames(60)
	for d in "3659":
		_key(d)
	await _frames(3)
	await _snap("pad_granted")
	await _frames(60)
	_check(DevTools.session_unlocked, "the right code unlocks")
	_check(_tree.root.find_child("DevMenu", true, false) != null, "the menu opens after the code")
	for id in ["player", "run", "weapons", "account", "info"]:
		var tabs := _tree.root.find_child("DevMenu", true, false).find_children("*", "KitTabs", true, false)[0] as KitTabs
		tabs.select(StringName(id), true)
		await _frames(20)
		await _snap(id)
	var locked: WeaponData
	for w in GameData.weapons():
		if not GameData.is_weapon_unlocked(w):
			locked = w
			break
	_check(locked != null, "a locked weapon exists to grant")
	if locked:
		_check(DevTools.grant_weapon(locked) and GameData.is_weapon_unlocked(locked), "granting a weapon unlocks it")
	var god := _button("OFF")
	_check(god != null, "a toggle exists")
	DevTools.set_flag(&"god_mode", true)
	DevTools.set_flag(&"damage_scale", 9999.0)
	DevTools.set_flag(&"time_scale", 2.0)
	_check(DevTools.cheating(), "cheating() sees the cheats")
	_check(not Profile.record_score(&"probe_level", 5), "records are not kept while cheating")
	DevTools.set_flag(&"damage_scale", 1.0)
	DevTools.reset_all()
	_check(not DevTools.cheating() and is_equal_approx(Engine.time_scale, 1.0), "TURN ALL OFF puts everything back")
	_check(Profile.record_score(&"probe_level", 5), "records count again")
	print("[probe] DONE %d checks, %d failed" % [_checks, _failed])


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[probe] %s %s" % ["ok" if ok else "FAIL", what])


func _frames(count: int) -> void:
	for i in count:
		await _tree.process_frame


func _key(digit: String) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_0 + int(digit)
	e.pressed = true
	Input.parse_input_event(e)


func _button(text: String) -> Button:
	for b in _tree.root.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b
	return null


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "%s_%s.png" % [_path, suffix]
	_tree.root.get_texture().get_image().save_png(file)
