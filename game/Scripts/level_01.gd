extends Node2D


func _ready() -> void:
	AudioManager.play_game_music()
	GameManager.start_game_timer()
