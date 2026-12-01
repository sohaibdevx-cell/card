class_name HealEffect
extends AbilityEffect
## Restores `amount` health to every resolved card target.


func execute(ctx: AbilityContext) -> void:
	for target in ctx.targets:
		ctx.heal_card(target, ctx.ability.amount)
