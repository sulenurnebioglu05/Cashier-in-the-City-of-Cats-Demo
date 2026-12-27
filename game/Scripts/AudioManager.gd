extends Node

@export_group("Müzik Dosyaları")
@export var menu_music_stream: AudioStream
@export var game_music_stream: AudioStream

@export_group("Ses Efektleri (SFX)")
@export var jump_stream: AudioStream
@export var death_stream: AudioStream
@export var respawn_stream: AudioStream
@export var coin_pickup_stream: AudioStream
@export var level_complete_stream: AudioStream

var bgm_player: AudioStreamPlayer
var bgm_tween: Tween
var current_track_type: String = "" # "menu" veya "game"
var is_bgm_muted_by_zone: bool = false

# Scriptlerin doğrudan .play() ile çağırdığı oynatıcılar:
var jump_sfx: AudioStreamPlayer
var death_sfx: AudioStreamPlayer
var respawn_sfx: AudioStreamPlayer
var coin_pickup_sfx: AudioStreamPlayer
var level_complete_sfx: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Music"
	add_child(bgm_player)

	jump_sfx = _create_sfx_player(jump_stream)
	death_sfx = _create_sfx_player(death_stream)
	respawn_sfx = _create_sfx_player(respawn_stream)
	coin_pickup_sfx = _create_sfx_player(coin_pickup_stream)
	level_complete_sfx = _create_sfx_player(level_complete_stream)


func _create_sfx_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.stream = stream
	add_child(player)
	return player


# --- MÜZİK KONTROLLERİ ---

func play_menu_music(fade_duration: float = 1.0) -> void:
	is_bgm_muted_by_zone = false
	_switch_music(menu_music_stream, "menu", fade_duration)


func play_game_music(fade_duration: float = 1.5) -> void:
	if is_bgm_muted_by_zone:
		return
	_switch_music(game_music_stream, "game", fade_duration)
	
func play_custom_music(new_stream: AudioStream, fade_duration: float = 1.0) -> void:
	if new_stream == null:
		return
	is_bgm_muted_by_zone = false
	_switch_music(new_stream, "custom", fade_duration)


func _switch_music(new_stream: AudioStream, track_type: String, fade_duration: float) -> void:
	if new_stream == null:
		return
	if bgm_player.stream == new_stream and bgm_player.playing and not bgm_player.stream_paused:
		return

	if bgm_tween:
		bgm_tween.kill()

	current_track_type = track_type
	bgm_player.stream = new_stream
	bgm_player.stream_paused = false
	bgm_player.volume_db = -40.0
	bgm_player.play()

	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm_player, "volume_db", 0.0, fade_duration).set_ease(Tween.EASE_OUT)


# Sınır 1'den geçince müziği yavaşça kısar ve duraklatır
func fade_out_and_pause_bgm(fade_duration: float = 2.0) -> void:
	is_bgm_muted_by_zone = true
	if bgm_player == null or not bgm_player.playing:
		return

	if bgm_tween:
		bgm_tween.kill()

	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm_player, "volume_db", -40.0, fade_duration).set_ease(Tween.EASE_IN)
	await bgm_tween.finished
	if is_bgm_muted_by_zone:
		bgm_player.stream_paused = true


# Sınır 2'den geçince müziği kaldığı yerden geri açar
func resume_bgm(fade_duration: float = 2.0) -> void:
	is_bgm_muted_by_zone = false
	if bgm_player == null or game_music_stream == null:
		return

	if bgm_tween:
		bgm_tween.kill()

	if current_track_type != "game":
		bgm_player.stream = game_music_stream
		current_track_type = "game"

	bgm_player.volume_db = -40.0
	bgm_player.stream_paused = false
	if not bgm_player.playing:
		bgm_player.play()

	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm_player, "volume_db", 0.0, fade_duration).set_ease(Tween.EASE_OUT)


# --- AYARLAR MENÜSÜ SES KONTROLÜ (0.0 ile 1.0 arası değer alır) ---

func set_bus_volume(bus_name: String, linear_value: float) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return
	AudioServer.set_bus_mute(bus_idx, linear_value <= 0.001)
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_value, 0.001)))
	
func stop_music() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
	is_bgm_muted_by_zone = false
