class_name CommandProcessor
extends RefCounted
## Command registry: one handler per command type.
## New command = new handler + register() call. Nothing else changes.

var _handlers: Dictionary = {}


func _init() -> void:
	register(DrawCommandHandler.new())
	register(SummonCommandHandler.new())
	register(AttackCommandHandler.new())
	register(EndTurnCommandHandler.new())


func register(handler: GameCommandHandler) -> void:
	if handler == null:
		push_error("Cannot register a null command handler.")
		return
	var type := handler.command_type()
	if type < 0:
		push_error("Command handler %s returned an invalid command type." % handler.get_script().resource_path)
		return
	_handlers[type] = handler


func get_handler(type: int) -> GameCommandHandler:
	var handler = _handlers.get(type, null)
	return handler


func has_handler(type: int) -> bool:
	return _handlers.has(type)


func registered_types() -> Array:
	return _handlers.keys()
