extends Control

@export var first_level_scene: PackedScene


func _ready() -> void:
	AudioManager.stop_music()
	get_tree().paused = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Settings.pressed.connect(open_settings)
	$Exit.pressed.connect(_on_exit_pressed)
	AudioManager.play_menu_music()


func _on_new_game_button_pressed() -> void:
	GameManager.score = 0
	GameManager.paid_doors.clear()
	GameManager.collected_coins.clear()
	GameManager.next_spawn_point = "SpawnPoint"
	GameManager.current_level_path = "res://Scenes/Levels/Level_01.tscn"

	if first_level_scene != null:
		SceneTransition.change_scene_with_fade(load("res://Scenes/Prefabs/Intro.tscn"))
	else:
		push_warning("İlk bölüm sahnesi atanmamış!")


func open_settings() -> void:
	get_tree().change_scene_to_file("res://Scenes/Prefabs/Settings.tscn")


func _on_exit_button_pressed() -> void:
	get_tree().quit()


func _on_exit_pressed() -> void:
	get_tree().quit()
