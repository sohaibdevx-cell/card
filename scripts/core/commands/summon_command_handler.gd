class_name SummonCommandHandler
extends GameCommandHandler


func command_type() -> int:
	return GameEnums.CommandType.SUMMON


func validate(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	if player == null:
		return CommandResult.failure("Unknown player.")
	var card: CardInstance = session.find_card_in_hand(player, command.card_instance_id())
	if card == null:
		return CommandResult.failure("That card is not in your hand.")
	var slot := command.slot()
	if not player.is_slot_valid(slot):
		return CommandResult.failure("Invalid battlefield slot.")
	if not player.slot_is_empty(slot):
		return CommandResult.failure("Slot %d is already occupied." % (slot + 1))
	return CommandResult.success()


func execute(session, command: GameCommand) -> CommandResult:
	var player: PlayerState = session.get_player(command.player_id)
	var card: CardInstance = session.find_card_in_hand(player, command.card_instance_id())
	var slot := command.slot()
	if not session.summon_card(player, card, slot):
		return CommandResult.failure("The summon could not be resolved.")
	return CommandResult.success({"card": card, "slot": slot})
