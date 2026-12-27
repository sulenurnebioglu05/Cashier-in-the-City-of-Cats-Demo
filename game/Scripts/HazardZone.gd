extends Area2D

# Oyuncu ölüm bölgesine girdiğinde, sağlam zeminden bağımsız yeniden doğma.
# Deniz veya lav yüzeyi için Area2D + CollisionShape2D kullanılmalıdır.
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and body.has_method("die_and_respawn"):
		body.die_and_respawn()
