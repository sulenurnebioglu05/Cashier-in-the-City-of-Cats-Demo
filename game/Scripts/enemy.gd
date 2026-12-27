extends CharacterBody2D

@export var speed: float = 400.0
@export var acceleration: float = 750.0
@export var friction: float = 900.0
@export var gravity: float = 980.0

@export_group("Takip Ayarları")
@export var detection_distance: float = 500.0
@export var lose_interest_distance: float = 750.0
@export var max_vertical_distance: float = 350.0
@export var chase_music: AudioStream
@export var chase_music_2: AudioStream

@export_group("Görsel Roman Intro Ayarları")
@export var has_intro: bool = true
@export var intro_trigger_distance: float = 250.0
## Canavar arkasını döndükten sonra cutscene girmeden önceki bekleme süresi (saniye)
@export var intro_delay: float = 2
@export var alert_sound: AudioStream

## Oyuncu soldan geliyorsa true yap (düşman sağa bakar, yani arkası dönük durur)
@export var start_facing_right: bool = true
## Az önce oluşturduğun encounter_cutscene.tscn sahnesini buraya sürükle
@export var cutscene_scene: PackedScene
## Sahne kareleri (Texture2D)
@export var cutscene_images: Array[Texture2D] = []
## Her karede yazacak hikâye metinleri
@export_multiline var cutscene_texts: Array[String] = []

@onready var enemy_sprite: AnimatedSprite2D = $AnimatedSprite2D

var player: CharacterBody2D = null
var is_chasing: bool = false
var intro_started: bool = false
var intro_finished: bool = false

var chase_player: AudioStreamPlayer
var chase_tween: Tween
var chase_player_2: AudioStreamPlayer
var chase_tween_2: Tween
var alert_player: AudioStreamPlayer


func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player") as CharacterBody2D

	chase_player = AudioStreamPlayer.new()
	chase_player.bus = "Music"
	chase_player.stream = chase_music
	add_child(chase_player)

	chase_player_2 = AudioStreamPlayer.new()
	chase_player_2.bus = "Music"
	chase_player_2.stream = chase_music_2
	add_child(chase_player_2)

	if not has_intro:
		intro_finished = true
	else:
		enemy_sprite.flip_h = start_facing_right


func _physics_process(delta: float) -> void:
	# Yerçekimi
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player") as CharacterBody2D

	# --- AŞAMA 1: GÖRSEL ROMAN INTRO HENÜZ BİTMEDİYSE ---
	if has_intro and not intro_finished:
		if is_instance_valid(player) and player.is_respawning:
			_stop_alert_sound()
			return

		velocity.x = 0.0
		move_and_slide()
		enemy_sprite.speed_scale = 1.0
		enemy_sprite.play("Idle")

		if intro_started:
			return

		if is_instance_valid(player):
			var diff_x: float = player.global_position.x - global_position.x
			var diff_y: float = abs(player.global_position.y - global_position.y)

			if abs(diff_x) <= intro_trigger_distance and diff_y <= max_vertical_distance:
				trigger_cutscene_intro(diff_x)
		return

	# --- AŞAMA 2: NORMAL KOVALAMACA ---
	if is_instance_valid(player) and not player.is_respawning:
		var diff_x: float = player.global_position.x - global_position.x
		var diff_y: float = abs(player.global_position.y - global_position.y)
		var horizontal_dist: float = abs(diff_x)

		if not is_chasing:
			if horizontal_dist <= detection_distance and diff_y <= max_vertical_distance:
				_set_chasing(true)
		else:
			if horizontal_dist > lose_interest_distance or diff_y > max_vertical_distance * 1.5:
				_set_chasing(false)

		if is_chasing:
			if horizontal_dist > 12.0:
				var direction: float = signf(diff_x)
				velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	else:
		_set_chasing(false)
		_stop_alert_sound()
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()

	# Yön kontrolü
	if velocity.x < -15.0:
		enemy_sprite.flip_h = false
	elif velocity.x > 15.0:
		enemy_sprite.flip_h = true

	# Animasyon kontrolü
	if abs(velocity.x) > 10.0 or is_chasing:
		enemy_sprite.speed_scale = clampf(abs(velocity.x) / speed, 0.6, 1.2)
		enemy_sprite.play("Walk")
	else:
		enemy_sprite.speed_scale = 1.0
		enemy_sprite.play("Idle")


func _set_chasing(active: bool) -> void:
	if is_chasing == active:
		return
	is_chasing = active

	if is_chasing:
		_start_chase_music()
	else:
		_stop_chase_music()


func _start_chase_music() -> void:
	chase_tween = _fade_in_chase_player(chase_player, chase_tween)
	chase_tween_2 = _fade_in_chase_player(chase_player_2, chase_tween_2)


func _stop_chase_music() -> void:
	chase_tween = _fade_out_chase_player(chase_player, chase_tween)
	chase_tween_2 = _fade_out_chase_player(chase_player_2, chase_tween_2)


func _fade_in_chase_player(player_node: AudioStreamPlayer, active_tween: Tween) -> Tween:
	if player_node == null or player_node.stream == null:
		return active_tween
	if active_tween:
		active_tween.kill()
	player_node.volume_db = -30.0
	if not player_node.playing:
		player_node.play()
	var new_tween := create_tween()
	new_tween.tween_property(player_node, "volume_db", 0.0, 0.8).set_ease(Tween.EASE_OUT)
	return new_tween


func _fade_out_chase_player(player_node: AudioStreamPlayer, active_tween: Tween) -> Tween:
	if player_node == null or not player_node.playing:
		return active_tween
	if active_tween:
		active_tween.kill()
	var new_tween := create_tween()
	new_tween.tween_property(player_node, "volume_db", -40.0, 1.2).set_ease(Tween.EASE_IN)
	new_tween.tween_callback(func():
		if is_instance_valid(player_node) and not is_chasing:
			player_node.stop()
	)
	return new_tween


func trigger_cutscene_intro(diff_x: float) -> void:
	intro_started = true

	# Oyuncunun hareketini kilitle ve kafasının üstünde ünlem (!) çıkar
	if is_instance_valid(player):
		player.movement_enabled = false
		if player.has_method("show_exclamation"):
			player.show_exclamation(intro_delay)

	# Eğer Inspector'dan ses atandıysa SFX kanalından çal
	if alert_sound != null:
		_stop_alert_sound()
		alert_player = AudioStreamPlayer.new()
		alert_player.bus = "SFX"
		alert_player.stream = alert_sound
		add_child(alert_player)
		alert_player.play()

	# Oyuncunun arkası dönük canavarı görüp irkilmesi için bekle
	await get_tree().create_timer(intro_delay).timeout

	if cutscene_scene != null and not cutscene_images.is_empty() and not cutscene_texts.is_empty():
		var cutscene_instance = cutscene_scene.instantiate()
		get_tree().current_scene.add_child(cutscene_instance)
		cutscene_instance.cutscene_finished.connect(_on_cutscene_finished.bind(cutscene_instance))
		cutscene_instance.start_cutscene(cutscene_images, cutscene_texts)
	else:
		# Görsel atanmadıysa sesi durdur, oyuncuya dön ve kovalamaya başla
		_stop_alert_sound()
		enemy_sprite.flip_h = diff_x >= 0.0
		if is_instance_valid(player):
			player.movement_enabled = true
		intro_finished = true
		_set_chasing(true)


func _on_cutscene_finished(cutscene_instance: Node) -> void:
	_stop_alert_sound()
	if is_instance_valid(cutscene_instance):
		cutscene_instance.queue_free()

	# Cutscene bittiğinde canavar çoktan oyuncuya dönmüş olsun
	if is_instance_valid(player):
		var diff_x: float = player.global_position.x - global_position.x
		enemy_sprite.flip_h = diff_x >= 0.0

	intro_finished = true
	_set_chasing(true)


func die() -> void:
	_stop_alert_sound()
	is_chasing = false
	if chase_player != null:
		chase_player.stop()
	if chase_player_2 != null:
		chase_player_2.stop()
	queue_free()


func _exit_tree() -> void:
	_stop_alert_sound()


func _on_damage_area_body_entered(body: Node2D) -> void:
	if has_intro and not intro_finished:
		return

	if body.is_in_group("Player"):
		body.die_and_respawn()


func _stop_alert_sound() -> void:
	if is_instance_valid(alert_player):
		alert_player.stop()
		alert_player.queue_free()
	alert_player = null
