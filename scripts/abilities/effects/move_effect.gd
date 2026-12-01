class_name MoveEffect
extends AbilityEffect
## Moves the ability's source card to a random empty slot of its controller.
## Slot changes are a rules operation (session.move_card_to_slot), never a UI one.


func execute(ctx: AbilityContext) -> void:
	if not ctx.move_source_to_random_empty_slot():
		ctx.log_line("%s has nowhere to move." % ctx.source_card.display_name())
