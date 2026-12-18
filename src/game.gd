extends Node2D

var FONT: FontFile
const FONT_SIZE := 16
const WORLD_W := 112
const WORLD_H := 80
const SAVE_PATH := "user://active_run.sav"
const SETTINGS_PATH := "user://settings.cfg"
const GENERATOR_VERSION := 1
const PALETTE := {
	"ink": Color("10171c"), "panel": Color("182126"), "line": Color("52645d"),
	"text": Color("d6d1b8"), "muted": Color("83918a"), "gold": Color("e4bb70"),
	"grass": Color("75865d"), "moss": Color("4d705c"), "earth": Color("9d7657"),
	"stone": Color("92938a"), "water": Color("5d91a0"), "wood": Color("b47752"),
	"leaf": Color("bd9660"), "ice": Color("a9c5cb"), "crystal": Color("83c6c5"),
	"dark": Color("29333a"), "light": Color("f1d99a"), "red": Color("d37465"),
	"violet": Color("aa92b7"), "blue": Color("89b5cc"), "white": Color("f2eddb"),
	"black": Color("111518"), "purple": Color("695b73"), "sand": Color("b7a17b"),
}
const BIOMES := ["Mosswood", "Amber Fen", "Red Vale", "Frost March", "Copper Downs", "Ash Heath"]
const MATERIALS := ["living earth", "moss", "lichen", "wet stone", "granite", "brick", "oak", "willow", "reed", "deep water", "shallow water", "sandstone", "iron ore", "salt crystal", "bone", "worn cloth", "bronze", "torchlight"]
const OCTANTS := [
	[1, 0, 0, 1], [0, 1, 1, 0], [0, -1, 1, 0], [-1, 0, 0, 1],
	[-1, 0, 0, -1], [0, -1, -1, 0], [0, 1, -1, 0], [1, 0, 0, -1],
]

var mode := "title"
var overlay := ""
var world: Array = []
var entities: Array[Dictionary] = []
var seen := {}
var fov_visible := {}
var seed_value := 0
var world_time := 0
var player_pos := Vector2i(12, 12)
var hp := 12
var max_hp := 12
var stamina := 8
var gold := 3
var inventory: Array[String] = ["Wayfarer's bread", "Bronze knife"]
var quest_step := 0
var ending := ""
var dungeon_floor := -1
var dungeon_return := Vector2i(0, 0)
var surface_world: Array = []
var surface_entities: Array[Dictionary] = []
var log_lines: Array[String] = []
var menu_index := 0
var seed_input := ""
var camera_offset := Vector2i(0, 0)
var camera_manual := false
var grid_w := 120
var grid_h := 40
var cell_w := 10
var cell_h := 18
var map_w := 78
var map_h := 29
var map_screen_x := 2
var map_screen_y := 2
var panel_x := 83
var turn_busy := false
var settings := {"high_contrast": false, "reduced_motion": false}
var message_cache := ""
var entering_seed := false

func _ready() -> void:
	randomize()
	FONT = FontFile.new()
	FONT.data = FileAccess.get_file_as_bytes("res://content/fonts/DejaVuSansMono.ttf")
	assert(not FONT.data.is_empty(), "Bundled font failed to load")
	get_window().title = "Glyphtomb"
	get_window().focus_exited.connect(_on_focus_lost)
	get_viewport().size_changed.connect(_reflow)
	var measured := FONT.get_char_size(77, FONT_SIZE)
	cell_w = measured.x
	cell_h = FONT.get_height(FONT_SIZE)
	_reflow()
	_load_settings()
	_add_log("A quiet world waits beyond the old road.")
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if mode == "run": _save_run()
		get_tree().quit()

func _on_focus_lost() -> void:
	if mode == "run" and overlay == "": overlay = "Paused"
	queue_redraw()

func _reflow() -> void:
	var size := get_viewport_rect().size
	grid_w = maxi(80, int(size.x / cell_w))
	grid_h = maxi(28, int(size.y / cell_h))
	map_w = clampi(grid_w - 39, 52, 94)
	map_h = clampi(grid_h - 11, 20, 34)
	panel_x = map_w + 5
	queue_redraw()

func _notification_resize() -> void:
	_reflow()

func _draw() -> void:
	_reflow_once()
	var cells := {}
	for y in range(grid_h):
		for x in range(grid_w): cells[Vector2i(x, y)] = [" ", PALETTE.ink, PALETTE.ink]
	if mode == "title": _draw_title(cells)
	elif mode == "run": _draw_run(cells)
	elif mode == "dead": _draw_death(cells)
	for key: Vector2i in cells:
		var data: Array = cells[key]
		var px: int = key.x * cell_w
		var py: int = key.y * cell_h
		var fg: Color = data[1]
		var bg: Color = data[2]
		if settings.high_contrast: fg = Color.WHITE; bg = Color("050709")
		draw_rect(Rect2(px, py, cell_w, cell_h), bg, true)
		draw_char(FONT, Vector2(px, py + FONT.get_ascent(FONT_SIZE)), data[0], FONT_SIZE, fg)
	if not message_cache.is_empty(): message_cache = ""

var _last_reflow_size := Vector2.ZERO
func _reflow_once() -> void:
	var size := get_viewport_rect().size
	if size != _last_reflow_size:
		_last_reflow_size = size
		grid_w = maxi(80, int(size.x / cell_w))
		grid_h = maxi(28, int(size.y / cell_h))
		map_w = clampi(grid_w - 39, 52, 94)
		map_h = clampi(grid_h - 11, 20, 34)
		panel_x = map_w + 5

func _put(cells: Dictionary, x: int, y: int, text: String, fg: Color = PALETTE.text, bg: Color = PALETTE.ink) -> void:
	if y < 0 or y >= grid_h: return
	for i in text.length():
		var px := x + i
		if px >= 0 and px < grid_w:
			var glyph := text.substr(i, 1)
			cells[Vector2i(px, y)] = [glyph, fg, bg]

func _box(cells: Dictionary, x: int, y: int, w: int, h: int, color: Color = PALETTE.line) -> void:
	if w < 2 or h < 2: return
	_put(cells, x, y, "┌" + "─".repeat(w - 2) + "┐", color)
	for yy in range(y + 1, y + h - 1):
		_put(cells, x, yy, "│", color)
		_put(cells, x + w - 1, yy, "│", color)
	_put(cells, x, y + h - 1, "└" + "─".repeat(w - 2) + "┘", color)

func _center(cells: Dictionary, y: int, text: String, fg: Color = PALETTE.text) -> void:
	_put(cells, maxi(0, (grid_w - text.length()) / 2), y, text, fg)

func _draw_title(cells: Dictionary) -> void:
	var cx := grid_w / 2
	_center(cells, maxi(3, grid_h / 4 - 2), "    .        /\\       .       ✦       .")
	_center(cells, maxi(4, grid_h / 4), "       /\\  /  \\  /\\")
	_center(cells, maxi(5, grid_h / 4 + 1), "      /  \\/    \\/  \\       .")
	_center(cells, maxi(6, grid_h / 4 + 2), "  .  /  .  GLYPHTOMB  .  \\  .", PALETTE.gold)
	_center(cells, maxi(7, grid_h / 4 + 3), "   ~ a map of old wounds and living roads ~", PALETTE.muted)
	var continue_label := "Continue the living" if FileAccess.file_exists(SAVE_PATH) else "Continue unavailable"
	var contrast_label := "Settings · high contrast %s" % ("on" if settings.high_contrast else "off")
	var options := ["Begin a new life", continue_label, "Set a fixed seed", contrast_label, "Leave the road"]
	var y0 := grid_h / 2 + 1
	for i in options.size():
		var label: String = ("› " if menu_index == i else "  ") + options[i]
		_center(cells, y0 + i * 2, label, PALETTE.gold if menu_index == i else PALETTE.text)
	_center(cells, grid_h - 4, "WASD / arrows move   E interact   M map   I pack   ? help", PALETTE.muted)
	_center(cells, grid_h - 2, "A silent, single-player Unicode exploration roguelike", PALETTE.muted)
	if entering_seed:
		_center(cells, y0 + 10, "Seed: " + seed_input + "   (Enter to start, Backspace to edit)", PALETTE.blue)

func _draw_run(cells: Dictionary) -> void:
	if world.is_empty(): return
	var cam := _camera_origin()
	for sy in map_h:
		for sx in map_w:
			var wx := cam.x + sx
			var wy := cam.y + sy
			var key := _key(wx, wy)
			var screen := Vector2i(sx + map_screen_x, sy + map_screen_y)
			if wx < 0 or wy < 0 or wx >= WORLD_W or wy >= WORLD_H:
				_put(cells, screen.x, screen.y, " ", PALETTE.ink, PALETTE.ink)
				continue
			if not fov_visible.has(key):
				if seen.has(key):
					var memory: Array = seen[key]
					_put(cells, screen.x, screen.y, memory[0], memory[1].darkened(0.52), PALETTE.ink)
				else: _put(cells, screen.x, screen.y, " ", PALETTE.ink, PALETTE.ink)
				continue
			var tile: Dictionary = world[wy][wx]
			_put(cells, screen.x, screen.y, tile.g, tile.fg, tile.bg)
			for entity in entities:
				if entity.get("alive", true) and entity.pos == Vector2i(wx, wy):
					_put(cells, screen.x, screen.y, entity.g, entity.color, tile.bg)
			if player_pos == Vector2i(wx, wy): _put(cells, screen.x, screen.y, "@", PALETTE.white, tile.bg)
			if fov_visible.has(key): seen[key] = [tile.g, tile.fg]
	_box(cells, map_screen_x - 1, map_screen_y - 1, map_w + 2, map_h + 2)
	_draw_sidebar(cells)
	_draw_footer(cells)
	if overlay != "": _draw_overlay(cells)

func _camera_origin() -> Vector2i:
	if camera_manual: return camera_offset
	return Vector2i(clampi(player_pos.x - map_w / 2, 0, WORLD_W - map_w), clampi(player_pos.y - map_h / 2, 0, WORLD_H - map_h))

func _draw_sidebar(cells: Dictionary) -> void:
	var x := panel_x
	var width := grid_w - x - 2
	_box(cells, x, 1, width, grid_h - 3)
	_put(cells, x + 2, 2, "GLYPHTOMB", PALETTE.gold)
	_put(cells, x + 2, 4, "Day %d · %s" % [1 + world_time / 180, _biome_at(player_pos).to_upper()], PALETTE.muted)
	_put(cells, x + 2, 6, "VITALS", PALETTE.gold)
	_put(cells, x + 2, 7, "Life  %s %d/%d" % [_bar(hp, max_hp, 8), hp, max_hp], PALETTE.red)
	_put(cells, x + 2, 8, "Breath %s %d/8" % [_bar(stamina, 8, 8), stamina], PALETTE.blue)
	_put(cells, x + 2, 10, "POCKET", PALETTE.gold)
	_put(cells, x + 2, 11, "%d marks" % gold, PALETTE.sand)
	_put(cells, x + 2, 12, "%d keepsakes" % inventory.size(), PALETTE.muted)
	_put(cells, x + 2, 14, "LEAD", PALETTE.gold)
	var lead: String = ["Ask Rowan about the cracked bell", "Find the old bell below", "Choose what the bell remembers", "Return to the road; the world is yours"][clampi(quest_step, 0, 3)]
	_wrap(cells, x + 2, 15, width - 4, lead, PALETTE.text, 2)
	_put(cells, x + 2, 19, "FIELD NOTES", PALETTE.gold)
	var visible_places := _nearby_descriptions()
	for i in mini(visible_places.size(), 3): _put(cells, x + 2, 20 + i, visible_places[i], PALETTE.muted)
	_put(cells, x + 2, grid_h - 10, "WASD / arrows  move", PALETTE.text)
	_put(cells, x + 2, grid_h - 9, "E  inspect / interact", PALETTE.text)
	_put(cells, x + 2, grid_h - 8, "I  pack     M  atlas", PALETTE.text)
	_put(cells, x + 2, grid_h - 7, "J  journal  ?  help", PALETTE.text)
	_put(cells, x + 2, grid_h - 6, "Space wait  Esc pause", PALETTE.text)
	_put(cells, x + 2, grid_h - 4, "Seed %s" % str(seed_value).substr(0, 8), PALETTE.muted)
	_put(cells, x + 2, grid_h - 3, "Floor %s" % ("Surface" if dungeon_floor < 0 else "Below %d" % dungeon_floor), PALETTE.muted)

func _draw_footer(cells: Dictionary) -> void:
	var y := map_h + 4
	_put(cells, 2, y, "CHRONICLE", PALETTE.gold)
	for i in mini(3, log_lines.size()): _put(cells, 2, y + 1 + i, "· " + log_lines[log_lines.size() - mini(3, log_lines.size()) + i])

func _draw_overlay(cells: Dictionary) -> void:
	var w := mini(grid_w - 8, 68)
	var h := mini(grid_h - 6, 28)
	var x := (grid_w - w) / 2
	var y := (grid_h - h) / 2
	_box(cells, x, y, w, h, PALETTE.gold)
	_put(cells, x + 2, y + 1, overlay.to_upper(), PALETTE.gold)
	var lines: Array[String] = []
	match overlay:
		"Paused": lines = ["The world rests while this page is open.", "Continue     Enter / Esc", "Save and return to title     S", "End this life     D", ""]
		"Pack":
			lines = ["Things carried through this life:"]
			for item in inventory: lines.append("  · " + item)
			lines.append("Marks: %d" % gold)
			lines.append("Enter or Esc to close")
		"Atlas":
			lines = ["Only places reached by sight or travel are remembered.", "Forest: mosswood, oak stands, old footpaths.", "Fen: shallow water, reed beds, drowned markers.", "Vale: red earth and a trade road to the west.", "A stair glyph marks a passage you have found.", "Enter or Esc to close"]
		"Journal":
			lines = ["A LIFE'S NOTES", "Seed: %s" % seed_value, "World day: %d" % (1 + world_time / 180), "Known places: %d" % seen.size(), "", "Facts and rumors:"]
			for s in log_lines.slice(maxi(0, log_lines.size() - 7)): lines.append("· " + s)
			lines.append("Enter or Esc to close")
		"Help": lines = ["MOVEMENT: WASD / arrows. Diagonals: Q C Z X.", "A valid move, wait, or interaction advances time.", "Inspect, menus, and the atlas leave time still.", "E examines a nearby person, door, or landmark.", "A pale point glyph is a stair. Stand on it; press E.", "Keep an eye on marked enemy intent; retreat is useful.", "Reach Rowan in the hamlet for a lead below.", "F5 saves. Esc pauses. Death ends this life.", "Mouse click on a seen safe tile walks there.", "Enter or Esc to close"]
		"Bell": lines = ["THE BELL UNDER THE ROOTS", "The bronze bell holds the last words of a lost village.", "A. Give its memory to the fen families.", "B. Let Rowan keep it as a warning for the road.", "Both choices alter local people and the open path.", "Choose A or B. You may keep exploring afterward."]
		"Trade": lines = ["ROWAN'S FIELD TABLE", "One wayfarer's bread: 2 marks.", "A linen wrap: 3 marks.", "Press 1 or 2 to trade; Esc to leave."]
		"Death": lines = ["This life has ended. Its notes and discoveries will not cross over.", "The death mark is saved before the title returns.", "Enter to return to the title. Begin anew for another seed."]
	for i in lines.size():
		_put(cells, x + 2, y + 3 + i, lines[i], PALETTE.text)

func _draw_death(cells: Dictionary) -> void:
	_center(cells, grid_h / 3, "THE ROAD ENDS HERE", PALETTE.red)
	_center(cells, grid_h / 3 + 2, """ + ending + """, PALETTE.text)
	_center(cells, grid_h / 2, "No discoveries pass into another life.", PALETTE.muted)
	_center(cells, grid_h / 2 + 2, "Enter: return to title   ·   Esc: quit", PALETTE.gold)

func _wrap(cells: Dictionary, x: int, y: int, width: int, text: String, color: Color, max_lines: int = 4) -> void:
	var words := text.split(" ")
	var line := ""
	var row := 0
	for word in words:
		if line.length() + word.length() + 1 > width and not line.is_empty():
			_put(cells, x, y + row, line, color)
			row += 1
			line = ""
		if row >= max_lines: return
		line += (" " if not line.is_empty() else "") + word
	if not line.is_empty() and row < max_lines: _put(cells, x, y + row, line, color)

func _bar(current: int, total: int, width: int) -> String:
	var count := int(round(float(current) / maxf(total, 1) * width))
	return "[" + "■".repeat(count) + "·".repeat(width - count) + "]"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mode == "run" and overlay == "":
		_handle_map_click(event.position)

func _handle_key(event: InputEventKey) -> void:
	var key := event.keycode
	if mode == "title":
		if entering_seed:
			if key == KEY_BACKSPACE: seed_input = seed_input.left(-1)
			elif key == KEY_ENTER:
				var parsed := seed_input.to_int()
				_new_game(parsed if parsed != 0 else _stable_text_seed(seed_input))
				seed_input = ""; entering_seed = false
			elif key == KEY_ESCAPE: seed_input = ""; entering_seed = false
			elif event.unicode > 31: seed_input += char(event.unicode)
			queue_redraw(); return
		if key in [KEY_UP, KEY_W]: menu_index = posmod(menu_index - 1, 5)
		elif key in [KEY_DOWN, KEY_S]: menu_index = posmod(menu_index + 1, 5)
		elif key in [KEY_ENTER, KEY_SPACE]: _select_title()
		elif key == KEY_ESCAPE: get_tree().quit()
	elif mode == "dead":
		if overlay == "Death":
			if key == KEY_ENTER: overlay = ""; mode = "title"; menu_index = 0
			elif key == KEY_ESCAPE: get_tree().quit()
		elif key == KEY_ENTER: mode = "title"; menu_index = 0
	elif mode == "run":
		if overlay != "": _handle_overlay_key(key)
		else: _handle_run_key(event)
	queue_redraw()

func _select_title() -> void:
	match menu_index:
		0: _new_game()
		1:
			if FileAccess.file_exists(SAVE_PATH):
				_load_run()
			else: _add_log("No living journey waits to be continued.")
		2: seed_input = ""; entering_seed = true
		3: _new_game_settings()
		4: get_tree().quit()

func _new_game_settings() -> void:
	settings.high_contrast = not settings.high_contrast
	_save_settings()
	_add_log("Contrast setting: %s." % ("high" if settings.high_contrast else "soft"))

func _handle_overlay_key(key: int) -> void:
	if overlay == "Death":
		if key == KEY_ENTER: overlay = ""; mode = "title"; menu_index = 0
		return
	if overlay == "Paused":
		if key in [KEY_ESCAPE, KEY_ENTER]: overlay = ""
		elif key == KEY_S:
			_save_run(); overlay = ""; mode = "title"; menu_index = 1
		elif key == KEY_D: _die("You laid down your pack and chose to end this life.")
		elif key == KEY_F5: _save_run(); _add_log("Your journey is safely recorded.")
	elif overlay == "Bell" and key in [KEY_A, KEY_B]: _resolve_bell("fen" if key == KEY_A else "road")
	elif overlay == "Trade":
		if key == KEY_1 and gold >= 2:
			gold -= 2; inventory.append("Wayfarer's bread"); _advance_time(); _add_log("Rowan wraps bread in a square of linen."); overlay = ""
		elif key == KEY_2 and gold >= 3:
			gold -= 3; inventory.append("Linen wrap"); _advance_time(); _add_log("A clean wrap is folded into your pack."); overlay = ""
		elif key == KEY_ESCAPE: overlay = ""
	elif key in [KEY_ESCAPE, KEY_ENTER, KEY_I, KEY_M, KEY_J, KEY_QUESTION]: overlay = ""

func _handle_run_key(event: InputEventKey) -> void:
	var key := event.keycode
	if key == KEY_ESCAPE: overlay = "Paused"; return
	if key == KEY_I: overlay = "Pack"; return
	if key == KEY_M: overlay = "Atlas"; return
	if key == KEY_J: overlay = "Journal"; return
	if key == KEY_QUESTION or key == KEY_SLASH: overlay = "Help"; return
	if key == KEY_F5: _save_run(); _add_log("Your journey is safely recorded."); return
	if key == KEY_F6: camera_manual = false; _add_log("The view settles back on you."); return
	if key in [KEY_UP, KEY_W]: _move(Vector2i(0, -1))
	elif key in [KEY_DOWN, KEY_S]: _move(Vector2i(0, 1))
	elif key in [KEY_LEFT, KEY_A]: _move(Vector2i(-1, 0))
	elif key in [KEY_RIGHT, KEY_D]: _move(Vector2i(1, 0))
	elif key == KEY_Q: _move(Vector2i(-1, -1))
	elif key == KEY_E: _interact()
	elif key == KEY_Z: _move(Vector2i(-1, 1))
	elif key == KEY_X: _move(Vector2i(1, 1))
	elif key == KEY_C: _move(Vector2i(1, -1))
	elif key == KEY_SPACE or key == KEY_PERIOD: _advance_time(); _add_log("You wait. The wind moves through the leaves.")

func _handle_map_click(mouse: Vector2) -> void:
	var cell := Vector2i(int(mouse.x / cell_w) - map_screen_x, int(mouse.y / cell_h) - map_screen_y)
	if cell.x < 0 or cell.y < 0 or cell.x >= map_w or cell.y >= map_h: return
	var cam := _camera_origin()
	var destination := cam + cell
	var key := _key(destination.x, destination.y)
	if not seen.has(key) or _blocking_at(destination): return
	var path := _path_to(player_pos, destination, 160)
	for step in path:
		if not _interrupt_auto_travel(step): break
		_move(step - player_pos)
		if overlay != "" or hp <= 0: break

func _interrupt_auto_travel(step: Vector2i) -> bool:
	if not seen.has(_key(step.x, step.y)) or _blocking_at(step): return false
	for entity in entities:
		if entity.get("alive", true) and entity.hostile and player_pos.distance_to(entity.pos) <= 5.0:
			_add_log("A nearby threat interrupts the safe road."); return false
	if _entity_at(step) != -1: return false
	return true

func _move(delta: Vector2i) -> void:
	if delta.x != 0 and delta.y != 0:
		if _blocking_at(player_pos + Vector2i(delta.x, 0)) or _blocking_at(player_pos + Vector2i(0, delta.y)): return
	var dest := player_pos + delta
	if dest.x < 0 or dest.y < 0 or dest.x >= WORLD_W or dest.y >= WORLD_H: return
	var target := _entity_at(dest)
	if target >= 0 and entities[target].hostile:
		stamina = maxi(0, stamina - 1)
		var damage := 2 + int(seed_value % 3)
		entities[target].hp -= damage
		_add_log("You strike %s for %d." % [entities[target].name, damage])
		if entities[target].hp <= 0:
			entities[target].alive = false; gold += 2
			_add_log("The creature falls. Two trade marks remain.")
		_advance_time()
		return
	if _blocking_at(dest): return
	player_pos = dest
	camera_manual = false
	_advance_time()
	_compute_fov()
	var tile: Dictionary = world[player_pos.y][player_pos.x]
	if tile.get("trap", false) and not tile.get("disarmed", false):
		tile.disarmed = true; hp -= 2; _add_log("A hidden thorn catches your leg. (-2 life)")
	if tile.get("hazard", false): hp -= 1; _add_log("Ash heat stings your hands. (-1 life)")
	if hp <= 0: _die("The road took the last of your strength.")
	elif tile.get("g") == "·" and dungeon_floor >= 0: _add_log("A stair climbs toward the wind.")

func _advance_time() -> void:
	world_time += 1
	stamina = mini(8, stamina + 1)
	for i in entities.size():
		var enemy: Dictionary = entities[i]
		if not enemy.get("alive", true) or not enemy.hostile: continue
		var distance := player_pos.distance_to(enemy.pos)
		if distance <= 1.5:
			if enemy.get("intent", "") == "strike":
				hp -= int(enemy.get("damage", 2)); enemy.intent = "approach"
				_add_log("%s hits for %d. Watch the red tell." % [enemy.name, enemy.damage])
			else:
				enemy.intent = "strike"; _add_log("%s draws back to strike." % enemy.name)
		elif distance <= 7 and _line_of_sight(enemy.pos, player_pos):
			var step := _step_toward(enemy.pos, player_pos)
			var next_pos: Vector2i = enemy.pos + step
			var clear_corner := step.x == 0 or step.y == 0 or (not _blocking_at(enemy.pos + Vector2i(step.x, 0)) and not _blocking_at(enemy.pos + Vector2i(0, step.y)))
			if clear_corner and not _blocking_at(next_pos): enemy.pos = next_pos
		if hp <= 0: _die("A creature found you among the stones."); return
	_compute_fov()

func _interact() -> void:
	if dungeon_floor > 0 and _tile_at(player_pos).get("kind") == "stairs":
		if player_pos == Vector2i(4, 4) and dungeon_floor == 1:
			player_pos = dungeon_return; dungeon_floor = -1; world = surface_world; entities = surface_entities; surface_world = []; surface_entities = []
			if ending == "fen": _add_bridge()
			_compute_fov(); _add_log("Daylight returns. The root stair remains behind you.")
		else:
			dungeon_floor = maxi(1, dungeon_floor - 1); _build_dungeon(dungeon_floor); player_pos = Vector2i(4, 4); _compute_fov(); _add_log("You climb toward a quieter layer beneath the roots.")
		_advance_time(); return
	if dungeon_floor < 0 and _tile_at(player_pos).get("kind") == "stair":
		dungeon_return = player_pos; surface_world = world.duplicate(true); surface_entities = entities.duplicate(true); dungeon_floor = 1; _build_dungeon(1); player_pos = Vector2i(5, 4); _compute_fov(); _add_log("A stair slips below the roots into a buried passage."); _advance_time(); return
	if dungeon_floor > 0 and _tile_at(player_pos).get("kind") == "stairs_down":
		dungeon_floor += 1; _build_dungeon(dungeon_floor); player_pos = Vector2i(4, 4); _compute_fov(); _add_log("A second stair descends into the salt archive."); _advance_time(); return
	var nearby := _nearest_entity(2.0)
	if nearby >= 0:
		var e: Dictionary = entities[nearby]
		if e.hostile: _add_log("%s: %s" % [e.name, "It is watching your hands." if e.get("intent", "") != "strike" else "It is poised to strike next turn."])
		elif e.get("kind") == "rowan":
			overlay = "Trade" if quest_step >= 2 else "Help"
			_add_log("Rowan: The old bell is below the standing stones. Its memory belongs to no one.")
			if quest_step == 0: quest_step = 1
		elif e.get("kind") == "caretaker":
			_add_log("A keeper traces three names in the dust: no king, only neighbors.")
		else: _add_log(e.get("talk", e.name + " has no words for you."))
		_advance_time(); return
	if _nearby_tile("bell", 1):
		if quest_step < 2: _add_log("The bell is sealed. Read the standing stone first.")
		else: overlay = "Bell"
		_advance_time(); return
	if _nearby_tile("statue", 1) and quest_step == 1:
		quest_step = 2
		_add_log("The standing stone names three villages joined by one shared memory.")
		_advance_time(); return
	if _nearby_tile("door", 1):
		for y in range(maxi(0, player_pos.y - 1), mini(WORLD_H, player_pos.y + 2)):
			for x in range(maxi(0, player_pos.x - 1), mini(WORLD_W, player_pos.x + 2)):
				var door: Dictionary = _tile_at(Vector2i(x, y))
				if door.get("kind") == "door":
					door.g = "."; door.fg = PALETTE.wood; door.block = false; door.kind = "opened_door"
					_add_log("The latch gives. The doorway opens."); _advance_time(); return
	var tile := _tile_at(player_pos)
	if tile.get("kind") == "bell":
		if quest_step < 2: _add_log("A stone bears a split bell mark. Rowan might know its history.")
		else: overlay = "Bell"
		_advance_time()
	elif tile.get("kind") == "cache":
		if not tile.get("opened", false):
			tile.opened = true; inventory.append("Salt-glass charm"); gold += 4
			_add_log("Inside: a salt-glass charm and four trade marks.")
		else: _add_log("The old niche is empty.")
		_advance_time()
	elif tile.get("kind") == "door":
		tile.g = "."; tile.fg = PALETTE.wood; tile.block = false; _add_log("The latch gives. The doorway opens."); _advance_time()
	else: _add_log("There is nothing close enough to answer.")

func _resolve_bell(choice: String) -> void:
	quest_step = 3; ending = choice
	if choice == "fen":
		_add_log("The bell's names travel to the fen. A footbridge opens at the village edge.")
		for e in entities:
			if e.get("kind") == "fenfolk": e.talk = "The old names are ours again. The bridge is yours to cross."
		_add_bridge()
	else:
		_add_log("Rowan keeps the bell's warning. The old mine path is cleared for travel.")
		gold += 5
		for e in entities:
			if e.get("kind") == "rowan": e.talk = "I will keep the bell quiet. Take these marks for the road ahead."
	_add_log("The first lead is answered. Your open life continues.")
	overlay = ""
	_advance_time()

func _new_game(forced_seed: int = 0) -> void:
	seed_value = forced_seed if forced_seed != 0 else randi_range(1, 2147483000)
	world_time = 0; player_pos = Vector2i(12, 12); hp = 12; stamina = 8; gold = 3
	inventory = ["Wayfarer's bread", "Bronze knife"]; quest_step = 0; ending = ""; dungeon_floor = -1
	seen.clear(); entities.clear(); log_lines.clear(); overlay = ""; mode = "run"; surface_world = []; surface_entities = []
	_build_surface(); _compute_fov()
	_add_log("Your feet find the old road beside a quiet hamlet.")
	_add_log("Mosswood lies east. Fen paths turn south. The hill shrine waits below.")
	queue_redraw()

func _build_surface() -> void:
	world.clear()
	var biome_centers := [Vector2i(24, 21), Vector2i(31, 56), Vector2i(72, 32), Vector2i(78, 70), Vector2i(54, 17), Vector2i(101, 48)]
	for y in WORLD_H:
		var row: Array = []
		for x in WORLD_W:
			var base := {"kind":"ground", "g":"·", "fg":PALETTE.grass, "bg":Color("28352d"), "block":false, "biome":0}
			var n: int = _stable_noise(x, y)
			var nearest: float = 99999
			for i in biome_centers.size():
				var dist: float = Vector2(x, y).distance_squared_to(Vector2(biome_centers[i]))
				if dist < nearest:
					nearest = dist
					base.biome = i
			var biome: int = int(base.biome)
			match biome:
				0: base.fg = PALETTE.moss; base.bg = Color("263c32"); base.g = "," if n % 3 == 0 else "·"
				1: base.fg = Color("84926a"); base.bg = Color("344338"); base.g = "'" if n % 4 == 0 else ","
				2: base.fg = PALETTE.earth; base.bg = Color("42322d"); base.g = "." if n % 3 else ":"
				3: base.fg = PALETTE.ice; base.bg = Color("263642"); base.g = "˙" if n % 3 else "·"
				4: base.fg = Color("a18c61"); base.bg = Color("413c2c"); base.g = "'" if n % 4 else "·"
				5: base.fg = Color("b17a5b"); base.bg = Color("3b3030"); base.g = "·" if n % 3 else "∗"
			if biome == 1 and n % 11 == 0: base.g = "~"; base.kind = "water"; base.fg = PALETTE.water; base.block = true
			if biome == 1 and n % 19 == 0: base.g = "♣"; base.kind = "reed"; base.fg = PALETTE.leaf; base.block = true
			if biome == 0 and n % 16 == 0: base.g = "Y"; base.kind = "tree"; base.fg = PALETTE.wood; base.block = true
			if biome == 0 and n % 13 == 0: base.g = "♧"; base.kind = "tree"; base.fg = PALETTE.leaf; base.block = true
			if biome == 3 and n % 8 == 0: base.g = "♧"; base.kind = "pine"; base.fg = PALETTE.dark; base.block = true
			if n % 137 == 0 and nearest > 100: base.g = "◇"; base.kind = "ore"; base.fg = PALETTE.crystal
			row.append(base)
		world.append(row)
	_build_hamlet()
	_build_road(Vector2i(12, 12), Vector2i(30, 21))
	_build_road(Vector2i(12, 12), Vector2i(31, 56))
	_build_road(Vector2i(12, 12), Vector2i(72, 32))
	_set_tile(Vector2i(30, 20), "⌄", PALETTE.gold, "stair", false)
	_set_tile(Vector2i(26, 22), "♙", PALETTE.sand, "statue", false)
	_set_tile(Vector2i(34, 20), "▣", PALETTE.sand, "cache", false)
	_set_tile(Vector2i(27, 21), "⌂", PALETTE.wood, "ruin", true)
	_add_entity("Rowan", "R", PALETTE.gold, Vector2i(14, 12), false, "rowan", "The road is older than our oldest argument.")
	_add_entity("Fen traveler", "♟", PALETTE.blue, Vector2i(17, 15), false, "fenfolk", "I was told our village names were rung into a bell below the hill.")
	_add_entity("Burrow hound", "v", PALETTE.red, Vector2i(39, 21), true, "hound", "", 6, 2)
	_add_entity("Stone moth", "χ", PALETTE.violet, Vector2i(53, 24), true, "moth", "", 5, 1)
	_add_entity("Old keeper", "♙", PALETTE.sand, Vector2i(29, 21), false, "caretaker", "The roots hold a sound that stone should have forgotten.")
	_add_entity("Road peddler", "P", PALETTE.gold, Vector2i(13, 14), false, "peddler", "Rowan trades simple things. The fen folk trade directions.")
	_add_entity("Fen family", "F", PALETTE.blue, Vector2i(31, 55), false, "fenfolk", "The marsh has swallowed the west bridge twice.")
	_add_entity("Ridge surveyor", "S", PALETTE.ice, Vector2i(72, 32), false, "surveyor", "Copper Downs has old mine marks cut into the northern stones.")
	_add_entity("Ash pilgrim", "A", PALETTE.violet, Vector2i(78, 70), false, "pilgrim", "A cold stair in the heath leads to a library without a roof.")

func _build_hamlet() -> void:
	for y in range(8, 17):
		for x in range(8, 18):
			if x in [9, 10, 11, 15, 16] and y in [9, 10, 14, 15]: _set_tile(Vector2i(x, y), "╬" if y == 9 else "▦", PALETTE.wood, "house", true)
	for x in range(10, 15): _set_tile(Vector2i(x, 12), "·", PALETTE.sand, "road", false)
	_set_tile(Vector2i(11, 9), "▤", PALETTE.gold, "door", true)
	_set_tile(Vector2i(15, 14), "▤", PALETTE.gold, "door", true)
	_set_tile(Vector2i(12, 10), "♧", PALETTE.leaf, "tree", true)
	_set_tile(Vector2i(10, 15), "♣", PALETTE.leaf, "tree", true)
	_set_tile(Vector2i(13, 9), "♧", PALETTE.leaf, "tree", true)
	_set_tile(Vector2i(8, 12), "╫", PALETTE.stone, "well", true)

func _build_road(a: Vector2i, b: Vector2i) -> void:
	var p := a
	while p.x != b.x:
		p.x += signi(b.x - p.x)
		if p.x >= 0 and p.x < WORLD_W and p.y >= 0 and p.y < WORLD_H: _set_tile(p, "·", PALETTE.sand, "road", false)
	while p.y != b.y:
		p.y += signi(b.y - p.y)
		if p.x >= 0 and p.x < WORLD_W and p.y >= 0 and p.y < WORLD_H: _set_tile(p, "·", PALETTE.sand, "road", false)

func _build_dungeon(floor_index: int) -> void:
	world.clear(); entities.clear()
	for y in WORLD_H:
		var row: Array = []
		for x in WORLD_W:
			var wall := {"kind":"wall", "g":"▓", "fg":PALETTE.stone, "bg":Color("24232b"), "block":true}
			var room := (x in range(3, 22) and y in range(3, 19)) or (x in range(27, 45) and y in range(7, 24)) or (x in range(48, 69) and y in range(3, 19))
			var corridor := y in range(10, 13) and x in range(20, 51)
			if room or corridor:
				wall = {"kind":"floor", "g":"·" if (x + y) % 4 else "⠄", "fg":PALETTE.sand, "bg":Color("3a3437"), "block":false}
				if floor_index == 0:
					wall.fg = PALETTE.sand; wall.bg = Color("40313d")
				else: wall.fg = PALETTE.crystal; wall.bg = Color("26363e")
			if (x == 20 and y in range(9, 14)) or (x == 44 and y in range(9, 14)): wall = {"kind":"door", "g":"▥", "fg":PALETTE.wood, "bg":Color("3a3437"), "block":true}
			if room and _stable_noise(x + floor_index * 3, y) % 31 == 0: wall.g = "✦"; wall.fg = PALETTE.violet; wall.kind = "crystal"
			row.append(wall)
		world.append(row)
	_set_tile(Vector2i(4, 4), "⌃", PALETTE.gold, "stairs", false)
	_set_tile(Vector2i(63, 10), "⌄", PALETTE.gold, "stairs_down", false)
	_set_tile(Vector2i(61, 13), "⌑", PALETTE.gold, "bell", false)
	_set_tile(Vector2i(58, 15), "▣", PALETTE.sand, "cache", false)
	_set_tile(Vector2i(12, 14), "⌂", PALETTE.wood, "alcove", true)
	if floor_index == 0:
		_add_entity("Mossbound sentinel", "†", PALETTE.red, Vector2i(32, 11), true, "sentinel", "", 8, 2)
		_add_entity("Buried keeper", "♙", PALETTE.gold, Vector2i(54, 8), false, "caretaker", "Three names. Three ways to remember.")
	else:
		_add_entity("Salt warden", "Ж", PALETTE.red, Vector2i(39, 11), true, "warden", "", 11, 3)
		_add_entity("Quiet archivist", "A", PALETTE.blue, Vector2i(56, 8), false, "archivist", "The bell can give back the names, or keep the warning.")

func _build_surface_existing() -> void:
	_build_surface()

func _add_bridge() -> void:
	for x in range(28, 35): _set_tile(Vector2i(x, 55), "═", PALETTE.wood, "bridge", false)

func _add_entity(name: String, glyph: String, color: Color, pos: Vector2i, hostile: bool, kind: String, talk: String, health: int = 1, damage: int = 1) -> void:
	entities.append({"name":name, "g":glyph, "color":color, "pos":pos, "hostile":hostile, "kind":kind, "talk":talk, "alive":true, "hp":health, "damage":damage, "intent":"approach"})

func _set_tile(pos: Vector2i, glyph: String, color: Color, kind: String, blocked: bool) -> void:
	if pos.x < 0 or pos.y < 0 or pos.x >= WORLD_W or pos.y >= WORLD_H: return
	world[pos.y][pos.x] = {"kind":kind, "g":glyph, "fg":color, "bg":Color("28352d") if dungeon_floor < 0 else Color("3a3437"), "block":blocked}

func _tile_at(pos: Vector2i) -> Dictionary:
	if pos.x < 0 or pos.y < 0 or pos.x >= WORLD_W or pos.y >= WORLD_H: return {"block":true, "g":"▓"}
	return world[pos.y][pos.x]

func _blocking_at(pos: Vector2i) -> bool:
	if _tile_at(pos).get("block", true): return true
	for e in entities:
		if e.get("alive", true) and e.pos == pos: return true
	return false

func _entity_at(pos: Vector2i) -> int:
	for i in entities.size():
		if entities[i].get("alive", true) and entities[i].pos == pos: return i
	return -1

func _nearest_entity(radius: float) -> int:
	var found := -1; var best := radius + 1.0
	for i in entities.size():
		var distance := player_pos.distance_to(entities[i].pos)
		if entities[i].get("alive", true) and distance <= radius and distance < best: found = i; best = distance
	return found

func _nearby_tile(kind: String, radius: int) -> bool:
	for y in range(maxi(0, player_pos.y - radius), mini(WORLD_H, player_pos.y + radius + 1)):
		for x in range(maxi(0, player_pos.x - radius), mini(WORLD_W, player_pos.x + radius + 1)):
			if _tile_at(Vector2i(x, y)).get("kind") == kind: return true
	return false

func _compute_fov() -> void:
	fov_visible.clear()
	var radius := 10
	fov_visible[_key(player_pos.x, player_pos.y)] = true
	for octant in OCTANTS: _cast_light(1, 1.0, 0.0, octant[0], octant[1], octant[2], octant[3], radius)
	for key in fov_visible:
		var bits: PackedStringArray = key.split(",")
		var p := Vector2i(bits[0].to_int(), bits[1].to_int())
		if p.x >= 0 and p.y >= 0 and p.x < WORLD_W and p.y < WORLD_H:
			var t := _tile_at(p); seen[key] = [t.g, t.fg]

func _cast_light(row: int, start_slope: float, end_slope: float, xx: int, xy: int, yx: int, yy: int, radius: int) -> void:
	if start_slope < end_slope: return
	var next_start := start_slope
	var blocked := false
	for distance in range(row, radius + 1):
		var dy := -distance
		for dx in range(-distance, 1):
			var left_slope := (dx - 0.5) / (dy + 0.5)
			var right_slope := (dx + 0.5) / (dy - 0.5)
			if start_slope < right_slope: continue
			if end_slope > left_slope: break
			var map_x := player_pos.x + dx * xx + dy * xy
			var map_y := player_pos.y + dx * yx + dy * yy
			if dx * dx + dy * dy <= radius * radius and map_x >= 0 and map_y >= 0 and map_x < WORLD_W and map_y < WORLD_H:
				fov_visible[_key(map_x, map_y)] = true
			var opaque := _opaque_at(Vector2i(map_x, map_y))
			if blocked:
				if opaque: next_start = right_slope; continue
				else: blocked = false; start_slope = next_start
			elif opaque and distance < radius:
				blocked = true
				_cast_light(distance + 1, start_slope, left_slope, xx, xy, yx, yy, radius)
				next_start = right_slope
		if blocked: break

func _opaque_at(pos: Vector2i) -> bool:
	if pos.x < 0 or pos.y < 0 or pos.x >= WORLD_W or pos.y >= WORLD_H: return true
	return _tile_at(pos).get("block", true)

func _line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var points := _bresenham(a, b)
	for i in range(1, points.size() - 1):
		if _opaque_at(points[i]): return false
	return true

func _bresenham(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var points: Array[Vector2i] = []
	var dx: int = abs(b.x - a.x); var sx: int = 1 if a.x < b.x else -1
	var dy: int = -abs(b.y - a.y); var sy: int = 1 if a.y < b.y else -1
	var err: int = dx + dy; var p: Vector2i = a
	while true:
		points.append(p)
		if p == b: break
		var e2: int = 2 * err
		if e2 >= dy: err += dy; p.x += sx
		if e2 <= dx: err += dx; p.y += sy
	return points

func _path_to(from: Vector2i, target: Vector2i, max_steps: int) -> Array[Vector2i]:
	var frontier: Array[Vector2i] = [from]
	var came := {_key(from.x, from.y): Vector2i(-999, -999)}
	var dirs := [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1), Vector2i(1,1), Vector2i(-1,1), Vector2i(1,-1), Vector2i(-1,-1)]
	while not frontier.is_empty() and came.size() < max_steps * 4:
		var current: Vector2i = frontier.pop_front()
		if current == target: break
		for d in dirs:
			var next: Vector2i = current + d
			if next.x < 0 or next.y < 0 or next.x >= WORLD_W or next.y >= WORLD_H or _blocking_at(next): continue
			if d.x != 0 and d.y != 0 and (_blocking_at(current + Vector2i(d.x, 0)) or _blocking_at(current + Vector2i(0, d.y))): continue
			var key := _key(next.x, next.y)
			if not seen.has(key) or came.has(key): continue
			came[key] = current; frontier.append(next)
	var path: Array[Vector2i] = []
	var cursor := target
	if not came.has(_key(target.x, target.y)): return path
	while cursor != from and path.size() < max_steps:
		path.push_front(cursor); cursor = came[_key(cursor.x, cursor.y)]
	return path

func _step_toward(from: Vector2i, target: Vector2i) -> Vector2i:
	var d := target - from
	return Vector2i(signi(d.x), signi(d.y))

func _key(x: int, y: int) -> String: return "%d,%d" % [x, y]

func _stable_noise(x: int, y: int) -> int:
	var n: int = (x * 374761393 + y * 668265263 + seed_value * 69069 + GENERATOR_VERSION * 362437) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return n ^ (n >> 16)

func _stable_text_seed(text: String) -> int:
	var result: int = 5381
	for i in text.length(): result = ((result << 5) + result) ^ text.unicode_at(i)
	return maxi(1, result & 0x7fffffff)

func _biome_at(pos: Vector2i) -> String:
	if dungeon_floor >= 0: return "Underroot %d" % (dungeon_floor + 1)
	var nearest := 99999; var which := 0
	var centers := [Vector2i(24,21), Vector2i(31,56), Vector2i(72,32), Vector2i(78,70), Vector2i(54,17), Vector2i(101,48)]
	for i in centers.size():
		var d := pos.distance_squared_to(centers[i])
		if d < nearest: nearest = d; which = i
	return BIOMES[which]

func _nearby_descriptions() -> Array[String]:
	var result: Array[String] = []
	for e in entities:
		if e.get("alive", true) and fov_visible.has(_key(e.pos.x, e.pos.y)) and player_pos.distance_to(e.pos) <= 10:
			result.append(("! " if e.hostile else "· ") + e.name)
	for y in range(maxi(0, player_pos.y - 7), mini(WORLD_H, player_pos.y + 8)):
		for x in range(maxi(0, player_pos.x - 7), mini(WORLD_W, player_pos.x + 8)):
			var t: Dictionary = _tile_at(Vector2i(x, y))
			if fov_visible.has(_key(x, y)) and t.kind in ["stair", "bell", "cache"]:
				result.append("⌄ Old hill stair" if t.kind == "stair" else "▣ Sealed niche" if t.kind == "cache" else "◇ Bell shrine")
	return result

func _add_log(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > 32: log_lines.pop_front()
	queue_redraw()

func _die(reason: String) -> void:
	ending = reason
	mode = "dead"
	_save_tombstone()
	overlay = ""
	queue_redraw()

func _save_run() -> void:
	if mode != "run": return
	var data := {"version":1, "generator":GENERATOR_VERSION, "seed":seed_value, "time":world_time, "player_pos":player_pos, "hp":hp, "stamina":stamina, "gold":gold, "inventory":inventory, "quest":quest_step, "ending":ending, "floor":dungeon_floor, "return":dungeon_return, "world":world, "entities":entities, "seen":seen, "log":log_lines, "surface_world":surface_world, "surface_entities":surface_entities}
	_write_json(SAVE_PATH, data)

func _load_run() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var parsed: Variant = _read_record(SAVE_PATH)
	if typeof(parsed) != TYPE_DICTIONARY or parsed.get("version") != 1 or parsed.get("dead", false): _add_log("The old record is unreadable or marked ended."); return
	seed_value = int(parsed.seed); world_time = int(parsed.time); player_pos = parsed.player_pos
	hp = int(parsed.hp); stamina = int(parsed.stamina); gold = int(parsed.gold); inventory.clear()
	for item in parsed.inventory: inventory.append(str(item))
	quest_step = int(parsed.quest); ending = str(parsed.ending); dungeon_floor = int(parsed.floor)
	dungeon_return = parsed.return; world = parsed.world; entities.clear()
	for entity in parsed.entities: entities.append(entity)
	surface_world = parsed.get("surface_world", []); surface_entities.clear()
	for entity in parsed.get("surface_entities", []): surface_entities.append(entity)
	seen = parsed.seen; log_lines.clear()
	for line in parsed.log: log_lines.append(str(line))
	mode = "run"; overlay = ""; _compute_fov(); _add_log("You return to your living journey.")
	queue_redraw()

func _save_tombstone() -> void:
	_write_json(SAVE_PATH, {"version":1, "dead":true, "seed":seed_value, "cause":ending, "ended_at_action":world_time})

func _write_json(path: String, data: Dictionary) -> void:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: _add_log("Could not open a save file."); return
	var payload := var_to_bytes(data)
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256); digest.update(payload)
	file.store_var({"sha256":digest.finish().hex_encode(), "payload":payload}, true)
	file.flush(); file.close()
	var absolute := ProjectSettings.globalize_path(path)
	var absolute_temp := ProjectSettings.globalize_path(temp)
	var absolute_backup := absolute + ".bak"
	if FileAccess.file_exists(absolute_backup): DirAccess.remove_absolute(absolute_backup)
	if FileAccess.file_exists(absolute):
		var backup_result := DirAccess.rename_absolute(absolute, absolute_backup)
		if backup_result != OK: _add_log("Save backup failed with code %d." % backup_result); return
	var result := DirAccess.rename_absolute(absolute_temp, absolute)
	if result != OK:
		_add_log("Save failed with code %d." % result)
		if FileAccess.file_exists(absolute_backup): DirAccess.rename_absolute(absolute_backup, absolute)
	elif FileAccess.file_exists(absolute_backup): DirAccess.remove_absolute(absolute_backup)

func _read_record(path: String) -> Variant:
	var absolute := ProjectSettings.globalize_path(path)
	for candidate in [absolute, absolute + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null: continue
		var record: Variant = file.get_var(true); file.close()
		if typeof(record) != TYPE_DICTIONARY or not record.has("payload") or not record.has("sha256"): continue
		var payload: PackedByteArray = record.payload
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256); digest.update(payload)
		if digest.finish().hex_encode() != record.sha256: continue
		if candidate.ends_with(".bak"):
			if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)
			DirAccess.rename_absolute(candidate, absolute)
		return bytes_to_var(payload)
	return null

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		settings.high_contrast = cfg.get_value("display", "high_contrast", false)
		settings.reduced_motion = cfg.get_value("display", "reduced_motion", false)

func _save_settings() -> void:
	var cfg := ConfigFile.new(); cfg.set_value("display", "high_contrast", settings.high_contrast); cfg.set_value("display", "reduced_motion", settings.reduced_motion); cfg.save(SETTINGS_PATH)
