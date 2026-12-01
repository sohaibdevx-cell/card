class_name CardData
extends Resource
## Static definition of a card type. Never mutated during a match.
## Runtime state (health, souls, zone) lives in CardInstance instead.

@export var id: StringName = &""
@export var display_name: String = "Unnamed Card"
@export_multiline var description: String = ""
@export var faction_id: StringName = &""
@export var attack: int = 0
@export var health: int = 1
@export var souls: int = 1
## Artwork is presentation only: gameplay never reads it, so final art can be
## dropped in later without touching any rule.
@export var artwork: Texture2D
## AbilityData resources. Kept untyped so hand-written .tres files stay simple.
@export var abilities: Array = []


func get_abilities() -> Array:
	var result: Array = []
	for entry in abilities:
		if entry is AbilityData:
			result.append(entry)
		elif entry != null:
			push_warning("Card '%s' has a non-AbilityData ability entry." % id)
	return result


func has_ability() -> bool:
	return not abilities.is_empty()


func ability_summary() -> String:
	var lines: PackedStringArray = []
	for ability in get_abilities():
		lines.append(ability.describe())
	return "\n".join(lines)
