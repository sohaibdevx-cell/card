class_name BuffEffect
extends AbilityEffect
## Changes attack and/or current health of the resolved targets.
## Negative health goes through the damage pipeline so death still resolves.


func execute(ctx: AbilityContext) -> void:
	for target in ctx.targets:
		ctx.buff_card(target, ctx.ability.attack_delta, ctx.ability.health_delta)
