extends Area2D

@export_group("Dönme Ayarları")
## Saniyedeki dönüş açısı (derece). Eksi (-) değer ters yöne döndürür.
@export var rotation_speed: float = 360.0

@export_group("Hareket Ayarları")
## Hareket hızı (piksel / saniye)
@export var move_speed: float = 150.0
## Başlangıç konumuna göre gidilecek durak noktaları (Örn: (200,0) sağa, (200,-150) yukarı...)
@export var waypoints: Array[Vector2] = []
## true = Rota bitince başa döngü yapar (kare/daire). false = Gittiği yoldan geri döner (ping-pong).
@export var loop_path: bool = false
## Her köşede kısa bir bekleme süresi (saniye)
@export var wait_at_points: float = 0.0

var path_points: Array[Vector2] = []
var current_index: int = 0
var direction: int = 1
var wait_timer: float = 0.0


func _ready() -> void:
	add_to_group("Traps")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	# Başlangıç noktasını ve senin eklediğin durakları listeye al
	path_points.append(position)
	for offset in waypoints:
		path_points.append(position + offset)


func _physics_process(delta: float) -> void:
	# 1. Kendi etrafında sürekli dönme
	rotation_degrees += rotation_speed * delta

	# 2. Durak noktası yoksa sadece yerinde döner
	if path_points.size() < 2:
		return

	if wait_timer > 0.0:
		wait_timer -= delta
		return

	var target: Vector2 = path_points[current_index]
	position = position.move_toward(target, move_speed * delta)

	# Hedef durağa ulaştıysa bir sonraki durağa geç
	if position.distance_to(target) < 1.0:
		position = target
		wait_timer = wait_at_points
		advance_to_next_point()


func advance_to_next_point() -> void:
	if loop_path:
		current_index = (current_index + 1) % path_points.size()
	else:
		current_index += direction
		if current_index >= path_points.size():
			direction = -1
			current_index = path_points.size() - 2
		elif current_index < 0:
			direction = 1
			current_index = 1


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and body.has_method("die_and_respawn"):
		body.die_and_respawn()
