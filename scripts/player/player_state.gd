class_name PlayerState
extends RefCounted
## All state belonging to one side of the match.
## The battlefield is a fixed array of slots so slot i always faces the
## opponent's slot i, and "is this slot empty" is a single null check.

var id: int = 0
var display_name: String = ""
var hp: int = 20
var max_hp: int = 20

var deck: CardZone = null
var hand: CardZone = null
var graveyard: CardZone = null
var field: Array[CardInstance] = []


func _init(p_id: int = 0, p_name: String = "", p_hp: int = 20, p_slots: int = 4) -> void:
	id = p_id
	display_name = p_name
	max_hp = p_hp
	hp = p_hp
	deck = CardZone.new(GameEnums.Zone.DECK, id)
	hand = CardZone.new(GameEnums.Zone.HAND, id)
	graveyard = CardZone.new(GameEnums.Zone.GRAVEYARD, id)
	field.resize(p_slots)


func slot_count() -> int:
	return field.size()


func is_slot_valid(slot: int) -> bool:
	return slot >= 0 and slot < field.size()


func slot_is_empty(slot: int) -> bool:
	return is_slot_valid(slot) and field[slot] == null


func card_at(slot: int) -> CardInstance:
	if not is_slot_valid(slot):
		return null
	return field[slot]


func slot_of(card: CardInstance) -> int:
	if card == null:
		return -1
	return field.find(card)


func cards_on_field() -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for card in field:
		if card != null:
			result.append(card)
	return result


func empty_slots() -> Array[int]:
	var result: Array[int] = []
	for i in field.size():
		if field[i] == null:
			result.append(i)
	return result


## Moves a card onto a slot. Returns false and changes nothing when illegal.
## The card must already have left hand/deck/graveyard: a single instance can
## only ever be in one zone, so the caller removes it from its old zone first.
func place_card(card: CardInstance, slot: int) -> bool:
	if card == null:
		return false
	if not is_slot_valid(slot) or field[slot] != null:
		return false
	if card.zone == GameEnums.Zone.FIELD:
		return false
	if hand.contains(card) or deck.contains(card) or graveyard.contains(card):
		push_error("place_card: %s is still in the %s zone." % [
			card.display_name(), GameEnums.zone_name(card.zone)
		])
		return false
	field[slot] = card
	card.zone = GameEnums.Zone.FIELD
	card.slot_index = slot
	return true


func remove_from_slot(slot: int) -> CardInstance:
	if not is_slot_valid(slot):
		return null
	var card := field[slot]
	field[slot] = null
	if card != null:
		card.zone = GameEnums.Zone.NONE
		card.slot_index = -1
	return card


func damage(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := hp
	hp = maxi(0, hp - amount)
	return before - hp


func is_defeated() -> bool:
	return hp <= 0


func total_cards() -> int:
	return deck.size() + hand.size() + cards_on_field().size() + graveyard.size()
