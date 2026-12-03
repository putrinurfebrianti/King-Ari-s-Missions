extends Node

const UI_CLICK_SOUND_PATH := "res://assets/audio/pilih_mobil.mp3"
const TYPEWRITER_SOUND_PATH := "res://assets/audio/suara_ketikan_keyboard.mp3"
const MISSION_FAILED_SOUND_PATH := "res://assets/audio/suara_misi_gagal.mp3"

var master_volume: float = 0.8
var sfx_volume: float = 1.0
var is_muted: bool = false
var _ui_click_player: AudioStreamPlayer
var _typewriter_player: AudioStreamPlayer
var _mission_failed_player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(0, is_muted)
	_ui_click_player = _create_audio_player(UI_CLICK_SOUND_PATH)
	_typewriter_player = _create_audio_player(TYPEWRITER_SOUND_PATH)
	_mission_failed_player = _create_audio_player(MISSION_FAILED_SOUND_PATH)
	if _typewriter_player and _typewriter_player.stream is AudioStreamMP3:
		(_typewriter_player.stream as AudioStreamMP3).loop = true
	_update_effect_audio()

func _create_audio_player(stream_path: String) -> AudioStreamPlayer:
	var stream := load(stream_path) as AudioStream
	if not stream:
		push_error("Audio efek gagal dimuat: %s" % stream_path)
		return null

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_update_effect_audio()
	_update_vehicle_audio()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_update_effect_audio()
	_update_vehicle_audio()

func set_muted(muted: bool) -> void:
	is_muted = muted
	AudioServer.set_bus_mute(0, is_muted)
	_update_effect_audio()
	_update_vehicle_audio()

func get_vehicle_audio_volume_db() -> float:
	var volume := master_volume * sfx_volume
	if is_muted or volume <= 0.0:
		return -80.0
	return linear_to_db(volume)

func play_ui_click() -> void:
	if not _ui_click_player:
		return
	if _ui_click_player.playing:
		_ui_click_player.stop()
	_ui_click_player.play()

func play_typewriter_sound() -> void:
	if _typewriter_player and not _typewriter_player.playing:
		_typewriter_player.play()

func stop_typewriter_sound() -> void:
	if _typewriter_player and _typewriter_player.playing:
		_typewriter_player.stop()

func play_mission_failed_sound() -> void:
	if not _mission_failed_player:
		return
	if _mission_failed_player.playing:
		_mission_failed_player.stop()
	_mission_failed_player.play()

func _update_effect_audio() -> void:
	var volume_db := get_vehicle_audio_volume_db()
	if _ui_click_player:
		_ui_click_player.volume_db = volume_db
	if _typewriter_player:
		_typewriter_player.volume_db = volume_db
	if _mission_failed_player:
		_mission_failed_player.volume_db = volume_db

func _update_vehicle_audio() -> void:
	for vehicle in get_tree().get_nodes_in_group("player_car"):
		if vehicle.has_method("apply_audio_settings"):
			vehicle.apply_audio_settings()
