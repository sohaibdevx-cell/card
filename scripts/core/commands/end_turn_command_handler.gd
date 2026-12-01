class_name EndTurnCommandHandler
extends GameCommandHandler


func command_type() -> int:
	return GameEnums.CommandType.END_TURN


## Ending the turn is always allowed, even with no actions left.
func costs_action() -> bool:
	return false


func validate(session, command: GameCommand) -> CommandResult:
	if session.get_player(command.player_id) == null:
		return CommandResult.failure("Unknown player.")
	return CommandResult.success()


func execute(session, command: GameCommand) -> CommandResult:
	session.end_turn()
	return CommandResult.success()
