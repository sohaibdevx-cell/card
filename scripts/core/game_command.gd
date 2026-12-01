class_name GameCommand
extends RefCounted
## A player intent, expressed with plain values only (ids, slots, numbers).
## Keeping commands serializable is what will make server-authoritative
## multiplayer possible later without touching the rules.

var type: int = GameEnums.CommandType.END_TURN
var player_id: int = 0
var payload: Dictionary = {}


func _init(p_type: int = GameEnums.CommandType.END_TURN, p_player_id: int = 0, p_payload: Dictionary = {}) -> void:
	type = p_type
	player_id = p_player_id
	payload = p_payload


static func draw(player_id: int) -> GameCommand:
	return GameCommand.new(GameEnums.CommandType.DRAW, player_id)


static func summon(player_id: int, card_instance_id: int, slot: int) -> GameCommand:
	return GameCommand.new(GameEnums.CommandType.SUMMON, player_id, {
		"card_instance_id": card_instance_id,
		"slot": slot,
	})


static func attack(player_id: int, card_instance_id: int) -> GameCommand:
	return GameCommand.new(GameEnums.CommandType.ATTACK, player_id, {
		"card_instance_id": card_instance_id,
	})


static func end_turn(player_id: int) -> GameCommand:
	return GameCommand.new(GameEnums.CommandType.END_TURN, player_id)


func card_instance_id() -> int:
	return int(payload.get("card_instance_id", -1))


func slot() -> int:
	return int(payload.get("slot", -1))


func _to_string() -> String:
	return "GameCommand(%s, player=%d, %s)" % [
		GameEnums.command_name(type), player_id, str(payload)
	]
