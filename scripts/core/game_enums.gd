class_name GameEnums
extends RefCounted
## Shared value types used by rules, commands and UI.
## Enums live here so no system has to depend on another system just to name a zone.

enum Zone { NONE, DECK, HAND, FIELD, GRAVEYARD }

## Player intents. Adding a command means: new GameCommandHandler + one register call.
enum CommandType { DRAW, SUMMON, ATTACK, END_TURN }

const ZONE_NAMES := {
	Zone.NONE: "nowhere",
	Zone.DECK: "deck",
	Zone.HAND: "hand",
	Zone.FIELD: "field",
	Zone.GRAVEYARD: "graveyard",
}

const COMMAND_NAMES := {
	CommandType.DRAW: "draw",
	CommandType.SUMMON: "summon",
	CommandType.ATTACK: "attack",
	CommandType.END_TURN: "end turn",
}


static func zone_name(zone: int) -> String:
	return ZONE_NAMES.get(zone, "unknown")


static func command_name(command_type: int) -> String:
	return COMMAND_NAMES.get(command_type, "unknown")
