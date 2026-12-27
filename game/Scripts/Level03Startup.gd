extends Node2D

# F6 ile sahne tek başına açıldığında kamera ve oyuncunun başlangıç konumu.
@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var spawn_point: Marker2D = $Level/SpawnPoint

func _ready() -> void:
	player.global_position = spawn_point.global_position
	camera.enabled = true
	camera.make_current()
	camera.reset_smoothing()
