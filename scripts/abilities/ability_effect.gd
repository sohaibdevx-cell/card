class_name AbilityEffect
extends Resource
## Base class for ability effects.
##
## Effects are separate resources so a new ability never edits the rules core:
## subclass this, implement execute(), and drop a .tres in
## data/abilities/effects with that script attached and a unique `id`.

@export var id: StringName = &""


func execute(_ctx: AbilityContext) -> void:
	push_error("AbilityEffect '%s' does not implement execute()." % id)
