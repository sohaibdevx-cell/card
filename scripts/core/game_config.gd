class_name GameConfig
extends Resource
## Tuning knobs for the rules. Anything the rules must not hard-code lives here.

@export var slot_count: int = 4
@export var actions_per_turn: int = 3
@export var starting_hp: int = 20
@export var starting_hand_size: int = 4
@export var max_hand_size: int = 10

## A returning card goes back into the deck at a random position (hidden deck).
@export var shuffle_returned_cards: bool = true
@export var shuffle_deck_on_start: bool = true

## Rule choice: each card may attack once per turn.
## Set to false to let one card spend several actions attacking.
@export var one_attack_per_card_per_turn: bool = true

## A card that leaves the battlefield returns with full health.
@export var reset_health_when_leaving_field: bool = true
