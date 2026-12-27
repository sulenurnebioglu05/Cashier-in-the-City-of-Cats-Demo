extends Area2D

@export var good_ending_scene: PackedScene
@export var bad_ending_scene: PackedScene
@export var secret_ending_scene: PackedScene

var triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if triggered:
		return

	if body.is_in_group("Player") or body.name == "Player":
		triggered = true
		GameManager.stop_game_timer()

		if GameManager.secret_ending_unlocked:
			if secret_ending_scene != null:
				SceneTransition.change_scene_with_fade(secret_ending_scene)
			else:
				push_error("GameFinishZone: Secret Ending sahnesi atanmamış!")
		elif GameManager.is_time_up:
			if bad_ending_scene != null:
				SceneTransition.change_scene_with_fade(bad_ending_scene)
			else:
				push_error("GameFinishZone: Bad Ending sahnesi atanmamış!")
		else:
			if good_ending_scene != null:
				SceneTransition.change_scene_with_fade(good_ending_scene)
			else:
				push_error("GameFinishZone: Good Ending sahnesi atanmamış!")
