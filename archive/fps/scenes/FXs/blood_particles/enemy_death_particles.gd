extends Node3D
## A world-space cloud that remains at the kill position as the player passes through.

var _remaining_emitters: int = 0

func start(spray_direction: Vector3) -> void:
	global_position += Vector3.UP * 1.0
	global_basis = Basis.IDENTITY
	for child in get_children():
		if child is CPUParticles3D:
			_remaining_emitters += 1
			child.direction = spray_direction
			child.finished.connect(_on_emitter_finished)
			child.restart()
			child.emitting = true

func _on_emitter_finished() -> void:
	_remaining_emitters -= 1
	if _remaining_emitters == 0:
		queue_free()
