class_name CardDatabase
extends RefCounted
## Loads every CardData resource once and looks cards up by id.

const CARD_DIR := "res://data/cards"

var _cards: Dictionary = {}


func load_all(dir_path: String = CARD_DIR) -> void:
	_cards.clear()
	for path in DataLoader.resource_paths(dir_path):
		var resource = load(path)
		if not (resource is CardData):
			push_warning("%s is not a CardData resource." % path)
			continue
		if resource.id == &"":
			push_error("Card at %s has an empty id." % path)
			continue
		if _cards.has(resource.id):
			push_error("Duplicate card id '%s' (at %s)." % [resource.id, path])
			continue
		_cards[resource.id] = resource


func get_card(id: StringName) -> CardData:
	var card = _cards.get(id, null)
	return card

