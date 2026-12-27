extends CharacterBody2D

@export_group("Player Full Body Poses")
@export var pose_names: Array[String] = [
	" "
	
]
@export var pose_textures: Array[Texture2D] = []

# Oyuncu denetimi: tuzak algılama, çift zıplama ve güvenli yeniden doğma.
@export var move_speed: float = 450.0
@export var jump_force: float = 670.0
# Eski projede 30 px/fizik adımı kullanılıyordu. Bu, 60 FPS'de 1800 px/sn² demektir.
@export var gravity: float = 1800.0
@export var max_jump_count: int = 2
@export_group("Toggle Functions")
@export var double_jump: bool = false

var jump_count: int = 2
var movement_enabled: bool = true
var is_respawning: bool = false
var spawn_position: Vector2

@onready var player_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var particle_trails: CPUParticles2D = $ParticleTrails
@onready var death_particles: CPUParticles2D = $DeathParticles
@onready var exclamation_label: Label = find_child("ExclamationLabel", true, false) as Label


func _ready() -> void:
	# Eğer düğüm adını farklı koyduysan bile Player altındaki ilk Label'ı otomatik bulur
	if exclamation_label == null:
		for child in get_children():
			if child is Label:
				exclamation_label = child
				break

	if exclamation_label != null:
		exclamation_label.visible = false
	
	
		
	var marker := get_tree().current_scene.find_child(
		GameManager.next_spawn_point,
		true,
		false
	) as Marker2D

	if marker != null:
		spawn_position = marker.global_position
		global_position = spawn_position
	else:
		spawn_position = global_position
		push_warning(
			"Spawn noktası bulunamadı: " +
			GameManager.next_spawn_point
		)

	jump_count = max_jump_count
	
	AudioManager.play_game_music(1.5)


func _physics_process(delta: float) -> void:
	if is_respawning:
		return
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		jump_count = max_jump_count

	if movement_enabled and Input.is_action_just_pressed("Jump"):
		if is_on_floor():
			jump()
			if double_jump:
				jump_count -= 1
		elif double_jump and jump_count > 0:
			jump()
			jump_count -= 1

	# Projede Left/Right girişleri tanımlı; ui_left/ui_right yerine bunları kullan.
	var axis := Input.get_axis("Left", "Right") if movement_enabled else 0.0
	velocity.x = axis * move_speed
	move_and_slide()

	# Sahne altına düşen oyuncu kilitlenmesin (piksel cinsinden alt sınır).
	if global_position.y > 1800.0:
		die_and_respawn()

func _process(_delta: float) -> void:
	if is_respawning:
		particle_trails.emitting = false
		return
	player_animations()
	if velocity.x < 0.0:
		player_sprite.flip_h = true
	elif velocity.x > 0.0:
		player_sprite.flip_h = false

func jump() -> void:
	velocity.y = -jump_force
	AudioManager.jump_sfx.play()
	jump_tween()

func player_animations() -> void:
	particle_trails.emitting = false
	if is_on_floor():
		if abs(velocity.x) > 0.0:
			particle_trails.emitting = true
			player_sprite.play("Walk", 1.5)
		else:
			player_sprite.play("Idle")
	else:
		player_sprite.play("Jump")

func die_and_respawn() -> void:
	if is_respawning:
		return
	is_respawning = true
	movement_enabled = false
	velocity = Vector2.ZERO
	AudioManager.death_sfx.play()
	death_particles.restart()
	death_particles.emitting = true
	var tween := create_tween()
	tween.tween_property(player_sprite, "scale", Vector2.ZERO, 0.15)
	tween.parallel().tween_property(player_sprite, "position", Vector2.ZERO, 0.15)
	await tween.finished
	global_position = spawn_position
	await get_tree().create_timer(0.3).timeout
	player_sprite.scale = Vector2.ZERO
	player_sprite.position = Vector2.ZERO
	var respawn_tween := create_tween()
	respawn_tween.tween_property(player_sprite, "scale", Vector2.ONE, 0.15)
	respawn_tween.parallel().tween_property(player_sprite, "position", Vector2(0, -48), 0.15)
	if AudioManager.respawn_sfx.stream != null:
		AudioManager.respawn_sfx.play()
	await respawn_tween.finished
	jump_count = max_jump_count
	movement_enabled = true
	is_respawning = false

func jump_tween() -> void:
	if is_respawning:
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.7, 1.4), 0.1)
	tween.tween_property(self, "scale", Vector2.ONE, 0.1)

func _on_collision_body_entered(body: Node2D) -> void:
	if body.is_in_group("Traps"):
		die_and_respawn()


func show_exclamation(duration: float = 2.0) -> void:
	if exclamation_label == null:
		return

	# Sahnedeki senin ayarladığın başlangıç konumunu koru
	var start_pos: Vector2 = exclamation_label.position
	exclamation_label.visible = true
	exclamation_label.scale = Vector2.ZERO

	# Zıplayarak büyüme ve hafif yukarı süzülme animasyonu
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(exclamation_label, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(exclamation_label, "position:y", start_pos.y - 12.0, 0.25).set_ease(Tween.EASE_OUT)

	await tween.finished

	# Normal boyuta otur
	var settle_tween := create_tween()
	settle_tween.tween_property(exclamation_label, "scale", Vector2(1.0, 1.0), 0.1)

	# Süre bitince tekrar gizle ve eski konumuna geri al
	await get_tree().create_timer(maxf(0.1, duration - 0.35)).timeout
	if is_instance_valid(exclamation_label):
		exclamation_label.visible = false
		exclamation_label.position = start_pos
