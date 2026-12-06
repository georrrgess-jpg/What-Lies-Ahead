extends SceneTree
## Holds every cosmetic in data/cosmetics/ to the Rarity Code
## (scripts/cosmetics/rarity_code.gd, docs/ECONOMY.md): a static Epic, an
## animated Common, a Legendary with no kill reaction, a sold Mastery item, a
## description that does not say what moves... Prints each violation, a table
## of rarity against what the item does, and one result line:
##   [rarity] RESULT <items> items, <violations> violations
##
##   gd --headless --script res://tools/rarity_audit.gd [-- --verbose]
## (`python3 tools/dev/check.py rarity` runs it.)

const ROOT := "res://data/cosmetics"


var _code: Script


func _initialize() -> void:
	# Loaded once the autoloads are up (the items' requirements read Progression).
	await process_frame
	_code = load("res://scripts/cosmetics/rarity_code.gd")
	var verbose := "--verbose" in OS.get_cmdline_user_args()
	var items: Array = []
	_scan(ROOT, items)
	var bad := 0
	var table := {}
	for it in items:
		var found := "still"
		if _code.motion(it) != "":
			found = "moves"
		elif it.slot == &"weapon_finish" and _code.is_special(it):
			found = "special"
		var key := "%-10s %-14s %s" % [_code.RARITY_NAMES[it.rarity], it.slot, found]
		table[key] = int(table.get(key, 0)) + 1
		var problems: Array = _code.violations(it)
		problems.append_array(_pulse_problems(it))
		for p in problems:
			print("[rarity] VIOLATION %s (%s %s): %s" % [it.id, _code.RARITY_NAMES[it.rarity], it.slot, p])
		bad += problems.size()
		if verbose:
			print("[rarity] %-34s %-10s %s" % [it.id, _code.RARITY_NAMES[it.rarity], _code.does_line(it)])
	var keys := table.keys()
	keys.sort()
	for k in keys:
		print("[rarity] %s  %d" % [k, table[k]])
	print("[rarity] RESULT %d items, %d violations" % [items.size(), bad])
	quit(0 if bad == 0 else 1)


## A finish with params.pulse must have a shader FinishPulse can drive.
func _pulse_problems(it: Resource) -> Array:
	var out := []
	if it.slot == &"weapon_finish" and it.params.get("pulse", false):
		var sh := load(String(it.params.get("shader", ""))) as Shader if it.params.has("shader") else null
		var code := sh.code if sh else ""
		if not (code.contains("uniform float pulse") or code.contains("finish_s2.gdshaderinc")):
			out.append("params.pulse on a shader with no pulse uniform")
	return out


func _scan(dir_path: String, out: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_scan(dir_path.path_join(sub), out)
	for f in dir.get_files():
		if f.ends_with(".tres") or f.ends_with(".tres.remap"):
			var it: Resource = load(dir_path.path_join(f.trim_suffix(".remap")))
			if it and it.get("slot") != null:
				out.append(it)
