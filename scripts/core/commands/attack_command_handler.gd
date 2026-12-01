class_name AttackCommandHandler
extends GameCommandHandler


func command_type() -> int:
	return GameEnums.CommandType.ATTACK


func validate(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	if player == null:
		return CommandResult.failure("Unknown player.")
	var card: CardInstance = session.find_card_on_field(player, command.card_instance_id())
	if card == null:
		return CommandResult.failure("That card is not on your battlefield.")
	if card.current_health <= 0:
		return CommandResult.failure("A dead card cannot attack.")
	if session.config.one_attack_per_card_per_turn and card.attacked_this_turn:
		return CommandResult.failure("%s has already attacked this turn." % card.display_name())
	return CommandResult.success()


func execute(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	var card: CardInstance = session.find_card_on_field(player, command.card_instance_id())
	if card == null:
		return CommandResult.failure("That card is not on your battlefield.")
	session.combat.resolve_attack(card)
	return CommandResult.success({"card": card})
