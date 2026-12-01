class_name GameCommandHandler
extends RefCounted
## Base class for one player command.
##
## To add a command later (Move, Ability, Sacrifice...):
##   1. subclass this file,
##   2. implement validate() and execute() using the session API only,
##   3. register it in CommandProcessor.
## TurnManager and GameSession need no change.

## `session` is untyped on purpose: it avoids a cyclic class dependency between
## the handlers and GameSession, which is the only object they ever talk to.
func command_type() -> int:
	return -1


## Whether this command consumes one of the turn's actions.
func costs_action() -> bool:
	return true


func validate(_session, _command: GameCommand) -> CommandResult:
	return CommandResult.failure("Command handler does not implement validate().")


func execute(_session, _command: GameCommand) -> CommandResult:
	return CommandResult.failure("Command handler does not implement execute().")
