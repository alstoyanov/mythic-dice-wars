class_name ActionButton
extends Button
## A square button of the war's bar: a picture filling it (a god's portrait, the hero's, an icon) or a
## drawn glyph, a small number in its corner (a cost, a level, a count), its name and what it does in the
## tooltip. Disabled, the picture dims.

var _pic: TextureRect
var _glyph: Control
var _badge: Label


func _init(tip: String, side: float = 52.0) -> void:
	tooltip_text = tr(tip)
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(side, side)
	_pic = TextureRect.new()
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	for m in ["offset_left", "offset_top"]:
		_pic.set(m, side * 0.1)
	for m in ["offset_right", "offset_bottom"]:
		_pic.set(m, -side * 0.1)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	_badge = Label.new()
	_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_badge.offset_right = -2.0
	_badge.offset_bottom = 1.0
	_badge.add_theme_font_override("font", UiTheme.bold_font())
	_badge.add_theme_font_size_override("font_size", roundi(side * 0.3))
	_badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	_badge.add_theme_constant_override("outline_size", 6)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.visible = false
	add_child(_badge)
	Ui.hover_effect(self)


func set_picture(tex: Texture2D) -> ActionButton:
	_pic.texture = tex
	return self


## A drawn glyph (IconButton.Icon) instead of a picture.
func set_glyph(kind: IconButton.Icon) -> ActionButton:
	if _glyph != null:
		_glyph.queue_free()
	var g := IconButton.Glyph.new()
	g.kind = kind
	_glyph = g
	add_child(g)
	return self


## The number in the corner ("" hides it).
func set_badge(text: String) -> void:
	_badge.text = text
	_badge.visible = text != ""


func set_enabled(on: bool) -> void:
	disabled = not on
	var tone := Color.WHITE if on else Color(1, 1, 1, 0.4)
	_pic.modulate = tone
	if _glyph != null:
		_glyph.modulate = tone
