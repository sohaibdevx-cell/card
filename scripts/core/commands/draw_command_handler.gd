class_name DrawCommandHandler
extends GameCommandHandler


func command_type() -> int:
	return GameEnums.CommandType.DRAW


func validate(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	if player == null:
		return CommandResult.failure("Unknown player.")
	if player.deck.is_empty():
		return CommandResult.failure("Your deck is empty.")
	if player.hand.size() >= session.config.max_hand_size:
		return CommandResult.failure("Your hand is full.")
	return CommandResult.success()


func execute(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	var card: CardInstance = session.draw_card(player)
	if card == null:
		return CommandResult.failure("Your deck is empty.")
	return CommandResult.success({"card": card})
