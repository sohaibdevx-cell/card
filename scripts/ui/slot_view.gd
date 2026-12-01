class_name SlotView
extends PanelContainer
## A clickable slot. Used for battlefield slots and for cards in hand, so the
## UI has exactly one input path: click a slot, GameUI decides what it means.

signal slot_clicked(zone_kind: int, index: int)

const KIND_HAND := 0
const KIND_PLAYER_FIELD := 1
const KIND_ENEMY_FIELD := 2

var zone_kind: int = KIND_PLAYER_FIELD
var index: int = 0
var card: CardInstance = null

var _built := false
var _style: StyleBoxFlat = null
var _accent: Color = Color(0.4, 0.4, 0.45)


func setup(p_zone_kind: int, p_index: int, p_card: CardInstance, p_color: Color, p_selected: bool, p_highlighted: bool) -> void:
	zone_kind = p_zone_kind
	index = p_index
	card = p_card
	_accent = p_color
	_build()
	_refresh(p_selected, p_highlighted)


func _build() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(136, 162) if zone_kind == KIND_HAND else Vector2(146, 172)

	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.09, 0.09, 0.12)
	_style.set_corner_radius_all(8)
	_style.set_border_width_all(2)
	_style.set_content_margin_all(4)
	add_theme_stylebox_override("panel", _style)

	if card != null:
		var view := CardView.new()
		view.setup(card, _accent)
		add_child(view)
	else:
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(center)
		var label := Label.new()
		label.text = "Empty"
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.46))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(label)


func _refresh(p_selected: bool, p_highlighted: bool) -> void:
	if _style == null:
		return
	if p_selected:
		_style.border_color = Color(1.0, 0.85, 0.3)
		_style.set_border_width_all(3)
	elif p_highlighted:
		_style.border_color = Color(0.4, 0.9, 0.55)
		_style.set_border_width_all(2)
	elif card != null:
		_style.border_color = _accent.darkened(0.35)
		_style.set_border_width_all(2)
	else:
		_style.border_color = Color(0.2, 0.2, 0.24)
		_style.set_border_width_all(1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_clicked.emit(zone_kind, index)
		accept_event()
