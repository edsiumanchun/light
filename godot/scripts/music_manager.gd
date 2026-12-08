extends Node

signal mute_changed(muted: bool)

const AUDIO_DIR := "res://Resources/Audios"
const AMBIENCE_DIR := "res://Resources/BGM"
const PLAYBACK_VOLUME := 0.5

var player: AudioStreamPlayer
var current_track := ""
var ambience: AudioStreamPlayer
var story_sound: AudioStreamPlayer
var ambience_fade: Tween
var scene_music_suppressed := false

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.name = "MusicPlayer"
	add_child(player)
	ambience = AudioStreamPlayer.new()
	ambience.name = "AmbiencePlayer"
	add_child(ambience)
	story_sound = AudioStreamPlayer.new()
	story_sound.name = "StorySoundPlayer"
	story_sound.volume_db = -10.0
	add_child(story_sound)
	player.finished.connect(_on_track_finished)
	_apply_mute()
	# Provide music even on floors whose migrated JSON has no Audio entry.
	play_track("bgm")

func play_story_sound(filename: String) -> void:
	var stream := load("%s/%s" % [AMBIENCE_DIR, filename]) as AudioStream
	if stream != null:
		story_sound.stream = stream
		story_sound.play()

func stop_story_sound() -> void:
	story_sound.stop()

func set_ambience(track_name: String, volume_db := -10.0) -> void:
	if ambience_fade != null and ambience_fade.is_valid():
		ambience_fade.kill()
	if track_name.is_empty():
		if not ambience.playing:
			return
		ambience_fade = create_tween()
		ambience_fade.tween_property(ambience, "volume_db", -45.0, 0.45)
		ambience_fade.tween_callback(ambience.stop)
		return
	var path := "%s/%s.wav" % [AMBIENCE_DIR, track_name]
	if ambience.stream == null or ambience.stream.resource_path != path:
		var stream := load(path) as AudioStreamWAV
		if stream == null:
			return
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ambience.stream = stream
	if not ambience.playing:
		ambience.volume_db = -34.0
		ambience.play()
	ambience_fade = create_tween()
	ambience_fade.tween_property(ambience, "volume_db", volume_db, 0.55)

func play_track(track_name: String) -> void:
	if track_name.is_empty() or track_name == current_track:
		if not player.playing and player.stream != null:
			player.play()
		return
	var path := "%s/%s.wav" % [AUDIO_DIR, track_name]
	if not ResourceLoader.exists(path):
		path = "%s/%s.mp3" % [AUDIO_DIR, track_name]
	if not ResourceLoader.exists(path):
		push_warning("Missing music track: " + path)
		return
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Unable to load music track: " + path)
		return
	if stream is AudioStreamWAV:
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	current_track = track_name
	player.stream = stream
	player.play()

func set_muted(value: bool) -> void:
	if GameState.music_muted == value:
		return
	GameState.music_muted = value
	GameState.save_game()
	_apply_mute()
	mute_changed.emit(value)

func toggle_muted() -> void:
	set_muted(not GameState.music_muted)

func is_muted() -> bool:
	return GameState.music_muted

func set_scene_music_suppressed(value: bool) -> void:
	scene_music_suppressed = value
	_apply_mute()

func _apply_mute() -> void:
	# Keep playback running silently so unmuting resumes immediately.
	player.volume_db = -80.0 if GameState.music_muted or scene_music_suppressed else linear_to_db(PLAYBACK_VOLUME)

func _on_track_finished() -> void:
	if player.stream != null:
		player.play()
