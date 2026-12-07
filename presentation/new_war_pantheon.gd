extends Control
## New War, step 3 (WarSetup, a Mythic war): the pantheon, each one's realm painting with its die. It also sets
## the realm: the menus and the map take its look, and the war its music (heard here as it is chosen). Next: its
## gods (god_select).

const TILE := Vector2(168, 128)  ## a pantheon's tile at scale 1

var _backdrop: MenuBackdrop
var _col: VBoxContainer
var _pantheons: VBoxContainer
var _note: Label


func _ready() -> void:
	_backdrop = Ui.setup_screen(self)
	_col = Ui.centered_column(self, 10)
	WarSetup.title(_col, "Your Pantheon")
	WarSetup.step_bar(_col, 2)
	_pantheons = WarSetup.group("")
	(_pantheons.get_meta("heading") as Label).visible = false
	_col.add_child(_pantheons)
	var group := ButtonGroup.new()
	for p in GodCatalog.PANTHEONS:
		var id: String = p["id"]
		var b := WarSetup.add_tile(_pantheons, WarPicture.new(WarPicture.Kind.PANTHEON, 0, id), p["name"],
			"%s: %s" % [tr(p["name"]), _gods_text(id)], TILE, group, GameSettings.pantheon == id, func() -> void:
				if GameSettings.pantheon != id:
					GameSettings.set_pantheon(id)
					Ui.retheme(self, _backdrop)
					Music.play(music_track())
				_show_note(id))
		if Edition.is_pantheon_locked(id):
			UnlockOffer.lock(b)
		b.mouse_entered.connect(func() -> void: _show_note(id))
		b.mouse_exited.connect(func() -> void: _show_note(GameSettings.pantheon))
	_note = WarSetup.note(_col)
	_show_note(GameSettings.pantheon)
	WarSetup.nav_row(_col, func() -> void: WarSetup.go(get_tree(), 1), func() -> void: WarSetup.go(get_tree(), 3), false,
		"res://presentation/new_war_pantheon.tscn")
	Ui.on_resize(_pantheons, func() -> void: _fit.call_deferred())


## "Zeus, Athena, Demeter, Ares, Hermes and Hades"
static func _gods_text(pantheon: String) -> String:
	var names: Array[String] = []
	for g in GodCatalog.gods_of(pantheon, GodCatalog.PRIMARY) + GodCatalog.gods_of(pantheon, GodCatalog.SECONDARY):
		names.append(TranslationServer.translate(g["name"]))
	return TranslationServer.translate("%s and %s") % [", ".join(names.slice(0, names.size() - 1)), names[-1]]


## The chosen realm's war track (Music asks for it when the screen opens).
func music_track() -> String:
	return Looks.current_id() + "_war"


func _show_note(id: String) -> void:
	var p := GodCatalog.pantheon(id)
	_note.text = tr("%s, home of the %s gods: %s.") % [tr(p["realm"]), tr(p["name"]), _gods_text(id)]


func _fit() -> void:
	WarSetup.fit(_col, [[5, 1.0], [3, 1.3], [3, 1.0], [9, 1.0], [4, 1.0]], _arrange)


## `layout`: [tiles per row, how much taller (a phone held upright)].
func _arrange(layout: Array, s: float) -> void:
	WarSetup.arrange_group(_pantheons, s, layout[0], layout[1])
	WarSetup.size_note(_note, s, maxf(_pantheons.get_combined_minimum_size().x, 260.0))
