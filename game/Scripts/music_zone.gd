extends Area2D

enum ZoneAction {
	MUZIGI_YAVASCA_KES = 0,
	MUZIGI_DEVAM_ETTIR = 1
}

@export var action: ZoneAction = ZoneAction.MUZIGI_YAVASCA_KES
@export var fade_duration: float = 2.0
## true ise oyuncu sınırı bir kez geçtikten sonra tetikleyici devre dışı kalır
@export var one_shot: bool = true

var triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if triggered and one_shot:
		return

	if body.is_in_group("Player") or body.name == "Player":
		triggered = true
		if action == ZoneAction.MUZIGI_YAVASCA_KES:
			AudioManager.fade_out_and_pause_bgm(fade_duration)
		elif action == ZoneAction.MUZIGI_DEVAM_ETTIR:
			AudioManager.resume_bgm(fade_duration)
