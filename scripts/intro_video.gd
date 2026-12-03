extends Control

const SKIP_DELAY_SECONDS := 10.0
const CHARACTER_SELECT_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var video_player: VideoStreamPlayer = $VideoStreamPlayer
@onready var skip_button: Button = $SkipButton

var _leaving_intro := false

func _ready() -> void:
	skip_button.visible = false
	skip_button.pressed.connect(_open_character_select)
	video_player.finished.connect(_on_video_finished)
	video_player.play()
	_show_skip_after_delay()

func _show_skip_after_delay() -> void:
	await get_tree().create_timer(SKIP_DELAY_SECONDS).timeout
	if not _leaving_intro and is_instance_valid(skip_button):
		skip_button.visible = true

func _on_video_finished() -> void:
	_open_character_select()

func _open_character_select() -> void:
	if _leaving_intro:
		return
	_leaving_intro = true
	var error := get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)
	if error != OK:
		_leaving_intro = false
		push_error("Gagal membuka halaman pemilihan karakter dan mobil: %s" % error_string(error))
