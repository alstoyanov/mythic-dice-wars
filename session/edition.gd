class_name Edition
extends RefCounted
## Which edition of the game this build is, and what of it the player may play.
##   full    no feature tag: everything (the editor, the desktop builds, the "Android" test preset)
##   play    "edition_play" (the "Google Play" export preset, com.mytholore.mythicdice): free, with the whole
##           game in it. The pantheons in FREE_PANTHEONS and the campaigns in FREE_CAMPAIGNS are open; the
##           rest is shown locked until the player buys the full game (one in-app purchase, see Store).
## Locked means: a locked pantheon cannot be the player's own (New War, the Classic theme, online, the Book
## of the Gods' "Play with"), and a locked campaign cannot be played. The computer's rivals and online
## opponents still bring every pantheon, and the Book of the Gods shows them all.
## For a try on a computer: run with "-- --edition=play".

const FULL := "full"
const PLAY := "play"
## The Play edition's free part (pantheon ids of GodCatalog, campaign ids of CampaignCatalog). The two
## campaigns are played with and against these three pantheons only.
const FREE_PANTHEONS: Array[String] = ["greek", "norse", "egyptian"]
const FREE_CAMPAIGNS: Array[String] = ["long_winter", "two_lands"]
## Where Store keeps whether the full game is owned (so it stays open offline).
const CACHE_PATH := "user://store.cfg"

static var _current := ""
static var _owned_loaded := false
static var _owned := false


## This build's edition.
static func current() -> String:
	if _current == "":
		_current = FULL
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--edition="):
				_current = arg.substr(10)
		if OS.has_feature("edition_play"):
			_current = PLAY
	return _current


## Whether this edition sells the full game (an in-app purchase).
static func sells_full_game() -> bool:
	return current() == PLAY


## Whether the player owns the full game (Store sets it; read from CACHE_PATH at first).
static func full_game_owned() -> bool:
	if not _owned_loaded:
		_owned_loaded = true
		var cfg := ConfigFile.new()
		if cfg.load(CACHE_PATH) == OK:
			_owned = bool(cfg.get_value("full_game", "owned", false))
	return _owned


static func set_full_game_owned(on: bool) -> void:
	_owned_loaded = true
	_owned = on


## Whether part of the game is locked: the Play edition before the full game is bought.
static func is_limited() -> bool:
	return sells_full_game() and not full_game_owned()


static func is_pantheon_locked(id: String) -> bool:
	return is_limited() and not FREE_PANTHEONS.has(id)


static func is_campaign_locked(id: String) -> bool:
	return is_limited() and not FREE_CAMPAIGNS.has(id)
