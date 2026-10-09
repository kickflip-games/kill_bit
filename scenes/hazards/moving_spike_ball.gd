extends Node3D

## The root marks the centre of a sweep; only MovingBall changes position.
@export var half_travel := Vector3(8.0, 0.0, 0.0)
@export_range(2.0, 20.0, 0.5) var period_seconds := 6.0
@export_range(0.0, 1.0, 0.05) var phase := 0.0

@onready var moving_ball: Node3D = $MovingBall
var elapsed := 0.0

func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.9, 0.9)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.25
	cone.height = 0.65
	cone.radial_segments = 6
	for direction in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
		Vector3(1, 1, 1).normalized(), Vector3(-1, 1, 1).normalized(),
		Vector3(1, 1, -1).normalized(), Vector3(-1, 1, -1).normalized(),
		Vector3(1, -1, 1).normalized(), Vector3(-1, -1, 1).normalized(),
		Vector3(1, -1, -1).normalized(), Vector3(-1, -1, -1).normalized()]:
		var spike := MeshInstance3D.new()
		spike.mesh = cone
		spike.material_override = material
		spike.position = direction * 1.15
		spike.quaternion = Quaternion(Vector3.UP, direction)
		moving_ball.get_node("Visual").add_child(spike)
	# A visible red rail covers the complete sweep, including the damage radius.
	var rail := $Rail.mesh.duplicate() as BoxMesh
	rail.size = Vector3(absf(half_travel.x) * 2.0 + 3.0, 0.03, absf(half_travel.z) * 2.0 + 3.0)
	$Rail.mesh = rail
	_update_position()

func _physics_process(delta: float) -> void:
	elapsed += delta
	_update_position()
	$MovingBall/Visual.rotate_y(delta)

func _update_position() -> void:
	moving_ball.position = half_travel * sin(TAU * (elapsed / period_seconds + phase))
