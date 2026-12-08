extends Node
## End-to-end test of cloud save against a running Mytholore Game Server: two devices of one test
## account, each with its own login and campaigns file. Device A turns cloud save on and uploads its
## campaigns; device B, with other progress, syncs and gets the merge of both (battles won and openings
## seen only grow; the difficulty and gods are the uploader's); A syncs and gets it too.
##
##   godot --headless --path . res://tests/cloud_save_test.tscn -- --server=http://127.0.0.1:8080
##
## Exits with 0 on success, 1 on failure, 2 if the server cannot be reached.

const EMAIL := "dice-cloud-save-test@example.com"
const PASSWORD := "online test password 1"
const DIR := "user://cloud_save_test"

var _failures: PackedStringArray = []


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL: timed out")
		_finish(1))
	var server := Online.DEFAULT_SERVER
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			server = arg.substr(9)
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	var a: Node = await _device("a", server)
	var b: Node = await _device("b", server)
	if a == null or b == null:
		_finish(2)
		return
	var path := "/api/v1/games/%s" % a.GAME_ID
	await a.online.api("PUT", path + "/cloud-save", {"enabled": false, "delete": true})

	# Device A: two battles of the first campaign won, its opening seen, Hard, Zeus and Ares.
	_write(a, {"won": {"long_winter": 2, "two_lands": 0}, "seen": {"long_winter": true}, "options": {"difficulty": 2},
		"gods": {"greek": ["zeus", "ares"]}})
	await a.sync(true)
	_expect(not a.enabled and a.last_error == "", "off by default: %s" % a.last_error)
	var on: Dictionary = await a.set_enabled(true)
	_expect(on["ok"] and a.enabled, "turning on: %s" % on)
	var stored: Dictionary = (await a.online.api("GET", path + "/saves/campaigns"))["data"].get("doc", {})
	_expect(int(stored.get("won", {}).get("long_winter", 0)) == 2 and int(stored.get("difficulty", -1)) == 2,
		"A's campaigns on the server: %s" % stored)

	# Device B: the first campaign won further, another opening seen, Easy.
	_write(b, {"won": {"long_winter": 4}, "seen": {"two_lands": true}, "options": {"difficulty": 0},
		"gods": {"norse": ["odin", "hel"]}})
	var restored := [false]
	b.restored.connect(func() -> void: restored[0] = true)
	await b.sync(true)
	_expect(restored[0], "B did not announce the restored progress")
	_expect(b.enabled and b.last_error == "", "B's sync: %s" % b.last_error)
	var bc := _read(b)
	_expect(int(bc.get_value("won", "long_winter", 0)) == 4, "B keeps its 4 battles won")
	_expect(bool(bc.get_value("seen", "long_winter", false)) and bool(bc.get_value("seen", "two_lands", false)), "B's openings seen after the merge")
	_expect(int(bc.get_value("options", "difficulty", -1)) == 0, "B keeps its own difficulty (the uploader's)")
	_expect(bc.get_value("gods", "greek", []) == ["zeus", "ares"] and bc.get_value("gods", "norse", []) == ["odin", "hel"],
		"B's gods after the merge: %s / %s" % [bc.get_value("gods", "greek", []), bc.get_value("gods", "norse", [])])

	# Device A syncs: it gets the merged progress.
	await a.sync(true)
	var ac := _read(a)
	_expect(int(ac.get_value("won", "long_winter", 0)) == 4 and bool(ac.get_value("seen", "two_lands", false)),
		"A after syncing: won %s" % ac.get_value("won", "long_winter", 0))
	# Nothing changed: no upload, the revision stays.
	var rev := int((await a.online.api("GET", path + "/saves/campaigns"))["data"].get("revision", 0))
	await a.sync(true)
	await b.sync(true)
	_expect(int((await a.online.api("GET", path + "/saves/campaigns"))["data"].get("revision", 0)) == rev, "a sync without changes uploaded")
	_finish(0 if _failures.is_empty() else 1)


func _device(name: String, server: String) -> Node:
	var o: Node = load("res://session/online.gd").new()
	o.config_path = "%s/online_%s.cfg" % [DIR, name]
	o.server_url = server
	DirAccess.make_dir_recursive_absolute(DIR)
	add_child(o)
	await o._http("POST", "/api/v1/auth/register", {"email": EMAIL, "password": PASSWORD, "display_name": "Cloud Warlord",
		"birth_year": 1990}, false)
	var r: Dictionary = await o.login(EMAIL, PASSWORD)
	if not r["ok"]:
		print("cannot log in: ", r["message"])
		return null
	var c: Node = load("res://session/cloud_save.gd").new()
	c.online = o
	c.state_path = "%s/cloud_%s.cfg" % [DIR, name]
	c.campaigns_path = "%s/campaigns_%s.cfg" % [DIR, name]
	c.set_process(false)  # the test says when to sync
	add_child(c)
	return c


func _write(c: Node, sections: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for section: String in sections:
		for key: String in sections[section]:
			cfg.set_value(section, key, sections[section][key])
	cfg.save(c.campaigns_path)


func _read(c: Node) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(c.campaigns_path)
	return cfg


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		print("FAIL: ", what)


func _finish(code: int) -> void:
	if code == 0:
		print("cloud save test passed")
	get_tree().quit(code)
