class_name FactionDatabase
extends RefCounted
## Faction lookup. Factions are open-ended: add a .tres, nothing else changes.

const FACTION_DIR := "res://data/factions"
const FALLBACK_COLOR := Color(0.45, 0.45, 0.5, 1.0)

var _factions: Dictionary = {}


func load_all(dir_path: String = FACTION_DIR) -> void:
	_factions.clear()
	for path in DataLoader.resource_paths(dir_path):
		var resource = load(path)
		if not (resource is FactionData):
			push_warning("%s is not a FactionData resource." % path)
			continue
		if resource.id == &"":
			push_error("Faction at %s has an empty id." % path)
			continue
		_factions[resource.id] = resource


func get_faction(id: StringName) -> FactionData:
	var faction = _factions.get(id, null)
	return faction


func color_for(id: StringName) -> Color:
	var faction := get_faction(id)
	return faction.color if faction != null else FALLBACK_COLOR


func display_name_for(id: StringName) -> String:
	var faction := get_faction(id)
	return faction.display_name if faction != null else String(id)

