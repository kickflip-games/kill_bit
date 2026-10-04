extends Area3D

@export_file("*.tscn") var next_level_path := ""
var triggered := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if triggered or not body.has_method("trigger_win"):
		return
	triggered = true
	body.trigger_win()
	if not GameFlow.active and not next_level_path.is_empty():
		get_tree().call_deferred("change_scene_to_file", next_level_path)
