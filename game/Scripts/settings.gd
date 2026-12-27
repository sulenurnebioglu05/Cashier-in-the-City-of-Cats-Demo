extends Control

signal back_pressed

@onready var ana_ses_label: Label = $AnaSes
@onready var ana_ses_slider: HSlider = $AnaSesVolumeSlider

@onready var muzik_label: Label = $MuzikSes
@onready var muzik_slider: HSlider = $MuzikSesVolumeSlider

@onready var sfx_label: Label = $SesEfektleriSes
@onready var sfx_slider: HSlider = $SesEfektleriVolumeSlider

@onready var diyalog_label: Label = $DiyalogSes
@onready var diyalog_slider: HSlider = $DiyalogVolumeSlider
@onready var fullscreen_button: CheckButton = get_node_or_null("FullscreenCheckButton")


func _ready() -> void:
	if fullscreen_button:
		var mode := DisplayServer.window_get_mode()
		fullscreen_button.button_pressed = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		if not fullscreen_button.toggled.is_connected(_on_fullscreen_toggled):
			fullscreen_button.toggled.connect(_on_fullscreen_toggled)
	
	process_mode = Node.PROCESS_MODE_ALWAYS

	_setup_slider(ana_ses_slider, "Master", _on_ana_ses_changed)
	_setup_slider(muzik_slider, "Music", _on_muzik_changed)
	_setup_slider(sfx_slider, "SFX", _on_sfx_changed)
	_setup_slider(diyalog_slider, "Dialogue", _on_diyalog_changed)

	_update_labels()

	var back_btn := find_child("BackButton", true, false)
	if back_btn and back_btn is BaseButton:
		if not back_btn.pressed.is_connected(_on_back_button_pressed):
			back_btn.pressed.connect(_on_back_button_pressed)

	if get_tree().current_scene == self:
		_center_for_main_menu()


func _setup_slider(slider: HSlider, bus_name: String, callback: Callable) -> void:
	if slider == null:
		push_warning("Settings: '" + bus_name + "' için HSlider düğümü bulunamadı!")
		return
	slider.value = _get_bus_percent(bus_name)
	if not slider.value_changed.is_connected(callback):
		slider.value_changed.connect(callback)


func _get_bus_percent(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1 or AudioServer.is_bus_mute(idx):
		return 100.0
	return round(db_to_linear(AudioServer.get_bus_volume_db(idx)) * 100.0)


func _update_labels() -> void:
	if ana_ses_label and ana_ses_slider:
		ana_ses_label.text = "Ana Ses " + str(int(ana_ses_slider.value))
	if muzik_label and muzik_slider:
		muzik_label.text = "Müzik " + str(int(muzik_slider.value))
	if sfx_label and sfx_slider:
		sfx_label.text = "Ses Efekti " + str(int(sfx_slider.value))
	if diyalog_label and diyalog_slider:
		diyalog_label.text = "Diyalog " + str(int(diyalog_slider.value))


func _on_ana_ses_changed(val: float) -> void:
	AudioManager.set_bus_volume("Master", val / 100.0)
	if ana_ses_label:
		ana_ses_label.text = "Ana Ses " + str(int(val))


func _on_muzik_changed(val: float) -> void:
	AudioManager.set_bus_volume("Music", val / 100.0)
	if muzik_label:
		muzik_label.text = "Müzik " + str(int(val))


func _on_sfx_changed(val: float) -> void:
	AudioManager.set_bus_volume("SFX", val / 100.0)
	if sfx_label:
		sfx_label.text = "Ses Efekti " + str(int(val))


func _on_diyalog_changed(val: float) -> void:
	AudioManager.set_bus_volume("Dialogue", val / 100.0)
	if diyalog_label:
		diyalog_label.text = "Diyalog " + str(int(val))


func _on_back_button_pressed() -> void:
	back_pressed.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://Scenes/Prefabs/main_menu.tscn")


func _center_for_main_menu() -> void:
	await get_tree().process_frame

	var vp_size := get_viewport_rect().size
	var min_x := INF
	var max_x := -INF
	var items_to_move: Array[Control] = []

	for child in get_children():
		if child is Control:
			# Tam ekran arka plan (ColorRect/TextureRect vb.) varsa onu kaydırma
			if child.size.x >= vp_size.x * 0.8:
				continue
			items_to_move.append(child)
			min_x = min(min_x, child.position.x)
			max_x = max(max_x, child.position.x + child.size.x)

	if items_to_move.is_empty():
		return

	var current_center_x := (min_x + max_x) / 2.0
	var offset_x := (vp_size.x / 2.0) - current_center_x

	for item in items_to_move:
		item.position.x += offset_x

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
