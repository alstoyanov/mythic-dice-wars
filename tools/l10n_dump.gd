extends SceneTree
## Writes every text of the catalogs that the game shows (the gods, the realms, the rules, the stories of
## the Book of the Gods) as JSON, by table: {"gods": [...], "lore": [...], "ui": [...]}. Run by
## tools/l10n_keys.py, which adds the texts of the code and lists what the tables lack:
##   godot --headless --path . --script res://tools/l10n_dump.gd -- --out=<file.json>


func _init() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
	var gods: Array[String] = []
	var lore: Array[String] = []
	var ui: Array[String] = []

	for p in GodCatalog.PANTHEONS:
		gods.append_array([str(p["name"]), str(p["realm"])])
	for g in GodCatalog.GODS:
		for key in ["name", "title", "boon_name", "boon_text", "bane_name", "bane_text"]:
			if g.has(key):
				gods.append(str(g[key]))
	for id in Heroes.HEROES:
		gods.append_array([str(Heroes.HEROES[id]["name"]), str(Heroes.HEROES[id]["title"])])
	gods.append("The Hero")
	for id in GodLore.REALMS:
		var r: Dictionary = GodLore.REALMS[id]
		gods.append_array([str(r["name"]), str(r["subtitle"])])
		lore.append(str(r["about"]))
	for id in GodLore.GODS:
		var g: Dictionary = GodLore.GODS[id]
		lore.append(str(g.get("lore", "")))
		lore.append(str(g.get("did_you_know", "")))

	for id in Mechanics.NAMES:
		ui.append_array([str(Mechanics.NAMES[id]), str(Mechanics.SUMMARY.get(id, "")), str(Mechanics.TEXT.get(id, ""))])
	ui.append(Mechanics.EPIC_TEXT)
	for o in Omens.OMENS:
		ui.append_array([str(o["name"]), str(o["text"])])
	for realm in Ages.NAMES:
		for n in Ages.NAMES[realm]:
			ui.append(str(n))
	for r in Ages.RULES:
		ui.append(r)
	for b in Rites.BRANCH_NAMES:
		ui.append(str(Rites.BRANCH_NAMES[b]))
	for r in Rites.RITES:
		ui.append_array([str(r["name"]), str(r["text"])])
	for k in Forge.NAMES:
		ui.append(str(Forge.NAMES[k]))
	for k in Forge.TEXT:
		ui.append(str(Forge.TEXT[k]))
	for k in HolySites.KIND_NAMES:
		ui.append(str(HolySites.KIND_NAMES[k]))
	for k in HolySites.RULES:
		ui.append(str(HolySites.RULES[k]))
	for realm in HolySites.NAMES:
		for k in HolySites.NAMES[realm]:
			ui.append(str(HolySites.NAMES[realm][k]))
	ui.append_array(AiPlayer.LEVEL_NAMES)
	ui.append_array(GameSettings.ANIM_NAMES)
	ui.append_array(GameSettings.HOLD_NAMES)
	for c in CampaignCatalog.CAMPAIGNS:
		ui.append(str(c["title"]))
	# The campaigns' battle names and stories (a table of their own).
	var campaigns: Array[String] = []
	for c in CampaignCatalog.CAMPAIGNS:
		var id: String = c["id"]
		campaigns.append(CampaignStory.intro(id))
		for i in CampaignCatalog.BATTLES:
			campaigns.append(str(CampaignCatalog.battle(id, i)["name"]))
			campaigns.append(CampaignStory.briefing(id, i))
			campaigns.append(CampaignStory.victory(id, i))
		campaigns.append(CampaignStory.outro(id))
	ui.append_array(CampaignCatalog.DIFFICULTIES)
	var obstacles: Dictionary = load("res://presentation/campaign_screen.gd").OBSTACLE_NAMES
	for k in obstacles:
		ui.append(str(obstacles[k]))
	for size in MapGenerator.SIZES:
		ui.append(str(size).capitalize())

	var data := {"gods": _clean(gods), "lore": _clean(lore), "ui": _clean(ui), "campaigns": _clean(campaigns)}
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	quit()


static func _clean(list: Array[String]) -> Array[String]:
	var seen := {}
	var out: Array[String] = []
	for s in list:
		if s != "" and not seen.has(s):
			seen[s] = true
			out.append(s)
	return out
