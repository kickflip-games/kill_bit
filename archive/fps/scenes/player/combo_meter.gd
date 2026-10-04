extends Control
## Consecutive kills refill the countdown; the HUD controls gameplay visibility.

@export_range(0.5, 15.0, 0.5) var combo_window: float = 4.0
@export_range(2, 20, 1) var hot_threshold: int = 4

var streak: int = 0
var time_left: float = 0.0
var active: bool = false
var _effect_time: float = 0.0
var _kick: float = 0.0

@onready var readout: VBoxContainer = $Readout
@onready var caption: Label = $Readout/Caption
@onready var bar: ProgressBar = $Readout/Bar
@onready var flames: ColorRect = $Flames

func _ready() -> void:
	GameManager.kill_registered.connect(_on_kill_registered)
	reset_combo()

func _process(delta: float) -> void:
	if not active or get_tree().paused or streak == 0:
		return
	time_left = maxf(time_left - delta, 0.0)
	bar.value = time_left / combo_window
	if time_left == 0.0:
		reset_combo()
		return
	_effect_time += delta
	_kick = maxf(_kick - delta * 3.5, 0.0)
	_update_effects()

func _update_effects() -> void:
	var heat := clampf(float(streak - hot_threshold + 1) / 7.0, 0.0, 1.0)
	var hot := streak >= hot_threshold
	var pulse := (0.5 + 0.5 * sin(_effect_time * 12.0)) * 0.045 if hot else 0.0
	readout.pivot_offset = Vector2(readout.size.x, readout.size.y * 0.5)
	readout.scale = Vector2.ONE * (1.0 + _kick * 0.16 + pulse)
	var shake := _kick * 3.5 + heat * 1.3
	readout.position = Vector2(sin(_effect_time * 83.0), cos(_effect_time * 67.0)) * shake
	readout.rotation = sin(_effect_time * 55.0) * _kick * 0.025
	caption.modulate = Color(1.0, 0.8 + 0.15 * sin(_effect_time * 12.0), 0.8) if hot else Color.WHITE
	flames.visible = hot
	flames.material.set_shader_parameter("effect_time", _effect_time)
	flames.material.set_shader_parameter("heat", heat)
	flames.material.set_shader_parameter("burst", _kick)

func set_active(enabled: bool) -> void:
	active = enabled
	visible = enabled
	reset_combo()

func reset_combo() -> void:
	streak = 0
	time_left = 0.0
	_kick = 0.0
	_effect_time = 0.0
	if is_node_ready():
		caption.text = "COMBO —"
		caption.modulate = Color.WHITE
		bar.value = 0.0
		readout.scale = Vector2.ONE
		readout.position = Vector2.ZERO
		readout.rotation = 0.0
		flames.hide()

func _on_kill_registered() -> void:
	if not active or get_tree().paused:
		return
	streak += 1
	time_left = combo_window
	_kick = 1.0
	var title := "HOT" if streak >= hot_threshold else "COMBO"
	if streak >= hot_threshold + 6:
		title = "BLAZING"
	caption.text = "%s ×%d" % [title, streak]
	bar.value = 1.0
	_update_effects()
