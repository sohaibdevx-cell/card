class_name PlayerDamageEffect
extends AbilityEffect
## Deals `amount` damage to the resolved player target.


func execute(ctx: AbilityContext) -> void:
	if ctx.player_target_id >= 0:
		ctx.damage_player(ctx.player_target_id, ctx.ability.amount)
