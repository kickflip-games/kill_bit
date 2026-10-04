extends Area3D

## Resets directly, bypassing hook invulnerability and the normal death screen.
func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		var room := get_tree().current_scene
		if room.has_method("restart"):
			room.restart()
		else:
			get_tree().call_deferred("reload_current_scene")
