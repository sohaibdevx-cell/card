class_name CommandResult
extends RefCounted
## Outcome of a command. `reason` is shown to the player when ok is false.

var ok: bool = false
var reason: String = ""
var data: Dictionary = {}


static func success(p_data: Dictionary = {}) -> CommandResult:
	var result := CommandResult.new()
	result.ok = true
	result.data = p_data
	return result


static func failure(p_reason: String) -> CommandResult:
	var result := CommandResult.new()
	result.ok = false
	result.reason = p_reason
	return result


func _to_string() -> String:
	return "CommandResult(ok=%s, %s)" % [str(ok), reason if not ok else str(data)]
