extends Control

var active_settings: Node = null


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	if not $MainMenuButton.pressed.is_connected(go_to_main_menu):
		$MainMenuButton.pressed.connect(go_to_main_menu)
	if not $ResumeButton.pressed.is_connected(resume_game):
		$ResumeButton.pressed.connect(resume_game)
	if not $ExitButton.pressed.is_connected(exit_game):
		$ExitButton.pressed.connect(exit_game)
	if not $SettingsButton.pressed.is_connected(open_settings):
		$SettingsButton.pressed.connect(open_settings)


func _unhandled_key_input(event):
	if event.pressed and event.keycode == KEY_ESCAPE:
		if active_settings != null:
			close_settings()
		elif visible:
			resume_game()
		else:
			# Diyalog aktifken pause menü açılmasın
			var dialogue_ui = get_node_or_null("/root/DialogueUI")
			if dialogue_ui and dialogue_ui.get("dialogue_active"):
				return
			pause_game()


func pause_game():
	show()
	get_tree().paused = true
	for node in get_tree().get_nodes_in_group("hud"):
		node.visible = false


func resume_game():
	close_settings()
	hide()
	get_tree().paused = false
	for node in get_tree().get_nodes_in_group("hud"):
		node.visible = true


func restart_level():
	hide()
	GameManager.restart_current_level()


func go_to_main_menu():
	var tree := get_tree()
	if tree == null:
		return
	tree.paused = false
	AudioManager.stop_music()
	AudioManager.is_bgm_muted_by_zone = false
	tree.change_scene_to_file("res://Scenes/Prefabs/main_menu.tscn")


func exit_game():
	get_tree().quit()


func _on_resume_button_pressed() -> void:
	resume_game()


func _on_main_menu_button_pressed() -> void:
	go_to_main_menu()


func open_settings() -> void:
	if active_settings != null:
		return
	var settings_scene = preload("res://Scenes/Prefabs/Settings.tscn")
	active_settings = settings_scene.instantiate()
	add_child(active_settings)
	active_settings.back_pressed.connect(close_settings)


func close_settings() -> void:
	if active_settings != null:
		active_settings.queue_free()
		active_settings = null
