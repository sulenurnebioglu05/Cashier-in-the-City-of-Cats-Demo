extends Area2D

@export var amplitude := 4
@export var frequency := 5
@export var coin_id: String = ""

var time_passed = 0
var initial_position := Vector2.ZERO


func _ready():
	# Coin'in sahnede koyduğun konumunu en başta kaydet (artık yukarı kaymayacak)
	initial_position = position

	# Eğer Inspector'dan özel bir ID girmediysen, sahne ve konumuna göre otomatik benzersiz ID oluştur
	if coin_id.is_empty():
		var scene_name := get_tree().current_scene.name
		coin_id = "%s_%s_%d_%d" % [scene_name, name, int(global_position.x), int(global_position.y)]

	if GameManager.is_coin_collected(coin_id):
		queue_free()
		return


func _process(delta):
	coin_hover(delta)


func coin_hover(delta):
	time_passed += delta
	var new_y = initial_position.y + amplitude * sin(frequency * time_passed)
	position.y = new_y


func _on_body_entered(body):
	if body.is_in_group("Player"):
		AudioManager.coin_pickup_sfx.play()
		GameManager.collect_coin(coin_id)

		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ZERO, 0.1)
		await tween.finished
		queue_free()
