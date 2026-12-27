extends Node2D

var score: int = 0

# Bölüme girerken oyuncunun yerleşeceği nokta
var next_spawn_point: String = "SpawnPoint"

# Adds 1 to score variable
func add_score():
	score += 1

# Loads next level
func load_next_level(next_scene: PackedScene):
	get_tree().change_scene_to_packed(next_scene)
	# Yeni sahne yüklendikten hemen sonra başlangıç durumunu yedekle
	await get_tree().process_frame
	save_level_start_snapshot()

# --- BÖLÜM BAŞLANGIÇ YEDEĞİ VE YENİDEN BAŞLATMA ---
var level_start_snapshot: Dictionary = {}

# Bölüm ilk yüklendiğinde o anki durumu yedekler
func save_level_start_snapshot() -> void:
	level_start_snapshot = {
		"score": score,
		"paid_doors": paid_doors.duplicate(),
		"collected_coins": collected_coins.duplicate(),
		"npc_correct_counts": npc_correct_counts.duplicate(),
		"rewarded_npcs": rewarded_npcs.duplicate()
	}
	print("Bölüm başlangıç durumu yedeklendi. Başlangıç Puanı: ", score)

# Bölümü sıfırlayıp en baştan başlatır
func restart_current_level() -> void:
	if not level_start_snapshot.is_empty():
		score = level_start_snapshot["score"]
		paid_doors = level_start_snapshot["paid_doors"].duplicate()
		collected_coins = level_start_snapshot["collected_coins"].duplicate()
		npc_correct_counts = level_start_snapshot["npc_correct_counts"].duplicate()
		rewarded_npcs = level_start_snapshot["rewarded_npcs"].duplicate()
	else:
		# Eğer 1. bölümdeyse ve henüz snapshot alınmadıysa her şeyi sıfırla
		score = 0
		paid_doors.clear()
		collected_coins.clear()
		npc_correct_counts.clear()
		rewarded_npcs.clear()

	# Eğer diyalog penceresi açıksa güvenli şekilde kapat
	var dialogue_ui = get_node_or_null("/root/DialogueUI")
	if dialogue_ui and dialogue_ui.dialogue_active:
		dialogue_ui.end_dialogue()

	get_tree().paused = false
	get_tree().reload_current_scene()

func spend_points(amount: int) -> bool:
	if score >= amount:
		score -= amount
		return true

	return false

var paid_doors: Array[String] = []

func has_paid(door_id: String) -> bool:
	return paid_doors.has(door_id)

func pay_door(door_id: String, amount: int) -> bool:
	if has_paid(door_id):
		return true
	if spend_points(amount):
		paid_doors.append(door_id)
		return true
	return false

# Oyuncunun bulunduğu bölümün dosya yolunu tutar
var current_level_path: String = "res://Level1.tscn"

# Toplanan paraları kaydetme özelliği
var collected_coins: Array[String] = []

func is_coin_collected(coin_id: String) -> bool:
	return collected_coins.has(coin_id)

func collect_coin(coin_id: String) -> void:
	if not collected_coins.has(coin_id):
		collected_coins.append(coin_id)
		add_score()

# --- NPC İLİŞKİ SİSTEMİ ---
var npc_correct_counts: Dictionary = {}
var rewarded_npcs: Array[String] = []

func add_npc_correct_count(npc_id: String) -> void:
	var current = npc_correct_counts.get(npc_id, 0)
	npc_correct_counts[npc_id] = current + 1
	print(npc_id, " doğru cevap sayacı: ", npc_correct_counts[npc_id])

func get_npc_correct_count(npc_id: String) -> int:
	return npc_correct_counts.get(npc_id, 0)

func has_npc_rewarded(npc_id: String) -> bool:
	return rewarded_npcs.has(npc_id)

func mark_npc_rewarded(npc_id: String) -> void:
	if not rewarded_npcs.has(npc_id):
		rewarded_npcs.append(npc_id)

# Ayarlar, ses ayarı
func set_sound_enabled(enabled: bool) -> void:
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_bus, not enabled)

func is_sound_enabled() -> bool:
	var master_bus = AudioServer.get_bus_index("Master")
	return not AudioServer.is_bus_mute(master_bus)


# --- ZAMAN SAYACI VE OYUN SONLARI ---
var default_game_time: float = 210.0 # Saniye cinsinden toplam süre (180 sn = 3 dk)
var time_remaining: float = 210.0
var timer_running: bool = false
var is_time_up: bool = false
var secret_ending_unlocked: bool = false

func _process(delta: float) -> void:
	if not timer_running or get_tree().paused:
		return

	# Intro sahnelerindeyken süre akmasın
	var current_scene := get_tree().current_scene
	if current_scene != null and "intro" in current_scene.scene_file_path.to_lower():
		return

	# Diyalog penceresi açıkken süre akmasın
	var dialogue_ui = get_node_or_null("/root/DialogueUI")
	if dialogue_ui and dialogue_ui.get("dialogue_active"):
		return

	if time_remaining > 0.0:
		time_remaining -= delta
		if time_remaining <= 0.0:
			time_remaining = 0.0
			timer_running = false
			is_time_up = true
			print("Süre doldu! Artık kötü son aktif.")


func start_game_timer(custom_seconds: float = -1.0) -> void:
	if custom_seconds > 0.0:
		default_game_time = custom_seconds
	time_remaining = default_game_time
	is_time_up = false
	secret_ending_unlocked = false
	timer_running = true


func stop_game_timer() -> void:
	timer_running = false


func get_formatted_time() -> String:
	var total_secs := ceili(time_remaining)
	@warning_ignore("integer_division")
	var minutes := total_secs / 60
	var seconds := total_secs % 60
	return "%02d:%02d" % [minutes, seconds]

func reset_game() -> void:
	score = 0
	next_spawn_point = "SpawnPoint"
	paid_doors.clear()
	collected_coins.clear()
	npc_correct_counts.clear()
	rewarded_npcs.clear()
	level_start_snapshot.clear()
	time_remaining = default_game_time
	timer_running = false
	is_time_up = false
	secret_ending_unlocked = false
