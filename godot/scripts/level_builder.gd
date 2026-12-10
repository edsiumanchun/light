class_name LevelBuilder
extends Node2D

const PLAYER_SCENE := preload("res://godot/scenes/player.tscn")
const DESERT_TRAVELLER_MODEL := preload("res://godot/scripts/desert_traveller_model.gd")
const CHARACTER_VISUAL_SCENE := preload("res://godot/scenes/character_visual.tscn")
const ENEMY_SCRIPT := preload("res://godot/scripts/enemy.gd")
const GATE_SCRIPT := preload("res://godot/scripts/gate.gd")
const PICKUP_SCRIPT := preload("res://godot/scripts/pickup.gd")
const EXIT_SCRIPT := preload("res://godot/scripts/level_exit.gd")
const STORY_SCRIPT := preload("res://godot/scripts/story_interaction.gd")
const STORY_EVENT_SCRIPT := preload("res://godot/scripts/story_event.gd")
const DOOR_SCRIPT := preload("res://godot/scripts/door.gd")
const DOOR_SWITCH_SCRIPT := preload("res://godot/scripts/door_switch.gd")

const FALLBACK_GRID_ROWS := 5
const FALLBACK_VIEW_SIZE := Vector2(1200, 675)
const GRID_ASSET_SCALE := 0.45
const TIMBER_DEPTH := Vector2(11, -16)
const STONE_DEPTH := Vector2(11, -13)
const METAL_GATE_COLORS := {
	"GateCopper": Color("#d87b58"),
	"GateSilver": Color("#d9e6f1"),
	"GateGold": Color("#ffdb72"),
}

var config := {}
var paths := {}
var enemy_definitions := {}
var player: CastlePlayer
var view_size := FALLBACK_VIEW_SIZE
var cell_size := Vector2(135, 135)
var world_size := FALLBACK_VIEW_SIZE
var group_width := FALLBACK_VIEW_SIZE.x
var content_height := FALLBACK_VIEW_SIZE.y
var content_origin_x := 0.0
var content_origin_y := 0.0
var group_count := 1
var grid_columns := 1
var grid_rows := FALLBACK_GRID_ROWS
var platform_half_thickness := 0.0
var camera_visible_rows := 5.0
var camera_follow_player_x := false
var camera_follow_player_y := false
var camera_horizontal_dead_zone := 55.0
var camera_vertical_dead_zone := 55.0
var background_mode := "auto"
var repeat_wall_texture := ""
var repeat_wall_tile_width := 0.0
var repeat_wall_tint := Color.WHITE
var stone_plate_texture := ""
var quiet_plaster := false
var timber_finish := false
var hide_plates := false
var invisible_plates: Array = []
var asset_scales := {}
var background_lanterns: Array = []
var decoration_ground_offsets: Dictionary = {}
var interaction_texture_bounds: Dictionary = {}
var door_decoration := "Door"
var door_lintel: Array = []
var gate_decoration := ""
var horizontal_gate_decoration := ""
var switch_gate_decoration := ""
var switch_sprite := "TriggerLight"
var switch_handle_sprite := ""
var switch_handle_pivot := Vector2(0.5, 0.0)
var switch_handle_length := 30.0
var vertical_gate_min_width := 0.0
var door_destinations: Dictionary = {}
var plate_destinations: Dictionary = {}
var gate_switches: Dictionary = {}
var reset_switches: Dictionary = {}
var camera_zoom_override := 0.0
var jump_reference_height := 170.0
var background_focus_y := 0.5
var background_crop_top := 0.0
var background_repeat_region: Array = []
var roof_exterior: Dictionary = {}
var background_lighting: Dictionary = {}
var door_inset := 0.0
var fallback_player_position := Vector2.ZERO
var has_fallback_player_position := false
var door_player_position := Vector2.ZERO
var has_door_player_position := false
var teacher_exit_floor := -1
var teacher_leaves_after_story := 0
var teacher: StoryInteraction
var teacher_exit_door: CastleDoor
var father: StoryInteraction
var grandpa_entrance: Dictionary = {}
var story_bed_position := Vector2.ZERO
var sleep_event := 0
var init_story := 0
var disable_npc_interaction := false
var event_requirements: Dictionary = {}
var event_unlock_requirements: Dictionary = {}
var event_lock_requirements: Dictionary = {}
var event_progress_requirements: Dictionary = {}
var once_events: Array = []
var repeat_events: Array = []
var rescue_rock: Node2D
var desert_demon_scene := false
var desert_demon: StoryInteraction
var desert_nurse: StoryInteraction
var desert_traveller: StoryInteraction
var rescue_rock_offset := Vector2.ZERO
const RESCUE_ROCK_ID := "rescue_rock"
var object_id_prefix := ""
var event_cells: Array[Dictionary] = []
var switches_by_position: Dictionary = {}
var event_interactions: Array[StoryInteraction] = []
var completed_events: Dictionary = {}

var daylight_base := ""
var daylight_default := ""
var daylight_palette := ""
var daylight_facade := ""
var daylight_material := ShaderMaterial.new()
var daylight_background_base := ""
var daylight_background_material := ShaderMaterial.new()
var daylight_window_base := ""
var daylight_window_material := ShaderMaterial.new()
var daylight_room := false
var daylight_room_material := ShaderMaterial.new()

func _ready() -> void:
	daylight_material.shader = preload("res://godot/shaders/day_night_preview.gdshader")
	daylight_background_material.shader = daylight_material.shader
	daylight_window_material.shader = daylight_material.shader
	daylight_room_material.shader = daylight_material.shader
	GameState.day_night_preview_changed.connect(update_daylight_preview)

func update_daylight_preview() -> void:
	var lighting := GameState.lighting_preview
	if lighting == GameState.LightingPreview.ORIGINAL:
		match daylight_default:
			"day": lighting = GameState.LightingPreview.DAY
			"night": lighting = GameState.LightingPreview.NIGHT
	daylight_material.set_shader_parameter("grade", daylight_grade(lighting, daylight_base))
	var background_grade := daylight_grade(lighting, daylight_background_base)
	daylight_background_material.set_shader_parameter("grade", 5 if background_grade == 4 else background_grade)
	daylight_window_material.set_shader_parameter("grade", daylight_grade(lighting, daylight_window_base))
	daylight_room_material.set_shader_parameter("grade", 6 if lighting == GameState.LightingPreview.DAY else 0)

func daylight_grade(lighting: int, source_base: String) -> int:
	var grade := 0
	if lighting == GameState.LightingPreview.DAY and source_base == "night":
		grade = 1
	elif lighting == GameState.LightingPreview.NIGHT and source_base == "day":
		grade = 2
	if daylight_palette == "desert_morning" and lighting != GameState.LightingPreview.NIGHT:
		grade = 3 if source_base == "night" else 4
	return grade

func preview_daylight_on(sprite: Sprite2D) -> void:
	if not daylight_base.is_empty() and sprite.material == null:
		sprite.material = daylight_material

func preview_scenery_daylight_on(sprite: Sprite2D) -> void:
	if daylight_background_base.is_empty():
		preview_daylight_on(sprite)
	else:
		sprite.material = daylight_background_material

func build(stage: int, floor: int) -> CastlePlayer:
	clear_level()
	config = DataLoader.stage_config(stage, floor)
	paths = config.get("paths", {})
	index_enemy_data(DataLoader.enemy_data(stage))
	var floor_definition := DataLoader.floor_data(stage, floor)
	var layout: Dictionary = floor_definition.get("layout", {})
	desert_demon_scene = bool(layout.get("desertDemonScene", false))
	MusicManager.set_ambience(str(layout.get("ambience", "")), float(layout.get("ambienceDb", -10.0)))
	MusicManager.set_scene_music_suppressed(bool(layout.get("suppressMusic", false)))
	daylight_base = str(layout.get("dayNightBase", ""))
	daylight_background_base = str(layout.get("dayNightBackgroundBase", ""))
	daylight_window_base = str(layout.get("dayNightWindowBase", ""))
	daylight_room = bool(layout.get("dayNightRoom", false))
	daylight_default = str(layout.get("dayNightDefault", ""))
	daylight_palette = str(layout.get("dayNightPalette", ""))
	daylight_facade = str(layout.get("dayNightFacade", ""))
	update_daylight_preview()
	configure_grid(
		floor_definition,
		layout,
		floor_definition.get("camera", {})
	)
	build_roof_exterior(roof_exterior)
	for group_index in range(3):
		var assets: Array = floor_definition.get("assets%d" % group_index, [])
		if assets.is_empty():
			continue
		build_group_background(assets, group_index)
		for asset in assets:
			if asset.get("requiresInitialStory", false) and init_story <= 0:
				continue
			build_asset(asset, group_index)
	if teacher != null and teacher_exit_door != null:
		teacher.setup_exit(teacher_exit_door.position)
		if bool(layout.get("teacherStartsAtExit", false)):
			teacher.position = teacher_exit_door.position
			teacher.hide()
			teacher.collision_layer = 0
			teacher.input_pickable = false
		StoryManager.story_cue.connect(play_room_story_cue)
	spawn_player_at_entrance()
	grandpa_entrance = layout.get("grandpaEntrance", {})
	var rescue: Dictionary = layout.get("rockRescue", {})
	if not rescue.is_empty():
		build_rock_rescue(rescue)
	if not rescue.is_empty() or not grandpa_entrance.is_empty() or desert_demon_scene:
		if not StoryManager.story_cue.is_connected(play_room_story_cue):
			StoryManager.story_cue.connect(play_room_story_cue)
	if not event_cells.is_empty():
		StoryManager.completed.connect(on_event_story_completed)
		StoryManager.event_unlocked.connect(on_event_unlocked)
		GameState.location_progress_changed.connect(on_location_progress_changed)
		for actor in get_children():
			if actor is StoryInteraction and event_cells.any(func(cell): return actor.position.is_equal_approx(cell.position)):
				actor.interaction_enabled = false
				actor.input_pickable = false
				actor.remove_from_group("interactable")
		refresh_event_interactions()
	return player

func configure_grid(floor_definition: Dictionary, layout: Dictionary, camera_config: Dictionary) -> void:
	var viewport_size := get_viewport_rect().size if is_inside_tree() else view_size
	view_size = viewport_size if viewport_size.x > 0.0 and viewport_size.y > 0.0 else FALLBACK_VIEW_SIZE
	var detected_size := detect_grid_size(floor_definition)
	# The grids are authoritative. Layout values remain useful as fallbacks for
	# old or empty floors, but must not add blank background outside the plates.
	grid_columns = detected_size.x if detected_size.x > 0 else maxi(int(layout.get("columns", 1)), 1)
	grid_rows = detected_size.y if detected_size.y > 0 else maxi(int(layout.get("rows", FALLBACK_GRID_ROWS)), 1)
	var row_height := float(layout.get("cellHeight", view_size.y / grid_rows))
	var column_width := row_height
	platform_half_thickness = 0.0
	var horizontal_names: Array = paths.get("plateH", [])
	if not horizontal_names.is_empty():
		var reference_texture := DataLoader.texture("PlateH", str(horizontal_names[0]))
		if reference_texture != null:
			column_width = reference_texture.get_width() * GRID_ASSET_SCALE
			platform_half_thickness = reference_texture.get_height() * GRID_ASSET_SCALE * 0.5
	column_width = float(layout.get("cellWidth", column_width))
	cell_size = Vector2(column_width, row_height)
	jump_reference_height = float(layout.get("jumpReferenceHeight", row_height))
	group_count = 1
	for group_index in range(3):
		if not floor_definition.get("assets%d" % group_index, []).is_empty():
			group_count = group_index + 1
	group_width = cell_size.x * grid_columns
	content_height = cell_size.y * grid_rows
	var total_content_width := group_width * group_count
	world_size = Vector2(maxf(view_size.x, total_content_width), maxf(view_size.y, content_height))
	content_origin_x = maxf((world_size.x - total_content_width) * 0.5, 0.0)
	content_origin_y = 0.0
	match str(layout.get("verticalAlign", "top")).to_lower():
		"bottom": content_origin_y = world_size.y - content_height
		"center": content_origin_y = (world_size.y - content_height) * 0.5
	camera_visible_rows = maxf(float(camera_config.get("visibleRows", grid_rows)), 1.0)
	camera_follow_player_x = bool(camera_config.get("followPlayerX", false))
	camera_follow_player_y = bool(camera_config.get("followPlayerY", false))
	camera_horizontal_dead_zone = maxf(float(camera_config.get("horizontalDeadZone", 55.0)), 0.0)
	camera_vertical_dead_zone = maxf(float(camera_config.get("verticalDeadZone", 55.0)), 0.0)
	background_mode = str(layout.get("backgroundMode", "auto")).to_lower()
	repeat_wall_texture = str(layout.get("repeatWallTexture", ""))
	repeat_wall_tile_width = float(layout.get("repeatWallTileWidth", 260.0))
	repeat_wall_tint = Color.from_string(str(layout.get("repeatWallTint", "")), Color.WHITE)
	stone_plate_texture = str(layout.get("stonePlateTexture", ""))
	quiet_plaster = background_mode == "quiet_plaster"
	timber_finish = str(layout.get("plateFinish", "")) == "timber"
	teacher_exit_floor = int(layout.get("teacherExitDoorFloor", -1))
	teacher_leaves_after_story = int(layout.get("teacherLeavesAfterStory", 0))
	sleep_event = int(layout.get("sleepEvent", 0))
	var init_story_value: Variant = layout.get("initStory", false)
	init_story = GameState.current_floor if init_story_value is bool and init_story_value else int(init_story_value)
	var intro_requirement: Dictionary = layout.get("initStoryRequires", {})
	if not intro_requirement.is_empty():
		var required_stage := DataLoader.stage_for_location(str(intro_requirement.location))
		if not GameState.has_completed_story_event(required_stage, int(intro_requirement.floor), int(intro_requirement.event)):
			init_story = 0
		elif GameState.has_completed_story_event(GameState.current_stage, GameState.current_floor, init_story):
			init_story = 0
	disable_npc_interaction = bool(layout.get("disableNpcInteraction", false))
	event_requirements = layout.get("eventRequires", {})
	event_lock_requirements = layout.get("eventRequiresOpened", {})
	event_progress_requirements = layout.get("eventProgress", {})
	once_events = layout.get("onceEvents", [])
	repeat_events = layout.get("repeatEvents", [])
	object_id_prefix = str(layout.get("objectIdPrefix", ""))
	event_unlock_requirements = layout.get("eventUnlocks", {}).duplicate()
	for event_number in layout.get("lockedEvents", []):
		var number := int(event_number)
		if not event_unlock_requirements.has(str(number)):
			event_unlock_requirements[str(number)] = number
	hide_plates = bool(layout.get("hidePlates", false))
	invisible_plates = layout.get("invisiblePlates", [])
	asset_scales = layout.get("assetScales", {})
	decoration_ground_offsets = layout.get("decorationGroundOffsets", {})
	door_decoration = str(layout.get("doorDecoration", "Door"))
	door_lintel = layout.get("doorLintel", [])
	gate_decoration = str(layout.get("gateDecoration", ""))
	horizontal_gate_decoration = str(layout.get("horizontalGateDecoration", ""))
	switch_gate_decoration = str(layout.get("switchGateDecoration", ""))
	switch_sprite = str(layout.get("switchSprite", "TriggerLight"))
	switch_handle_sprite = str(layout.get("switchHandleSprite", ""))
	var handle_pivot: Array = layout.get("switchHandlePivot", [0.5, 0.0])
	switch_handle_pivot = Vector2(float(handle_pivot[0]), float(handle_pivot[1]))
	switch_handle_length = float(layout.get("switchHandleLength", 30.0))
	vertical_gate_min_width = float(layout.get("verticalGateMinWidth", 0.0))
	door_destinations = layout.get("doorDestinations", {})
	plate_destinations = layout.get("plateDestinations", {})
	gate_switches = layout.get("gateSwitches", {})
	reset_switches = layout.get("resetSwitches", {})
	camera_zoom_override = float(layout.get("cameraZoom", 0.0))
	background_focus_y = clampf(float(layout.get("backgroundFocusY", 0.5)), 0.0, 1.0)
	background_crop_top = clampf(float(layout.get("backgroundCropTop", 0.0)), 0.0, 0.9)
	background_repeat_region = layout.get("backgroundRepeatRegion", [])
	roof_exterior = layout.get("roofExterior", {})
	background_lighting = layout.get("backgroundLighting", {})
	background_lanterns = layout.get("backgroundLanterns", [])
	var default_door_inset := -TIMBER_DEPTH.y * 0.75 if timber_finish else 0.0
	door_inset = maxf(0.0, float(layout.get("doorInset", layout.get("backgroundPropInset", default_door_inset))))

func detect_grid_size(floor_definition: Dictionary) -> Vector2i:
	var detected_columns := 0
	var detected_rows := 0
	for group_index in range(3):
		var assets: Array = floor_definition.get("assets%d" % group_index, [])
		for asset in assets:
			var type := str(asset.get("name", ""))
			if type not in ["PlateH", "PlateV", "Object", "Backdrop", "Decoration", "Door", "Event", "Switch"]:
				continue
			var grid := asset_grid(asset)
			var row_count: int = grid.size() - 1 if type == "PlateH" else grid.size()
			detected_rows = maxi(detected_rows, row_count)
			for cells in grid:
				if not cells is Array:
					continue
				var column_count: int = cells.size() - 1 if type == "PlateV" else cells.size()
				detected_columns = maxi(detected_columns, column_count)
	return Vector2i(detected_columns, detected_rows)

func gameplay_zoom() -> Vector2:
	if camera_zoom_override > 0.0:
		return Vector2.ONE * camera_zoom_override
	# Visible rows measure the vertical PlateV spans. Extend the camera by only
	# half a PlateH height so the lower boundary ends exactly at the viewport.
	var visible_height := camera_visible_rows * cell_size.y + platform_half_thickness
	var zoom_value := view_size.y / visible_height if visible_height > 0.0 else 1.0
	return Vector2.ONE * zoom_value

func clear_level() -> void:
	if StoryManager.completed.is_connected(on_event_story_completed):
		StoryManager.completed.disconnect(on_event_story_completed)
	if StoryManager.event_unlocked.is_connected(on_event_unlocked):
		StoryManager.event_unlocked.disconnect(on_event_unlocked)
	if GameState.location_progress_changed.is_connected(on_location_progress_changed):
		GameState.location_progress_changed.disconnect(on_location_progress_changed)
	if StoryManager.story_cue.is_connected(play_room_story_cue):
		StoryManager.story_cue.disconnect(play_room_story_cue)
	teacher = null
	desert_nurse = null
	desert_demon = null
	desert_traveller = null
	teacher_exit_door = null
	rescue_rock = null
	father = null
	story_bed_position = Vector2.ZERO
	event_cells.clear()
	switches_by_position.clear()
	event_interactions.clear()
	completed_events.clear()
	for child in get_children():
		child.queue_free()
	player = null
	has_fallback_player_position = false
	has_door_player_position = false

func index_enemy_data(data: Dictionary) -> void:
	enemy_definitions.clear()
	for definition in data.get("targets", []):
		enemy_definitions[str(definition.get("name", ""))] = definition

func build_asset(asset: Dictionary, group_index: int) -> void:
	var type := str(asset.get("name", ""))
	if type == "Background":
		return
	if type == "Audio":
		play_floor_audio(asset)
		return
	if type in ["Exit", "Exit2", "Teleport", "TeleportExit", "WallSkip", "Effect", "ShowStory", "GoUp"]:
		return
	var grid := asset_grid(asset)
	for row in range(grid.size()):
		var cells: Array = grid[row]
		for column in range(cells.size()):
			var signed_value := int(cells[column])
			if signed_value == 0:
				continue
			match type:
				"PlateH":
					# Horizontal entries occupy row boundary lines.
					var position := Vector2(
						content_origin_x + (column + 0.5) * cell_size.x + group_index * group_width,
						content_origin_y + row * cell_size.y
					)
					build_plate(position, signed_value, false, group_index, "gateH_%d_%d_%d" % [group_index, row, column])
				"PlateV":
					# Vertical entries occupy column boundary lines.
					var position := Vector2(
						content_origin_x + column * cell_size.x + group_index * group_width,
						content_origin_y + (row + 0.5) * cell_size.y
					)
					build_plate(position, signed_value, true, group_index, "gateV_%d_%d_%d" % [group_index, row, column])
				"Object":
					# Object roots use the bottom-center of the cell as their floor anchor.
					var boundary_y := content_origin_y + (row + 1.0) * cell_size.y
					var position := Vector2(
						content_origin_x + (column + 0.5) * cell_size.x + group_index * group_width,
						horizontal_plate_surface_y(boundary_y)
					)
					build_object(position, signed_value, object_id_prefix + "%d_%d_%d" % [group_index, row, column])
				"Backdrop":
					var position := Vector2(
						content_origin_x + (column + 0.5) * cell_size.x + group_index * group_width,
						content_origin_y + (row + 0.5) * cell_size.y
					)
					build_backdrop(position, signed_value)
				"Door", "Event", "Decoration", "Switch":
					var boundary_y := content_origin_y + (row + 1.0) * cell_size.y
					var position := Vector2(
						content_origin_x + (column + 0.5) * cell_size.x + group_index * group_width,
						horizontal_plate_surface_y(boundary_y)
					)
					if type == "Door":
						build_door(position, absi(signed_value), boundary_y - cell_size.y)
					elif type == "Switch":
						build_door_switch(position, absi(signed_value))
					elif type == "Decoration":
						build_from_list(position, absi(signed_value) - 1, "decorations", "Decorations", "", "visual")
					elif signed_value < 0:
						build_story_event(position, signed_value)
					else:
						event_cells.append({"number": signed_value, "position": position})
						event_interactions.append(null)
						if signed_value == sleep_event:
							story_bed_position = position

func horizontal_plate_surface_y(boundary_y: float) -> float:
	# Outer plates are clamped inside the world. Ground objects against the
	# resulting top edge, not against the original grid boundary.
	var plate_center_y := clampf(
		boundary_y,
		content_origin_y + platform_half_thickness,
		content_origin_y + content_height - platform_half_thickness
	)
	return plate_center_y - platform_half_thickness

func asset_grid(asset: Dictionary) -> Array:
	var nested_grid = asset.get("grid", [])
	if nested_grid is Array and not nested_grid.is_empty():
		return nested_grid
	var legacy_grid: Array = []
	var row := 0
	while asset.has("gridArray%d" % row):
		legacy_grid.append(asset["gridArray%d" % row])
		row += 1
	return legacy_grid

func play_floor_audio(asset: Dictionary) -> void:
	var indexes: Array = asset.get("gridArray0", [])
	var audio_names: Array = paths.get("audios", [])
	if indexes.is_empty():
		return
	var index := int(indexes[0])
	if index < 0 or index >= audio_names.size():
		return
	MusicManager.play_track(str(audio_names[index]))

func build_roof_exterior(exterior: Dictionary) -> void:
	if exterior.is_empty() or content_origin_y <= 0.0:
		return
	var width := group_width * group_count
	var center_x := content_origin_x + width * 0.5
	var scenery_texture := DataLoader.texture("Background", str(exterior.get("mountains", "")))
	if scenery_texture != null:
		var mountains := Sprite2D.new()
		mountains.name = "RoofMountains"
		mountains.texture = scenery_texture
		var source := roof_texture_region(scenery_texture, exterior.get("mountainRegion", [0, 0, 1, 1]))
		var scale_factor := maxf(width / source.size.x, content_origin_y / source.size.y)
		var crop_size := Vector2(width, content_origin_y) / scale_factor
		mountains.region_enabled = true
		mountains.region_rect = Rect2(source.get_center() - crop_size * 0.5, crop_size)
		mountains.scale = Vector2.ONE * scale_factor
		mountains.position = Vector2(center_x, content_origin_y * 0.5)
		mountains.z_index = -110
		preview_scenery_daylight_on(mountains)
		add_child(mountains)
	var roof_texture := DataLoader.texture(str(exterior.get("roofFolder", "Decorations")), str(exterior.get("roof", "")))
	if roof_texture != null:
		var roof := Node2D.new()
		roof.name = "SnowRoof"
		roof.position = Vector2(content_origin_x, content_origin_y + 6.0)
		roof.z_index = -95
		add_child(roof)
		var source := roof_texture_region(roof_texture, exterior.get("roofTileRegion", [0, 0, 1, 1]))
		var tile_count := maxi(1, int(exterior.get("roofTiles", 1)))
		var tile_width := width / tile_count
		var tile_height := minf(source.size.y * tile_width / source.size.x, content_origin_y * 0.45)
		for column in range(tile_count):
			var tile := Sprite2D.new()
			tile.texture = roof_texture
			tile.region_enabled = true
			tile.region_rect = source
			tile.region_filter_clip_enabled = true
			tile.flip_h = column % 2 == 1
			tile.scale = Vector2(tile_width, tile_height) / source.size
			tile.position = Vector2((column + 0.5) * tile_width, -tile_height * 0.5)
			if daylight_room:
				preview_daylight_on(tile)
			roof.add_child(tile)

func roof_texture_region(texture: Texture2D, region: Array) -> Rect2:
	var size := texture.get_size()
	return Rect2(Vector2(float(region[0]), float(region[1])) * size, Vector2(float(region[2]), float(region[3])) * size)

func build_group_background(assets: Array, group_index: int) -> void:
	if not repeat_wall_texture.is_empty() and build_repeating_wall(group_index):
		return
	if background_mode in ["plain_panels", "cellar"] or quiet_plaster:
		build_plain_panel_background(group_index)
		return
	var wall_names: Array = paths.get("walls", [])
	if background_mode != "image" and not wall_names.is_empty():
		build_tiled_wall_background(wall_names, group_index)
		return
	var background_index := 0
	for asset in assets:
		if str(asset.get("name", "")) != "Background":
			continue
		var indexes: Array = asset.get("gridArray0", [0])
		if not indexes.is_empty():
			background_index = int(indexes[0])
		break
	var names: Array = paths.get("backgrounds", [])
	if background_index < 0 or background_index >= names.size():
		return
	var texture := DataLoader.texture("Background", str(names[background_index]))
	if texture == null:
		return
	if background_repeat_region.size() == 4:
		var source := roof_texture_region(texture, background_repeat_region)
		if source.has_area():
			build_repeated_image_background(texture, source, group_index)
			return
	var background := Sprite2D.new()
	background.name = "ImageBackground%d" % group_index
	background.texture = texture
	background.centered = true
	var background_left := content_origin_x + group_index * group_width
	background.position = Vector2(
		background_left + group_width * 0.5,
		content_origin_y + content_height * 0.5
	)
	# Crop the source without stretching it. A per-level vertical focus lets a
	# short room favor its wall/floor instead of centering on ceiling beams.
	var texture_size := texture.get_size()
	var source_top := texture_size.y * background_crop_top
	var source_height := texture_size.y - source_top
	var target_aspect := group_width / content_height
	var source_aspect := texture_size.x / source_height
	var source_rect: Rect2
	if target_aspect > source_aspect:
		var crop_height := texture_size.x / target_aspect
		var focus_center := source_top + source_height * background_focus_y
		var crop_y := clampf(focus_center - crop_height * 0.5, source_top, texture_size.y - crop_height)
		source_rect = Rect2(0.0, crop_y, texture_size.x, crop_height)
	else:
		var crop_width := source_height * target_aspect
		source_rect = Rect2((texture_size.x - crop_width) * 0.5, source_top, crop_width, source_height)
	background.region_enabled = true
	background.region_rect = source_rect
	background.scale = Vector2(group_width / source_rect.size.x, content_height / source_rect.size.y)
	background.z_index = -100
	if background_lanterns.size() == 2:
		var material := ShaderMaterial.new()
		material.shader = preload("res://godot/shaders/lantern_wall.gdshader")
		material.set_shader_parameter("source_region", Vector4(
			source_rect.position.x / texture_size.x, source_rect.position.y / texture_size.y,
			source_rect.size.x / texture_size.x, source_rect.size.y / texture_size.y
		))
		for index in range(2):
			var point: Array = background_lanterns[index]
			material.set_shader_parameter("lantern_%d" % index, Vector2(float(point[0]), float(point[1])))
		background.material = material
	if roof_exterior.is_empty():
		if not daylight_background_base.is_empty() and background.material == null:
			background.material = daylight_background_material
		else:
			preview_daylight_on(background)
	add_child(background)

func build_repeated_image_background(texture: Texture2D, source: Rect2, group_index: int) -> void:
	var natural_width := source.size.x * content_height / source.size.y
	var tile_count := maxi(1, roundi(group_width / natural_width))
	var tile_width := group_width / tile_count
	var left := content_origin_x + group_index * group_width
	for index in range(tile_count):
		var tile := Sprite2D.new()
		tile.texture = texture
		tile.region_enabled = true
		tile.region_filter_clip_enabled = true
		tile.region_rect = source
		tile.centered = false
		tile.position = Vector2(left + index * tile_width, content_origin_y)
		tile.scale = Vector2(tile_width, content_height) / source.size
		tile.z_index = -100
		if daylight_room:
			tile.material = daylight_room_material
		add_child(tile)

func build_plain_panel_background(group_index: int) -> void:
	var background := ColorRect.new()
	background.name = "PlainPanelBackground%d" % group_index
	background.position = Vector2(content_origin_x + group_index * group_width, content_origin_y)
	background.size = Vector2(group_width, content_height)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.z_index = -100
	var material := ShaderMaterial.new()
	if background_mode == "cellar":
		material.shader = preload("res://godot/shaders/cellar_wall.gdshader")
		material.set_shader_parameter("room_size", background.size)
		background.material = material
		add_child(background)
		return
	material.shader = preload("res://godot/shaders/room_panels.gdshader")
	material.set_shader_parameter("room_size", background.size)
	material.set_shader_parameter("panel_width", cell_size.x * 3.0)
	material.set_shader_parameter("quiet_plaster", quiet_plaster)
	for uniform_name in ["lantern_light", "window_center", "bed_feet", "pot_feet", "table_feet"]:
		var point: Array = background_lighting.get(uniform_name, [])
		if point.size() == 2:
			material.set_shader_parameter(uniform_name, Vector2(float(point[0]), float(point[1])))
	background.material = material
	add_child(background)

func build_repeating_wall(group_index: int) -> bool:
	var texture := DataLoader.texture("Walls", repeat_wall_texture)
	if texture == null:
		return false
	var tile_scale := maxf(1.0, repeat_wall_tile_width) / texture.get_width()
	var wall := Sprite2D.new()
	wall.name = "RepeatingWall%d" % group_index
	wall.texture = texture
	wall.self_modulate = repeat_wall_tint
	wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	wall.region_enabled = true
	wall.region_rect = Rect2(Vector2.ZERO, Vector2(group_width, content_height) / tile_scale)
	wall.centered = false
	wall.scale = Vector2.ONE * tile_scale
	wall.position = Vector2(content_origin_x + group_index * group_width, content_origin_y)
	wall.z_index = -100
	add_child(wall)
	return true

func build_tiled_wall_background(wall_names: Array, group_index: int) -> void:
	var wall_textures: Array[Texture2D] = []
	for wall_name in wall_names:
		var texture := DataLoader.texture("Walls", str(wall_name))
		if texture != null and texture.get_width() > 0:
			wall_textures.append(texture)
	if wall_textures.is_empty():
		return
	var layer := Node2D.new()
	layer.name = "WallBackground%d" % group_index
	layer.z_index = -100
	add_child(layer)
	var current_y := content_origin_y
	var content_bottom := content_origin_y + content_height
	var tile_index := 0
	while current_y < content_bottom:
		var texture := wall_textures[tile_index % wall_textures.size()]
		var tile_scale := group_width / texture.get_width()
		var tile_height := minf(texture.get_height() * tile_scale, content_bottom - current_y)
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0.0, 0.0, texture.get_width(), tile_height / tile_scale)
		sprite.scale = Vector2.ONE * tile_scale
		sprite.position = Vector2(
			content_origin_x + group_index * group_width + group_width * 0.5,
			current_y + tile_height * 0.5
		)
		layer.add_child(sprite)
		current_y += tile_height
		tile_index += 1

func build_plate(position: Vector2, signed_value: int, vertical: bool, group_index: int, gate_id: String) -> void:
	var names: Array = paths.get("plateV" if vertical else "plateH", [])
	var index := absi(signed_value) - 1
	if index < 0 or index >= names.size():
		return
	var asset_name := str(names[index])
	var destination: Dictionary = plate_destinations.get(gate_id, {})
	if not vertical and asset_name == "GoUp" and bool(destination.get("openPassage", false)):
		build_upper_passage(position, int(destination.get("floor", -1)))
		return
	var has_gate := asset_name.begins_with("Gate")
	if has_gate and GameState.unlock_all_for_testing:
		return
	var switch_bindings := _gate_switch_bindings(gate_id)
	if has_gate and switch_bindings.is_empty() and GameState.is_destroyed(gate_id):
		return
	var body := StaticBody2D.new()
	body.position = position
	body.collision_layer = 1
	body.collision_mask = 2
	var horizontal_gate := not vertical and has_gate
	var horizontal_hatch := horizontal_gate or (not vertical and asset_name.begins_with("GoDown") and not destination.is_empty())
	var gate_width_scale: Dictionary = config.get("gateWidthScale", {})
	var sprite := add_sprite(body, "PlateV" if vertical or horizontal_gate else "PlateH", asset_name)
	sprite.visible = not hide_plates and not invisible_plates.has(asset_name)
	# All imported 2D grid artwork uses the same Unity-style scale.
	var texture_size := sprite.texture.get_size()
	var plate_size := texture_size * sprite.scale.abs()
	if horizontal_hatch:
		var hatch_width := minf(cell_size.x * float(gate_width_scale.get("horizontal", 1.0)), group_width)
		plate_size = Vector2(hatch_width, platform_half_thickness * 2.0)
		var hatch := DataLoader.texture("Decorations", horizontal_gate_decoration) if not horizontal_gate_decoration.is_empty() else null
		if hatch != null:
			sprite.texture = hatch
			var top_depth := -TIMBER_DEPTH.y if timber_finish else 0.0
			var hatch_art_size := plate_size + Vector2(0.0, top_depth)
			sprite.scale *= hatch_art_size / sprite_visible_rect(sprite).size
			sprite.position = -sprite_visible_rect(sprite).get_center() - Vector2(0.0, top_depth * 0.5)
		else:
			sprite.rotation = PI * 0.5
			sprite.scale = Vector2(plate_size.y, plate_size.x) / texture_size
	var is_gate := vertical and asset_name.begins_with("Gate")
	if is_gate:
		plate_size.x = maxf(vertical_gate_min_width, plate_size.x * float(gate_width_scale.get("vertical", 1.0)))
	var gate_art_width_ratio := 1.0
	if is_gate and not switch_bindings.is_empty() and not switch_gate_decoration.is_empty():
		var decoration := switch_gate_decoration
		if decoration == "Inn/StorehouseGate":
			var required_count := switch_bindings.size()
			if switch_bindings[0] is Array:
				required_count = 1
			if required_count >= 1 and required_count <= 3:
				decoration += str(required_count)
		var switch_gate_texture := DataLoader.texture("Decorations", decoration)
		if switch_gate_texture != null:
			sprite.texture = switch_gate_texture
			if decoration != switch_gate_decoration:
				var original_texture := DataLoader.texture("Decorations", switch_gate_decoration)
				if original_texture != null:
					gate_art_width_ratio = float(switch_gate_texture.get_width()) / original_texture.get_width()
	elif not gate_decoration.is_empty() and vertical and METAL_GATE_COLORS.has(asset_name):
		var gate_texture := DataLoader.texture("Decorations", gate_decoration)
		if gate_texture != null:
			sprite.texture = gate_texture
			sprite.scale = plate_size / gate_texture.get_size()
			sprite.self_modulate = METAL_GATE_COLORS[asset_name]
	if (timber_finish or quiet_plaster) and asset_name == "Wood":
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://godot/shaders/timber_plate.gdshader")
		finish.set_shader_parameter("vertical_post", vertical)
		sprite.material = finish
		if vertical:
			sprite.scale.y *= cell_size.y / plate_size.y
			plate_size.y = cell_size.y
			var row := floori((position.y - content_origin_y) / cell_size.y)
			# Put posts above the platform at their feet and below the beam above.
			body.z_index = -3 * row - 4
			if sprite.visible:
				var lower_boundary := position.y + cell_size.y * 0.5
				var lower_beam_bottom := horizontal_plate_surface_y(lower_boundary) + platform_half_thickness * 2.0
				var extension := maxf(0.0, lower_beam_bottom - lower_boundary)
				sprite.scale.y *= (cell_size.y + extension) / cell_size.y
				sprite.position.y += extension * 0.5
				add_timber_post_side(body, plate_size.x, cell_size.y, extension)
		else:
			var row := roundi((position.y - content_origin_y) / cell_size.y)
			body.z_index = -3 * row - 2
			sprite.scale.x *= cell_size.x / plate_size.x
			if sprite.visible:
				add_timber_floor_surface(body, cell_size.x, plate_size.y)
	# Keep the complete outer boundary visible. Interior walls remain centered
	# on their JSON grid line.
	if vertical or horizontal_gate:
		var group_left := content_origin_x + group_index * group_width
		position.x = clampf(position.x, group_left + plate_size.x * 0.5, group_left + group_width - plate_size.x * 0.5)
	if vertical:
		if is_gate:
			var half_row := cell_size.y * 0.5
			var ceiling_bottom := horizontal_plate_surface_y(position.y - half_row) + platform_half_thickness * 2.0
			var floor_top := horizontal_plate_surface_y(position.y + half_row)
			plate_size.y = maxf(1.0, floor_top - ceiling_bottom)
			position.y = (ceiling_bottom + floor_top) * 0.5
			var visible_rect := sprite_visible_rect(sprite)
			sprite.scale *= Vector2(plate_size.x * gate_art_width_ratio, plate_size.y) / visible_rect.size
			sprite.position = -sprite_visible_rect(sprite).get_center()
	else:
		position.y = clampf(
			position.y,
			content_origin_y + plate_size.y * 0.5,
			content_origin_y + content_height - plate_size.y * 0.5
		)
	if asset_name == "City" and not stone_plate_texture.is_empty():
		var stone := DataLoader.texture("PlateH", stone_plate_texture)
		if stone != null:
			sprite.texture = stone
			sprite.rotation = PI * 0.5 if vertical else 0.0
			# Extend only the masonry art through the row joints; keep its collision unchanged.
			var visual_size := Vector2(plate_size.x, cell_size.y) if vertical else plate_size
			var art_size := Vector2(visual_size.y, visual_size.x) if vertical else visual_size
			sprite.scale = art_size / stone.get_size()
			if vertical:
				body.z_index = -2
			if sprite.visible:
				add_stone_plate_depth(body, visual_size, stone, vertical)
	body.position = position
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = plate_size
	shape.shape = rectangle
	body.add_child(shape)
	if has_gate:
		body.set_script(GATE_SCRIPT)
		body.collision_layer = 5
		var art_top_depth := -TIMBER_DEPTH.y if horizontal_gate and timber_finish and not horizontal_gate_decoration.is_empty() else 0.0
		body.set("gate_sprite", sprite)
		body.set("opening_window", Rect2(-plate_size * 0.5 - Vector2(0.0, art_top_depth), plate_size + Vector2(0.0, art_top_depth)))
		body.set("retracts_down", horizontal_gate)
		body.set("key_name", asset_name.trim_prefix("Gate"))
		body.set("persistent_id", gate_id)
		body.set("switch_controlled", not switch_bindings.is_empty())
	elif asset_name.begins_with("GoDown"):
		body.set_script(EXIT_SCRIPT)
		body.collision_layer = 5
		body.set("direction", -1 if asset_name.contains("Revert") else 1)
		if not destination.is_empty():
			var destination_floor := DataLoader.floor_number(GameState.current_stage, destination.get("floor", -1))
			body.set("target_floor", destination_floor)
			body.set("required_event", int(destination.get("requiresEvent", 0)))
			if destination_floor >= 0 and destination_floor == GameState.previous_floor and not has_door_player_position:
				door_player_position = position - Vector2(0, plate_size.y * 0.5)
				has_door_player_position = true
	elif asset_name == "GoUp":
		body.set_script(EXIT_SCRIPT)
		body.collision_layer = 5
		body.set("direction", -1)
	add_child(body)
	if has_gate and not switch_bindings.is_empty():
		(body as CastleGate).set_retracted(_gate_switches_satisfied(switch_bindings), false)

func build_upper_passage(position: Vector2, destination: int) -> void:
	var passage := Area2D.new()
	passage.name = "UpperPassage"
	passage.position = position
	passage.collision_layer = 4
	passage.collision_mask = 0
	passage.set_script(DOOR_SCRIPT)
	add_child(passage)
	passage.setup(destination)
	passage.set("target_stage", GameState.current_stage)
	passage.set_meta("interaction_label", "返回山洞口")
	var reach := Vector2(cell_size.x * 0.72, cell_size.y)
	add_collision_at(passage, reach, Vector2(0, reach.y * 0.5))
	if destination == GameState.previous_floor:
		door_player_position = position + Vector2(0, cell_size.y * 0.76)
		has_door_player_position = true

func add_stone_plate_depth(parent: Node2D, size: Vector2, texture: Texture2D, vertical: bool) -> void:
	var half := size * 0.5
	var start := Vector2(half.x, -half.y) if vertical else -half
	var end := half if vertical else Vector2(half.x, -half.y)
	var depth := Polygon2D.new()
	depth.name = "SandstoneDepth"
	depth.z_index = -1
	depth.polygon = PackedVector2Array([start, end, end + STONE_DEPTH, start + STONE_DEPTH])
	depth.texture = texture
	var tex_size := texture.get_size()
	depth.uv = PackedVector2Array([
		Vector2(0.0, tex_size.y * 0.42), Vector2(tex_size.x, tex_size.y * 0.42),
		Vector2(tex_size.x, tex_size.y * 0.73), Vector2(0.0, tex_size.y * 0.73)
	])
	var front := Color("#735137") if vertical else Color("#f6d2a5")
	var rear := Color("#422b20") if vertical else Color("#a48058")
	depth.vertex_colors = PackedColorArray([front, front, rear, rear])
	parent.add_child(depth)

func add_timber_post_side(parent: Node2D, width: float, height: float, extension: float) -> void:
	var top := Vector2(width * 0.5, -height * 0.5)
	var bottom := top + Vector2(0, height + extension)
	var side := Polygon2D.new()
	side.name = "TimberPostSide"
	side.z_index = -1
	side.polygon = PackedVector2Array([top, bottom, bottom + TIMBER_DEPTH, top + TIMBER_DEPTH])
	side.vertex_colors = PackedColorArray([
		Color("#4e3023"), Color("#4e3023"), Color("#2c201b"), Color("#2c201b"),
	])
	parent.add_child(side)

func add_timber_floor_surface(parent: Node2D, width: float, thickness: float) -> void:
	var half_width := width * 0.5
	var front_left := Vector2(-half_width, -thickness * 0.5)
	var front_right := front_left + Vector2(width, 0)
	var surface := Polygon2D.new()
	surface.name = "TimberFloorSurface"
	surface.z_index = -1
	surface.polygon = PackedVector2Array([
		front_left, front_right, front_right + TIMBER_DEPTH, front_left + TIMBER_DEPTH,
	])
	surface.vertex_colors = PackedColorArray([
		Color("#86634b"), Color("#86634b"), Color("#514035"), Color("#514035"),
	])
	parent.add_child(surface)

	var seam := Line2D.new()
	seam.width = 1.0
	seam.default_color = Color("#624936")
	seam.points = PackedVector2Array([front_left + TIMBER_DEPTH * 0.55, front_right + TIMBER_DEPTH * 0.55])
	surface.add_child(seam)

func build_object(position: Vector2, signed_value: int, id: String) -> void:
	var index := absi(signed_value) - 1
	if index == 0:
		if not has_fallback_player_position:
			fallback_player_position = position
			has_fallback_player_position = true
		return
	# Story actors can reuse a cell that held a defeated enemy or a pickup.
	if index > 0 and index < 10:
		build_story_character(position, index)
		return
	if GameState.is_destroyed(id):
		return
	if index >= 1000:
		build_enemy(position, "Greed", id)
	elif index >= 90:
		build_from_list(position, index % 10, "bosses", "Enemies", id, "enemy")
	elif index >= 50:
		build_from_list(position, index % 10, "triggers", "Triggers", id, "pickup")
	elif index >= 40:
		build_from_list(position, index % 10, "decorations", "Decorations", id, "visual")
	elif index >= 30:
		build_from_list(position, index % 10, "obstacles", "Obstacles", id, "solid")
	elif index >= 20:
		build_from_list(position, index % 10, "items", "Items", id, "pickup")
	elif index >= 10:
		build_from_list(position, index % 10, "enemies", "Enemies", id, "enemy")

func build_from_list(position: Vector2, index: int, list_name: String, folder: String, id: String, kind: String) -> void:
	var names: Array = paths.get(list_name, [])
	if index < 0 or index >= names.size():
		return
	var asset_name := str(names[index])
	match kind:
		"enemy": build_enemy(position, asset_name, id)
		"pickup": build_pickup(position, asset_name, folder, id)
		"solid":
			var rock_skins: Dictionary = config.get("rockSkins", {})
			var art_folder := "Decorations" if asset_name == str(rock_skins.get("base", "")) else folder
			build_visual(position, asset_name, art_folder, true)
		_: build_visual(position, asset_name, folder, false)

func build_enemy(position: Vector2, asset_name: String, id: String) -> void:
	var enemy := StaticBody2D.new()
	enemy.set_script(ENEMY_SCRIPT)
	enemy.position = position
	enemy.collision_layer = 5
	enemy.collision_mask = 2
	add_child(enemy)
	add_character_visual(enemy, asset_name, true)
	add_collision(enemy, Vector2(80, 120))
	enemy.call("setup", enemy_definitions.get(asset_name, {"name": asset_name, "hp": 10, "damage": 1}), id)

func build_pickup(position: Vector2, asset_name: String, folder: String, id: String) -> void:
	var pickup := Area2D.new()
	pickup.set_script(PICKUP_SCRIPT)
	pickup.position = position
	pickup.collision_layer = 4
	pickup.collision_mask = 2
	add_child(pickup)
	var sprite := add_sprite(pickup, folder, asset_name, Color(0.3, 0.9, 0.5))
	var visible_rect := interaction_sprite_rect(sprite)
	seat_interactable_art(pickup, sprite, visible_rect)
	pickup.call("setup", asset_name, id)

func build_door(position: Vector2, target_floor: int, ceiling_boundary_y: float) -> void:
	var destination: Dictionary = door_destinations.get(str(target_floor), {})
	position.x += float(destination.get("offsetX", 0.0))
	var door := Area2D.new()
	door.name = "Door"
	door.set_script(DOOR_SCRIPT)
	door.position = position
	door.collision_layer = 4
	door.collision_mask = 0
	add_child(door)
	var sprite := add_sprite(door, "Decorations", str(destination.get("decoration", door_decoration)))
	if door_lintel.size() == 2:
		var material := ShaderMaterial.new()
		material.shader = preload("res://godot/shaders/door_lintel.gdshader")
		material.set_shader_parameter("source_lintel", clampf(float(door_lintel[0]), 0.01, 0.99))
		material.set_shader_parameter("display_lintel", clampf(float(door_lintel[1]), 0.01, 0.99))
		sprite.material = material
	if bool(destination.get("matchDaylight", false)):
		preview_daylight_on(sprite)
	sprite.flip_h = bool(destination.get("artFlipH", false))
	var inset := door_inset + float(destination.get("artLift", 0.0))
	var visible_rect := interaction_sprite_rect(sprite)
	var ceiling_bottom := horizontal_plate_surface_y(ceiling_boundary_y) + platform_half_thickness * 2.0
	var max_height := maxf(1.0, position.y - inset - ceiling_bottom - 6.0)
	if bool(destination.get("fitUnderPlate", true)) and visible_rect.size.y > max_height:
		sprite.scale *= max_height / visible_rect.size.y
		visible_rect = interaction_sprite_rect(sprite)
	seat_interactable_art(door, sprite, visible_rect, inset)
	sprite.visible = bool(destination.get("showArt", true))
	sprite.z_index = int(destination.get("artZ", -1))
	if sprite.visible and bool(destination.get("blendIntoSand", false)):
		var sand_material := ShaderMaterial.new()
		sand_material.shader = preload("res://godot/shaders/sandstone_ground_blend.gdshader")
		sprite.material = sand_material
		add_sand_contact_shadow(door, visible_rect.size.x, inset, sprite.z_index - 1)
	var notice_text := str(destination.get("notice", ""))
	if not notice_text.is_empty():
		var notice := Label.new()
		notice.text = notice_text
		notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice.add_theme_font_size_override("font_size", 13)
		notice.add_theme_color_override("font_color", Color("#ffe0ae"))
		var plaque := StyleBoxFlat.new()
		plaque.bg_color = Color("#4b261e")
		plaque.border_color = Color("#a87546")
		plaque.set_border_width_all(1)
		plaque.content_margin_left = 6.0
		plaque.content_margin_right = 6.0
		plaque.content_margin_top = 3.0
		plaque.content_margin_bottom = 3.0
		notice.add_theme_stylebox_override("normal", plaque)
		door.add_child(notice)
		notice.size = notice.get_minimum_size()
		notice.position = Vector2(-notice.size.x * 0.5, sprite.position.y + visible_rect.position.y - notice.size.y - 6.0)
	door.call("setup", target_floor)
	var destination_stage := GameState.current_stage
	if destination.has("location"):
		destination_stage = DataLoader.stage_for_location(str(destination.location))
	var destination_floor := DataLoader.floor_number(destination_stage, destination.get("floor", target_floor))
	door.set("target_stage", destination_stage)
	door.set("target_floor", destination_floor)
	var opens_world_map := bool(destination.get("openMap", false))
	door.set("opens_world_map", opens_world_map)
	door.set("discovers_destination", bool(destination.get("discoverDestination", false)))
	if destination_floor < 0 and not opens_world_map:
		door.remove_from_group("interactable")
	door.set("required_event", int(destination.get("requiresEvent", 0)))
	door.set("required_event_even_in_test", bool(destination.get("requiresEventEvenInTest", false)))
	door.set("unlock_event", int(destination.get("unlockEvent", 0)))
	door.set("required_location_progress", int(destination.get("requiresLocationProgress", 0)))
	door.set("key_name", str(destination.get("key", "")))
	door.set("persistent_id", "door_%d" % target_floor)
	door.set("required_gates", destination.get("requiresGates", []))
	if target_floor == teacher_exit_floor:
		teacher_exit_door = door as CastleDoor
	var arrival_from: Array = destination.get("arrivalFrom", []).map(func(floor_number): return DataLoader.floor_number(GameState.current_stage, floor_number))
	if GameState.previous_floor >= 0 and destination_stage == GameState.current_stage and not has_door_player_position and (
		destination_floor == GameState.previous_floor or arrival_from.has(GameState.previous_floor)
	):
		door_player_position = position
		has_door_player_position = true

func add_sand_contact_shadow(parent: Node2D, width: float, inset: float, depth: int) -> void:
	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color(0.24, 0.12, 0.06, 0.42), Color(0.24, 0.12, 0.06, 0.0)])
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var shadow := Sprite2D.new()
	shadow.texture = texture
	shadow.position = Vector2(0, -inset)
	shadow.scale = Vector2(width * 1.12, width * 0.11) / 128.0
	shadow.z_index = depth
	parent.add_child(shadow)

func build_door_switch(position: Vector2, switch_number: int) -> void:
	var id := "switch_%d" % switch_number
	var reset_targets: Array = reset_switches.get(str(switch_number), [])
	var reusable := not reset_targets.is_empty() or gate_switches.keys().any(func(gate_id): return _gate_switch_uses(_gate_switch_bindings(gate_id), switch_number))
	var is_on := reset_targets.is_empty() and GameState.is_destroyed(id)
	if is_on and not reusable:
		return
	var trigger := DOOR_SWITCH_SCRIPT.new()
	trigger.position = position
	trigger.persistent_id = id
	trigger.reusable = reusable
	trigger.is_on = is_on
	trigger.resets_gates = not reset_targets.is_empty()
	if trigger.resets_gates:
		trigger.changed.connect(_reset_gate_switches.bind(reset_targets))
	else:
		trigger.changed.connect(_set_switch_gates.bind(switch_number))
	trigger.collision_layer = 4
	trigger.collision_mask = 0
	var sprite := add_sprite(trigger, "Triggers", switch_sprite)
	trigger.artwork = sprite
	var bounds := interaction_sprite_rect(sprite)
	sprite.scale *= minf(56.0 / bounds.size.x, 64.0 / bounds.size.y)
	bounds = interaction_sprite_rect(sprite)
	seat_interactable_art(trigger, sprite, bounds)
	if reusable and not switch_handle_sprite.is_empty():
		var pivot := Node2D.new()
		pivot.position = Vector2(
			bounds.size.x * (switch_handle_pivot.x - 0.5),
			-bounds.size.y * (1.0 - switch_handle_pivot.y)
		)
		trigger.add_child(pivot)
		trigger.handle = pivot
		var handle_art := add_sprite(pivot, "Triggers", switch_handle_sprite)
		var handle_bounds := sprite_visible_rect(handle_art)
		handle_art.scale *= switch_handle_length / handle_bounds.size.y
		handle_bounds = sprite_visible_rect(handle_art)
		handle_art.position = Vector2(-handle_bounds.get_center().x, -handle_bounds.end.y + 3.0)
	add_child(trigger)
	switches_by_position[position] = trigger

func seat_interactable_art(area: Area2D, sprite: Sprite2D, bounds: Rect2, inset: float = 0.0) -> void:
	sprite.position = Vector2(-bounds.get_center().x, -bounds.end.y - inset)
	add_collision_at(area, bounds.size, sprite.position + bounds.get_center())

func _reset_gate_switches(_is_on: bool, numbers: Array) -> void:
	var ids: Array[String] = []
	for number in numbers:
		ids.append("switch_%d" % int(number))
	GameState.clear_destroyed_objects(ids)
	for trigger in switches_by_position.values():
		if is_instance_valid(trigger) and ids.has(trigger.persistent_id):
			trigger.reset_lever()
	for number in numbers:
		_apply_gate_switch(int(number))
	refresh_event_interactions()

func _set_switch_gates(_is_on: bool, switch_number: int) -> void:
	_apply_gate_switch(switch_number)
	refresh_event_interactions()

func _gate_switch_bindings(gate_id: String) -> Array:
	var binding: Variant = gate_switches.get(gate_id, 0)
	if binding is Array:
		return binding
	return [binding] if int(binding) != 0 else []

func _gate_switch_uses(bindings: Array, switch_number: int) -> bool:
	return bindings.any(func(binding):
		if binding is Array:
			return _gate_switch_uses(binding, switch_number)
		return absi(int(binding)) == switch_number
	)

func _gate_switches_satisfied(bindings: Array) -> bool:
	# Nested arrays are alternative ways to open the same gate.
	if not bindings.is_empty() and bindings[0] is Array:
		return bindings.any(func(alternative): return _gate_switches_satisfied(alternative))
	return bindings.all(func(binding):
		var number := int(binding)
		return GameState.is_destroyed("switch_%d" % absi(number)) != (number < 0)
	)

func _apply_gate_switch(switch_number: int) -> void:
	for child in get_children():
		if child is CastleGate and not child.is_queued_for_deletion():
			var bindings := _gate_switch_bindings(child.persistent_id)
			if _gate_switch_uses(bindings, switch_number):
				child.set_retracted(_gate_switches_satisfied(bindings))

func build_story_event(position: Vector2, story_floor: int) -> void:
	var event := Area2D.new()
	event.name = "StoryEvent%d" % story_floor
	event.set_script(STORY_EVENT_SCRIPT)
	event.position = position
	event.collision_layer = 0
	event.collision_mask = 2
	add_collision_at(
		event,
		Vector2(cell_size.x * 0.8, cell_size.y * 0.8),
		Vector2(0.0, -cell_size.y * 0.4)
	)
	add_child(event)
	event.call("setup", story_floor)

func spawn_player_at_entrance() -> void:
	if player != null:
		return
	if not has_door_player_position and not has_fallback_player_position:
		push_warning("Floor has no matching entrance door and no Object value 1 player spawn.")
		return
	player = PLAYER_SCENE.instantiate()
	player.floor_height = jump_reference_height
	player.position = door_player_position if has_door_player_position else fallback_player_position
	add_child(player)

func build_story_character(position: Vector2, index: int) -> void:
	var names: Array = paths.get("characters", [])
	if index < 0 or index >= names.size():
		return
	var character_name := str(names[index])
	if character_name == "StorySage" and teacher_leaves_after_story > 0:
		if GameState.has_completed_location_story(GameState.current_stage, teacher_leaves_after_story):
			return
	var character := STORY_SCRIPT.new() as StoryInteraction
	character.position = position
	var visual_size := Vector2(80, 120)
	add_character_visual(character, character_name)
	add_collision_at(character, visual_size, Vector2(0, -visual_size.y * 0.5))
	add_child(character)
	character.setup_pose(-1.0)
	if disable_npc_interaction or not FileAccess.file_exists(DataLoader.story_path(GameState.current_stage, str(GameState.current_floor))):
		character.set("interaction_enabled", false)
		character.input_pickable = false
		character.remove_from_group("interactable")
	if character_name == "StorySage" and desert_demon_scene:
		desert_traveller = character
		desert_traveller.home_position = position
	if character_name == "StorySage" and teacher_exit_floor >= 0:
		teacher = character
	elif character_name == "StoryFather":
		father = character
		father.interaction_enabled = false
		father.hide()
		father.remove_from_group("interactable")
		father.collision_layer = 0
		father.input_pickable = false

func add_character_visual(parent: Node, role: String, monster := false) -> Node:
	var visual := CHARACTER_VISUAL_SCENE.instantiate()
	var viewport := visual.get_node("Viewport3D")
	var original := viewport.get_node("PlayerModel")
	viewport.remove_child(original)
	original.free()
	var model := DESERT_TRAVELLER_MODEL.new()
	model.name = "PlayerModel"
	model.role = role
	model.monster = monster
	viewport.add_child(model)
	parent.add_child(visual)
	return visual

func build_visual(position: Vector2, asset_name: String, folder: String, solid: bool) -> void:
	var node: Node2D = StaticBody2D.new() if solid else Node2D.new()
	add_child(node)
	var rock_skins: Dictionary = config.get("rockSkins", {})
	var runes: Array = rock_skins.get("runes", [])
	var has_rune := folder == "Decorations" and runes.has(asset_name)
	var base_asset := str(rock_skins.get("base", asset_name)) if has_rune else asset_name
	var sprite := add_sprite(node, folder, base_asset)
	if folder == "Decorations" and asset_name == daylight_facade:
		preview_daylight_on(sprite)
	var visual_size := sprite.texture.get_size() * sprite.scale.abs()
	node.position = Vector2(position.x, position.y - visual_size.y * 0.5)
	if solid:
		var solid_bounds := sprite_visible_rect(sprite)
		node.position = position
		sprite.position = Vector2(-solid_bounds.get_center().x, -solid_bounds.end.y)
		add_collision_at(node, solid_bounds.size, sprite.position + solid_bounds.get_center())
	else:
		var bounds := sprite_visible_rect(sprite)
		node.position = position
		var ground_offset := float(decoration_ground_offsets.get(asset_name, 0.0))
		sprite.position = Vector2(-bounds.get_center().x, -bounds.end.y + ground_offset)
	if has_rune:
		var stone_bounds := sprite_visible_rect(sprite)
		var rune := add_sprite(node, folder, asset_name)
		var rune_bounds := sprite_visible_rect(rune)
		rune.scale *= minf(0.54 * stone_bounds.size.x / rune_bounds.size.x, 0.54 * stone_bounds.size.y / rune_bounds.size.y)
		rune_bounds = sprite_visible_rect(rune)
		rune.position = sprite.position + stone_bounds.get_center() + Vector2(0.0, stone_bounds.size.y * 0.05) - rune_bounds.get_center()
		rune.self_modulate = Color(0.8, 0.8, 0.8, 0.9)
func on_event_story_completed(stage: int, floor: int, event_number: int) -> void:
	if stage != GameState.current_stage or floor != GameState.current_floor:
		return
	if event_number <= 0 or repeat_events.any(func(number): return int(number) == event_number):
		return
	completed_events[event_number] = true
	refresh_event_interactions()

func on_event_unlocked(stage: int, floor: int, _event_number: int) -> void:
	if stage != GameState.current_stage or floor != GameState.current_floor:
		return
	refresh_event_interactions()

func on_location_progress_changed(location: String) -> void:
	if location == DataLoader.location_for_stage(GameState.current_stage):
		refresh_event_interactions()

func refresh_event_interactions() -> void:
	for index in range(event_cells.size()):
		var cell := event_cells[index]
		var number := int(cell.number)
		var interaction := event_interactions[index]
		var lever = switches_by_position.get(cell.position)
		if completed_events.has(number) or (once_events.any(func(event_number): return int(event_number) == number)
			and GameState.has_completed_story_event(GameState.current_stage, GameState.current_floor, number)):
			if is_instance_valid(lever):
				lever.set_story_event(0)
			if is_instance_valid(interaction):
				interaction.queue_free()
			continue
		var requirement = event_requirements.get(str(number), 0)
		var required_floor := GameState.current_floor
		var required_event: int
		if requirement is Dictionary:
			required_floor = DataLoader.floor_number(GameState.current_stage, requirement.get("floor", required_floor))
			required_event = int(requirement.get("event", 0))
		else:
			required_event = int(requirement)
		var unlock_event := int(event_unlock_requirements.get(str(number), 0))
		var location := DataLoader.location_for_stage(GameState.current_stage)
		if int(event_progress_requirements.get(str(number), number)) > maxi(1, GameState.progress_for_location(location)):
			continue
		var required_lock: Dictionary = event_lock_requirements.get(str(number), {})
		if not GameState.unlock_all_for_testing and not required_lock.is_empty() and not GameState.destroyed.has(GameState.object_id(
			GameState.current_stage, int(required_lock.floor), str(required_lock.id)
		)):
			if is_instance_valid(lever):
				lever.set_story_event(0)
			if is_instance_valid(interaction):
				interaction.remove_from_group("interactable")
				interaction.queue_free()
				event_interactions[index] = null
			continue
		if is_instance_valid(interaction) or not GameState.meets_story_requirements(
			GameState.current_stage, required_floor, required_event, 0
		) or not GameState.meets_story_requirements(
			GameState.current_stage, GameState.current_floor, 0, unlock_event
		):
			continue
		if is_instance_valid(lever):
			lever.set_story_event(number)
			continue
		interaction = STORY_SCRIPT.new()
		interaction.name = "StoryEvent%d" % number
		interaction.event_number = number
		interaction.allow_story_replay = repeat_events.any(func(event_number): return int(event_number) == number)
		interaction.require_proximity = true
		interaction.position = cell.position
		for actor in get_children():
			if actor is StoryInteraction and is_instance_valid(actor.model) and actor.position.is_equal_approx(cell.position):
				interaction.dialogue_actor = actor
				break
		var size := Vector2(cell_size.x, maxf(cell_size.y, 100.0))
		add_collision_at(interaction, size, Vector2(0, -size.y * 0.5))
		add_child(interaction)
		event_interactions[index] = interaction

func play_room_story_cue(cue: String) -> void:
	var action: Tween
	match cue:
		"desertnurseshow":
			if is_instance_valid(desert_traveller) and not is_instance_valid(desert_nurse):
				desert_nurse = STORY_SCRIPT.new() as StoryInteraction
				desert_nurse.name = "DesertNurse"
				desert_nurse.position = desert_traveller.position + Vector2(42, 0)
				desert_nurse.interaction_enabled = false
				add_character_visual(desert_nurse, "StoryNurse")
				add_child(desert_nurse)
				desert_nurse.remove_from_group("interactable")
				desert_nurse.setup_pose(-1.0)
		"desertaftershock":
			action = create_tween()
			var camera := get_viewport().get_camera_2d()
			if camera != null:
				var base_offset := camera.offset
				for offset: Vector2 in [Vector2(8, -6), Vector2(-9, 4), Vector2(4, -2), Vector2.ZERO]:
					action.tween_property(camera, "offset", base_offset + offset, 0.08)
			if is_instance_valid(desert_traveller):
				var feet := desert_traveller.position
				action.tween_property(desert_traveller, "position", feet + Vector2(-9, -9), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				action.tween_property(desert_traveller, "position", feet + Vector2(-18, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"deserttravellerleave":
			if is_instance_valid(desert_traveller):
				desert_traveller.modulate.a = 1.0
				desert_traveller.interaction_enabled = false
				desert_traveller.remove_from_group("interactable")
				var exit_x := content_origin_x - 90.0
				action = desert_traveller.walk_to(Vector2(exit_x, desert_traveller.position.y), 0.0, true)
		"desertdemonshow":
			if is_instance_valid(player) and is_instance_valid(desert_traveller) and not is_instance_valid(desert_demon):
				MusicManager.set_scene_music_suppressed(true)
				MusicManager.play_story_sound("rock.ogg")
				desert_traveller.position = desert_traveller.home_position
				desert_traveller.modulate.a = 1.0
				desert_traveller.show()
				var camera := get_viewport().get_camera_2d()
				if camera != null:
					var base_offset := camera.offset
					var earthquake := create_tween()
					for offset: Vector2 in [Vector2(10, -7), Vector2(-12, 6), Vector2(8, 5), Vector2(-7, -4), Vector2(4, 2), Vector2.ZERO]:
						earthquake.tween_property(camera, "offset", base_offset + offset, 0.08)
				desert_demon = STORY_SCRIPT.new() as StoryInteraction
				desert_demon.name = "DesertDemon"
				desert_demon.interaction_enabled = false
				desert_demon.position = desert_traveller.position
				desert_demon.modulate = Color(0.43, 0.33, 0.50, 0.0)
				add_character_visual(desert_demon, "StorySage", true)
				add_child(desert_demon)
				desert_demon.remove_from_group("interactable")
				player.facing = 1.0 if desert_demon.position.x >= player.position.x else -1.0
				desert_demon.setup_pose(-player.facing)
				action = create_tween().set_parallel()
				action.tween_property(desert_traveller, "modulate:a", 0.0, 0.48)
				action.tween_property(desert_demon, "modulate:a", 1.0, 0.48)
				action.tween_property(desert_demon, "scale", Vector2(1.22, 1.22), 0.48)
				spawn_desert_demon_smoke(desert_demon)
				action.chain().tween_interval(1.0)
		"desertdemonleave":
			if is_instance_valid(desert_demon):
				action = create_tween().set_parallel()
				action.tween_property(desert_demon, "modulate:a", 0.0, 0.5)
				action.tween_property(desert_demon, "position", desert_demon.position + Vector2(90, -50), 0.5)
				action.chain().tween_callback(desert_demon.queue_free)
		"desertholylight":
			if is_instance_valid(player):
				await play_desert_showdown()
		"grandpacome":
			if not grandpa_entrance.is_empty():
				var y := horizontal_plate_surface_y(content_origin_y + (float(grandpa_entrance.row) + 1.0) * cell_size.y)
				var grandpa := STORY_SCRIPT.new() as StoryInteraction
				grandpa.name = "Grandpa"
				grandpa.position = Vector2(content_origin_x + (float(grandpa_entrance.fromColumn) + 0.5) * cell_size.x, y)
				grandpa.interaction_enabled = false
				add_character_visual(grandpa, "StoryGrandpa")
				add_child(grandpa)
				grandpa.remove_from_group("interactable")
				grandpa.setup_pose(-1.0)
				var destination := Vector2(content_origin_x + (float(grandpa_entrance.toColumn) + 0.5) * cell_size.x, y)
				action = grandpa.walk_to(destination)
		"teacherleave":
			if is_instance_valid(teacher):
				action = teacher.play_exit_cue(cue)
		"teacherback":
			if story_bed_position != Vector2.ZERO:
				action = teacher.walk_to(story_bed_position + Vector2(210.0, 0.0), 0.65)
			else:
				action = teacher.play_exit_cue(cue)
		"playersleep":
			if is_instance_valid(player) and story_bed_position != Vector2.ZERO:
				action = player.walk_to_story_bed(story_bed_position)
		"fatherarrive":
			if is_instance_valid(father) and story_bed_position != Vector2.ZERO:
				action = father.walk_to(story_bed_position + Vector2(265.0, 0.0))
		"playerwake":
			if is_instance_valid(player) and story_bed_position != Vector2.ZERO:
				action = player.get_up_from_story_bed(story_bed_position + Vector2(200.0, 0.0))
		"moverock":
			if is_instance_valid(rescue_rock) and not GameState.is_destroyed(RESCUE_ROCK_ID):
				if is_instance_valid(player):
					player.facing = 1.0 if rescue_rock.position.x >= player.position.x else -1.0
					player.cast_story_spell()
				action = create_tween()
				action.tween_interval(0.42)
				action.tween_property(rescue_rock, "position", rescue_rock.position + rescue_rock_offset, 1.0).set_trans(Tween.TRANS_CUBIC)
				action.tween_callback(func(): GameState.mark_destroyed(RESCUE_ROCK_ID))
	if action != null:
		await action.finished
	StoryManager.finish_story_cue()

func spawn_desert_demon_smoke(actor: Node2D) -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.015, 0.008, 0.025, 0.97), Color(0.09, 0.04, 0.13, 0.0)])
	var puff := GradientTexture2D.new()
	puff.width = 40
	puff.height = 40
	puff.gradient = fade
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var smoke := CPUParticles2D.new()
	smoke.emitting = false
	smoke.amount = 60
	smoke.lifetime = 1.45
	smoke.explosiveness = 0.4
	smoke.texture = puff
	smoke.position = Vector2(0, -55)
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(15, 28)
	smoke.z_index = 10
	smoke.direction = Vector2.UP
	smoke.spread = 28.0
	smoke.gravity = Vector2(0, -8)
	smoke.initial_velocity_min = 8.0
	smoke.initial_velocity_max = 27.0
	smoke.scale_amount_min = 0.65
	smoke.scale_amount_max = 1.35
	actor.add_child(smoke)
	smoke.emitting = true

func play_desert_showdown() -> void:
	if not is_instance_valid(desert_demon) and not is_instance_valid(desert_traveller):
		return
	const SPELL_SCALE := 13.0 / preload("res://godot/scripts/spell_burst.gd").CINEMATIC_DURATION
	var light_layer := CanvasLayer.new()
	light_layer.layer = 2
	add_child(light_layer)
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(0.11, 0.075, 0.04, 0.0)
	light_layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var atmosphere := create_tween()
	atmosphere.tween_property(veil, "color:a", 0.29, 0.48)
	await atmosphere.finished
	if not is_instance_valid(player) or (not is_instance_valid(desert_demon) and not is_instance_valid(desert_traveller)):
		light_layer.queue_free()
		return
	var target := desert_demon if is_instance_valid(desert_demon) else desert_traveller
	var charge_target := target.global_position.x - player.global_position.x
	player.facing = 1.0 if charge_target >= 0.0 else -1.0
	var spell := player.cast_story_spell(true, absf(charge_target), true, SPELL_SCALE)
	atmosphere = create_tween()
	atmosphere.tween_property(veil, "color:a", 0.18, 1.14 * SPELL_SCALE)
	atmosphere.tween_interval(0.76 * SPELL_SCALE)
	atmosphere.tween_callback(func(): veil.color = Color(1.0, 0.84, 0.51, 0.26))
	atmosphere.tween_property(veil, "color:a", 0.0, 1.35 * SPELL_SCALE)
	atmosphere.tween_callback(light_layer.queue_free)
	var impact := create_tween()
	impact.tween_interval(1.9 * SPELL_SCALE)
	if is_instance_valid(desert_demon):
		var restore_duration := 0.66 * SPELL_SCALE
		impact.tween_property(desert_demon, "modulate:a", 0.0, restore_duration)
		impact.parallel().tween_property(desert_demon, "scale", Vector2.ONE, restore_duration)
		if is_instance_valid(desert_traveller):
			impact.parallel().tween_property(desert_traveller, "modulate:a", 1.0, restore_duration)
		impact.tween_callback(desert_demon.queue_free)
	var view_camera := get_viewport().get_camera_2d()
	if view_camera != null:
		var original_offset := view_camera.offset
		var tremor := create_tween()
		tremor.tween_interval(1.9 * SPELL_SCALE)
		for offset: Vector2 in [Vector2(5, -3), Vector2(-4, 2), Vector2(2, 1), Vector2.ZERO]:
			tremor.tween_property(view_camera, "offset", original_offset + offset, 0.07)
	await spell.finished
	MusicManager.stop_story_sound()

func build_rock_rescue(config: Dictionary) -> void:
	var cell: Array = config.cell
	var anchor := Vector2(
		content_origin_x + (float(cell[0]) + 0.5) * cell_size.x,
		horizontal_plate_surface_y(content_origin_y + (float(cell[1]) + 1.0) * cell_size.y)
	)

	rescue_rock_offset = Vector2(cell_size.x * float(config.get("slideCells", 1.0)), 0.0)
	rescue_rock = Node2D.new()
	rescue_rock.name = "RescueRock"
	rescue_rock.position = anchor + Vector2(27.0, 0.0)
	rescue_rock.z_index = 1
	if GameState.is_destroyed(RESCUE_ROCK_ID):
		rescue_rock.position += rescue_rock_offset
	add_child(rescue_rock)
	var rock := add_sprite(rescue_rock, "Decorations", "Frontier/RoadblockNormal")
	var rock_rect := sprite_visible_rect(rock)
	rock.scale *= 156.0 / rock_rect.size.x
	rock_rect = sprite_visible_rect(rock)
	rock.position = Vector2(-rock_rect.get_center().x, -rock_rect.end.y)

func build_backdrop(position: Vector2, signed_value: int) -> void:
	var names: Array = paths.get("decorations", [])
	var index := absi(signed_value) - 1
	if index < 0 or index >= names.size():
		return
	var node := Node2D.new()
	node.position = position
	node.z_index = -20
	add_child(node)
	var asset_name := str(names[index])
	var frame := add_sprite(node, "Decorations", asset_name)
	if asset_name == str(roof_exterior.get("windowFrame", "")):
		var scenery := DataLoader.texture("Background", str(roof_exterior.get("windowScenery", roof_exterior.get("mountains", ""))))
		if scenery != null:
			var view := Sprite2D.new()
			view.name = "WindowMountains"
			if daylight_window_base.is_empty():
				preview_scenery_daylight_on(view)
			else:
				view.material = daylight_window_material
			view.texture = scenery
			var pane_size := frame.texture.get_size() * frame.scale * Vector2(0.90, 0.81)
			var source := roof_texture_region(scenery, roof_exterior.get("windowRegion", [0, 0, 1, 1]))
			var zoom := maxf(pane_size.x / source.size.x, pane_size.y / source.size.y)
			var crop := pane_size / zoom
			view.region_enabled = true
			view.region_rect = Rect2(source.get_center() - crop * 0.5, crop)
			view.scale = Vector2.ONE * zoom
			view.z_index = -1
			node.add_child(view)

func add_sprite(parent: Node, folder: String, asset_name: String, fallback := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	if daylight_room and folder == "Decorations":
		sprite.material = daylight_room_material
	sprite.texture = DataLoader.texture(folder, asset_name)
	if sprite.texture == null:
		var image := Image.create(64, 96, false, Image.FORMAT_RGBA8)
		image.fill(fallback)
		sprite.texture = ImageTexture.create_from_image(image)
	var art_scale = asset_scales.get("%s/%s" % [folder, asset_name], GRID_ASSET_SCALE)
	if art_scale is Array and art_scale.size() == 2:
		sprite.scale = Vector2(float(art_scale[0]), float(art_scale[1]))
	else:
		sprite.scale = Vector2.ONE * float(art_scale)
	parent.add_child(sprite)
	return sprite

func sprite_visible_rect(sprite: Sprite2D) -> Rect2:
	var texture_size := sprite.texture.get_size()
	var used_rect := Rect2(Vector2.ZERO, texture_size)
	var image := sprite.texture.get_image()
	if image != null:
		var image_used_rect := image.get_used_rect()
		if image_used_rect.has_area():
			used_rect = Rect2(Vector2(image_used_rect.position), Vector2(image_used_rect.size))
	return Rect2(
		(used_rect.position - texture_size * 0.5) * sprite.scale,
		used_rect.size * sprite.scale
	)

func interaction_sprite_rect(sprite: Sprite2D) -> Rect2:
	var texture := sprite.texture
	var texture_id := texture.get_instance_id()
	if not interaction_texture_bounds.has(texture_id):
		var image := texture.get_image()
		var bounds := Rect2(Vector2.ZERO, texture.get_size())
		if image != null and not image.is_compressed():
			var used := image.get_used_rect()
			var first := used.end
			var last := used.position
			for y in range(used.position.y, used.end.y):
				for x in range(used.position.x, used.end.x):
					if image.get_pixel(x, y).a >= 0.2:
						var pixel := Vector2i(x, y)
						first = first.min(pixel)
						last = last.max(pixel + Vector2i.ONE)
			if last.x > first.x and last.y > first.y:
				bounds = Rect2(Vector2(first), Vector2(last - first))
		interaction_texture_bounds[texture_id] = bounds
	var bounds: Rect2 = interaction_texture_bounds[texture_id]
	return Rect2((bounds.position - texture.get_size() * 0.5) * sprite.scale, bounds.size * sprite.scale)

func add_collision(parent: Node, size: Vector2) -> void:
	add_collision_at(parent, size, Vector2(0, -size.y * 0.5))

func add_collision_at(parent: Node, size: Vector2, center: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	shape.position = center
	parent.add_child(shape)
