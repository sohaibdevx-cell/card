class_name CardView
extends PanelContainer
## Placeholder card face. Reads a CardInstance and never writes to it.
## Final artwork plugs in here later through CardData.artwork; no rule touches it.

var card: CardInstance = null
var faction_color: Color = Color(0.45, 0.45, 0.5, 1.0)

var _built := false
var _style: StyleBoxFlat = null
var _title: Label = null
var _stats: Label = null
var _souls: Label = null
var _ability: Label = null
var _art: ColorRect = null
var _art_letter: Label = null


func setup(p_card: CardInstance, p_color: Color) -> void:
	card = p_card
	faction_color = p_color
	_build()
	_refresh()


func _build() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 146)

	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.14, 0.14, 0.18)
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(6)
	_style.set_content_margin_all(5)
	add_theme_stylebox_override("panel", _style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_art = ColorRect.new()
	_art.custom_minimum_size = Vector2(0, 40)
	_art.color = faction_color.darkened(0.6)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_art)

	_art_letter = Label.new()
	_art_letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_art_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_art_letter.add_theme_font_size_override("font_size", 22)
	_art_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(_art_letter)

	_title = _make_label(12, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_title)

	_stats = _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_stats)

	_souls = _make_label(11, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_souls)

	_ability = _make_label(9, HORIZONTAL_ALIGNMENT_LEFT)
	_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability.custom_minimum_size = Vector2(0, 26)
	box.add_child(_ability)


func _make_label(font_size: int, alignment: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = alignment
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _refresh() -> void:
	if card == null or card.data == null:
		_title.text = "?"
		return

	_title.text = card.display_name()
	_stats.text = "ATK %d   HP %d/%d" % [
		card.attack_power(), maxi(0, card.current_health), card.max_health()
	]
	_souls.text = "Souls %d" % card.current_souls
	_ability.text = card.data.ability_summary()
	_ability.visible = card.data.has_ability()
	_art_letter.text = card.display_name().substr(0, 1).to_upper()
	_art.color = faction_color.darkened(0.6)
	_style.border_color = faction_color

	if card.current_health <= 0:
		_style.bg_color = Color(0.26, 0.1, 0.1)
	elif card.is_damaged():
		_style.bg_color = Color(0.2, 0.16, 0.12)
	else:
		_style.bg_color = Color(0.14, 0.14, 0.18)

	if card.current_souls <= 0:
		_souls.add_theme_color_override("font_color", Color(0.95, 0.4, 0.4))
	elif card.current_souls == 1:
		_souls.add_theme_color_override("font_color", Color(0.95, 0.75, 0.35))
	else:
		_souls.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
