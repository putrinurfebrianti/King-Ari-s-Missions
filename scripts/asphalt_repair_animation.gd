extends Node3D

signal animation_finished

@onready var bucket: Node3D = $Bucket
@onready var asphalt: MeshInstance3D = $Asphalt
@onready var tamper: Node3D = $Tamper

func _ready() -> void:
	asphalt.scale = Vector3.ZERO
	var tween := create_tween()
	tween.tween_property(bucket, "rotation:z", -0.9, 0.55)
	tween.parallel().tween_property(asphalt, "scale", Vector3.ONE, 0.65)
	tween.tween_property(bucket, "rotation:z", 0.0, 0.35)
	for _strike in range(3):
		tween.tween_property(tamper, "position:y", 0.25, 0.18)
		tween.tween_property(tamper, "position:y", 0.65, 0.18)
	tween.tween_interval(0.92)
	tween.tween_callback(animation_finished.emit)
