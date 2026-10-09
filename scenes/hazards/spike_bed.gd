extends Node3D

## Visual spikes match the reusable, player-only hurtbox below.
func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.85, 0.85)
	for x in range(7):
		for z in range(4):
			var spike := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.22
			cone.height = 0.6
			cone.radial_segments = 6
			spike.mesh = cone
			spike.material_override = material
			spike.position = Vector3((x - 3) * 0.65, 0.3, (z - 1.5) * 0.65)
			add_child(spike)
