extends RefCounted
## Stills of the Rarity Code in the menus (developer tool): the item signboard
## of a Legendary with a kill tally (Locker and Shop) and the Rarity Guide.
##
##   xvfb-run -a godot --path . --resolution 1920x1080 -- --profile=/tmp/r/p.json \
##       --shot=/tmp/r/ui.png --shot-scene=locker --shot-run=res://tools/rarity_shots.gd
##
## Saves <shot>_locker.png, <shot>_guide.png, <shot>_shop.png and <shot>_title.png
## (a Legendary title's gold foil lettering on the player card).
## --shot-item=<id> picks the item (default fin_jackpot, given a tally of 1,284).

func run(shot: Node, menu: Node) -> void:
	var id := StringName(_arg("item", "fin_jackpot"))
	var it := Cosmetics.item(id)
	Cosmetics.grant(it)
	Profile.section(KillTally.SECTION)[String(id)] = 1284
	var page: Node = menu.page("locker")
	page.select_item(id)
	await shot._snap("locker", 40)
	var guide: KitDialog = RarityGuide.open(menu, it)
	await shot._snap("guide", 40)
	guide._close(true)
	menu._show("shop")
	menu.page("shop").select_item(&"fin_celestial_midway")
	await shot._snap("shop", 40)
	menu.page("shop").select_item(&"title_final_boss")
	await shot._snap("title", 40)


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-%s=" % key):
			return a.get_slice("=", 1)
	return fallback
