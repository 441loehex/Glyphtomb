extends SceneTree

const GAME = preload("res://src/game.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Node2D = GAME.new()
	root.add_child(game)
	await process_frame
	_check(game.get("mode") == "title", "title is the initial state")
	game.call("_new_game", 123456)
	_check(game.get("mode") == "run", "new game enters a living run")
	_check(game.get("player_pos") == Vector2i(12, 12), "new run starts at its safe hamlet")
	_check(game.get("fov_visible").has("12,12"), "player tile is visible")
	_check(game.get("world").size() == 80, "surface world has expected height")
	_check(game.get("world")[0].size() == 112, "surface world has expected width")
	_check(game.get("seen").size() > 0, "initial field of view is remembered")
	_test_field_of_view(game)
	_test_turn_clock(game)
	_test_corners(game)
	_test_seed_repeatability(game)
	_test_dungeon_round_trip(game)
	_test_bell_resolution(game)
	_test_save_and_death(game)
	if failures.is_empty():
		print("PASS: %d checks" % checks)
		quit(0)
	else:
		for failure in failures: printerr("FAIL: " + failure)
		printerr("%d of %d checks failed" % [failures.size(), checks])
		quit(1)

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)

func _test_field_of_view(game: Node2D) -> void:
	var world: Array = game.get("world")
	for y in 80:
		for x in 112:
			world[y][x] = {"kind":"floor", "g":"·", "fg":Color.WHITE, "bg":Color.BLACK, "block":false}
	game.set("player_pos", Vector2i(50, 40))
	game.call("_compute_fov")
	var seen: Dictionary = game.get("fov_visible")
	var symmetric := true
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			if dx * dx + dy * dy > 100: continue
			var a := seen.has("%d,%d" % [50 + dx, 40 + dy])
			var b := seen.has("%d,%d" % [50 - dx, 40 - dy])
			if a != b: symmetric = false
	_check(symmetric, "open-field FOV is symmetric around the player")
	world[40][51] = {"kind":"wall", "g":"▓", "fg":Color.WHITE, "bg":Color.BLACK, "block":true}
	game.call("_compute_fov")
	seen = game.get("fov_visible")
	_check(seen.has("51,40"), "opaque wall itself is visible")
	_check(not seen.has("52,40"), "opaque wall blocks the cell behind it")

func _test_turn_clock(game: Node2D) -> void:
	var time_before: int = game.get("world_time")
	game.call("_handle_run_key", _key_event(KEY_I))
	_check(game.get("world_time") == time_before, "opening inventory does not advance world time")
	game.call("_handle_overlay_key", KEY_ESCAPE)
	game.call("_handle_run_key", _key_event(KEY_J))
	_check(game.get("world_time") == time_before, "opening journal does not advance world time")
	game.call("_handle_overlay_key", KEY_ESCAPE)
	game.call("_advance_time")
	_check(game.get("world_time") == time_before + 1, "a wait advances exactly one world action")

func _test_corners(game: Node2D) -> void:
	var world: Array = game.get("world")
	for y in 80:
		for x in 112: world[y][x] = {"kind":"floor", "g":"·", "fg":Color.WHITE, "bg":Color.BLACK, "block":false}
	game.set("player_pos", Vector2i(10, 10))
	world[10][11].block = true
	var pos_before: Vector2i = game.get("player_pos")
	game.call("_move", Vector2i(1, 1))
	_check(game.get("player_pos") == pos_before, "diagonal movement cannot cut a blocked corner")

func _test_seed_repeatability(game: Node2D) -> void:
	game.call("_new_game", 777)
	var first := _world_signature(game.get("world"))
	var first_entities: Array = game.get("entities")
	var first_places := first_entities.map(func(e): return [e.name, e.pos])
	game.call("_new_game", 777)
	_check(_world_signature(game.get("world")) == first, "same seed regenerates identical terrain")
	_check(game.get("entities").map(func(e): return [e.name, e.pos]) == first_places, "same seed regenerates identical cast")
	game.call("_new_game", 778)
	_check(_world_signature(game.get("world")) != first, "different seed changes world terrain")
	var unique_signatures := {first:true}
	for seed in range(500, 520):
		game.call("_new_game", seed)
		_check(game.get("world").size() == 80 and not game.call("_blocking_at", Vector2i(12, 12)), "seed %d has a safe, complete starting map" % seed)
		unique_signatures[_world_signature(game.get("world"))] = true
	_check(unique_signatures.size() >= 15, "twenty world seeds produce broad terrain variety")

func _test_dungeon_round_trip(game: Node2D) -> void:
	game.call("_new_game", 24680)
	var surface_signature := _world_signature(game.get("world"))
	game.set("player_pos", Vector2i(30, 20))
	game.call("_interact")
	_check(game.get("dungeon_floor") == 1, "surface stair enters the first underground level")
	_check(game.get("world").size() == 80 and game.get("world")[0].size() == 112, "underground layer has a bounded region")
	game.set("player_pos", Vector2i(63, 10))
	game.call("_interact")
	_check(game.get("dungeon_floor") == 2, "a separate down stair reaches a second level")
	game.set("player_pos", Vector2i(4, 4))
	game.call("_interact")
	_check(game.get("dungeon_floor") == 1, "the second level links back to the first")
	game.set("player_pos", Vector2i(4, 4))
	game.call("_interact")
	_check(game.get("dungeon_floor") == -1, "the upper stair returns to the surface")
	_check(_world_signature(game.get("world")) == surface_signature, "surface terrain persists across a dungeon visit")

func _test_bell_resolution(game: Node2D) -> void:
	game.call("_new_game", 97531)
	game.set("player_pos", Vector2i(14, 12))
	game.call("_interact")
	_check(game.get("quest_step") == 1, "Rowan starts the bell lead")
	game.call("_handle_overlay_key", KEY_ESCAPE)
	game.set("player_pos", Vector2i(26, 22))
	game.call("_interact")
	_check(game.get("quest_step") == 2, "the standing stone gives the required history clue")
	game.set("player_pos", Vector2i(30, 20)); game.call("_interact")
	game.set("player_pos", Vector2i(63, 10)); game.call("_interact")
	game.set("player_pos", Vector2i(61, 13)); game.call("_interact")
	_check(game.get("overlay") == "Bell", "learned clue allows the player to choose at the bell")
	game.call("_handle_overlay_key", KEY_A)
	_check(game.get("quest_step") == 3 and game.get("ending") == "fen", "fen resolution records its outcome without ending the run")
	game.set("player_pos", Vector2i(4, 4)); game.call("_interact")
	game.set("player_pos", Vector2i(4, 4)); game.call("_interact")
	_check(game.get("dungeon_floor") == -1, "bell choice still permits returning to the surface")
	_check(game.call("_tile_at", Vector2i(30, 55)).get("kind") == "bridge", "fen outcome opens its promised bridge")
	_check(game.get("mode") == "run", "main mystery resolution leaves exploration active")

func _test_save_and_death(game: Node2D) -> void:
	game.call("_new_game", 90210)
	game.set("world_time", 17)
	game.call("_save_run")
	var save_path := ProjectSettings.globalize_path("user://active_run.sav")
	_check(FileAccess.file_exists(save_path), "save writes an active record")
	var before := _world_signature(game.get("world"))
	var backup_file := FileAccess.open(save_path + ".bak", FileAccess.WRITE)
	backup_file.store_buffer(FileAccess.get_file_as_bytes(save_path)); backup_file.close()
	var corrupt := FileAccess.get_file_as_bytes(save_path)
	corrupt[corrupt.size() - 3] = corrupt[corrupt.size() - 3] ^ 255
	var corrupt_file := FileAccess.open(save_path, FileAccess.WRITE)
	corrupt_file.store_buffer(corrupt); corrupt_file.close()
	_check(game.call("_read_record", "user://active_run.sav").get("time") == 17, "checksum rejects damage and recovers the last valid backup")
	game.call("_load_run")
	_check(game.get("mode") == "run", "saved run can be resumed")
	_check(int(game.get("world_time")) == 17, "saved world time is restored")
	_check(_world_signature(game.get("world")) == before, "saved terrain is restored without serialization loss")
	game.call("_die", "test cause")
	var tombstone = game.call("_read_record", "user://active_run.sav")
	_check(tombstone.get("dead", false), "death persists an ended-life marker")
	game.set("mode", "title")
	game.call("_load_run")
	_check(game.get("mode") == "title", "an ended life cannot be continued")
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(save_path + ".tmp")
	DirAccess.remove_absolute(save_path + ".bak")

func _world_signature(world: Array) -> String:
	var parts := PackedStringArray()
	for row in world:
		for tile in row: parts.append(tile.g + ":" + tile.kind)
	return "|".join(parts)

func _key_event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	return event
