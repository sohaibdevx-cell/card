class_name DeckList
extends Resource
## A deck recipe: card ids only. Instances are created when a match starts,
## which keeps decks cheap to save, share and validate later.

@export var display_name: String = "Deck"
## Array of StringName card ids. Untyped so .tres files stay hand-editable.
@export var card_ids: Array = []


func ids() -> Array:
	return card_ids.duplicate()
