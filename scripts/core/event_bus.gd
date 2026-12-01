class_name EventBus
extends Node
## Match event hub. Rules emit, everything else listens.
## This is a plain Node owned by GameSession (not an autoload) so two matches
## can exist in one process without sharing state.

signal game_started()
signal game_over(winner_id: int)

signal round_started(round_number: int)
signal round_ended(round_number: int)
signal turn_started(player_id: int)
signal turn_ended(player_id: int)
signal action_used(player_id: int, command_type: int, actions_remaining: int)
signal action_rejected(player_id: int, command_type: int, reason: String)

signal card_drawn(card)
signal card_summoned(card, slot: int)
signal card_moved(card, from_zone: int, to_zone: int)
signal card_moved_slot(card, from_slot: int, to_slot: int)
signal card_attacked(attacker, defender, defender_player_id: int)
signal card_damaged(card, amount: int, remaining_health: int)
signal card_healed(card, amount: int, current_health: int)
signal card_died(card, owner_id: int)
signal card_lost_soul(card, remaining_souls: int)
signal card_sent_to_graveyard(card)
signal player_damaged(player_id: int, amount: int, remaining_hp: int)

## Emitted after every accepted command / turn change so the UI can redraw
## without polling. The UI only reads state; it never writes it.
signal state_changed()
signal log_message(text: String)
