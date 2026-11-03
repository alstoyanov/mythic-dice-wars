extends SceneTree
## Bakes the campaigns' boards (docs/CAMPAIGNS.md §5.2): every battle's recipe (CampaignCatalog) into
## campaigns/maps/<campaign>_<battle>_<wide|tall>.json, trying the next seeds where a check fails.
##   godot --headless --path . -s tools/bake_campaign_maps.gd [-- --only=long_winter[,two_lands]]
## Prints each board's territories (smallest and largest), its land and the cells of each obstacle.

const TRIES := 40


func _init() -> void:
	var only: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = Array(arg.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CampaignCatalog.MAPS_DIR))
	var failures := 0
	for c in CampaignCatalog.CAMPAIGNS:
		if not only.is_empty() and not only.has(c["id"]):
			continue
		for i in CampaignCatalog.BATTLES:
			var b: Dictionary = c["battles"][i]
			for tall in [false, true]:
				if not _bake(c["id"], i, b, tall):
					failures += 1
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _bake(id: String, i: int, b: Dictionary, tall: bool) -> bool:
	var count: int = MapGenerator.SIZES[CampaignCatalog.battle_size(i)]
	var aspect := CampaignCatalog.ASPECT_TALL if tall else CampaignCatalog.ASPECT_WIDE
	var errors := {}
	var start := CampaignCatalog.base_seed(id, i) + (500 if tall else 0)
	for k in TRIES:
		var made := MapGenerator.generate_designed(start + k, count, aspect, CampaignCatalog.battle_grid(i), b["features"])
		var m: RealmMap = made["map"]
		if m == null:
			errors[made["error"]] = errors.get(made["error"], 0) + 1
			continue
		var d := m.to_dict()
		d["seed"] = start + k
		d["battle"] = "%s %d: %s" % [id, i + 1, b["name"]]
		var path := CampaignCatalog.map_path(id, i, tall)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(d, " ") + "\n")
		file.close()
		var back := CampaignCatalog.load_map(id, i, tall)
		if back == null or back.count() != count:
			print("%s: the board does not read back" % path)
			return false
		var sizes: Array = m.territories.map(func(t: RealmMap.Territory) -> int: return t.cells.size())
		var land := 0
		for t in m.territories:
			land += t.cells.size()
		var kinds := {}
		for kind in m.cell_obstacle:
			if kind > 0:
				kinds[RealmMap.OBSTACLES[kind]] = kinds.get(RealmMap.OBSTACLES[kind], 0) + 1
		print("%-34s %s seed %d (try %d): %d territories of %d-%d cells, land %d, obstacles %s" % [
			"%s %d %s" % [id, i + 1, b["name"]], "tall" if tall else "wide", start + k, k + 1, count,
			sizes.min(), sizes.max(), land, kinds])
		return true
	print("%s %d %s %s: FAILED %s" % [id, i + 1, b["name"], "tall" if tall else "wide", errors])
	return false
