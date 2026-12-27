extends Control

@onready var score_texture = %Score/ScoreTexture
@onready var score_label = %Score/ScoreLabel

func _process(_delta):
	# Set the score label text to the score variable in game maanger script
	score_label.text = "x %d" % GameManager.score

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		var dialogue_ui = get_node_or_null("/root/DialogueUI")
		if dialogue_ui and dialogue_ui.dialogue_active:
			return # Diyalog okunurken yanlışlıkla yeniden başlamasın
			
		GameManager.restart_current_level()
