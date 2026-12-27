extends CanvasLayer

signal cutscene_finished

@export var story_images: Array[Texture2D] = []
@export_multiline var story_texts: Array[String] = []
@export var typing_speed: float = 0.04
@export var fade_duration: float = 0.45 # Kararma/açılma geçiş süresi (saniye)

var current_scene_index: int = 0
var is_typing: bool = false
var typing_generation: int = 0
var is_active: bool = false
var is_transitioning: bool = false

var fade_rect: ColorRect = null


func _ready() -> void:
	layer = 110
	visible = false
	$SkipButton.pressed.connect(finish_cutscene)

	# Geçiş için otomatik tam ekran siyah perde oluştur
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0
	fade_rect.z_index = 50 # Her şeyin (resim, yazı, skip butonu) en üstünde dursun
	add_child(fade_rect)


func start_cutscene(images: Array[Texture2D], texts: Array[String]) -> void:
	if images.is_empty() or texts.is_empty():
		cutscene_finished.emit()
		return

	story_images = images
	story_texts = texts
	current_scene_index = 0
	is_active = true
	is_transitioning = true
	visible = true

	# Oyuncunun hareketini hemen kilitle
	var player = get_tree().get_first_node_in_group("Player")
	if player:
		player.movement_enabled = false

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# İlk önce alttaki arka plan/yazı görünmesin, sadece siyah perde kararsın
	$Background.modulate.a = 0.0
	$StoryPanel.modulate.a = 0.0
	$SkipButton.modulate.a = 0.0
	fade_rect.modulate.a = 0.0

	# 1. Aşama: Oyun ekranı yumuşakça kararır
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "modulate:a", 1.0, fade_duration)
	await tween_in.finished

	# 2. Aşama: Ekran tam siyahken ilk hikâye karesini hazırla
	$Background.modulate.a = 1.0
	$StoryPanel.modulate.a = 1.0
	$SkipButton.modulate.a = 1.0
	show_scene()

	# 3. Aşama: Siyah perde yumuşakça açılır ve cutscene görünür
	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "modulate:a", 0.0, fade_duration)
	await tween_out.finished

	is_transitioning = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or is_transitioning:
		return

	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_SPACE:
			advance_story()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance_story()
			get_viewport().set_input_as_handled()


func advance_story() -> void:
	if is_typing:
		typing_generation += 1
		$StoryPanel/StoryLabel.visible_characters = -1
		is_typing = false
	else:
		current_scene_index += 1
		show_scene()


func show_scene() -> void:
	if current_scene_index >= story_texts.size():
		finish_cutscene()
		return

	var img_index = mini(current_scene_index, story_images.size() - 1)
	$Background.texture = story_images[img_index]
	$StoryPanel/StoryLabel.text = story_texts[current_scene_index]

	typing_generation += 1
	is_typing = true
	write_text()


func write_text() -> void:
	var label = $StoryPanel/StoryLabel
	var current_generation = typing_generation

	label.visible_characters = 0
	var total_characters = label.get_total_character_count()

	for i in range(total_characters):
		if current_generation != typing_generation:
			return

		label.visible_characters = i + 1
		await get_tree().create_timer(typing_speed).timeout

	if current_generation == typing_generation:
		label.visible_characters = -1
		is_typing = false


func finish_cutscene() -> void:
	if is_transitioning:
		return

	is_transitioning = true
	typing_generation += 1
	is_typing = false

	# 1. Aşama: Cutscene ekranı yumuşakça kararır
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "modulate:a", 1.0, fade_duration)
	await tween_in.finished

	# 2. Aşama: Ekran siyahken hikâye görsellerini gizle (arkada oyun dünyası hazır)
	$Background.visible = false
	$StoryPanel.visible = false
	$SkipButton.visible = false

	# 3. Aşama: Siyah perde yumuşakça açılır ve tekrar oyuna dönülür
	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "modulate:a", 0.0, fade_duration)
	await tween_out.finished

	is_active = false
	is_transitioning = false
	visible = false

	var player = get_tree().get_first_node_in_group("Player")
	if player:
		player.movement_enabled = true

	cutscene_finished.emit()
