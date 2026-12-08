extends Node
## Cloud save (autoload "CloudSave"): keeps the campaigns' progress on the player's Mytholore account, so
## it continues on another device. Opt-in and off by default; the switch belongs to the account (set here
## or on the website), and this asks the server.
##
## The local file stays the game's working copy and the game never waits for the server. Every
## CHECK_EVERY seconds the file is compared with what was last in sync, and uploaded when it changed;
## the server's copy is looked at on start, on logging in, when the app comes back and every PULL_EVERY
## seconds. Uploads name the revision they are based on: when another device saved in between, the
## server merges the two (battles won and openings seen only grow; the difficulty and the gods last
## chosen are this device's) and sends the result back, which replaces the local file. So no progress is
## lost on either side.
##
## Slot (the server's Mythic Dice Wars module): "campaigns" holds user://campaigns.cfg (CampaignProgress)
## as JSON: {"format_version": 1, "won": {campaign: battles}, "seen": {campaign: true}, "difficulty": n,
## "gods": {pantheon: [primary, secondary]}}.

## The switch, the sync state or its message changed (the account screen redraws).
signal changed
## Progress came from the server and was written to the local file (screens showing it redraw).
signal restored

const GAME_ID := "mythic-dice-wars"
const STATE_PATH := "user://cloud_save.cfg"
const CHECK_EVERY := 20.0
const PULL_EVERY := 300.0
const SLOT := "campaigns"

var enabled := false  ## as the server last said
var syncing := false
var last_sync := 0  ## unix seconds of the last complete sync, 0 = none yet
var last_error := ""  ## why the last sync failed, "" when it worked
var online: Node  ## the account (the Online autoload; tests give each "device" its own)
var state_path: String = STATE_PATH  ## tests use other files
var campaigns_path: String = CampaignProgress.PATH

var _account := ""  ## whose sync state is kept (server and user id): another account starts afresh
var _revisions := {}  ## slot -> the server revision the local file was last in sync with
var _hashes := {}  ## slot -> the local document's hash at that time
var _check := CHECK_EVERY
var _pull := PULL_EVERY
var _known := false  ## the server's switch was read since logging in


func _ready() -> void:
	if online == null:
		online = Online
	_load()
	online.account_changed.connect(_on_account_changed)
	if online.is_logged_in():
		_on_account_changed()


func _process(delta: float) -> void:
	if not online.is_logged_in() or syncing:
		return
	_check -= delta
	_pull -= delta
	if _pull <= 0.0 or (not _known and _check <= 0.0):
		sync(true)
	elif enabled and _check <= 0.0:
		sync(false)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if enabled and not syncing and online != null and online.is_logged_in():
				sync(false)  # leaving: send what changed (best effort)
		NOTIFICATION_APPLICATION_RESUMED:
			_pull = 0.0  # another device may have played meanwhile


## Turns cloud save on or off for the account. On: uploads this device's progress and downloads the
## other devices' (merged). Off keeps what the server has unless `delete`. {ok, message}.
func set_enabled(on: bool, delete := false) -> Dictionary:
	var r: Dictionary = await online.api("PUT", _path("/cloud-save"), {"enabled": on, "delete": delete})
	if r["status"] != 200:
		last_error = online.error_text(r)
		changed.emit()
		return {"ok": false, "message": last_error}
	_take_state(r["data"])
	if delete:
		_revisions = {}
		_hashes = {}
		_save()
	changed.emit()
	if on:
		await sync(true)
	return {"ok": last_error == "", "message": last_error}


## Brings the local file and the server's copy together: uploads what changed here, downloads what
## changed elsewhere. `pull`: also asks the server for its revision (else only uploads).
func sync(pull := true) -> void:
	if syncing or not online.is_logged_in():
		return
	syncing = true
	_check = CHECK_EVERY
	changed.emit()
	var ok := await _sync(pull)
	syncing = false
	if ok:
		last_error = ""
		if enabled:
			last_sync = int(Time.get_unix_time_from_system())
	_save()
	changed.emit()


func _sync(pull: bool) -> bool:
	var on_server := {}  # slot -> revision; only known when pulling
	if pull or not _known:
		var r: Dictionary = await online.api("GET", _path("/cloud-save"))
		if r["status"] != 200:
			last_error = online.error_text(r)
			return false
		_take_state(r["data"])
		_pull = PULL_EVERY
		for s: Dictionary in r["data"].get("slots", []):
			on_server[str(s.get("slot_key", ""))] = int(s.get("revision", 0))
		pull = true
	if not enabled:
		return true
	var doc: Variant = _local_doc()
	var have := int(_revisions.get(SLOT, 0))
	var edited: bool = doc != null and _hash(doc) != str(_hashes.get(SLOT, ""))
	if pull and int(on_server.get(SLOT, 0)) != have:
		if not on_server.has(SLOT):  # deleted on the server (the website): this device sends it again
			have = 0
			edited = doc != null
		elif not edited:  # changed elsewhere only: take the server's copy
			var g: Dictionary = await online.api("GET", _path("/saves/" + SLOT))
			if g["status"] != 200:
				last_error = online.error_text(g)
				return false
			if _write(g["data"].get("doc", {}), int(g["data"].get("revision", 0)), doc):
				restored.emit()
			return true
	if not edited:
		return true
	# Based on `have`: when the server holds a newer revision it merges, and sends back the result.
	var p: Dictionary = await online.api("PUT", _path("/saves/" + SLOT), {"format_version": 1, "doc": _whole(doc)},
		PackedStringArray(["If-Match: \"%d\"" % have]))
	if p["status"] != 200:
		last_error = online.error_text(p)
		return false
	if _write(p["data"].get("doc", doc), int(p["data"].get("revision", 0)), doc):
		restored.emit()
	return true


func _take_state(data: Dictionary) -> void:
	enabled = bool(data.get("enabled", false))
	_known = true


func _path(rest: String) -> String:
	return "/api/v1/games/%s%s" % [GAME_ID, rest]


# ---------- the local file ----------

## The campaigns' progress as the slot's document, or null when there is none worth keeping (nothing won,
## no opening seen).
func _local_doc() -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(campaigns_path) != OK:
		return null
	var won := {}
	var seen := {}
	var any := false
	if cfg.has_section("won"):
		for id in cfg.get_section_keys("won"):
			var n := clampi(int(cfg.get_value("won", id, 0)), 0, CampaignCatalog.BATTLES)
			if _name_ok(id):
				won[id] = n
				any = any or n > 0
	if cfg.has_section("seen"):
		for id in cfg.get_section_keys("seen"):
			if _name_ok(id) and bool(cfg.get_value("seen", id, false)):
				seen[id] = true
				any = true
	if not any:
		return null
	var doc := {"format_version": 1, "won": won, "seen": seen,
		"difficulty": clampi(int(cfg.get_value("options", "difficulty", 1)), 0, CampaignCatalog.DIFFICULTIES.size() - 1)}
	var gods := {}
	if cfg.has_section("gods"):
		for p in cfg.get_section_keys("gods"):
			var pick: Variant = cfg.get_value("gods", p, [])
			if _name_ok(p) and pick is Array and pick.size() == 2 and _name_ok(str(pick[0])) and _name_ok(str(pick[1])):
				gods[p] = [str(pick[0]), str(pick[1])]
	doc["gods"] = gods
	return doc


## Writes the server's document into the local file and remembers it as in sync. Returns whether the
## file changed. `based_on`: the local document when the request started; if the player made progress
## while it was on its way, that progress is kept (and goes up next time, merged again).
func _write(doc: Dictionary, revision: int, based_on: Variant) -> bool:
	var before: Variant = _local_doc()
	if (before == null) != (based_on == null) or (before != null and _hash(before) != _hash(based_on)):
		_revisions[SLOT] = revision
		_hashes[SLOT] = _hash(based_on) if based_on != null else ""
		return false
	var cfg := ConfigFile.new()
	cfg.load(campaigns_path)  # keeps anything this file holds that the slot does not
	var won: Variant = doc.get("won", {})
	if won is Dictionary:
		for id: String in won:
			# The higher one: a battle won while the upload was on its way still counts.
			cfg.set_value("won", id, maxi(int(won[id]), int(cfg.get_value("won", id, 0))))
	var seen: Variant = doc.get("seen", {})
	if seen is Dictionary:
		for id: String in seen:
			if bool(seen[id]):
				cfg.set_value("seen", id, true)
	if doc.has("difficulty"):
		cfg.set_value("options", "difficulty", int(doc["difficulty"]))
	var gods: Variant = doc.get("gods", {})
	if gods is Dictionary:
		for p: String in gods:
			var pick: Variant = gods[p]
			if pick is Array and pick.size() == 2:
				cfg.set_value("gods", p, [str(pick[0]), str(pick[1])])
	if cfg.save(campaigns_path) != OK:
		push_warning("Cloud save: cannot write " + campaigns_path)
		return false
	if campaigns_path == CampaignProgress.PATH:
		CampaignProgress.reload()
	var after: Variant = _local_doc()
	_revisions[SLOT] = revision
	_hashes[SLOT] = _hash(after) if after != null else ""
	return before == null or after == null or _hash(before) != _hash(after)


## Godot reads every JSON number as a float and writes whole ones back as "2.0"; the server keeps
## counts as integers, so whole numbers go up as integers.
static func _whole(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if is_equal_approx(v, roundf(v)) and absf(v) < 9.0e15 else v
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[k] = _whole(v[k])
			return d
		TYPE_ARRAY:
			var a := []
			for x: Variant in v:
				a.append(_whole(x))
			return a
	return v


static func _hash(doc: Variant) -> String:
	return JSON.stringify(_whole(doc), "", true).sha256_text()


static func _name_ok(s: String) -> bool:
	if s.length() < 1 or s.length() > 32:
		return false
	for ch in s:
		if not (ch >= "a" and ch <= "z") and not (ch >= "0" and ch <= "9") and ch != "_":
			return false
	return true


# ---------- account and storage ----------

func _on_account_changed() -> void:
	var who: String = online.server_url + "|" + online.user_id if online.is_logged_in() else ""
	if who != _account:
		# Another account (or logged out): its sync state starts afresh. The local file stays.
		_account = who
		_revisions = {}
		_hashes = {}
		enabled = false
		_known = false
		last_sync = 0
		last_error = ""
		_save()
		changed.emit()
	if online.is_logged_in() and online.user_id != "":
		_check = 1.0  # ask the server soon (also right after logging in)
		_known = false


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(state_path) != OK:
		return
	_account = str(cfg.get_value("sync", "account", ""))
	enabled = bool(cfg.get_value("sync", "enabled", false))
	last_sync = int(cfg.get_value("sync", "last_sync", 0))
	_revisions = cfg.get_value("sync", "revisions", {})
	_hashes = cfg.get_value("sync", "hashes", {})


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sync", "account", _account)
	cfg.set_value("sync", "enabled", enabled)
	cfg.set_value("sync", "last_sync", last_sync)
	cfg.set_value("sync", "revisions", _revisions)
	cfg.set_value("sync", "hashes", _hashes)
	cfg.save(state_path)
