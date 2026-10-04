extends CanvasLayer
## Shared parkour input and pause UI. Course scenes own timers and results.

signal start_game_requested

const MOBILE_CONTROLS = preload("res://scenes/player/mobile_controls.gd")
const UI = preload("res://scenes/playtest/playtest_ui.gd")
var mobile_controls = MOBILE_CONTROLS.new()

@onready var speedlines: ColorRect = $SpeedlinesOverlay
@onready var pause_screen: Control = $PauseScreen

var player: CharacterBody3D
var _grapple: Node
var _aim_assist_indicator: TextureRect
var game_started := false
var is_paused := false

func _ready() -> void:
	player = get_parent()
	_grapple = player.get_node("Grapple")
	mobile_controls.name = "MobileControls"
	if bool(player.get("vertical_look_enabled")):
		mobile_controls.look_caption = "LOOK"
	add_child(mobile_controls)
	mobile_controls.pull_pressed.connect(player.press_pull)
	mobile_controls.pull_released.connect(player.release_pull)
	mobile_controls.jump_requested.connect(player.request_jump)
	mobile_controls.pause_requested.connect(toggle_pause)
	pause_screen.theme = UI.theme()
	$PauseScreen/PanelContainer/VBoxContainer/ResumeButton.pressed.connect(_on_resume_pressed)
	$PauseScreen/PanelContainer/VBoxContainer/RetryButton.pressed.connect(_on_restart_pressed)
	$PauseScreen/PanelContainer/VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)
	_setup_aim_assist_indicator()
	mobile_controls.set_active(false)
	pause_screen.hide()

func _process(_delta: float) -> void:
	mobile_controls.set_active(game_started and player.gameplay_active and not get_tree().paused)
	mobile_controls.set_pull_active(player.is_hooking)
	_update_aim_assist_indicator()

func _setup_aim_assist_indicator() -> void:
	_aim_assist_indicator = TextureRect.new()
	_aim_assist_indicator.name = "GrappleTargetIndicator"
	_aim_assist_indicator.texture = preload("res://scenes/player/lock-target.png")
	_aim_assist_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aim_assist_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aim_assist_indicator.size = Vector2(80, 80)
	_aim_assist_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_assist_indicator.z_index = 20
	_aim_assist_indicator.hide()
	add_child(_aim_assist_indicator)

func _update_aim_assist_indicator() -> void:
	if not game_started or not player.gameplay_active or get_tree().paused or not is_instance_valid(_grapple):
		_aim_assist_indicator.hide()
		return
	var target := _grapple.get("aim_assist_target") as Node3D
	if not _grapple.can_hook_target(target):
		_aim_assist_indicator.hide()
		return
	var camera := player.get_node("Camera3D") as Camera3D
	var target_point := target.global_position
	var body_shape := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if body_shape:
		target_point = body_shape.global_position
	if camera.is_position_behind(target_point):
		_aim_assist_indicator.hide()
		return
	var screen_point := camera.unproject_position(target_point)
	if not get_viewport().get_visible_rect().has_point(screen_point):
		_aim_assist_indicator.hide()
		return
	_aim_assist_indicator.modulate = Color.WHITE
	_aim_assist_indicator.position = screen_point - _aim_assist_indicator.size * 0.5
	_aim_assist_indicator.show()

func parkour_ready() -> void:
	game_started = true
	is_paused = false
	pause_screen.hide()
	mobile_controls.set_active(true)
	start_game_requested.emit()

func _on_start_pressed() -> void:
	parkour_ready()

func _start_game() -> void:
	parkour_ready()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if game_started and player.gameplay_active:
			toggle_pause()
			get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if not game_started or not player.gameplay_active:
		return
	is_paused = not is_paused
	player.reset_movement_input()
	get_tree().paused = is_paused
	pause_screen.visible = is_paused
	mobile_controls.set_active(not is_paused)
	SoundManager.play_sfx(SoundManager.SFX_PAUSE if is_paused else SoundManager.SFX_UNPAUSE)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if is_paused or mobile_controls.enabled else Input.MOUSE_MODE_CAPTURED)

func _on_resume_pressed() -> void:
	if is_paused:
		toggle_pause()

func _on_restart_pressed() -> void:
	player.reset_movement_input()
	get_tree().paused = false
	is_paused = false
	pause_screen.hide()
	mobile_controls.reset_touches()
	var course := get_tree().current_scene
	if course and course.has_method("restart"):
		course.restart()
	else:
		get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	player.reset_movement_input()
	get_tree().paused = false
	is_paused = false
	game_started = false
	player.gameplay_active = false
	mobile_controls.set_active(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	GameManager.player = null
	get_tree().change_scene_to_file("res://scenes/playtest/main_menu.tscn")
