class_name Localization
extends RefCounted
## The languages the game is translated into (the same as Chasm of Knights'). The English texts in the
## code and the catalogs are the translation keys, so English needs no table: a text without a
## translation is shown as it is. The tables (session/l10n/) hold the other nine, in the order of
## TRANSLATED: LocaleUi (menus, the war, the help), LocaleGods (pantheons, gods, rules' names and
## effects), LocaleLore (the Book of the Gods' stories) and LocaleCampaigns (the
## campaigns' battle names, briefings and stories). Texts built with % are translated first and
## formatted after, e.g. tr("%d lands") % 3, so every translation keeps the same placeholders in order.

## code and the language's own name (what its speakers call it).
const LANGUAGES: Array[Dictionary] = [
	{"code": "en", "name": "English"},
	{"code": "es", "name": "Español"},
	{"code": "de", "name": "Deutsch"},
	{"code": "fr", "name": "Français"},
	{"code": "it", "name": "Italiano"},
	{"code": "pt", "name": "Português"},
	{"code": "ru", "name": "Русский"},
	{"code": "bg", "name": "Български"},
	{"code": "zh", "name": "中文"},
	{"code": "ja", "name": "日本語"},
]
## The columns of the tables.
const TRANSLATED: Array[String] = ["es", "de", "fr", "bg", "ru", "it", "pt", "zh", "ja"]

static var _installed := false


static func tables() -> Array[Dictionary]:
	return [LocaleUi.DATA, LocaleGods.DATA, LocaleLore.DATA, LocaleCampaigns.DATA]


## Registers the translations with the engine (once).
static func install() -> void:
	if _installed:
		return
	_installed = true
	for i in TRANSLATED.size():
		var t := Translation.new()
		t.locale = TRANSLATED[i]
		for table in tables():
			for key: String in table:
				t.add_message(key, table[key][i])
		TranslationServer.add_translation(t)


## `key` in the language `code`, whatever language is chosen now (English: the key itself).
static func translate(key: String, code: String) -> String:
	var column := TRANSLATED.find(code)
	if column < 0:
		return key
	for table in tables():
		if table.has(key):
			return table[key][column]
	return key


static func is_supported(code: String) -> bool:
	for l in LANGUAGES:
		if l["code"] == code:
			return true
	return false


## The language the computer is set to, if we have it, else English.
static func detect() -> String:
	var code := OS.get_locale_language()
	return code if is_supported(code) else "en"


static func apply(code: String) -> void:
	install()
	TranslationServer.set_locale(code if is_supported(code) else "en")


## A text in the language shown, from code that is not a Node (static functions, the core's data).
static func t(key: String) -> String:
	return TranslationServer.translate(key)
