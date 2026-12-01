extends Node
## Renders the real game scene in a window, stages a readable board, then saves
## a screenshot of the viewport.
## Run (must NOT be headless, otherwise there is nothing to render):
##   godot --path . res://tests/capture_ui.tscn

const OUT_DIR := "res://screenshots"
const OUT_FILE := "res://screenshots/ui.png"

var _game: Node = null
var _session: GameSession = null


func _ready() -> void:
	_game = load("res://scenes/game/game.tscn").instantiate()
	add_child(_game)
	_session = _game.get_node("GameSession")

	await get_tree().create_timer(0.4).timeout
	_stage_opening()
	# Let the scene's own AI timer play the opponent's turn.
	await get_tree().create_timer(3.6).timeout
	_click_player_slot(0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture()

	print("capture: round=%d active=%d actions=%d hp=[%d, %d]" % [
		_session.turns.round_number,
		_session.turns.active_player_id,
		_session.turns.actions_remaining,
		_session.get_player(0).hp,
		_session.get_player(1).hp,
	])
	get_tree().quit(0)


func _stage_opening() -> void:
	var player: PlayerState = _session.get_player(GameSession.PLAYER_ID)
	var hand: Array[CardInstance] = player.hand.cards.duplicate()
	for slot in mini(2, hand.size()):
		var card: CardInstance = hand[slot]
		var result := _session.submit_command(
			GameCommand.summon(GameSession.PLAYER_ID, card.instance_id, slot)
		)
		if not result.ok:
			printerr("capture: summon failed: " + result.reason)
	_session.submit_command(GameCommand.end_turn(GameSession.PLAYER_ID))


## Selects one of the player's battlefield cards through the same input path the
## engine uses, so the screenshot shows the selection border and info panel.
func _click_player_slot(preferred: int) -> void:
	var player_row = _game.get("_player_row")
	if player_row == null:
		return
	var children: Array = player_row.get_children()
	if children.is_empty():
		return
	var player: PlayerState = _session.get_player(GameSession.PLAYER_ID)
	var target_index := preferred
	if player.card_at(preferred) == null:
		for i in player.slot_count():
			if player.card_at(i) != null:
				target_index = i
				break
	if target_index >= children.size():
		return
	var view: Control = children[target_index]
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = view.size * 0.5
	view._gui_input(event)


func _capture() -> void:
	var image := get_viewport().get_texture().get_image()
	if image == null:
		printerr("capture: the viewport produced no image")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var path := ProjectSettings.globalize_path(OUT_FILE)
	var err := image.save_png(path)
	print("capture: viewport=%s saved=%s err=%d" % [str(image.get_size()), path, err])
