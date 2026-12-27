
extends Area2D

@export_file("*.tscn") var next_scene_path: String
@export var target_spawn_point: String = "FromLevel1"
@export var required_points: int = 2
@export var door_id: String = "Level1_To_Level2"

#kapı için ibb akbil sesleri
@export var success_sfx: AudioStream
@export var failure_sfx: AudioStream

var changing_scene: bool = false
#yetersiz bakiyede çıkan yazı
@onready var message_label: Label = $MessageLabel

func _on_body_entered(body: Node2D) -> void:
	if changing_scene or not body.is_in_group("Player"):
		return

	if next_scene_path.is_empty():
		push_warning("Kapıda sonraki bölüm yolu atanmamış.")
		return

	if not GameManager.pay_door(door_id, required_points):
		if failure_sfx != null:
			var fail_player = AudioStreamPlayer.new()
			add_child(fail_player)
			fail_player.stream = failure_sfx
			fail_player.finished.connect(fail_player.queue_free)
			fail_player.play()
			
			show_door_message()

		print("Yeterli para yok! Gerekli para: ", required_points)
		return

	changing_scene = true

	if success_sfx != null: AudioManager.level_complete_sfx.stream = success_sfx
	AudioManager.level_complete_sfx.play()

	GameManager.next_spawn_point = target_spawn_point
	GameManager.current_level_path = next_scene_path

	get_tree().call_deferred(
		"change_scene_to_file",
		next_scene_path
	)

#Yetersiz bakiyede çıkan yazının süresi
func show_door_message():
	message_label.text = str(required_points) + " paraya ihtiyacın var!!"
	message_label.show()

	await get_tree().create_timer(5.0).timeout

	message_label.hide()
