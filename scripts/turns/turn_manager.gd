class_name TurnManager
extends RefCounted
## Owns turn order, round numbering and the action budget.
## It knows nothing about cards or commands: it only hands out turns and
## actions, so new command types never touch this file.

var round_number: int = 1
var actions_per_turn: int = 3
var actions_remaining: int = 3
var active_player_id: int = -1
var turn_order: Array[int] = []

var _turn_index: int = 0
var _bus: EventBus = null


func setup(bus: EventBus, order: Array[int], p_actions_per_turn: int) -> void:
	_bus = bus
	turn_order = order.duplicate()
	actions_per_turn = maxi(1, p_actions_per_turn)
	round_number = 1
	_turn_index = 0
	actions_remaining = actions_per_turn
	active_player_id = turn_order[0] if not turn_order.is_empty() else -1


## Emits the first round/turn events. Called once after the decks are dealt.
func begin() -> void:
	if _bus == null:
		return
	_bus.round_started.emit(round_number)
	_bus.turn_started.emit(active_player_id)


func end_turn() -> void:
	if _bus == null or turn_order.is_empty():
		return
	_bus.turn_ended.emit(active_player_id)

	_turn_index += 1
	var round_finished := _turn_index >= turn_order.size()
	if round_finished:
		_turn_index = 0
		_bus.round_ended.emit(round_number)
		round_number += 1

	# Update the turn state before announcing the new round, so listeners never
	# observe the previous player's turn while handling round_started.
	active_player_id = turn_order[_turn_index]
	actions_remaining = actions_per_turn

	if round_finished:
		_bus.round_started.emit(round_number)
	_bus.turn_started.emit(active_player_id)


func consume_action() -> bool:
	if actions_remaining <= 0:
		return false
	actions_remaining -= 1
	return true

