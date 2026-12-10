extends Control

const PORTRAIT_DIR := "res://Resources/Sprites/Story"
const SIDE_PADDING := 0.0
const CHAT_WIDTH := 480.0
const PORTRAIT_WIDTH := 360.0
const INACTIVE_PORTRAIT_ALPHA := 0.35
const SPEAKER_DISPLAY_NAMES := {
	"frontier_shopkeeper": "絲綢商人",
	"frontierguardportrait-v8": "官兵",
	"baby": "小雁",
	"apothecary_bandaged_v20": "水鏡",
}
const PORTRAIT_ALIASES := {
	"sage": "sage-silk-road-traveler-v4",
	"shopkeeper": "shopkeeper-portrait-matched",
	"player": "player-adult-black-haiqing",
	"player-adult": "player-adult-black-haiqing",
	"player-adult-hood": "player-adult-black-haiqing",
	"player-adult-hood-v2": "player-adult-black-haiqing",
	"player-adult-white-hood": "player-adult-black-haiqing",
	"ghostmaria": "mariaghost",
	"rosia": "apothecary_bandaged_v20",
	"rosiasad": "apothecary_bandaged_v20",
	"rosiahope": "apothecary_bandaged_v20",
	"nursekid": "moonkid-soft-v3",
	"moonkid": "moonkid-soft-v3",
	"moonkid-soft": "moonkid-soft-v3",
	"moon": "moon-soft",
	"playerdad": "father",
	"soilder": "frontierguardportrait-v8",
	"soldier": "frontierguardportrait-v8",
	"frontierguardportrait": "frontierguardportrait-v8",
	"frontierguardportrait-v2": "frontierguardportrait-v8",
	"frontierguardportrait-v3": "frontierguardportrait-v8",
	"frontierguardportrait-v4": "frontierguardportrait-v8",
	"frontierguardportrait-v5": "frontierguardportrait-v8",
	"frontierguardportrait-v6": "frontierguardportrait-v8",
	"frontierguardportrait-v7": "frontierguardportrait-v8",
	"teachernpc": "scout",
}

@onready var left_portrait: TextureRect = $LeftPortrait
@onready var right_portrait: TextureRect = $RightPortrait
@onready var chat_background: Panel = $ChatBackground
@onready var panel: PanelContainer = $Panel
@onready var speaker: Label = $Panel/Margin/VBox/Speaker
@onready var dialogue: RichTextLabel = $Panel/Margin/VBox/Dialogue

var portrait_paths: Dictionary = {}
var compact_dialogue := false

func _ready() -> void:
	right_portrait.flip_h = true
	_index_portraits()
	StoryManager.opened.connect(func(): visible = true)
	StoryManager.closed.connect(_close)
	StoryManager.compact_dialogue_changed.connect(_set_compact_dialogue)
	panel.resized.connect(_sync_compact_background)
	StoryManager.dialogue_paused.connect(func(): visible = false)
	StoryManager.line_changed.connect(show_line)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_line(name: String, text: String, left_name: String, right_name: String, subtitle_y: float) -> void:
	visible = true
	if compact_dialogue:
		panel.anchor_top = subtitle_y
		panel.anchor_bottom = subtitle_y
		panel.offset_top = -panel.size.y * 0.5
		panel.offset_bottom = panel.size.y * 0.5
	dialogue.text = text
	var active_key := _portrait_key(name)
	speaker.text = SPEAKER_DISPLAY_NAMES.get(active_key, name)
	var left_key := _portrait_key(left_name)
	var right_key := _portrait_key(right_name)
	left_portrait.texture = _portrait_texture(left_key)
	right_portrait.texture = _portrait_texture(right_key)
	var show_left := left_portrait.texture != null
	var show_right := right_portrait.texture != null
	var left_active := show_left and _portrait_matches_speaker(left_key, active_key)
	var right_active := show_right and _portrait_matches_speaker(right_key, active_key)
	if not left_active and not right_active:
		left_active = show_left
		right_active = not left_active and show_right
	left_portrait.visible = show_left and not compact_dialogue
	right_portrait.visible = show_right and not compact_dialogue
	left_portrait.modulate = Color.WHITE if left_active else Color(1.0, 1.0, 1.0, INACTIVE_PORTRAIT_ALPHA)
	right_portrait.modulate = Color.WHITE if right_active else Color(1.0, 1.0, 1.0, INACTIVE_PORTRAIT_ALPHA)
	_layout_dialogue(show_left, show_right)

func _portrait_matches_speaker(portrait: String, speaker_key: String) -> bool:
	if portrait == speaker_key:
		return true
	match speaker_key:
		"apothecary_bandaged_v20": return portrait == "apothecary_bandaged_solemn_v2"
		"player-adult-black-haiqing": return portrait in ["playerkid", "playercry", "playersad", "playersurprise"]
		_: return false

func _index_portraits() -> void:
	for filename in ResourceLoader.list_directory(PORTRAIT_DIR):
		if filename.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			portrait_paths[filename.get_basename().to_lower()] = "%s/%s" % [PORTRAIT_DIR, filename]

func _portrait_key(portrait_name: String) -> String:
	var key := portrait_name.strip_edges().to_lower()
	return str(PORTRAIT_ALIASES.get(key, key))

func _portrait_texture(key: String) -> Texture2D:
	var path := str(portrait_paths.get(key, ""))
	return load(path) as Texture2D if not path.is_empty() else null

func _layout_dialogue(show_left: bool, show_right: bool) -> void:
	var chat_half_width := CHAT_WIDTH * 0.5
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -chat_half_width
	panel.offset_right = chat_half_width
	if compact_dialogue:
		_sync_compact_background()
		return
	chat_background.anchor_left = 0.0
	chat_background.anchor_right = 1.0
	chat_background.offset_left = 0.0
	chat_background.offset_right = 0.0
	chat_background.anchor_top = 1.0
	chat_background.anchor_bottom = 1.0
	chat_background.offset_top = -185.0
	chat_background.offset_bottom = 0.0
	if show_left:
		left_portrait.anchor_left = 0.5
		left_portrait.anchor_right = 0.5
		left_portrait.offset_right = -chat_half_width - SIDE_PADDING
		left_portrait.offset_left = left_portrait.offset_right - PORTRAIT_WIDTH
	if show_right:
		right_portrait.anchor_left = 0.5
		right_portrait.anchor_right = 0.5
		right_portrait.offset_left = chat_half_width + SIDE_PADDING
		right_portrait.offset_right = right_portrait.offset_left + PORTRAIT_WIDTH

func _set_compact_dialogue(enabled: bool) -> void:
	compact_dialogue = enabled
	var vertical_anchor := 0.5 if enabled else 1.0
	panel.anchor_top = vertical_anchor
	panel.anchor_bottom = vertical_anchor
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH if enabled else Control.GROW_DIRECTION_BEGIN
	panel.offset_top = 0.0 if enabled else -185.0
	panel.offset_bottom = 0.0
	dialogue.custom_minimum_size.y = 0.0 if enabled else 85.0
	var margin := $Panel/Margin as MarginContainer
	margin.add_theme_constant_override("margin_left", 12 if enabled else -5)
	margin.add_theme_constant_override("margin_right", 12 if enabled else 0)
	margin.add_theme_constant_override("margin_bottom", 8 if enabled else 0)
	_layout_dialogue(left_portrait.texture != null, right_portrait.texture != null)

func _sync_compact_background() -> void:
	if not compact_dialogue:
		return
	chat_background.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chat_background.position = panel.position
	chat_background.size = panel.size

func _close() -> void:
	visible = false
	_set_compact_dialogue(false)
	left_portrait.texture = null
	right_portrait.texture = null
	left_portrait.visible = false
	right_portrait.visible = false
