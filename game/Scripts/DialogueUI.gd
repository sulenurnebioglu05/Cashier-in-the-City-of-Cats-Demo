extends CanvasLayer


func _enter_tree() -> void:
	print("DIALOGUE UI SAHNEYE EKLENDİ")


@export_group("Dialogue Typing")
@export var typing_speed: float = 0.04


@onready var dialogue_panel = $DialoguePanel
@onready var name_label = $DialoguePanel/NameLabel
@onready var choice_button_1: Button = $DialoguePanel/ChoiceButton1
@onready var choice_button_2: Button = $DialoguePanel/ChoiceButton2
@onready var dialogue_label = $DialoguePanel/DialogueLabel

@onready var player_full_body: TextureRect = $DialoguePanel/PlayerFullBody
@onready var npc_full_body: TextureRect = $DialoguePanel/NPCFullBody


var dialogue_lines: Array[String] = []
var current_line: int = 0
var current_branch: int = 0

var current_speakers: Array[String] = []
var current_poses: Array[String] = []
var current_player_poses: Array[String] = []
var current_sounds: Array[AudioStream] = []

var waiting_for_choice: bool = false
var choice_selected: bool = false

var dialogue_active: bool = false
var player: Node = null
var active_npc: Node = null

var is_typing: bool = false
var typing_generation: int = 0


func _ready() -> void:
	layer = 100

	if not choice_button_1.pressed.is_connected(_on_choice_1_pressed):
		choice_button_1.pressed.connect(_on_choice_1_pressed)

	if not choice_button_2.pressed.is_connected(_on_choice_2_pressed):
		choice_button_2.pressed.connect(_on_choice_2_pressed)

	choice_button_1.visible = false
	choice_button_2.visible = false

	choice_button_1.disabled = false
	choice_button_2.disabled = false

	choice_button_1.mouse_filter = Control.MOUSE_FILTER_STOP
	choice_button_2.mouse_filter = Control.MOUSE_FILTER_STOP

	choice_button_1.z_index = 100
	choice_button_2.z_index = 100

	dialogue_panel.visible = false

	player_full_body.visible = false
	npc_full_body.visible = false

	player_full_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	npc_full_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	player_full_body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	npc_full_body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	dialogue_label.visible_characters = 0


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_active:
		return

	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_SPACE:
				advance_dialogue()
				get_viewport().set_input_as_handled()


func start_dialogue(_npc_name: String, lines: Array[String], npc: Node) -> bool:
	if dialogue_active or lines.is_empty():
		return false
	
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	current_line = 0
	current_branch = 0
	dialogue_lines = lines.duplicate()
	active_npc = npc
	dialogue_active = true

	current_speakers = active_npc.dialogue_speakers.duplicate()
	current_poses = active_npc.dialogue_poses.duplicate()
	current_player_poses = active_npc.dialogue_player_poses.duplicate()
	current_sounds = active_npc.dialogue_sounds.duplicate()

	waiting_for_choice = false
	choice_selected = false

	choice_button_1.visible = false
	choice_button_2.visible = false

	player = get_tree().get_first_node_in_group("Player")
	if player:
		player.movement_enabled = false

	dialogue_panel.visible = true
	player_full_body.visible = true
	npc_full_body.visible = true

	update_player_pose("Normal")
	update_npc_pose("Normal")

	show_current_line()
	return true


func start_repeat_dialogue(_npc_name: String, line: String, pose: String, npc: Node) -> bool:
	if dialogue_active or line.is_empty():
		return false

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	current_line = 0
	current_branch = 0
	dialogue_lines = [line]
	active_npc = npc
	dialogue_active = true

	current_speakers = [npc.last_spoken_speaker]
	current_poses = [pose]
	current_player_poses = [npc.last_spoken_player_pose]
	current_sounds = []

	waiting_for_choice = false
	choice_selected = true

	choice_button_1.visible = false
	choice_button_2.visible = false

	player = get_tree().get_first_node_in_group("Player")
	if player:
		player.movement_enabled = false

	dialogue_panel.visible = true
	player_full_body.visible = true
	npc_full_body.visible = true

	update_player_pose(npc.last_spoken_player_pose)
	update_npc_pose(pose)

	show_current_line()
	return true


func advance_dialogue() -> void:
	if waiting_for_choice:
		return

	if is_typing:
		typing_generation += 1
		dialogue_label.visible_characters = -1
		is_typing = false

		check_for_choices()
	else:
		next_line()


func update_player_pose(pose_name: String) -> void:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
		if not is_instance_valid(player):
			return

	var index = player.pose_names.find(pose_name)

	if index >= 0 and index < player.pose_textures.size():
		player_full_body.texture = player.pose_textures[index]
	else:
		push_warning("Oyuncu pozu bulunamadı: " + pose_name)


func update_npc_pose(pose_name: String) -> void:
	if not is_instance_valid(active_npc):
		return

	var index = active_npc.pose_names.find(pose_name)

	if index >= 0 and index < active_npc.pose_textures.size():
		npc_full_body.texture = active_npc.pose_textures[index]
	else:
		push_warning("NPC pozu bulunamadı: " + pose_name)


func show_current_line() -> void:
	if current_line >= dialogue_lines.size():
		end_dialogue()
		return

	dialogue_label.text = dialogue_lines[current_line]

	if is_instance_valid(active_npc):
		var speaker = "NPC"
		if current_line < current_speakers.size():
			speaker = current_speakers[current_line]

		active_npc.dialogue_audio.stop()

		var npc_pose = "Normal"
		if current_line < current_poses.size() and current_poses[current_line] != "":
			npc_pose = current_poses[current_line]

		var player_pose = "Normal"
		if current_line < current_player_poses.size() and current_player_poses[current_line] != "":
			player_pose = current_player_poses[current_line]

		update_player_pose(player_pose)
		update_npc_pose(npc_pose)

		if speaker == "Oyuncu":
			name_label.text = ""
		else:
			if not active_npc.name_known:
				if current_branch == 0 and current_line == active_npc.reveal_name_in_main_line:
					active_npc.name_known = true
				elif current_branch == 1 and current_line == active_npc.reveal_name_in_branch_1:
					active_npc.name_known = true
				elif current_branch == 2 and current_line == active_npc.reveal_name_in_branch_2:
					active_npc.name_known = true

			if active_npc.name_known:
				name_label.text = active_npc.npc_name
			else:
				name_label.text = "?"

			play_current_dialogue_sound()

		active_npc.last_spoken_line = dialogue_lines[current_line]
		active_npc.last_spoken_speaker = speaker
		active_npc.last_spoken_pose = npc_pose
		active_npc.last_spoken_player_pose = player_pose

	typing_generation += 1
	is_typing = true
	write_text()


func play_current_dialogue_sound() -> void:
	if current_line >= current_sounds.size():
		return

	var sound = current_sounds[current_line]

	if sound != null:
		active_npc.dialogue_audio.stream = sound
		active_npc.dialogue_audio.play()


func write_text() -> void:
	var current_generation = typing_generation

	dialogue_label.visible_characters = 0

	var total_characters = dialogue_label.get_total_character_count()

	for i in range(total_characters):
		if current_generation != typing_generation:
			return

		dialogue_label.visible_characters = i + 1

		await get_tree().create_timer(typing_speed).timeout

	if current_generation == typing_generation:
		dialogue_label.visible_characters = -1
		is_typing = false
		check_for_choices()


func check_for_choices() -> void:
	if not dialogue_active:
		return

	if not is_instance_valid(active_npc):
		return

	if active_npc.has_dialogue_choice and not choice_selected:
		if current_line + 1 >= active_npc.choice_after_line:
			show_choices()


func show_choices() -> void:
	waiting_for_choice = true

	choice_button_1.text = active_npc.choice_1_text
	choice_button_2.text = active_npc.choice_2_text

	choice_button_1.disabled = false
	choice_button_2.disabled = false

	choice_button_1.visible = true
	choice_button_2.visible = true


func _on_choice_1_pressed() -> void:
	if not dialogue_active or not waiting_for_choice:
		return
	select_dialogue_branch(1)


func _on_choice_2_pressed() -> void:
	if not dialogue_active or not waiting_for_choice:
		return
	select_dialogue_branch(2)


func _pad_array(arr: Array, target_size: int, default_val) -> void:
	while arr.size() < target_size:
		arr.append(default_val)


func select_dialogue_branch(branch: int) -> void:
	if not waiting_for_choice:
		return

	if not is_instance_valid(active_npc):
		return

	waiting_for_choice = false
	choice_selected = true

	choice_button_1.visible = false
	choice_button_2.visible = false

	current_line = 0
	current_branch = branch

	var clean_id = active_npc.npc_id.strip_edges()

	if branch == 1:
		dialogue_lines = active_npc.choice_1_lines.duplicate()
		current_speakers = active_npc.choice_1_speakers.duplicate()
		current_poses = active_npc.choice_1_poses.duplicate()
		current_player_poses = active_npc.choice_1_player_poses.duplicate()
		current_sounds = active_npc.choice_1_sounds.duplicate()
		
		if active_npc.choice_1_is_correct and not clean_id.is_empty():
			GameManager.add_npc_correct_count(clean_id)

	elif branch == 2:
		dialogue_lines = active_npc.choice_2_lines.duplicate()
		current_speakers = active_npc.choice_2_speakers.duplicate()
		current_poses = active_npc.choice_2_poses.duplicate()
		current_player_poses = active_npc.choice_2_player_poses.duplicate()
		current_sounds = active_npc.choice_2_sounds.duplicate()

		if active_npc.choice_2_is_correct and not clean_id.is_empty():
			GameManager.add_npc_correct_count(clean_id)

		if active_npc.get("triggers_concert_ending"):
			active_npc.arm_concert_ending()
		
		if active_npc.choice_2_is_correct and not clean_id.is_empty():
			GameManager.add_npc_correct_count(clean_id)
		
		if active_npc.choice_2_is_correct and not clean_id.is_empty():
			GameManager.add_npc_correct_count(clean_id)

		if active_npc.get("triggers_concert_ending"):
			active_npc.arm_concert_ending()
		
		if active_npc.choice_2_is_correct and not clean_id.is_empty():
			GameManager.add_npc_correct_count(clean_id)

	_pad_array(current_speakers, dialogue_lines.size(), "NPC")
	_pad_array(current_poses, dialogue_lines.size(), "Normal")
	_pad_array(current_player_poses, dialogue_lines.size(), "Normal")
	_pad_array(current_sounds, dialogue_lines.size(), null)

	if active_npc.is_final_encounter:
		if clean_id.is_empty():
			push_warning("HATA: Son NPC için 'npc_id' boş bırakılmış!")
		else:
			var correct_count = GameManager.get_npc_correct_count(clean_id)
			print("--- FİNAL KONTROLÜ (", clean_id, ") ---")
			print("Toplam Doğru Sayısı: ", correct_count, " / Gereken: ", active_npc.required_correct_count)
			
			if correct_count >= active_npc.required_correct_count:
				print("SONUÇ: 4/4 Doğru! Ödül verildi.")
				if not GameManager.has_npc_rewarded(clean_id):
					GameManager.add_score()
					GameManager.mark_npc_rewarded(clean_id)
					if AudioManager and AudioManager.coin_pickup_sfx:
						AudioManager.coin_pickup_sfx.play()
				
				dialogue_lines.append_array(active_npc.reward_lines)
				current_speakers.append_array(active_npc.reward_speakers)
				current_poses.append_array(active_npc.reward_poses)
				current_player_poses.append_array(active_npc.reward_player_poses)
				current_sounds.append_array(active_npc.reward_sounds)
			else:
				print("SONUÇ: Yetersiz doğru cevap! Ödül verilmedi.")
				dialogue_lines.append_array(active_npc.reject_lines)
				current_speakers.append_array(active_npc.reject_speakers)
				current_poses.append_array(active_npc.reject_poses)
				current_player_poses.append_array(active_npc.reject_player_poses)
				current_sounds.append_array(active_npc.reject_sounds)

			_pad_array(current_speakers, dialogue_lines.size(), "NPC")
			_pad_array(current_poses, dialogue_lines.size(), "Normal")
			_pad_array(current_player_poses, dialogue_lines.size(), "Normal")
			_pad_array(current_sounds, dialogue_lines.size(), null)

	if dialogue_lines.is_empty():
		end_dialogue()
		return

	show_current_line()


func next_line() -> void:
	if not dialogue_active or is_typing or waiting_for_choice:
		return

	current_line += 1

	if current_line >= dialogue_lines.size():
		end_dialogue()
	else:
		show_current_line()


func end_dialogue() -> void:
	typing_generation += 1
	is_typing = false

	if is_instance_valid(active_npc):
		active_npc.dialogue_audio.stop()
		active_npc.has_talked = true

	dialogue_active = false
	dialogue_panel.visible = false

	choice_button_1.visible = false
	choice_button_2.visible = false

	waiting_for_choice = false
	choice_selected = false

	player_full_body.visible = false
	npc_full_body.visible = false

	dialogue_lines.clear()
	current_speakers.clear()
	current_poses.clear()
	current_player_poses.clear()
	current_sounds.clear()

	current_line = 0

	if player:
		player.movement_enabled = true

	player = null
	active_npc = null
	
