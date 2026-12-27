extends Area2D

@export_group("NPC Appearance")
@export var npc_texture: Texture2D

@export_group("NPC Full Body Poses")
@export var pose_names: Array[String] = [
	"Normal",
	"Angry",
	"Surprised",
	"Sad",
	"Happy"
]
@export var pose_textures: Array[Texture2D] = []

@export_group("NPC Dialogue")
@export var npc_name: String = "Yaşlı Adam"

@export var dialogue_lines: Array[String] = []
@export var dialogue_speakers: Array[String] = []
@export var dialogue_poses: Array[String] = []
@export var dialogue_player_poses: Array[String] = []

@export_group("NPC Name Reveal")
@export var hide_name_initially: bool = false
@export var reveal_name_in_main_line: int = -1
@export var reveal_name_in_branch_1: int = -1
@export var reveal_name_in_branch_2: int = -1

@export_group("NPC Audio")
@export var dialogue_sounds: Array[AudioStream] = []

enum BgmAction {
	DOKUNMA = 0,
	KONUSMA_BITINCE_SUSTUR = 1,
	KONUSMA_BITINCE_DEVAM_ETTIR = 2
}
@export var bgm_action_on_finish: BgmAction = BgmAction.DOKUNMA
@export var bgm_fade_duration: float = 2.0

var is_currently_talking: bool = false
var bgm_triggered: bool = false
var talk_count: int = 0
var secret_ending_triggered: bool = false

@export_group("Dialogue Choices")
@export var has_dialogue_choice: bool = false
@export var choice_1_text: String = "Evet"
@export var choice_2_text: String = "Hayır"
@export var choice_after_line: int = 20

@export_group("Choice 1 Dialogue")
@export var choice_1_lines: Array[String] = []
@export var choice_1_speakers: Array[String] = []
@export var choice_1_poses: Array[String] = []
@export var choice_1_player_poses: Array[String] = []
@export var choice_1_sounds: Array[AudioStream] = []

@export_group("Choice 2 Dialogue")
@export var choice_2_lines: Array[String] = []
@export var choice_2_speakers: Array[String] = []
@export var choice_2_poses: Array[String] = []
@export var choice_2_player_poses: Array[String] = []
@export var choice_2_sounds: Array[AudioStream] = []

@export_group("NPC Relationship & Reward")
@export var npc_id: String = ""

@export_subgroup("Choice 1 Durumu")
@export var choice_1_is_correct: bool = true
@export var choice_1_is_wrong: bool = false

@export_subgroup("Choice 2 Durumu")
@export var choice_2_is_correct: bool = false
@export var choice_2_is_wrong: bool = true

@export_subgroup("Final Karşılaşma Ayarları")
@export var is_final_encounter: bool = false
@export var required_correct_count: int = 4

@export_group("Final Encounter - Reward Dialogue")
@export var reward_lines: Array[String] = []
@export var reward_speakers: Array[String] = []
@export var reward_poses: Array[String] = []
@export var reward_player_poses: Array[String] = []
@export var reward_sounds: Array[AudioStream] = []

@export_group("Final Encounter - Reject Dialogue")
@export var reject_lines: Array[String] = []
@export var reject_speakers: Array[String] = []
@export var reject_poses: Array[String] = []
@export var reject_player_poses: Array[String] = []
@export var reject_sounds: Array[AudioStream] = []

@export_group("Secret Ending & Çoklu Konuşma")
@export var triggers_secret_ending: bool = false
@export var required_talks_for_secret: int = 5
@export var use_multi_stage_dialogue: bool = false

@export_group("Konser Sonu")
@export var triggers_concert_ending: bool = false
@export var concert_ending_scene: PackedScene
var concert_ending_armed: bool = false # Oyuncu "Evet" seçtiğinde true olacak

@export_subgroup("Konuşma 2")
@export var talk_2_lines: Array[String] = []
@export var talk_2_speakers: Array[String] = []
@export var talk_2_poses: Array[String] = []
@export var talk_2_player_poses: Array[String] = []
@export var talk_2_sounds: Array[AudioStream] = []

@export_subgroup("Konuşma 3")
@export var talk_3_lines: Array[String] = []
@export var talk_3_speakers: Array[String] = []
@export var talk_3_poses: Array[String] = []
@export var talk_3_player_poses: Array[String] = []
@export var talk_3_sounds: Array[AudioStream] = []

@export_subgroup("Konuşma 4")
@export var talk_4_lines: Array[String] = []
@export var talk_4_speakers: Array[String] = []
@export var talk_4_poses: Array[String] = []
@export var talk_4_player_poses: Array[String] = []
@export var talk_4_sounds: Array[AudioStream] = []

@export_subgroup("Konuşma 5")
@export var talk_5_lines: Array[String] = []
@export var talk_5_speakers: Array[String] = []
@export var talk_5_poses: Array[String] = []
@export var talk_5_player_poses: Array[String] = []
@export var talk_5_sounds: Array[AudioStream] = []

var name_known: bool = true
var has_talked: bool = false
var last_spoken_line: String = ""
var last_spoken_speaker: String = "NPC"
var last_spoken_pose: String = "Normal"
var last_spoken_player_pose: String = "Normal"
var player_nearby: bool = false
var dialogue_ui: Node = null

@onready var interaction_label: Label = $InteractionLabel
@onready var npc_sprite: Sprite2D = $Sprite2D
@onready var dialogue_audio: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	dialogue_lines = dialogue_lines.duplicate()
	dialogue_speakers = dialogue_speakers.duplicate()
	dialogue_poses = dialogue_poses.duplicate()
	dialogue_player_poses = dialogue_player_poses.duplicate()
	dialogue_sounds = dialogue_sounds.duplicate()
	
	choice_1_lines = choice_1_lines.duplicate()
	choice_1_speakers = choice_1_speakers.duplicate()
	choice_1_poses = choice_1_poses.duplicate()
	choice_1_player_poses = choice_1_player_poses.duplicate()
	choice_1_sounds = choice_1_sounds.duplicate()
	
	choice_2_lines = choice_2_lines.duplicate()
	choice_2_speakers = choice_2_speakers.duplicate()
	choice_2_poses = choice_2_poses.duplicate()
	choice_2_player_poses = choice_2_player_poses.duplicate()
	choice_2_sounds = choice_2_sounds.duplicate()
	
	reward_lines = reward_lines.duplicate()
	reward_speakers = reward_speakers.duplicate()
	reward_poses = reward_poses.duplicate()
	reward_player_poses = reward_player_poses.duplicate()
	reward_sounds = reward_sounds.duplicate()
	
	reject_lines = reject_lines.duplicate()
	reject_speakers = reject_speakers.duplicate()
	reject_poses = reject_poses.duplicate()
	reject_player_poses = reject_player_poses.duplicate()
	reject_sounds = reject_sounds.duplicate()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	name_known = not hide_name_initially

	interaction_label.text = "X - Konuş"
	interaction_label.visible = false

	if npc_texture != null:
		npc_sprite.texture = npc_texture

	dialogue_ui = get_node_or_null("/root/DialogueUI")

	if dialogue_ui == null:
		push_error("DialogueUI bulunamadı!")


func _process(_delta: float) -> void:
	if dialogue_ui == null:
		return

	# Bu NPC ile konuşma az önce bittiyse (dialogue_active false olduysa)
	if is_currently_talking and not dialogue_ui.dialogue_active:
		if triggers_concert_ending and concert_ending_armed:
			concert_ending_armed = false
			GameManager.stop_game_timer()
			AudioManager.stop_music()
			if concert_ending_scene != null:
				get_tree().change_scene_to_packed(concert_ending_scene)
			return

		is_currently_talking = false
		talk_count += 1
	
		if not bgm_triggered:
			bgm_triggered = true
			if bgm_action_on_finish == BgmAction.KONUSMA_BITINCE_SUSTUR:
				AudioManager.fade_out_and_pause_bgm(bgm_fade_duration)
			elif bgm_action_on_finish == BgmAction.KONUSMA_BITINCE_DEVAM_ETTIR:
				AudioManager.resume_bgm(bgm_fade_duration)

		if triggers_secret_ending and not secret_ending_triggered and talk_count >= required_talks_for_secret:
			secret_ending_triggered = true
			GameManager.secret_ending_unlocked = true
			print("Gizli son kilidi açıldı!")

	interaction_label.visible = player_nearby and not dialogue_ui.dialogue_active

	if not player_nearby:
		return

	if not dialogue_ui.dialogue_active:
		if Input.is_action_just_pressed("Interact"):
			is_currently_talking = true

			# Çoklu konuşma açıksa 1-5. konuşmalar arasında sıradaki aşamayı yükle
			if use_multi_stage_dialogue and talk_count < 5:
				_load_dialogue_stage(talk_count + 1)
				dialogue_ui.start_dialogue(
					npc_name,
					dialogue_lines,
					self
				)
			elif has_talked and last_spoken_line != "":
				dialogue_ui.start_repeat_dialogue(
					npc_name,
					last_spoken_line,
					last_spoken_pose,
					self
				)
			else:
				dialogue_ui.start_dialogue(
					npc_name,
					dialogue_lines,
					self
				)


func _load_dialogue_stage(stage: int) -> void:
	match stage:
		2:
			dialogue_lines = talk_2_lines.duplicate()
			dialogue_speakers = talk_2_speakers.duplicate()
			dialogue_poses = talk_2_poses.duplicate()
			dialogue_player_poses = talk_2_player_poses.duplicate()
			dialogue_sounds = talk_2_sounds.duplicate()
		3:
			dialogue_lines = talk_3_lines.duplicate()
			dialogue_speakers = talk_3_speakers.duplicate()
			dialogue_poses = talk_3_poses.duplicate()
			dialogue_player_poses = talk_3_player_poses.duplicate()
			dialogue_sounds = talk_3_sounds.duplicate()
		4:
			dialogue_lines = talk_4_lines.duplicate()
			dialogue_speakers = talk_4_speakers.duplicate()
			dialogue_poses = talk_4_poses.duplicate()
			dialogue_player_poses = talk_4_player_poses.duplicate()
			dialogue_sounds = talk_4_sounds.duplicate()
		5:
			dialogue_lines = talk_5_lines.duplicate()
			dialogue_speakers = talk_5_speakers.duplicate()
			dialogue_poses = talk_5_poses.duplicate()
			dialogue_player_poses = talk_5_player_poses.duplicate()
			dialogue_sounds = talk_5_sounds.duplicate()


func play_dialogue_sound(line_index: int) -> void:
	if line_index >= dialogue_sounds.size():
		return

	var sound = dialogue_sounds[line_index]
	dialogue_audio.stop()

	if sound != null:
		dialogue_audio.stream = sound
		dialogue_audio.play()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") or body.name == "Player":
		player_nearby = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player") or body.name == "Player":
		player_nearby = false

func arm_concert_ending() -> void:
	concert_ending_armed = true
