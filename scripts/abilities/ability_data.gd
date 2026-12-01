class_name AbilityData
extends Resource
## Data for one triggered ability.
##
## An ability = when it fires (trigger) + what it points at (target) + which
## effect resolves it (effect_id). The effect itself is an AbilityEffect
## resource registered by id, so new behaviour is a new effect file, not a new
## branch inside CombatSystem.

enum Trigger { ON_SUMMON, ON_ATTACK, ON_DEATH, ON_DAMAGED, ON_ROUND_START }

enum Target {
	NONE,
	SELF,
	OPPOSITE_ENEMY_CARD,
	RANDOM_ENEMY_CARD,
	STRONGEST_ENEMY_CARD,
	ALL_ENEMY_CARDS,
	ALL_FRIENDLY_CARDS,
	DAMAGED_FRIENDLY_CARD,
	ENEMY_PLAYER,
	FRIENDLY_PLAYER,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var trigger: Trigger = Trigger.ON_SUMMON
## Key into the AbilityEffect registry (see data/abilities/effects).
@export var effect_id: StringName = &""
@export var target: Target = Target.NONE
@export var amount: int = 0
@export var attack_delta: int = 0
@export var health_delta: int = 0
## Optional faction condition: the ability fizzles unless the controller has
## another card of this faction on the battlefield.
@export var required_faction_on_field: StringName = &""
## Optional filter on the chosen targets.
@export var target_faction_filter: StringName = &""
## Skip the card in the opposite slot (used by "hit another card" abilities).
@export var exclude_opposite: bool = false


func describe() -> String:
	if description.is_empty():
		return display_name
	return "%s: %s" % [display_name, description]

