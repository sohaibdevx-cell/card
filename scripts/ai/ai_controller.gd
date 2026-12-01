class_name AIController
extends RefCounted
## A deliberately simple opponent.
##
## It only *proposes* commands. GameSession validates and executes them, so the
## AI can never break a rule and a human/network player could replace it later
## without touching the rules layer.

var _session = null


func _init(session) -> void:
	_session = session


## Returns the next command the AI wants to play, or null when the game is over.
func plan_command(player_id: int) -> GameCommand:
	if _session.is_game_over:
		return null
	var player: PlayerState = _session.get_player(player_id)
	if player == null:
		return null
	if _session.turns.actions_remaining <= 0:
		return GameCommand.end_turn(player_id)

	var summon := _plan_summon(player_id, player)
	var attack := _plan_attack(player_id, player)

	# Build the board first, but keep an action for attacking when possible.
	if summon != null and _session.turns.actions_remaining > 1:
		return summon
	if attack != null:
		return attack
	if summon != null:
		return summon
	if not player.deck.is_empty() and player.hand.size() < 2:
		return GameCommand.draw(player_id)
	if not player.deck.is_empty() and player.cards_on_field().is_empty():
		return GameCommand.draw(player_id)
	return GameCommand.end_turn(player_id)


func _plan_summon(player_id: int, player: PlayerState) -> GameCommand:
	if player.hand.is_empty():
		return null
	var slot := _pick_slot(player_id, player)
	if slot < 0:
		return null
	var best: CardInstance = null
	for card in player.hand.cards:
		if best == null or _card_value(card) > _card_value(best):
			best = card
	if best == null:
		return null
	return GameCommand.summon(player_id, best.instance_id, slot)


## Prefers a slot facing an empty enemy slot: that attack goes straight to HP.
func _pick_slot(player_id: int, player: PlayerState) -> int:
	var empties := player.empty_slots()
	if empties.is_empty():
		return -1
	var opponent: PlayerState = _session.get_player(_session.opponent_of(player_id))
	if opponent != null:
		for slot in empties:
			if opponent.slot_is_empty(slot):
				return slot
	return empties[0]


func _plan_attack(player_id: int, player: PlayerState) -> GameCommand:
	var opponent: PlayerState = _session.get_player(_session.opponent_of(player_id))
	var best: CardInstance = null
	var best_score := -999
	for card in player.cards_on_field():
		if card.current_health <= 0:
			continue
		if _session.config.one_attack_per_card_per_turn and card.attacked_this_turn:
			continue
		var score := card.attack_power()
		var defender: CardInstance = opponent.card_at(card.slot_index) if opponent != null else null
		if defender == null:
			score += 10
		elif card.attack_power() >= defender.current_health:
			score += 5
		else:
			score -= 2
		if score > best_score:
			best_score = score
			best = card
	if best == null:
		return null
	return GameCommand.attack(player_id, best.instance_id)


func _card_value(card: CardInstance) -> int:
	return card.attack_power() + card.max_health()
