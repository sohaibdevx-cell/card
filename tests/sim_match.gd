extends SceneTree
## Headless AI-vs-AI simulation of a full match.
## Run: godot --headless --path . -s res://tests/sim_match.gd
## Proves the turn loop, AI and rules reach a winner without a soft-lock and
## without the rules ever rejecting a command the AI proposed.

const MAX_STEPS := 600


func _initialize() -> void:
	var session := GameSession.new()
	root.add_child(session)
	session.start_new_game(
		session.deck_ids_from("res://data/decks/player_deck.tres"),
		session.deck_ids_from("res://data/decks/ai_deck.tres"),
		4242
	)

	var steps := 0
	var rejected := 0
	var end_turns := 0
	while not session.is_game_over and steps < MAX_STEPS:
		var player_id := session.turns.active_player_id
		var command := session.ai.plan_command(player_id)
		if command == null:
			break
		var result := session.submit_command(command)
		if not result.ok:
			rejected += 1
			printerr("Rejected AI command: %s -> %s" % [command, result.reason])
			break
		if command.type == GameEnums.CommandType.END_TURN:
			end_turns += 1
		steps += 1

	var player: PlayerState = session.get_player(0)
	var enemy: PlayerState = session.get_player(1)
	print("steps=%d end_turns=%d rejected=%d game_over=%s winner=%d rounds=%d hp=[%d, %d]" % [
		steps, end_turns, rejected, str(session.is_game_over),
		session.winner_id, session.turns.round_number, player.hp, enemy.hp
	])

	var ok := rejected == 0 and session.is_game_over and session.winner_id >= 0
	if not ok:
		printerr("SIMULATION FAILED")
	root.remove_child(session)
	session.free()
	quit(0 if ok else 1)
