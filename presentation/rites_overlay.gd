class_name RitesOverlay
extends ScreenOverlay
## The rites (docs/MECHANICS.md §6) over the war: three branches of three tiers, what the player owns,
## what they can buy now and why not the rest. A rite bought here is reported with `chosen`.

signal chosen(rite_id: String)

## A rite's place in its branch's picture (docs/art_prompts/15): tier 1, the two of tier 2, tier 3.
const ICON_INDEX := {"1": 1, "2a": 2, "2b": 3, "3": 4}

var state: MatchState
var player: int
var can_buy: bool  ## the player's turn, nothing busy


func _init(match_state: MatchState, p: int, buy: bool) -> void:
	super._init()
	state = match_state
	player = p
	can_buy = buy


func _build() -> void:
	var k := k()
	var me := state.players[player]
	var title := Label.new()
	title.text = tr("Rites")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_font_size_override("font_size", roundi(28 * k))
	col.add_child(title)
	var intro := Label.new()
	intro.text = tr("Favour: %d. Tiers cost %d, %d and %d favour; each needs the one before, and at the second you choose one of two. One rite per turn.") % [
		me.favor, Rites.COSTS[0], Rites.COSTS[1], Rites.COSTS[2]]
	if not can_buy:
		intro.text += " " + tr("(You can buy on your turn.)")
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.x = room()
	intro.add_theme_font_size_override("font_size", roundi(14 * k))
	intro.modulate = Color(1, 1, 1, 0.8)
	col.add_child(intro)
	var grid := GridContainer.new()
	grid.columns = 1 if Ui.is_narrow() else 3
	grid.add_theme_constant_override("h_separation", roundi(14 * k))
	grid.add_theme_constant_override("v_separation", roundi(10 * k))
	col.add_child(grid)
	var width := room() if grid.columns == 1 else (room() - 28.0 * k) / 3.0
	for branch in Rites.BRANCHES:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", roundi(4 * k))
		box.custom_minimum_size.x = width
		grid.add_child(box)
		var head := Label.new()
		head.text = tr(Rites.BRANCH_NAMES[branch])
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_theme_font_override("font", UiTheme.bold_font())
		head.add_theme_font_size_override("font_size", roundi(19 * k))
		box.add_child(head)
		for tier in [1, 2, 3]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", roundi(6 * k))
			for r: Dictionary in Rites.of_branch(branch, tier):
				line.add_child(_rite_button(r, me, (width - 6.0 * k) / (2.0 if tier == 2 else 1.0), k))
			box.add_child(line)
	back_row()


func _rite_button(r: Dictionary, me: MatchState.PlayerState, width: float, k: float) -> Button:
	var id: String = r["id"]
	var b := Button.new()
	b.custom_minimum_size.x = width
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", roundi(14 * k))
	var owned := me.rites.has(id)
	var why := "" if owned else (state.rite_block_reason(id) if can_buy and state.current == player else Rites.block_reason(id, me.rites))
	var head := "✓ %s" % tr(r["name"]) if owned else "%s (%d)" % [tr(r["name"]), Rites.cost(id)]
	b.text = "%s\n%s" % [head, tr(r["text"])]
	var icon := "res://assets/rites/%s/%d.png" % [r["branch"], ICON_INDEX.get(id.get_slice("_", 1), 1)]
	if ResourceLoader.exists(icon):
		b.icon = load(icon)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", roundi(36 * k))
	b.tooltip_text = why if why != "" else tr(r["text"])
	if owned:
		b.disabled = true
		b.modulate = Color(1.0, 0.92, 0.6)
	elif not can_buy or why != "":
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.6)
	b.pressed.connect(func() -> void:
		chosen.emit(id)
		close())
	return b
