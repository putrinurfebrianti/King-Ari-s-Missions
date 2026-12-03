extends Node3D

signal animation_finished

@onready var shovel: Node3D = $Shovel

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(shovel, "rotation:x", -0.8, 0.4)
	tween.tween_property(shovel, "position:y", 0.15, 0.35)
	tween.tween_property(shovel, "position:y", 0.8, 0.35)
	tween.tween_callback(animation_finished.emit)
