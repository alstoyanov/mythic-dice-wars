extends SceneTree
## Writes the holy sites (docs/MECHANICS.md §12.3) into the campaign boards already baked, without
## changing their cells: for every battle of a campaign that uses holy sites, both orientations,
## CampaignCatalog.board_sites; a board of a campaign without them loses its "sites".
##   godot --headless --path . -s tools/place_campaign_sites.gd [-- --only=two_lands[,ganga]]


func _init() -> void:
	var only: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = Array(arg.get_slice("=", 1).split(","))
	var failures := 0
	for c in CampaignCatalog.CAMPAIGNS:
		if not only.is_empty() and not only.has(c["id"]):
			continue
		for i in CampaignCatalog.BATTLES:
			for tall in [false, true]:
				var path := CampaignCatalog.map_path(c["id"], i, tall)
				for p in [path, path.replace(".json", "_large.json")]:
					if not FileAccess.file_exists(p):
						if p == path:
							print("%s: missing" % p)
							failures += 1
						continue
					var d = JSON.parse_string(FileAccess.get_file_as_string(p))
					var m: RealmMap = RealmMap.from_dict(d) if d is Dictionary else null
					if m == null:
						print("%s: broken" % p)
						failures += 1
						continue
					var sites := CampaignCatalog.board_sites(c["id"], i, m)
					d.erase("sites")
					if not sites.is_empty():
						var named := {}
						var keys: Array = sites.keys()
						keys.sort()
						for t: int in keys:
							named[str(t)] = sites[t]
						d["sites"] = named
					var file := FileAccess.open(p, FileAccess.WRITE)
					file.store_string(JSON.stringify(_ints(d), " ") + "\n")
					file.close()
					var kinds := {}
					for t: int in sites:
						kinds[sites[t]] = kinds.get(sites[t], 0) + 1
					print("%-48s %s" % [p.get_file(), kinds])
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)


## JSON reads every number as a float; whole numbers are written back as whole numbers.
static func _ints(v: Variant) -> Variant:
	if v is float and v == floorf(v):
		return int(v)
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _ints(x))
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _ints(v[k])
		return out
	return v
