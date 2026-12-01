class_name CombatSystem
extends RefCounted
## Central damage pipeline. Every source of damage (attacks, abilities, effects)
## goes through damage_card() / damage_player(), so death, souls and game over
## only ever resolve in one place.

var _session


func _init(session) -> void:
	_session = session


## Resolves a basic attack: the attacker hits the card in the opposite slot,
## or the opposing player when that slot is empty.
func resolve_attack(attacker: CardInstance) -> Dictionary:
	var outcome := {
		"attacker": attacker,
		"defender": null,
		"damage": 0,
		"target_player_id": -1,
	}
	if attacker == null or not attacker.can_attack():
		return outcome

	var opponent_id: int = _session.opponent_of(attacker.owner_id)
	var opponent: PlayerState = _session.get_player(opponent_id)
	if opponent == null:
		return outcome

	var defender := opponent.card_at(attacker.slot_index)
	var power := attacker.attack_power()
	attacker.attacked_this_turn = true

	outcome["defender"] = defender
	outcome["damage"] = power
	outcome["target_player_id"] = opponent_id

	_session.event_bus.card_attacked.emit(attacker, defender, opponent_id)
	if defender == null:
		_session.push_log("%s attacks directly for %d." % [attacker.display_name(), power])
		damage_player(opponent_id, power)
	else:
		_session.push_log("%s attacks %s for %d." % [attacker.display_name(), defender.display_name(), power])
		damage_card(defender, power, attacker)

	# Triggered abilities resolve after the base attack: the core rule stays
	# readable and abilities can bend it without being hard-coded here.
	_session.abilities.trigger(AbilityData.Trigger.ON_ATTACK, attacker)
	return outcome


func damage_card(card: CardInstance, amount: int, _source: CardInstance = null) -> void:
	if card == null or amount <= 0:
		return
	if not card.is_on_field():
		return
	card.take_damage(amount)
	_session.event_bus.card_damaged.emit(card, amount, card.current_health)
	_session.push_log("%s takes %d damage (%d HP left)." % [
		card.display_name(), amount, maxi(0, card.current_health)
	])
	if card.current_health <= 0:
		kill_card(card)
		return
	_session.abilities.trigger(AbilityData.Trigger.ON_DAMAGED, card)


func heal_card(card: CardInstance, amount: int) -> void:
	if card == null or amount <= 0 or not card.is_on_field():
		return
	var healed := card.heal(amount)
	if healed <= 0:
		return
	_session.event_bus.card_healed.emit(card, healed, card.current_health)
	_session.push_log("%s heals %d HP." % [card.display_name(), healed])


func damage_player(player_id: int, amount: int) -> void:
	if amount <= 0 or _session.is_game_over:
		return
	var player: PlayerState = _session.get_player(player_id)
	if player == null:
		return
	var dealt := player.damage(amount)
	_session.event_bus.player_damaged.emit(player_id, dealt, player.hp)
	_session.push_log("%s loses %d HP (%d left)." % [player.display_name, dealt, player.hp])
	if player.is_defeated():
		_session.finish_game(_session.opponent_of(player_id))


## Death resolution, in a fixed order so no system can observe half a death:
## leave the battlefield -> lose a soul -> deck or graveyard -> death abilities.
func kill_card(card: CardInstance) -> void:
	if card == null or card.is_resolving_death:
		return
	if not card.is_on_field():
		return
	var owner: PlayerState = _session.get_player(card.owner_id)
	if owner == null:
		return

	card.is_resolving_death = true
	var slot := card.slot_index
	owner.remove_from_slot(slot)
	_session.event_bus.card_died.emit(card, card.owner_id)
	_session.push_log("%s is destroyed." % card.display_name())

	card.current_souls = maxi(0, card.current_souls - 1)
	_session.event_bus.card_lost_soul.emit(card, card.current_souls)

	if card.current_souls <= 0:
		_session.push_log("%s has no souls left." % card.display_name())
		_session.send_to_graveyard(owner, card)
	else:
		_session.return_to_deck(owner, card)

	card.is_resolving_death = false
	_session.abilities.trigger(AbilityData.Trigger.ON_DEATH, card)
	_session.event_bus.state_changed.emit()
