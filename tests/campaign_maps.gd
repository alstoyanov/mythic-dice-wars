extends Node
## Draws every campaign board (docs/CAMPAIGNS.md) as the war screen does, with its starting lands, and
## saves a picture of each (needs a window, not --headless):
##   godot --path . res://tests/campaign_maps.tscn -- --out=<folder> [--campaign=long_winter] [--tall]

var root: Window


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://campaign_maps"
	var only := ""
	var tall := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.get_slice("=", 1)
		elif arg.begins_with("--campaign="):
			only = arg.get_slice("=", 1)
		elif arg == "--tall":
			tall = true
	DirAccess.make_dir_recursive_absolute(out)
	var win := Vector2i(540, 960) if tall else Vector2i(1280, 800)
	get_window().min_size = Vector2i.ZERO
	get_window().size = win
	DisplayServer.window_set_size(win)
	var bg := ColorRect.new()
	bg.color = Color("20262c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	await get_tree().process_frame
	for c in CampaignCatalog.CAMPAIGNS:
		if only != "" and c["id"] != only:
			continue
		for i in CampaignCatalog.BATTLES:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var player: Dictionary = GodCatalog.gods_of(c["player"], GodCatalog.PRIMARY)[0]
			var second: Dictionary = GodCatalog.gods_of(c["player"], GodCatalog.SECONDARY)[0]
			var state := CampaignCatalog.create_match(c["id"], i, tall, player["id"], second["id"], 1, rng)
			if state == null:
				print("missing board: %s %d" % [c["id"], i + 1])
				continue
			state.fog = false
			var view := RealmView.new()
			view.set_anchors_preset(Control.PRESET_FULL_RECT)
			view.interactive = false
			add_child(view)
			view.setup(state, Looks.TERRAIN.get(c["enemy"], Looks.TERRAIN["greek"]), c["enemy"])
			for k in 6:
				await get_tree().process_frame
			var name := "%s_%d_%s" % [c["id"], i + 1, "tall" if tall else "wide"]
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
			print("saved ", name)
			view.queue_free()
			await get_tree().process_frame
	get_tree().quit()
