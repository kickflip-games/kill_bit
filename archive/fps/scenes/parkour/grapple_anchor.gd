extends StaticBody3D
## Permanent, non-hostile target. Uses the weapon's shared angular/LOS scoring.
@export var targetable := true
var _pulse: Tween

func is_grapple_available() -> bool:
	return targetable

func _ready() -> void:
	$Diamond.visible = targetable

func on_grapple_arrival() -> void:
	if _pulse and _pulse.is_valid():
		_pulse.kill()
	$Diamond.scale = Vector3.ONE * 1.15
	_pulse = create_tween()
	_pulse.tween_property($Diamond, "scale", Vector3.ONE, 0.18)
