
extends Area2D

@export_file("*.tscn") var next_scene_path: String
@export var target_spawn_point: String = "FromLevel2"

var changing_scene: bool = false

func _on_body_entered(body: Node2D) -> void:
	if changing_scene or not body.is_in_group("Player"):
		return

	if next_scene_path.is_empty():
		push_warning("Kapıda sonraki bölüm yolu atanmamış.")
		return

	changing_scene = true

	GameManager.next_spawn_point = target_spawn_point
	GameManager.current_level_path = next_scene_path

	AudioManager.level_complete_sfx.play()

	get_tree().call_deferred(
		"change_scene_to_file",
		next_scene_path
	)
