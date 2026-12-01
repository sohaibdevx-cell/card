class_name CardZone
extends RefCounted
## Ordered collection of card instances (deck, hand, graveyard).
## The battlefield is not a CardZone: it is a fixed array of slots on PlayerState.

var kind: int = GameEnums.Zone.NONE
var owner_id: int = 0
var cards: Array[CardInstance] = []


func _init(p_kind: int = GameEnums.Zone.NONE, p_owner_id: int = 0) -> void:
	kind = p_kind
	owner_id = p_owner_id


func size() -> int:
	return cards.size()


func is_empty() -> bool:
	return cards.is_empty()


func contains(card: CardInstance) -> bool:
	return card != null and cards.has(card)


func add(card: CardInstance) -> bool:
	if card == null or cards.has(card):
		return false
	cards.append(card)
	return true


func remove(card: CardInstance) -> bool:
	if card == null or not cards.has(card):
		return false
	cards.erase(card)
	return true


## Deck convention: index 0 is the top card.
func take_top() -> CardInstance:
	if cards.is_empty():
		return null
	var card: CardInstance = cards.pop_front()
	return card


func shuffle(rng: RandomNumberGenerator) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := cards[i]
		cards[i] = cards[j]
		cards[j] = swap


func find_by_instance_id(instance_id: int) -> CardInstance:
	for card in cards:
		if card.instance_id == instance_id:
			return card
	return null

