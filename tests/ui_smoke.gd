extends Node
## Headless UI smoke test: loads the real game scene, ends the player's turn and
## waits for the scene's own AI timer to finish the opponent's turn.
## Run: godot --headless --path . res://tests/ui_smoke.tscn

const AI_TIMEOUT := 12.0

var _game: Node = null
var _session: GameSession = null
var _elapsed := 0.0
var _phase := 0
var _opponent_actions := 0
var _opponent_turn_ended := false
var _failures: Array[String] = []


func _ready() -> void:
	_game = load("res://scenes/game/game.tscn").instantiate()
	add_child(_game)
	_session = _game.get_node("GameSession")
	_session.event_bus.action_used.connect(_on_action_used)
	_session.event_bus.turn_ended.connect(_on_turn_ended)


func _on_action_used(player_id: int, _command_type: int, _remaining: int) -> void:
	if player_id == GameSession.OPPONENT_ID:
		_opponent_actions += 1


func _on_turn_ended(player_id: int) -> void:
	if player_id == GameSession.OPPONENT_ID:
		_opponent_turn_ended = true


func _process(delta: float) -> void:
	if _session == null or _session.turns == null:
		return
	_elapsed += delta

	if _phase == 0:
		if _elapsed < 0.3:
			return
		var draw := _session.submit_command(GameCommand.draw(GameSession.PLAYER_ID))
		if not draw.ok:
			_failures.append("player draw rejected: " + draw.reason)
		var end_turn := _session.submit_command(GameCommand.end_turn(GameSession.PLAYER_ID))
		if not end_turn.ok:
			_failures.append("player end turn rejected: " + end_turn.reason)
		_phase = 1
		_elapsed = 0.0
		return

	if _phase == 1:
		var player_turn := _session.turns.active_player_id == GameSession.PLAYER_ID
		if player_turn and _opponent_turn_ended and _elapsed > 0.3:
			_phase = 2
			_finish()
		elif _elapsed > AI_TIMEOUT:
			_failures.append("AI never returned the turn (actions=%d)" % _opponent_actions)
			_finish()


## Hidden information must not be reachable through the info panel.
func _check_inspectability() -> void:
	var enemy: PlayerState = _session.get_player(GameSession.OPPONENT_ID)
	if not enemy.deck.cards.is_empty() and _game._is_inspectable(enemy.deck.cards[0]):
		_failures.append("a card in the opponent's deck is inspectable")
	var enemy_field := enemy.cards_on_field()
	if not enemy_field.is_empty() and not _game._is_inspectable(enemy_field[0]):
		_failures.append("an enemy card on the battlefield should be inspectable")
	var player: PlayerState = _session.get_player(GameSession.PLAYER_ID)
	if not player.hand.cards.is_empty() and not _game._is_inspectable(player.hand.cards[0]):
		_failures.append("a card in the player's own hand should be inspectable")


func _finish() -> void:
	_check_inspectability()
	if _opponent_actions <= 0:
		_failures.append("AI took no actions")
	if _session.turns.round_number != 2:
		_failures.append("expected round 2, got %d" % _session.turns.round_number)

	if _failures.is_empty():
		print("UI SMOKE PASS: ai_actions=%d round=%d player_hp=%d opponent_hp=%d" % [
			_opponent_actions, _session.turns.round_number,
			_session.get_player(0).hp, _session.get_player(1).hp
		])
		get_tree().quit(0)
	else:
		printerr("UI SMOKE FAIL: " + ", ".join(_failures))
		get_tree().quit(1)
