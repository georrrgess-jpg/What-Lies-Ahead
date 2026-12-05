class_name SoundMix
extends Resource
## The game's mix table (audio/mix.tres). Every sound belongs to a category; a
## category sets the bus it plays on and a gain in dB that Sfx adds to the
## volume each call asks for, and a single sound can carry a trim on top.
## Balance the game here rather than at call sites, and re-check the result
## with `python3 tools/audio_mix_report.py`.

## Category -> gain (dB) added to every sound in it.
@export var category_gain_db: Dictionary[StringName, float] = {}
## Category -> the bus its sounds play on (a category not listed uses "SFX").
@export var category_bus: Dictionary[StringName, StringName] = {}
## Sound name -> category. A key ending in "_" is a prefix rule ("cos_kill_"
## covers "cos_kill_coins"); an exact name beats a prefix, a longer prefix a
## shorter one.
@export var sound_category: Dictionary[StringName, StringName] = {}
## Sound name -> fine trim (dB) on top of its category gain.
@export var sound_trim_db: Dictionary[StringName, float] = {}
## Category of a sound the table does not list.
@export var default_category: StringName = &"misc"

## Where new content adds its own small mix tables (one SoundMix .tres per
## sound pack or lane), so parallel work never edits audio/mix.tres. Their
## entries are merged over the main table at startup (see merged()).
const FRAGMENTS_DIR := "res://audio/mix.d"


## The main table with every fragment in FRAGMENTS_DIR merged over it (a
## fragment's entries win; files are read in name order).
static func merged(base: SoundMix) -> SoundMix:
	var out: SoundMix = base.duplicate()
	out.category_gain_db = base.category_gain_db.duplicate()
	out.category_bus = base.category_bus.duplicate()
	out.sound_category = base.sound_category.duplicate()
	out.sound_trim_db = base.sound_trim_db.duplicate()
	var d := DirAccess.open(FRAGMENTS_DIR)
	if d == null:
		return out
	var names: Array[String] = []
	for file in d.get_files():
		# Exported builds list "x.tres.remap" (text resources become binary).
		var name := file.trim_suffix(".remap")
		if (name.ends_with(".tres") or name.ends_with(".res")) and not names.has(name):
			names.append(name)
	names.sort()
	for name in names:
		var frag := load(FRAGMENTS_DIR.path_join(name)) as SoundMix
		if frag == null:
			continue
		out.category_gain_db.merge(frag.category_gain_db, true)
		out.category_bus.merge(frag.category_bus, true)
		out.sound_category.merge(frag.sound_category, true)
		out.sound_trim_db.merge(frag.sound_trim_db, true)
	return out


## The category `sound` belongs to.
func category_of(sound: StringName) -> StringName:
	if sound_category.has(sound):
		return sound_category[sound]
	var sound_name := String(sound)
	var best := ""
	for key: StringName in sound_category:
		var rule := String(key)
		if rule.ends_with("_") and rule.length() > best.length() and sound_name.begins_with(rule):
			best = rule
	return sound_category[StringName(best)] if best != "" else default_category


## Gain in dB the mix adds to `sound`.
func gain_db(sound: StringName) -> float:
	return float(category_gain_db.get(category_of(sound), 0.0)) + float(sound_trim_db.get(sound, 0.0))


## The bus `sound` plays on.
func bus_of(sound: StringName) -> StringName:
	return category_bus.get(category_of(sound), &"SFX")
