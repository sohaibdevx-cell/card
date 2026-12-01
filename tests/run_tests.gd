extends SceneTree
## Headless rules tests.
## Run: godot --headless --path . -s res://tests/run_tests.gd
## Exit code 0 = all checks passed, 1 = at least one failure.

var _checks: int = 0
var _failures: int = 0
var _current: String = ""


func _initialize() -> void:
	print("=== Card Fight - rules tests ===")
	_test_setup_draw_and_zones()
	_test_action_budget()
	_test_slots_and_rounds()
	_test_combat()
	_test_death_souls_and_graveyard()
	_test_attack_ability()
	_test_faction_condition()
	_test_round_start_ability()
	_test_effects()
	_test_death_ability()
	_test_game_over()
	print("---")
	if _failures == 0:
		print("PASS: %d checks" % _checks)
		quit(0)
	else:
		printerr("FAIL: %d of %d checks failed" % [_failures, _checks])
		quit(1)


# --- Tests -----------------------------------------------------------------

func _test_setup_draw_and_zones() -> void:
	_current = "setup/draw"
	var session := _new_session(_repeat(&"warrior", 8), _repeat(&"archer", 8))
	var player: PlayerState = session.get_player(0)

	_check(player.hand.size() == 4, "starting hand should be 4 (got %d)" % player.hand.size())
	_check(player.deck.size() == 4, "deck should hold the remaining 4")
	_check(session.turns.actions_remaining == 3, "a turn starts with 3 actions")
	_check(session.turns.active_player_id == 0, "the player acts first")
	_check(session.turns.round_number == 1, "the match starts in round 1")

	var card: CardInstance = player.hand.cards[0]
	var draw_result := session.submit_command(GameCommand.draw(0))
	_check(draw_result.ok, "draw should succeed: " + draw_result.reason)
	_check(player.hand.size() == 5, "draw adds one card to the hand")
	_check(player.deck.size() == 3, "draw removes one card from the deck")
	_check(session.turns.actions_remaining == 2, "draw costs one action")
	_check(card.zone == GameEnums.Zone.HAND, "the card stays in the hand zone")

	var summon_result := session.submit_command(GameCommand.summon(0, card.instance_id, 0))
	_check(summon_result.ok, "summon should succeed: " + summon_result.reason)
	_check(not player.hand.contains(card), "a summoned card leaves the hand")
	_check(player.card_at(0) == card, "the card occupies the chosen slot")
	_check(card.zone == GameEnums.Zone.FIELD, "the card's zone is now FIELD")
	_check(card.slot_index == 0, "the card records its slot")
	_check(session.find_card_anywhere(card.instance_id) == card, "the card exists in one place only")
	_check(player.total_cards() == 8, "no card was duplicated or lost")
	_free_session(session)


func _test_action_budget() -> void:
	_current = "actions"
	var session := _new_session(_repeat(&"warrior", 12), _repeat(&"warrior", 12))

	for i in 3:
		var result := session.submit_command(GameCommand.draw(0))
		_check(result.ok, "draw %d of 3 should be allowed" % (i + 1))
	_check(session.turns.actions_remaining == 0, "all 3 actions are spent")

	var fourth := session.submit_command(GameCommand.draw(0))
	_check(not fourth.ok, "a 4th action must be rejected")

	var end_result := session.submit_command(GameCommand.end_turn(0))
	_check(end_result.ok, "ending the turn is always allowed")
	_check(session.turns.active_player_id == 1, "the turn passes to the opponent")
	_check(session.turns.actions_remaining == 3, "the opponent gets 3 fresh actions")

	var out_of_turn := session.submit_command(GameCommand.draw(0))
	_check(not out_of_turn.ok, "a player cannot act during the opponent's turn")
	_free_session(session)


func _test_slots_and_rounds() -> void:
	_current = "slots/rounds"
	var session := _new_session(_repeat(&"warrior", 10), _repeat(&"warrior", 10))
	var player: PlayerState = session.get_player(0)
	var first: CardInstance = player.hand.cards[0]
	var second: CardInstance = player.hand.cards[1]

	_check(session.submit_command(GameCommand.summon(0, first.instance_id, 1)).ok, "first summon")
	var occupied := session.submit_command(GameCommand.summon(0, second.instance_id, 1))
	_check(not occupied.ok, "an occupied slot rejects the summon")
	_check(player.hand.contains(second), "a rejected summon keeps the card in hand")
	_check(session.turns.actions_remaining == 2, "a rejected command costs no action")

	var unknown := session.submit_command(GameCommand.summon(0, 999999, 2))
	_check(not unknown.ok, "summoning a card that is not in hand is rejected")
	var bad_slot := session.submit_command(GameCommand.summon(0, second.instance_id, 9))
	_check(not bad_slot.ok, "an out-of-range slot is rejected")

	session.submit_command(GameCommand.end_turn(0))
	_check(session.turns.round_number == 1, "round 1 continues while the opponent acts")
	session.submit_command(GameCommand.end_turn(1))
	_check(session.turns.round_number == 2, "the round advances after both players act")
	_check(session.turns.active_player_id == 0, "turn order wraps back to the player")
	_check(session.turns.actions_remaining == 3, "the new round starts with 3 actions")
	_free_session(session)


func _test_combat() -> void:
	_current = "combat"
	var session := _new_session(_repeat(&"warrior", 10), _repeat(&"archer", 10))
	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)

	session.submit_command(GameCommand.summon(0, player.hand.cards[0].instance_id, 0))
	session.submit_command(GameCommand.end_turn(0))
	session.submit_command(GameCommand.end_turn(1))

	var attacker: CardInstance = player.card_at(0)
	var direct := session.submit_command(GameCommand.attack(0, attacker.instance_id))
	_check(direct.ok, "attacking an empty opposite slot is allowed: " + direct.reason)
	_check(enemy.hp == 18, "a direct attack deals the attacker's ATK to the player (hp=%d)" % enemy.hp)
	_check(session.turns.actions_remaining == 2, "an attack costs one action")

	var twice := session.submit_command(GameCommand.attack(0, attacker.instance_id))
	_check(not twice.ok, "one card attacks once per turn")

	session.submit_command(GameCommand.end_turn(0))
	var archer: CardInstance = enemy.hand.cards[0]
	_check(session.submit_command(GameCommand.summon(1, archer.instance_id, 0)).ok, "opponent summons")
	session.submit_command(GameCommand.end_turn(1))

	var deaths: Array = []
	session.event_bus.card_died.connect(func(card, _owner_id): deaths.append(card.instance_id))
	var on_card := session.submit_command(GameCommand.attack(0, attacker.instance_id))
	_check(on_card.ok, "attacking a card in the opposite slot is allowed")
	_check(deaths.has(archer.instance_id), "the defender died from the attack")
	_check(enemy.card_at(0) == null, "a dead card leaves its slot")
	_check(archer.current_souls == 1, "death costs one soul (souls=%d)" % archer.current_souls)
	_check(archer.zone == GameEnums.Zone.DECK, "a card with souls left returns to the deck")
	_check(enemy.deck.contains(archer), "the returned card is in the opponent's deck")
	_check(archer.current_health == archer.max_health(), "the returned card is restored to full HP")
	_free_session(session)


func _test_death_souls_and_graveyard() -> void:
	_current = "death/souls"
	var session := _new_session(_repeat(&"warrior", 10), _repeat(&"tank", 10))
	var enemy: PlayerState = session.get_player(1)

	var card: CardInstance = _pull_from_deck(enemy, &"tank")
	_check(card != null, "a tank exists in the deck")
	_check(card.current_souls == 3, "the tank starts with 3 souls")
	_check(enemy.place_card(card, 0), "the tank is placed for the death loop")

	for death_index in 3:
		session.combat.kill_card(card)
		_check(card.current_souls == 2 - death_index, "souls after death %d" % (death_index + 1))
		if death_index < 2:
			_check(card.zone == GameEnums.Zone.DECK, "death %d returns the card to the deck" % (death_index + 1))
			enemy.deck.remove(card)
			_check(enemy.place_card(card, 0), "the tank is redeployed for the next death")
		else:
			_check(card.zone == GameEnums.Zone.GRAVEYARD, "the last death sends the card to the graveyard")

	_check(enemy.graveyard.contains(card), "the graveyard holds the card")
	_check(not enemy.deck.contains(card), "a graveyard card is not in the deck")
	_check(enemy.slot_is_empty(0), "the slot is empty after the final death")
	var attack_after_death := session.submit_command(GameCommand.attack(1, card.instance_id))
	_check(not attack_after_death.ok, "a dead card cannot attack")
	_free_session(session)


func _test_attack_ability() -> void:
	_current = "ability/on_attack"
	var session := _new_session(_repeat(&"sniper", 6), _repeat(&"tank", 6))
	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)

	session.submit_command(GameCommand.summon(0, player.hand.cards[0].instance_id, 0))
	session.submit_command(GameCommand.end_turn(0))

	var tank: CardInstance = enemy.hand.cards[0]
	session.submit_command(GameCommand.summon(1, tank.instance_id, 1))
	session.submit_command(GameCommand.end_turn(1))

	var sniper: CardInstance = player.card_at(0)
	var result := session.submit_command(GameCommand.attack(0, sniper.instance_id))
	_check(result.ok, "the sniper's attack resolves: " + result.reason)
	_check(enemy.hp == 18, "the empty opposite slot sends damage to the player (hp=%d)" % enemy.hp)
	_check(tank.current_health == 7, "Suppressive Shot hits another enemy card for 1 (hp=%d)" % tank.current_health)
	_free_session(session)


func _test_faction_condition() -> void:
	_current = "faction"
	var session := _new_session(_repeat(&"legionnaire", 6), _repeat(&"warrior", 6))
	var player: PlayerState = session.get_player(0)

	var first: CardInstance = player.hand.cards[0]
	_check(session.submit_command(GameCommand.summon(0, first.instance_id, 0)).ok, "first legionnaire")
	_check(first.attack_power() == 2, "Rally fizzles without another Order card (atk=%d)" % first.attack_power())
	_check(not session.has_faction_on_field(0, &"order", first), "the card does not count as its own ally")
	_check(not session.has_faction_on_field(0, &"chaos"), "no Chaos cards on the field")

	var second: CardInstance = player.hand.cards[0]
	_check(session.submit_command(GameCommand.summon(0, second.instance_id, 1)).ok, "second legionnaire")
	_check(second.attack_power() == 3, "Rally grants +1 ATK beside an Order ally (atk=%d)" % second.attack_power())
	_check(session.has_faction_on_field(0, &"order", second), "the Order ally is detected")
	_free_session(session)


func _test_round_start_ability() -> void:
	_current = "ability/round_start"
	var session := _new_session(_repeat(&"grave_warden", 6), _repeat(&"warrior", 6))
	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)

	session.submit_command(GameCommand.summon(0, player.hand.cards[0].instance_id, 0))
	_check(enemy.hp == 20, "no toll during round 1")
	session.submit_command(GameCommand.end_turn(0))
	session.submit_command(GameCommand.end_turn(1))
	_check(session.turns.round_number == 2, "the match moved to round 2")
	_check(enemy.hp == 19, "Grave Toll deals 1 to the enemy player at round start (hp=%d)" % enemy.hp)
	_free_session(session)


func _test_effects() -> void:
	_current = "effects/heal+move"
	var session := _new_session(_repeat(&"warrior", 4) + _repeat(&"field_medic", 4), _repeat(&"warrior", 8))
	var player: PlayerState = session.get_player(0)

	var warrior := _pull_to_hand(player, &"warrior")
	_check(warrior != null, "a warrior is available")
	if warrior != null:
		_check(session.submit_command(GameCommand.summon(0, warrior.instance_id, 0)).ok, "warrior deployed")
		session.combat.damage_card(warrior, 2)
		_check(warrior.current_health == 3, "the warrior is wounded (hp=%d)" % warrior.current_health)

		var medic := _pull_to_hand(player, &"field_medic")
		_check(medic != null, "a field medic is available")
		if medic != null:
			_check(session.submit_command(GameCommand.summon(0, medic.instance_id, 1)).ok, "medic deployed")
			_check(warrior.current_health == 5, "Mend restores 2 HP (hp=%d)" % warrior.current_health)

	var nomad_session := _new_session(_repeat(&"nomad", 4), _repeat(&"warrior", 8))
	var nomad_player: PlayerState = nomad_session.get_player(0)
	var nomad: CardInstance = nomad_player.hand.cards[0]
	_check(nomad_session.submit_command(GameCommand.summon(0, nomad.instance_id, 0)).ok, "nomad deployed")
	_check(nomad.is_on_field(), "the nomad is still on the field after repositioning")
	_check(nomad_player.slot_of(nomad) != 0, "Reposition moved the nomad out of slot 1")
	_check(nomad_player.cards_on_field().size() == 1, "the nomad was not duplicated")
	_free_session(nomad_session)
	_free_session(session)


func _test_death_ability() -> void:
	_current = "ability/on_death"
	var session := _new_session(_repeat(&"warrior", 6), _repeat(&"martyr", 6))
	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)

	var martyr := _pull_from_deck(enemy, &"martyr")
	_check(martyr != null, "a martyr exists in the deck")
	_check(enemy.place_card(martyr, 0), "the martyr is placed")
	session.combat.kill_card(martyr)
	_check(martyr.zone == GameEnums.Zone.GRAVEYARD, "the martyr's last soul sends it to the graveyard")
	_check(player.hp == 18, "Last Breath deals 2 to the enemy player (hp=%d)" % player.hp)
	_free_session(session)


func _test_game_over() -> void:
	_current = "game_over"
	var session := _new_session(_repeat(&"warrior", 6), _repeat(&"warrior", 6))
	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)

	enemy.hp = 2
	session.submit_command(GameCommand.summon(0, player.hand.cards[0].instance_id, 0))
	session.submit_command(GameCommand.end_turn(0))
	session.submit_command(GameCommand.end_turn(1))

	var lethal := session.submit_command(GameCommand.attack(0, player.card_at(0).instance_id))
	_check(lethal.ok, "the lethal attack resolves")
	_check(session.is_game_over, "the match ends when HP reaches 0")
	_check(session.winner_id == 0, "the attacking player wins")

	var after := session.submit_command(GameCommand.draw(0))
	_check(not after.ok, "no command is accepted after game over")
	_free_session(session)


# --- Harness ---------------------------------------------------------------

func _new_session(player_cards: Array, enemy_cards: Array, seed_value: int = 12345) -> GameSession:
	var session := GameSession.new()
	session.name = "TestSession"
	root.add_child(session)
	session.start_new_game(player_cards, enemy_cards, seed_value)
	return session


func _free_session(session: GameSession) -> void:
	if session == null:
		return
	root.remove_child(session)
	session.free()


func _repeat(card_id: StringName, count: int) -> Array:
	var result: Array = []
	for i in count:
		result.append(card_id)
	return result


func _pull_from_deck(player: PlayerState, card_id: StringName) -> CardInstance:
	for card in player.deck.cards:
		if card.data != null and card.data.id == card_id:
			player.deck.remove(card)
			return card
	return null


func _pull_to_hand(player: PlayerState, card_id: StringName) -> CardInstance:
	var card := _pull_from_deck(player, card_id)
	if card == null:
		return null
	player.hand.add(card)
	card.zone = GameEnums.Zone.HAND
	card.slot_index = -1
	return card


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures += 1
	printerr("  FAIL [%s] %s" % [_current, message])
