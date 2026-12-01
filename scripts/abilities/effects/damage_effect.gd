class_name DamageEffect
extends AbilityEffect
## Deals `amount` damage to every resolved card target.


func execute(ctx: AbilityContext) -> void:
	for target in ctx.targets:
		ctx.damage_card(target, ctx.ability.amount)
