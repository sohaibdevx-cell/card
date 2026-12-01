class_name GameUI
extends Control
## Placeholder UI.
##
## Rules live in GameSession; this script only renders state and forwards clicks
## as GameCommand objects. It never mutates the match directly, so the same
## commands could later arrive from a network peer instead of a mouse.

const PLAYER_DECK_PATH := "res://data/decks/player_deck.tres"
const AI_DECK_PATH := "res://data/decks/ai_deck.tres"
const MAX_LOG_LINES := 120
const AI_STEP_SECONDS := 0.6
const DEFAULT_HINT := "Select a card in your hand, then click an empty slot to summon it."

var session: GameSession = null

var _round_label: Label = null
var _turn_label: Label = null
var _actions_label: Label = null
var _banner: Label = null
var _enemy_info: Label = null
var _player_info: Label = null
var _enemy_row: HBoxContainer = null
var _player_row: HBoxContainer = null
var _hand_row: HBoxContainer = null
var _log: RichTextLabel = null
var _hint_label: Label = null
var _info_label: Label = null
var _draw_button: Button = null
var _attack_button: Button = null
var _end_turn_button: Button = null
var _restart_button: Button = null
var _ai_timer: Timer = null

var _selected_hand_id: int = -1
var _selected_field_id: int = -1
var _inspected_id: int = -1
var _log_lines: PackedStringArray = []


func _ready() -> void:
	session = $GameSession
	_build_ui()
	_connect_events()
	_start_match()


# --- Setup -----------------------------------------------------------------

func _connect_events() -> void:
	session.event_bus.state_changed.connect(_on_state_changed)
	session.event_bus.log_message.connect(_on_log_message)
	session.event_bus.game_over.connect(_on_game_over)


func _start_match() -> void:
	_log_lines.clear()
	if _log != null:
		_log.text = ""
	_selected_hand_id = -1
	_selected_field_id = -1
	_inspected_id = -1
	_banner.visible = false
	_hint_label.text = DEFAULT_HINT
	session.start_new_game(
		session.deck_ids_from(PLAYER_DECK_PATH),
		session.deck_ids_from(AI_DECK_PATH)
	)
	_refresh()
	_maybe_start_ai()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color(0.06, 0.06, 0.08)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 20)
	root.add_child(top_bar)
	_round_label = _make_label("Round 1", 16)
	top_bar.add_child(_round_label)
	_turn_label = _make_label("", 16)
	top_bar.add_child(_turn_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
	_actions_label = _make_label("", 16)
	top_bar.add_child(_actions_label)

	_banner = _make_label("", 24)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)

	var enemy_box := VBoxContainer.new()
	enemy_box.add_theme_constant_override("separation", 2)
	root.add_child(enemy_box)
	_enemy_info = _make_label("", 13)
	enemy_box.add_child(_enemy_info)
	_enemy_row = HBoxContainer.new()
	_enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_row.add_theme_constant_override("separation", 8)
	enemy_box.add_child(_enemy_row)

	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(0, 68)
	# The log absorbs the leftover window height instead of leaving a dead band.
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 12)
	root.add_child(_log)

	var player_box := VBoxContainer.new()
	player_box.add_theme_constant_override("separation", 2)
	root.add_child(player_box)
	_player_row = HBoxContainer.new()
	_player_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_row.add_theme_constant_override("separation", 8)
	player_box.add_child(_player_row)
	_player_info = _make_label("", 13)
	player_box.add_child(_player_info)

	var hand_scroll := ScrollContainer.new()
	hand_scroll.custom_minimum_size = Vector2(0, 168)
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(hand_scroll)
	_hand_row = HBoxContainer.new()
	_hand_row.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(_hand_row)

	var action_bar := HBoxContainer.new()
	action_bar.add_theme_constant_override("separation", 10)
	root.add_child(action_bar)
	_draw_button = _make_button("Draw")
	_draw_button.pressed.connect(_on_draw_pressed)
	action_bar.add_child(_draw_button)
	_attack_button = _make_button("Attack")
	_attack_button.pressed.connect(_on_attack_pressed)
	action_bar.add_child(_attack_button)
	_end_turn_button = _make_button("End Turn")
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	action_bar.add_child(_end_turn_button)
	_restart_button = _make_button("New Match")
	_restart_button.pressed.connect(_start_match)
	action_bar.add_child(_restart_button)

	_hint_label = _make_label(DEFAULT_HINT, 12)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_hint_label)

	_info_label = _make_label("", 12)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(0, 34)
	root.add_child(_info_label)

	_ai_timer = Timer.new()
	_ai_timer.wait_time = AI_STEP_SECONDS
	_ai_timer.one_shot = false
	_ai_timer.timeout.connect(_on_ai_timeout)
	add_child(_ai_timer)


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 30)
	return button


# --- Rendering -------------------------------------------------------------

func _on_state_changed() -> void:
	# A successful command clears any previous warning; failures re-set it below.
	_hint_label.text = DEFAULT_HINT
	_refresh()
	# A turn change is delivered as a state change, so the AI clock is driven
	# from here rather than from any button handler.
	_maybe_start_ai()


func _refresh() -> void:
	if session == null or session.turns == null:
		return
	if _selected_hand_card() == null:
		_selected_hand_id = -1
	if _selected_field_card() == null:
		_selected_field_id = -1

	_round_label.text = "Round %d" % session.turns.round_number
	var active_name := "You" if session.turns.active_player_id == GameSession.PLAYER_ID else "Opponent"
	_turn_label.text = "Turn: %s" % active_name
	_actions_label.text = "Actions left: %d / %d" % [
		session.turns.actions_remaining, session.turns.actions_per_turn
	]

	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)
	var enemy: PlayerState = session.get_player(GameSession.OPPONENT_ID)
	_player_info.text = "You   HP %d/%d   Deck %d   Hand %d   Graveyard %d" % [
		player.hp, player.max_hp, player.deck.size(), player.hand.size(), player.graveyard.size()
	]
	_enemy_info.text = "Opponent   HP %d/%d   Deck %d   Hand %d   Graveyard %d" % [
		enemy.hp, enemy.max_hp, enemy.deck.size(), enemy.hand.size(), enemy.graveyard.size()
	]

	_rebuild_board()
	_rebuild_hand()
	_refresh_buttons()
	_refresh_info()


func _rebuild_board() -> void:
	_clear(_enemy_row)
	_clear(_player_row)
	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)
	var enemy: PlayerState = session.get_player(GameSession.OPPONENT_ID)

	for slot in enemy.slot_count():
		var card := enemy.card_at(slot)
		var view := SlotView.new()
		view.setup(
			SlotView.KIND_ENEMY_FIELD, slot, card, _color_for(card),
			card != null and card.instance_id == _selected_field_id,
			false
		)
		view.slot_clicked.connect(_on_slot_clicked)
		_enemy_row.add_child(view)

	for slot in player.slot_count():
		var card := player.card_at(slot)
		var view := SlotView.new()
		view.setup(
			SlotView.KIND_PLAYER_FIELD, slot, card, _color_for(card),
			card != null and card.instance_id == _selected_field_id,
			card == null and _selected_hand_id >= 0
		)
		view.slot_clicked.connect(_on_slot_clicked)
		_player_row.add_child(view)


func _rebuild_hand() -> void:
	_clear(_hand_row)
	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)
	for i in player.hand.size():
		var card := player.hand.cards[i]
		var view := SlotView.new()
		view.setup(
			SlotView.KIND_HAND, i, card, _color_for(card),
			card.instance_id == _selected_hand_id,
			false
		)
		view.slot_clicked.connect(_on_slot_clicked)
		_hand_row.add_child(view)


func _refresh_buttons() -> void:
	var my_turn := session.can_act(GameSession.PLAYER_ID)
	var has_action := session.turns.actions_remaining > 0
	_draw_button.disabled = not my_turn or not has_action
	_attack_button.disabled = not my_turn or not has_action or _selected_field_card() == null
	_end_turn_button.disabled = not my_turn


func _refresh_info() -> void:
	var card: CardInstance = null
	if _inspected_id >= 0:
		var found: CardInstance = session.find_card_anywhere(_inspected_id)
		if _is_inspectable(found):
			card = found
	if card == null:
		_info_label.text = ""
		return
	var faction := session.factions.display_name_for(card.faction_id())
	var lines := "%s  [%s]   ATK %d   HP %d/%d   Souls %d" % [
		card.display_name(), faction, card.attack_power(),
		maxi(0, card.current_health), card.max_health(), card.current_souls
	]
	if card.data.description != "":
		lines += "\n" + card.data.description
	if card.data.has_ability():
		lines += "\n" + card.data.ability_summary()
	_info_label.text = lines


## A card that left the battlefield and went back into the opponent's deck must
## not stay on screen: deck and hand contents are hidden information.
func _is_inspectable(card: CardInstance) -> bool:
	if card == null or card.zone == GameEnums.Zone.NONE:
		return false
	if card.owner_id != GameSession.PLAYER_ID:
		return card.zone != GameEnums.Zone.DECK and card.zone != GameEnums.Zone.HAND
	return true


func _color_for(card: CardInstance) -> Color:
	if card == null:
		return Color(0.4, 0.4, 0.45)
	return session.factions.color_for(card.faction_id())


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _selected_hand_card() -> CardInstance:
	if session == null or _selected_hand_id < 0:
		return null
	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)
	if player == null:
		return null
	return player.hand.find_by_instance_id(_selected_hand_id)


func _selected_field_card() -> CardInstance:
	if session == null or _selected_field_id < 0:
		return null
	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)
	if player == null:
		return null
	return session.find_card_on_field(player, _selected_field_id)


# --- Input -----------------------------------------------------------------

func _on_slot_clicked(zone_kind: int, index: int) -> void:
	if session.is_game_over:
		return
	var player: PlayerState = session.get_player(GameSession.PLAYER_ID)

	if zone_kind == SlotView.KIND_HAND:
		if index < 0 or index >= player.hand.size():
			return
		var hand_card := player.hand.cards[index]
		_selected_hand_id = hand_card.instance_id
		_selected_field_id = -1
		_inspected_id = hand_card.instance_id
	elif zone_kind == SlotView.KIND_PLAYER_FIELD:
		var field_card := player.card_at(index)
		if field_card != null:
			_selected_field_id = field_card.instance_id
			_selected_hand_id = -1
			_inspected_id = field_card.instance_id
		else:
			_try_summon(index)
	elif zone_kind == SlotView.KIND_ENEMY_FIELD:
		var enemy: PlayerState = session.get_player(GameSession.OPPONENT_ID)
		var enemy_card := enemy.card_at(index)
		_inspected_id = enemy_card.instance_id if enemy_card != null else -1
		if _selected_field_card() != null:
			_try_attack(index)
	_refresh()


func _try_summon(slot: int) -> void:
	var hand_card := _selected_hand_card()
	if hand_card == null:
		_set_hint("Select a card in your hand first.")
		return
	var result := session.submit_command(
		GameCommand.summon(GameSession.PLAYER_ID, hand_card.instance_id, slot)
	)
	if result.ok:
		_selected_hand_id = -1
	else:
		_set_hint(result.reason)


func _try_attack(target_slot: int) -> void:
	var attacker := _selected_field_card()
	if attacker == null:
		return
	if attacker.slot_index != target_slot:
		_set_hint("%s attacks the slot opposite it (slot %d)." % [
			attacker.display_name(), attacker.slot_index + 1
		])
		return
	var result := session.submit_command(
		GameCommand.attack(GameSession.PLAYER_ID, attacker.instance_id)
	)
	if not result.ok:
		_set_hint(result.reason)


func _on_draw_pressed() -> void:
	var result := session.submit_command(GameCommand.draw(GameSession.PLAYER_ID))
	if not result.ok:
		_set_hint(result.reason)


func _on_attack_pressed() -> void:
	var attacker := _selected_field_card()
	if attacker == null:
		_set_hint("Select one of your cards on the battlefield first.")
		return
	var result := session.submit_command(
		GameCommand.attack(GameSession.PLAYER_ID, attacker.instance_id)
	)
	if not result.ok:
		_set_hint(result.reason)


func _on_end_turn_pressed() -> void:
	session.submit_command(GameCommand.end_turn(GameSession.PLAYER_ID))


func _set_hint(text: String) -> void:
	_hint_label.text = text


# --- AI --------------------------------------------------------------------

func _maybe_start_ai() -> void:
	if session.is_game_over:
		_ai_timer.stop()
		return
	if session.turns.active_player_id == GameSession.OPPONENT_ID:
		if _ai_timer.is_stopped():
			_ai_timer.start()
	else:
		_ai_timer.stop()


func _on_ai_timeout() -> void:
	if session.is_game_over or session.turns.active_player_id != GameSession.OPPONENT_ID:
		_ai_timer.stop()
		return
	var command := session.ai.plan_command(GameSession.OPPONENT_ID)
	if command == null:
		_ai_timer.stop()
		return
	var result := session.submit_command(command)
	if not result.ok:
		push_warning("AI command rejected: %s" % result.reason)
		session.submit_command(GameCommand.end_turn(GameSession.OPPONENT_ID))
		_ai_timer.stop()
		return
	if command.type == GameEnums.CommandType.END_TURN:
		_ai_timer.stop()


# --- Events ----------------------------------------------------------------

func _on_log_message(text: String) -> void:
	_log_lines.append(text)
	while _log_lines.size() > MAX_LOG_LINES:
		_log_lines.remove_at(0)
	_log.text = "\n".join(_log_lines)
	_log.scroll_to_line(maxi(0, _log.get_line_count() - 1))


func _on_game_over(winner_id: int) -> void:
	_ai_timer.stop()
	_banner.visible = true
	if winner_id == GameSession.PLAYER_ID:
		_banner.text = "VICTORY"
		_banner.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	else:
		_banner.text = "DEFEAT"
		_banner.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_refresh()
