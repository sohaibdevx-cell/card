class_name AbilityContext
extends RefCounted
## Everything an AbilityEffect needs for one resolution: who fired it, what it
## targeted, and a narrow API back into the rules.

## GameSession, untyped to keep AbilityContext free of a cyclic dependency.
var session = null
var ability: AbilityData = null
var source_card: CardInstance = null
var owner_id: int = 0
var targets: Array[CardInstance] = []
var player_target_id: int = -1


func damage_card(card: CardInstance, amount: int) -> void:
	session.combat.damage_card(card, amount, source_card)


func damage_player(player_id: int, amount: int) -> void:
	session.combat.damage_player(player_id, amount)


func heal_card(card: CardInstance, amount: int) -> void:
	session.combat.heal_card(card, amount)


func buff_card(card: CardInstance, attack_delta: int, health_delta: int) -> void:
	session.buff_card(card, attack_delta, health_delta)


func drain_soul(card: CardInstance, amount: int = 1) -> void:
	session.drain_soul(card, amount)


## Moves the source card to a random empty slot it controls.
func move_source_to_random_empty_slot() -> bool:
	if source_card == null or not source_card.is_on_field():
		return false
	var player: PlayerState = session.get_player(owner_id)
	if player == null:
		return false
	var empty := player.empty_slots()
	empty.erase(source_card.slot_index)
	if empty.is_empty():
		return false
	var slot: int = empty[session.rng.randi_range(0, empty.size() - 1)]
	return session.move_card_to_slot(player, source_card, slot)


func log_line(text: String) -> void:
	session.push_log(text)
