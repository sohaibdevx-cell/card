class_name SoulDrainEffect
extends AbilityEffect
## Removes souls from the resolved targets. A card at 0 souls is not destroyed
## immediately: it simply goes to the graveyard the next time it dies.


func execute(ctx: AbilityContext) -> void:
	var amount := maxi(1, ctx.ability.amount)
	for target in ctx.targets:
		ctx.drain_soul(target, amount)
