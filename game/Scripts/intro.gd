extends Control

@export var first_level_scene: PackedScene
@export var story_images: Array[Texture2D] = []
@export var intro_music: AudioStream
@export var enable_special_image_event: bool = true
@export var stop_music_at_image: int = 8
@export var special_image_sfx: AudioStream
@export var stop_music_on_finish: bool = false

@export_group("Ending Screen Settings")
## İşaretlenirse hiç konuşma olmadan doğrudan son görsel ve butonlarla açılır
@export var show_ending_immediately: bool = false
## Oyun sonu görseli geldiğinde yavaşça başlayacak özel müzik
@export var ending_music: AudioStream
## Sadece oyun sonu sahnelerinde işaretle (normal introda kapalı kalsın)
@export var is_ending_scene: bool = false
## Tüm görsel ve metinler bittikten sonra yavaşça gelecek son görsel
@export var ending_final_image: Texture2D
## "Ana Menü" butonuna basıldığında açılacak sahne
@export var main_menu_scene: PackedScene
## Son görsele geçerken ekranın kararma ve açılma süresi (saniye)
@export var ending_fade_duration: float = 1.0

@export_multiline var story_texts: Array[String] = [
	"...",
	"(Alarm sesi)",
	"...",
	"...",
	"Off, çok uykum var.",
	"Uyumak istiyorum.",
	"...",
	"AAAAaAAAaAa alarmım çalıyor... VE GEÇ KALMIŞIM!?_!?!?!1!!!",
	"Sürekli geç kalıp duruyorum, eğer bir kez daha geç kalırsam işimden olurum...",
	"Veya patronum beni canlı canlı yer.",
	"Pff, umarım otobüsü kaçırmam, hemen çıkmam gerek!!"
]

var current_scene_index: int = 0
var is_typing: bool = false
var typing_speed: float = 0.04
var typing_generation: int = 0

var in_ending_screen: bool = false
var is_fading: bool = false

@onready var end_buttons: Control = get_node_or_null("EndButtonsContainer")
@onready var main_menu_button: Button = get_node_or_null("EndButtonsContainer/MainMenuButton")
@onready var quit_button: Button = get_node_or_null("EndButtonsContainer/QuitButton")
@onready var fade_overlay: ColorRect = get_node_or_null("FadeOverlay")


func _ready() -> void:
	# Arka plan müziğini yavaşça kısarak durdur (hemen dursun istersen 0.0 yazabilirsin)
	AudioManager.fade_out_and_pause_bgm(1.5)
	if intro_music != null:
		AudioManager.play_custom_music(intro_music, 1.0)

	if end_buttons != null:
		end_buttons.visible = false
	if main_menu_button != null:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button != null:
		quit_button.pressed.connect(_on_quit_pressed)
	if fade_overlay != null:
		fade_overlay.modulate.a = 0.0
		fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	$SkipButton.pressed.connect(skip_intro)

	if is_ending_scene and (show_ending_immediately or story_texts.is_empty()):
		if has_node("StoryPanel"):
			$StoryPanel.visible = false
		if has_node("SkipButton"):
			$SkipButton.visible = false
		if has_node("ContinueLabel"):
			$ContinueLabel.visible = false

		if ending_final_image != null:
			$Background.texture = ending_final_image

		if end_buttons != null:
			end_buttons.visible = true

		in_ending_screen = true

		if ending_music != null:
			AudioManager.play_custom_music(ending_music, ending_fade_duration)
		return

	show_scene()


func _unhandled_input(event: InputEvent) -> void:
	# Son ekrandaysa veya kararma animasyonu oynuyorsa tıklama/boşluk ile hikaye ilerlemesin
	if in_ending_screen or is_fading:
		return

	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_SPACE:
			advance_story()

	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance_story()


func advance_story() -> void:
	if is_typing:
		typing_generation += 1
		$StoryPanel/StoryLabel.visible_characters = -1
		is_typing = false
	else:
		show_next_scene()


func show_scene() -> void:
	if current_scene_index >= story_texts.size():
		if is_ending_scene:
			show_ending_final_screen()
		else:
			start_game()
		return

	if current_scene_index >= story_images.size():
		push_error("Hikâye görseli eksik!")
		return

	# Sadece başlangıç introsunda 8. görsele (index 7) gelindiğinde müziği kıs ve özel ses efektini çal
	if enable_special_image_event and current_scene_index == stop_music_at_image - 1:
		AudioManager.fade_out_and_pause_bgm(0.8)
		if special_image_sfx != null:
			var sfx_player := AudioStreamPlayer.new()
			sfx_player.bus = "SFX"
			sfx_player.stream = special_image_sfx
			add_child(sfx_player)
			sfx_player.play()
			sfx_player.finished.connect(sfx_player.queue_free)

	$Background.texture = story_images[current_scene_index]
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


func show_next_scene() -> void:
	current_scene_index += 1
	show_scene()


func skip_intro() -> void:
	if in_ending_screen or is_fading:
		return

	if is_ending_scene:
		show_ending_final_screen()
	else:
		start_game()


func show_ending_final_screen() -> void:
	# Özel oyun sonu müziğini ekranla birlikte yavaşça başlat (fade-in)
	if ending_music != null:
		AudioManager.play_custom_music(ending_music, ending_fade_duration)
	in_ending_screen = true
	is_fading = true
	typing_generation += 1
	is_typing = false

	# Ekranı yavaşça karart
	if fade_overlay != null:
		var tween_out := create_tween()
		tween_out.tween_property(fade_overlay, "modulate:a", 1.0, ending_fade_duration)
		await tween_out.finished

	# Karanlıkta siyah şeridi, geç butonunu ve bilgi yazısını tamamen gizle
	if has_node("StoryPanel"):
		$StoryPanel.visible = false
	if has_node("SkipButton"):
		$SkipButton.visible = false
	# Eğer "boşluk ile devam et" yazısı ayrı bir düğümse (adını kendi sahnene göre değiştir):
	if has_node("ContinueLabel"):
		$ContinueLabel.visible = false

	# Son görsel ve yan yana butonları aç
	if ending_final_image != null:
		$Background.texture = ending_final_image

	if end_buttons != null:
		end_buttons.visible = true

	# Ekranı yavaşça aç
	if fade_overlay != null:
		var tween_in := create_tween()
		tween_in.tween_property(fade_overlay, "modulate:a", 0.0, ending_fade_duration)
		await tween_in.finished

	is_fading = false


func _on_main_menu_pressed() -> void:
	if is_fading:
		return
	is_fading = true

	if main_menu_button != null:
		main_menu_button.disabled = true
	if quit_button != null:
		quit_button.disabled = true

	# Müziği kıs ve fade süresi bitince tamamen durdur
	AudioManager.fade_out_and_pause_bgm(ending_fade_duration)
	await get_tree().create_timer(ending_fade_duration).timeout
	AudioManager.stop_music()

	if main_menu_scene != null:
		AudioManager.is_bgm_muted_by_zone = false
		SceneTransition.change_scene_with_fade(main_menu_scene)
	else:
		push_error("Main Menu sahnesi atanmamış!")


func _on_quit_pressed() -> void:
	get_tree().quit()


func start_game() -> void:
	if first_level_scene == null:
		push_error("Level1 sahnesi atanmamış!")
		return

	GameManager.reset_game()

	if stop_music_on_finish:
		AudioManager.stop_music()

	AudioManager.is_bgm_muted_by_zone = false
	SceneTransition.change_scene_with_fade(first_level_scene)
