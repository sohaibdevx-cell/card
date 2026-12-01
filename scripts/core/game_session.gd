class_name GameSession
extends Node
## The match: owns all rules systems and is the single entry point for player
## intents. UI, AI and (later) a network layer all call submit_command();
## nothing outside this node mutates game state.

const PLAYER_ID := 0
const OPPONENT_ID := 1
const CONFIG_PATH := "res://data/game_config.tres"

var config: GameConfig = null
var event_bus: EventBus = null
var turns: TurnManager = null
var combat: CombatSystem = null
var abilities: AbilitySystem = null
var commands: CommandProcessor = null
var cards: CardDatabase = null
var factions: FactionDatabase = null
var ai: AIController = null
var rng := RandomNumberGenerator.new()

var players: Dictionary = {}
var is_game_over: bool = false
var winner_id: int = -1

var _next_instance_id: int = 1
var _initialized: bool = false


func _ready() -> void:
	ensure_initialized()


## Builds the systems once. Safe to call from code that runs before _ready().
func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	config = _load_config()

	event_bus = EventBus.new()
	event_bus.name = "EventBus"
	add_child(event_bus)

	turns = TurnManager.new()
	combat = CombatSystem.new(self)
	abilities = AbilitySystem.new(self)
	commands = CommandProcessor.new()
	cards = CardDatabase.new()
	cards.load_all()
	factions = FactionDatabase.new()
	factions.load_all()
	abilities.load_effects("res://data/abilities/effects")
	ai = AIController.new(self)

	event_bus.turn_started.connect(_on_turn_started)
	event_bus.round_started.connect(_on_round_started)


func _load_config() -> GameConfig:
	if ResourceLoader.exists(CONFIG_PATH):
		var resource = load(CONFIG_PATH)
		if resource is GameConfig:
			return resource
	push_warning("Game config missing at %s; using defaults." % CONFIG_PATH)
	return GameConfig.new()


# --- Match lifecycle -------------------------------------------------------

func start_new_game(player_deck_ids: Array, opponent_deck_ids: Array, seed_value: int = 0) -> void:
	ensure_initialized()
	is_game_over = false
	winner_id = -1
	_next_instance_id = 1
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

	players.clear()
	# "Player" (not "You") because this name is interpolated into log sentences
	# such as "%s draws a card"; the UI still addresses the local side as "You".
	var player := PlayerState.new(PLAYER_ID, "Player", config.starting_hp, config.slot_count)
	var opponent := PlayerState.new(OPPONENT_ID, "Opponent", config.starting_hp, config.slot_count)
	players[PLAYER_ID] = player
	players[OPPONENT_ID] = opponent

	_build_deck(player, player_deck_ids)
	_build_deck(opponent, opponent_deck_ids)
	if config.shuffle_deck_on_start:
		player.deck.shuffle(rng)
		opponent.deck.shuffle(rng)

	_deal_starting_hands()

	turns.setup(event_bus, [PLAYER_ID, OPPONENT_ID], config.actions_per_turn)
	event_bus.game_started.emit()
	turns.begin()
	event_bus.state_changed.emit()


func deck_ids_from(path: String) -> Array:
	if not ResourceLoader.exists(path):
		push_warning("Deck resource not found: %s" % path)
		return []
	var resource = load(path)
	if resource is DeckList:
		return resource.ids()
	push_warning("%s is not a DeckList." % path)
	return []


func _build_deck(player: PlayerState, deck_ids: Array) -> void:
	for card_id in deck_ids:
		var data: CardData = cards.get_card(StringName(card_id))
		if data == null:
			push_error("Unknown card id '%s' in deck for player %d." % [card_id, player.id])
			continue
		var instance := CardInstance.new(data, _next_instance_id, player.id)
		_next_instance_id += 1
		instance.zone = GameEnums.Zone.DECK
		player.deck.add(instance)


func _deal_starting_hands() -> void:
	for player_id in players:
		var player: PlayerState = players[player_id]
		for i in config.starting_hand_size:
			if draw_card(player) == null:
				break


func finish_game(winner: int) -> void:
	if is_game_over:
		return
	is_game_over = true
	winner_id = winner
	var winner_player: PlayerState = get_player(winner)
	var winner_name := winner_player.display_name if winner_player != null else "Nobody"
	push_log("Game over. %s wins." % winner_name)
	event_bus.game_over.emit(winner)
	event_bus.state_changed.emit()


# --- Command entry point ---------------------------------------------------

## The only way to change the match. Returns why a command was refused.
func submit_command(command: GameCommand) -> CommandResult:
	ensure_initialized()
	if command == null:
		return CommandResult.failure("No command was given.")
	if is_game_over:
		return _reject(command, "The match is already over.")
	if command.player_id != turns.active_player_id:
		return _reject(command, "It is not your turn.")

	var handler: GameCommandHandler = commands.get_handler(command.type)
	if handler == null:
		return _reject(command, "Unknown command '%s'." % GameEnums.command_name(command.type))

	var validation := handler.validate(self, command)
	if not validation.ok:
		return _reject(command, validation.reason)

	if handler.costs_action() and turns.actions_remaining <= 0:
		return _reject(command, "No actions left this turn.")

	var result := handler.execute(self, command)
	if not result.ok:
		return _reject(command, result.reason)

	if handler.costs_action():
		turns.consume_action()
		event_bus.action_used.emit(command.player_id, command.type, turns.actions_remaining)
		push_log("Actions left: %d" % turns.actions_remaining)

	event_bus.state_changed.emit()
	return result


func _reject(command: GameCommand, reason: String) -> CommandResult:
	event_bus.action_rejected.emit(command.player_id, command.type, reason)
	push_log("Rejected: %s" % reason)
	return CommandResult.failure(reason)


func end_turn() -> void:
	turns.end_turn()
	event_bus.state_changed.emit()


# --- Queries ---------------------------------------------------------------

func get_player(player_id: int) -> PlayerState:
	var player = players.get(player_id, null)
	return player


func opponent_of(player_id: int) -> int:
	return OPPONENT_ID if player_id == PLAYER_ID else PLAYER_ID


func can_act(player_id: int) -> bool:
	return not is_game_over and turns != null and turns.active_player_id == player_id


func all_field_cards() -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for player_id in players:
		var player: PlayerState = players[player_id]
		result.append_array(player.cards_on_field())
	return result


func has_faction_on_field(player_id: int, faction_id: StringName, exclude_card: CardInstance = null) -> bool:
	var player: PlayerState = get_player(player_id)
	if player == null:
		return false
	for card in player.cards_on_field():
		if card == exclude_card:
			continue
		if card.faction_id() == faction_id:
			return true
	return false


func find_card_in_hand(player: PlayerState, instance_id: int) -> CardInstance:
	if player == null:
		return null
	return player.hand.find_by_instance_id(instance_id)


func find_card_on_field(player: PlayerState, instance_id: int) -> CardInstance:
	if player == null:
		return null
	for card in player.cards_on_field():
		if card.instance_id == instance_id:
			return card
	return null


func find_card_anywhere(instance_id: int) -> CardInstance:
	for player_id in players:
		var player: PlayerState = players[player_id]
		var card := player.hand.find_by_instance_id(instance_id)
		if card != null:
			return card
		card = player.deck.find_by_instance_id(instance_id)
		if card != null:
			return card
		card = player.graveyard.find_by_instance_id(instance_id)
		if card != null:
			return card
		for field_card in player.cards_on_field():
			if field_card.instance_id == instance_id:
				return field_card
	return null


# --- Rules operations (used by handlers and ability effects) ---------------

func draw_card(player: PlayerState) -> CardInstance:
	if player == null or player.deck.is_empty():
		return null
	if player.hand.size() >= config.max_hand_size:
		return null
	var card := player.deck.take_top()
	if card == null:
		return null
	card.zone = GameEnums.Zone.HAND
	card.slot_index = -1
	player.hand.add(card)
	event_bus.card_drawn.emit(card)
	event_bus.card_moved.emit(card, GameEnums.Zone.DECK, GameEnums.Zone.HAND)
	push_log("%s draws a card." % player.display_name)
	return card


func summon_card(player: PlayerState, card: CardInstance, slot: int) -> bool:
	if player == null or card == null:
		return false
	if not player.hand.contains(card):
		return false
	if not player.slot_is_empty(slot):
		return false
	if not player.hand.remove(card):
		return false
	if not player.place_card(card, slot):
		# Roll back so a failed summon never loses the card.
		player.hand.add(card)
		card.zone = GameEnums.Zone.HAND
		return false

	event_bus.card_summoned.emit(card, slot)
	event_bus.card_moved.emit(card, GameEnums.Zone.HAND, GameEnums.Zone.FIELD)
	push_log("%s summons %s in slot %d." % [player.display_name, card.display_name(), slot + 1])
	abilities.trigger(AbilityData.Trigger.ON_SUMMON, card)
	return true


func move_card_to_slot(player: PlayerState, card: CardInstance, slot: int) -> bool:
	if player == null or card == null:
		return false
	if not card.is_on_field() or card.owner_id != player.id:
		return false
	var from_slot := card.slot_index
	if from_slot == slot:
		return false
	if not player.slot_is_empty(slot):
		return false
	player.remove_from_slot(from_slot)
	if not player.place_card(card, slot):
		player.place_card(card, from_slot)
		return false
	event_bus.card_moved_slot.emit(card, from_slot, slot)
	push_log("%s moves to slot %d." % [card.display_name(), slot + 1])
	return true


func return_to_deck(player: PlayerState, card: CardInstance) -> void:
	if player == null or card == null:
		return
	if config.reset_health_when_leaving_field:
		card.reset_battle_state()
	card.zone = GameEnums.Zone.DECK
	card.slot_index = -1
	player.deck.add(card)
	if config.shuffle_returned_cards:
		player.deck.shuffle(rng)
	event_bus.card_moved.emit(card, GameEnums.Zone.FIELD, GameEnums.Zone.DECK)
	push_log("%s returns to the deck with %d soul(s) left." % [card.display_name(), card.current_souls])


func send_to_graveyard(player: PlayerState, card: CardInstance) -> void:
	if player == null or card == null:
		return
	card.zone = GameEnums.Zone.GRAVEYARD
	card.slot_index = -1
	player.graveyard.add(card)
	event_bus.card_sent_to_graveyard.emit(card)
	event_bus.card_moved.emit(card, GameEnums.Zone.FIELD, GameEnums.Zone.GRAVEYARD)
	push_log("%s is sent to the graveyard." % card.display_name())


func drain_soul(card: CardInstance, amount: int = 1) -> int:
	if card == null or amount <= 0:
		return 0
	var before := card.current_souls
	card.current_souls = maxi(0, card.current_souls - amount)
	var drained := before - card.current_souls
	if drained <= 0:
		return 0
	event_bus.card_lost_soul.emit(card, card.current_souls)
	push_log("%s loses %d soul(s) (%d left)." % [card.display_name(), drained, card.current_souls])
	return drained


func buff_card(card: CardInstance, attack_delta: int, health_delta: int) -> void:
	if card == null:
		return
	if attack_delta != 0:
		card.add_attack_modifier(attack_delta)
	if health_delta > 0:
		combat.heal_card(card, health_delta)
	elif health_delta < 0:
		combat.damage_card(card, -health_delta)
	push_log("%s gets %+d ATK / %+d HP." % [card.display_name(), attack_delta, health_delta])


func push_log(text: String) -> void:
	event_bus.log_message.emit(text)


# --- Reactions to turn events ---------------------------------------------

func _on_turn_started(player_id: int) -> void:
	var player: PlayerState = get_player(player_id)
	if player == null:
		return
	for card in player.cards_on_field():
		card.attacked_this_turn = false
	push_log("%s's turn — %d actions." % [player.display_name, turns.actions_remaining])


func _on_round_started(round_number: int) -> void:
	push_log("--- Round %d ---" % round_number)
	abilities.trigger(AbilityData.Trigger.ON_ROUND_START)
