class_name AbilitySystem
extends RefCounted
## Resolves triggered abilities.
##
## Flow: trigger -> gather abilities on the source (or all cards for
## ON_ROUND_START) -> check faction conditions -> resolve targets -> hand the
## context to the registered AbilityEffect. CombatSystem never mentions a
## specific ability, so adding abilities cannot break the combat rules.

const MAX_CHAIN_DEPTH := 8

var _session = null
var _effects: Dictionary = {}
var _depth: int = 0


func _init(session) -> void:
	_session = session


func register_effect(effect: AbilityEffect) -> void:
	if effect == null or effect.id == &"":
		push_error("Ability effect needs a non-empty id.")
		return
	if _effects.has(effect.id):
		push_error("Duplicate ability effect id '%s'." % effect.id)
		return
	_effects[effect.id] = effect


func load_effects(dir_path: String) -> void:
	_effects.clear()
	for path in DataLoader.resource_paths(dir_path):
		var resource = load(path)
		if resource is AbilityEffect:
			register_effect(resource)
		else:
			push_warning("%s is not an AbilityEffect." % path)


func trigger(trigger_type: int, source_card: CardInstance = null) -> void:
	if _depth >= MAX_CHAIN_DEPTH:
		push_warning("Ability chain depth exceeded for trigger %d." % trigger_type)
		return

	var cards: Array[CardInstance] = []
	if trigger_type == AbilityData.Trigger.ON_ROUND_START:
		cards = _session.all_field_cards()
	else:
		if source_card == null:
			return
		cards.append(source_card)

	_depth += 1
	for card in cards:
		if card == null or card.data == null:
			continue
		if trigger_type != AbilityData.Trigger.ON_DEATH and not card.is_on_field():
			continue
		for ability in card.data.get_abilities():
			if ability.trigger != trigger_type:
				continue
			_resolve_ability(card, ability)
	_depth -= 1


func _resolve_ability(card: CardInstance, ability: AbilityData) -> void:
	var owner_id := card.owner_id
	if ability.required_faction_on_field != &"":
		if not _session.has_faction_on_field(owner_id, ability.required_faction_on_field, card):
			_session.push_log("%s fizzles: no allied %s card on the field." % [
				ability.display_name, ability.required_faction_on_field
			])
			return

	var ctx := AbilityContext.new()
	ctx.session = _session
	ctx.ability = ability
	ctx.source_card = card
	ctx.owner_id = owner_id
	ctx.targets = _resolve_card_targets(card, ability, owner_id)
	ctx.player_target_id = _resolve_player_target(ability, owner_id)

	var effect: AbilityEffect = _effects.get(ability.effect_id, null)
	if effect == null:
		push_error("No ability effect registered for '%s' (ability '%s')." % [
			ability.effect_id, ability.id
		])
		return

	_session.push_log("%s triggers %s." % [card.display_name(), ability.display_name])
	effect.execute(ctx)


func _resolve_card_targets(card: CardInstance, ability: AbilityData, owner_id: int) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	var opponent: PlayerState = _session.get_player(_session.opponent_of(owner_id))
	var controller: PlayerState = _session.get_player(owner_id)
	if opponent == null or controller == null:
		return result

	var enemy_cards := opponent.cards_on_field()
	var friendly_cards := controller.cards_on_field()
	var exclude_opposite := ability.exclude_opposite

	if ability.target == AbilityData.Target.NONE:
		return result
	elif ability.target == AbilityData.Target.ENEMY_PLAYER \
			or ability.target == AbilityData.Target.FRIENDLY_PLAYER:
		return result
	elif ability.target == AbilityData.Target.SELF:
		if card.is_on_field():
			result.append(card)
	elif ability.target == AbilityData.Target.OPPOSITE_ENEMY_CARD:
		var defender := opponent.card_at(card.slot_index)
		if defender != null:
			result.append(defender)
	elif ability.target == AbilityData.Target.RANDOM_ENEMY_CARD:
		var pick := _random_card(_filter_opposite(enemy_cards, opponent, card, exclude_opposite))
		if pick != null:
			result.append(pick)
	elif ability.target == AbilityData.Target.STRONGEST_ENEMY_CARD:
		var strongest := _strongest_card(
			_filter_opposite(enemy_cards, opponent, card, exclude_opposite)
		)
		if strongest != null:
			result.append(strongest)
	elif ability.target == AbilityData.Target.ALL_ENEMY_CARDS:
		result = _filter_opposite(enemy_cards, opponent, card, exclude_opposite)
	elif ability.target == AbilityData.Target.ALL_FRIENDLY_CARDS:
		result = friendly_cards.duplicate()
	elif ability.target == AbilityData.Target.DAMAGED_FRIENDLY_CARD:
		var damaged: Array[CardInstance] = []
		for friendly in friendly_cards:
			if friendly.is_damaged():
				damaged.append(friendly)
		var wounded := _random_card(damaged)
		if wounded != null:
			result.append(wounded)

	if ability.target_faction_filter != &"":
		var filtered: Array[CardInstance] = []
		for target in result:
			if target.faction_id() == ability.target_faction_filter:
				filtered.append(target)
		result = filtered
	return result


func _resolve_player_target(ability: AbilityData, owner_id: int) -> int:
	if ability.target == AbilityData.Target.ENEMY_PLAYER:
		return _session.opponent_of(owner_id)
	if ability.target == AbilityData.Target.FRIENDLY_PLAYER:
		return owner_id
	return -1


func _filter_opposite(cards: Array[CardInstance], opponent: PlayerState, source: CardInstance, exclude: bool) -> Array[CardInstance]:
	if not exclude:
		return cards.duplicate()
	var opposite := opponent.card_at(source.slot_index)
	var result: Array[CardInstance] = []
	for card in cards:
		if card != opposite:
			result.append(card)
	return result


func _random_card(cards: Array[CardInstance]) -> CardInstance:
	if cards.is_empty():
		return null
	return cards[_session.rng.randi_range(0, cards.size() - 1)]


func _strongest_card(cards: Array[CardInstance]) -> CardInstance:
	var best: CardInstance = null
	for card in cards:
		if best == null or card.attack_power() > best.attack_power():
			best = card
	return best
