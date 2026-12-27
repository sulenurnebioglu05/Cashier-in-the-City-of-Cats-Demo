extends CanvasLayer

@onready var time_label: Label = $TimeLabel


func _process(_delta: float) -> void:
	if time_label == null:
		return

	time_label.text = "Süre: " + GameManager.get_formatted_time()

	# Süre bittiğinde yazı dikkat çekmesi için kırmızıya dönsün
	if GameManager.is_time_up:
		time_label.modulate = Color.RED
	else:
		time_label.modulate = Color.WHITE
