
extends CanvasLayer

@onready var fade: ColorRect = $Fade

var is_transitioning: bool = false


func _ready() -> void:
	fade.color = Color(0, 0, 0, 0)
	fade.visible = false


func fade_out() -> void:
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.6)
	await tween.finished
	fade.visible = false


func change_scene_with_fade(scene: PackedScene) -> void:
	if is_transitioning or scene == null:
		return

	is_transitioning = true
	fade.visible = true
	fade.color.a = 0.0

	var tween = create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	await tween.finished

	get_tree().change_scene_to_packed(scene)

	is_transitioning = false
	fade_out()
