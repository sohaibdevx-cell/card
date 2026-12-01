class_name CardInstance
extends RefCounted
## One physical copy of a card inside a match.
## A card has exactly one instance, so it can never exist in two zones at once:
## the instance carries its own zone and slot_index, and every transition goes
## through GameSession / PlayerState which keep those fields in sync.

var instance_id: int = 0
var data: CardData = null
var owner_id: int = 0

var zone: int = GameEnums.Zone.NONE
var slot_index: int = -1

var current_health: int = 0
var current_souls: int = 0
var attack_modifier: int = 0
var attacked_this_turn: bool = false
## Guards against re-entrant death resolution (ability damage during a death).
var is_resolving_death: bool = false


func _init(p_data: CardData = null, p_instance_id: int = 0, p_owner_id: int = 0) -> void:
	data = p_data
	instance_id = p_instance_id
	owner_id = p_owner_id
	if data != null:
		current_health = data.health
		current_souls = data.souls


func display_name() -> String:
	return data.display_name if data != null else "Unknown Card"


func faction_id() -> StringName:
	return data.faction_id if data != null else &""


func attack_power() -> int:
	if data == null:
		return 0
	return maxi(0, data.attack + attack_modifier)


func max_health() -> int:
	return data.health if data != null else 0


func is_on_field() -> bool:
	return zone == GameEnums.Zone.FIELD


func is_damaged() -> bool:
	return current_health < max_health()


func can_attack() -> bool:
	return is_on_field() and current_health > 0


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	current_health -= amount


func heal(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := current_health
	current_health = mini(current_health + amount, max_health())
	return current_health - before


func add_attack_modifier(delta: int) -> void:
	attack_modifier += delta


## Called when the card leaves the field: it enters its next battle at full health.
func reset_battle_state() -> void:
	if data != null:
		current_health = data.health
	attack_modifier = 0
	attacked_this_turn = false

