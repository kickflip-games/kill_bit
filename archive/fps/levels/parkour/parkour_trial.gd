extends Node3D

const Clock = preload("res://scenes/parkour/trial_clock.gd")
const UI = preload("res://scenes/playtest/playtest_ui.gd")
const SECTORS := ["OPENING · Choose your line", "VELOCITY DRIVE · Link the anchors", "S CLIMB · Follow the arrows", "SKY HAIRPIN · Wide turn or beam cut", "DOWNHILL · Carry your speed", "RHYTHM STRAIGHT · Chain the springs", "FINAL SPRINT · Finish ahead"]
@export var course_id := "switchback_long_v2"
@export var course_title := "SWITCHBACK · LONG CIRCUIT"
@export var sector_names := PackedStringArray(SECTORS)
@export var checkpoint_paths: Array[NodePath] = [NodePath("Checkpoint1"), NodePath("LongCourse/Checkpoint2"), NodePath("LongCourse/Checkpoint3"), NodePath("LongCourse/Checkpoint4"), NodePath("LongCourse/Checkpoint5"), NodePath("LongCourse/Checkpoint6")]
@export var finish_path := NodePath("LongCourse/FinishGate")
@export var fall_height := -12.0
@export var show_developer_speed := false
@export var grapple_range := 26.0
@export_range(0.0, 30.0, 0.5) var acquisition_horizontal_degrees := 18.0
@export_range(0.0, 45.0, 0.5) var acquisition_vertical_degrees := 40.0
var clock = Clock.new()
var restarting := false
var _save_failed := false
var _time_label: Label
var _progress_label: Label
var _speed_label: Label
var _progress_bar: ColorRect
var _progress_fill: ColorRect
var _hint: Label
var _finish_panel: CenterContainer
var _checkpoints: Array[Area3D] = []
var _respawn: Marker3D
var _feedback_time := 0.0
var _feedback := ""
@onready var player = $Player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameFlow.active = false
	GameFlow.stage_complete = false
	GameManager.kill_count = 0
	Engine.time_scale = 1.0
	get_tree().paused = false
	EnemyDirector.process_mode = Node.PROCESS_MODE_DISABLED
	if DebugFlyCamera.is_active():
		DebugFlyCamera.toggle()
	# A longer layout needs its own PB and matching checkpoint splits.
	clock.course_id = course_id
	clock.checkpoint_count = checkpoint_paths.size()
	clock.load_best()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.parkour_mode = true
	player.traversal_test_mode = true
	player.beat_dash_mode = false
	player.air_dash_enabled = false
	player.set_collision_mask_value(2, false)
	player.camera.current = true
	player.weapon.hook_range = grapple_range
	player.weapon.lock_horizontal_degrees = acquisition_horizontal_degrees
	player.weapon.lock_vertical_degrees = acquisition_vertical_degrees
	player.hud._on_start_pressed()
	player.hud.combo_meter.set_active(false)
	player.hud.gun_control.hide()
	player.hud.ammo_label.hide()
	player.hud.health_bar.hide()
	player.hud.show_beat_debug = false
	player.hud.speedlines.material.set_shader_parameter("line_density", 0.0)
	player.hud.speedlines.hide()
	SoundManager.music_player.play()
	$StartGate.body_entered.connect(_start_entered)
	for path in checkpoint_paths:
		_checkpoints.append(get_node(path))
	for index in range(_checkpoints.size()):
		_checkpoints[index].body_entered.connect(_checkpoint_entered.bind(index + 1))
	get_node(finish_path).body_entered.connect(_finish_entered)
	_build_ui()

func _build_ui() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 12
	add_child(overlay)
	_time_label = UI.label("", 32)
	_time_label.position = Vector2(24, 20)
	_time_label.size = Vector2(850, 44)
	_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_time_label)
	_progress_label = UI.label(course_title, 20)
	_progress_label.position = Vector2(24, 64)
	_progress_label.size = Vector2(850, 30)
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_progress_label)
	_progress_bar = ColorRect.new()
	_progress_bar.position = Vector2(24, 96)
	_progress_bar.size = Vector2(320, 8)
	_progress_bar.color = Color(0.18, 0.18, 0.18, 0.85)
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_progress_bar)
	_progress_fill = ColorRect.new()
	_progress_fill.size = Vector2(0, 8)
	_progress_fill.color = Color.WHITE
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_bar.add_child(_progress_fill)
	_speed_label = UI.label("", 26)
	_speed_label.position = Vector2(1060, 20)
	_speed_label.size = Vector2(196, 50)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_speed_label)
	_hint = UI.label("READY · Cross START to begin\nWASD move · Mouse turn · Space jump\nClick: grapple / release · Steer in the air\nR restart · Backspace checkpoint · Esc pause", 17)
	_hint.position = Vector2(24, 112)
	_hint.size = Vector2(850, 140)
	if player.surf_mode:
		_hint.text = "READY · Cross START to begin\nWASD steer · Mouse turn · Space jump\nClick: grapple / release · Backward input brakes\nBanks carry momentum · Use the lower route to recover\nR restart · Backspace checkpoint · Esc pause"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_hint)
	_finish_panel = CenterContainer.new()
	_finish_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finish_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_finish_panel)
	_finish_panel.hide()
	for label in [_time_label, _progress_label, _speed_label, _hint]:
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
	# Touch users can also restart throughout the run; DASH shares grapple/release.
	if player.hud.mobile_controls.enabled:
		_hint.text = "READY · Cross START\nMOVE / TURN · DASH grapple / release · JUMP\nRETRY restarts · CHECKPOINT for practice · II pause"
		if player.surf_mode:
			_hint.text += "\nBanks carry momentum · Pull MOVE back to brake"
		var retry := UI.button("RETRY", restart)
		retry.position = Vector2(950, 78)
		overlay.add_child(retry)
		var checkpoint_retry := UI.button("CHECKPOINT", respawn_checkpoint)
		checkpoint_retry.position = Vector2(1070, 78)
		overlay.add_child(checkpoint_retry)
		player.hud.mobile_controls.extra_touch_buttons.assign([retry, checkpoint_retry])

func _physics_process(delta: float) -> void:
	if restarting or get_tree().paused or not player.gameplay_active:
		return
	clock.advance(delta)
	_feedback_time = maxf(0.0, _feedback_time - delta)
	if player.global_position.y < fall_height:
		respawn_checkpoint()

func _process(_delta: float) -> void:
	if not is_instance_valid(_time_label):
		return
	var best := "—" if clock.personal_best == 0.0 else "%.2f" % clock.personal_best
	_time_label.text = "%06.2f   PB %s" % [clock.elapsed, best]
	if not clock.clean_run:
		_time_label.text += "   PRACTICE"
	var count: int = clock.checkpoint_splits.size()
	_progress_fill.size = Vector2(320.0 * count / maxf(clock.checkpoint_count, 1.0), 8)
	var sector := sector_names[mini(count, sector_names.size() - 1)] if not sector_names.is_empty() else course_title
	_progress_label.text = "CP %d / %d   ·   %s" % [count, clock.checkpoint_count, sector]
	_speed_label.text = "%03d km/h" % roundi(player.velocity.length() * 3.6)
	if clock.state == Clock.State.RUNNING:
		_hint.text = _feedback if _feedback_time > 0.0 else ("RETRY restart · CHECKPOINT practice" if player.hud.mobile_controls.enabled else "R restart · Backspace checkpoint · Esc pause")
	if show_developer_speed and OS.is_debug_build():
		_time_label.text += "   %.1f m/s" % player.velocity.length()

func _start_entered(body: Node3D) -> void:
	if body != player or restarting or clock.state != Clock.State.READY:
		return
	clock.start()
	_feedback = "%d checkpoints · Keep your clean run for a PB" % clock.checkpoint_count
	_feedback_time = 4.0

func _checkpoint_entered(body: Node3D, index: int) -> void:
	if body != player or restarting:
		return
	if not clock.checkpoint(index):
		if clock.state == Clock.State.RUNNING and index > clock.checkpoint_splits.size() + 1:
			_feedback = "Missed checkpoint %d · Backspace returns to your last gate" % (clock.checkpoint_splits.size() + 1)
			_feedback_time = 4.0
		return
	_respawn = _checkpoints[index - 1].get_node("Respawn")
	_feedback = "CHECKPOINT %d / %d   ·   %.2f s" % [index, clock.checkpoint_count, clock.elapsed]
	if clock.has_split_comparison:
		_feedback += "   ·   %+.2f s vs PB" % clock.last_split_delta
	_feedback_time = 4.0
	SoundManager.play_sfx(SoundManager.SFX_PICKUP)
	if is_instance_valid(player.parkour_juice):
		player.parkour_juice.gate_passed()

func respawn_checkpoint() -> void:
	if restarting or clock.state == Clock.State.FINISHED:
		return
	if not is_instance_valid(_respawn):
		restart()
		return
	clock.mark_practice()
	get_tree().paused = false
	player.hud.is_paused = false
	player.hud.pause_screen.hide()
	player.hud.mobile_controls.reset_touches()
	player._end_hook(true)
	player.weapon._clear_pending()
	player.weapon.aim_assist_target = null
	player.global_transform = _respawn.global_transform
	player.velocity = Vector3.ZERO
	player.input_dir = Vector3.ZERO
	player._hook_slide_timer = 0.0
	player._anchor_cooldown = 0.0
	player._recent_anchor = null
	player._hook_blocked_time = 0.0
	player._hook_previous_position = player.global_position
	player._body_collision.shape = player._full_capsule
	player._body_collision.position = player._full_capsule_position
	player._capsule_reduced = false
	player._shake_strength = 0.0
	player.camera.position = player._camera_base_pos
	player.camera.rotation = Vector3.ZERO
	if is_instance_valid(player.parkour_juice):
		player.parkour_juice.reset_effects()
	player.health.current_health = player.health.max_health
	# A fall may have left an entry latch on a pad; a retry is a fresh approach.
	for pad in find_children("*", "Area3D", true, false):
		if pad.has_method("launch_velocity"):
			pad._occupants.clear()
	_feedback = "CHECKPOINT RETRY · Practice run · R restarts for a PB"
	_feedback_time = 4.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if player.hud.mobile_controls.enabled else Input.MOUSE_MODE_CAPTURED)

func _finish_entered(body: Node3D) -> void:
	if body != player or restarting or clock.state != Clock.State.RUNNING:
		return
	_save_failed = clock.finish() != OK
	if clock.state != Clock.State.FINISHED:
		_feedback = "Cross all %d checkpoints before FINISH · Backspace to recover" % clock.checkpoint_count
		_feedback_time = 4.0
		return
	player._end_hook(true)
	if is_instance_valid(player.parkour_juice):
		player.parkour_juice.reset_effects()
		player.parkour_juice.gate_passed(true)
	player.gameplay_active = false
	player.hud.game_started = false
	player.hud.mobile_controls.set_active(false)
	player.hud.speedlines.hide()
	player.hud._aim_assist_indicator.hide()
	_hint.hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	SoundManager.play_sfx(SoundManager.SFX_WIN)
	var panel := PanelContainer.new()
	panel.theme = UI.theme()
	panel.custom_minimum_size = Vector2(460, 0)
	_finish_panel.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(UI.label(course_title, 28))
	column.add_child(UI.label("FINISH   %.2f s" % clock.elapsed, 30))
	var best_text := "—" if clock.personal_best <= 0.0 else "%.2f s" % clock.personal_best
	column.add_child(UI.label("Personal best %s" % best_text, 24))
	if not clock.clean_run:
		column.add_child(UI.label("Practice complete · Retry for a clean PB", 18))
	else:
		column.add_child(UI.label("CLEAN RUN · All %d checkpoints" % clock.checkpoint_count, 18))
	if _save_failed:
		column.add_child(UI.label("Could not save PB to disk this run.", 16))
	var retry := UI.button("RETRY  ·  R", restart)
	column.add_child(retry)
	column.add_child(UI.button("MAIN MENU", GameFlow.return_to_menu))
	_finish_panel.show()
	retry.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("trial_restart") and not event.is_echo():
		restart()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_BACKSPACE:
		respawn_checkpoint()
		get_viewport().set_input_as_handled()

func restart() -> void:
	if restarting:
		return
	restarting = true
	player.gameplay_active = false
	player._end_hook(true)
	player.weapon._clear_pending()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameManager.player = null
	# Recreate this small scene next idle frame: resets the capsule, camera,
	# health, timers, pads' overlap latches, anchor tweens and scene-owned FX.
	get_tree().call_deferred("reload_current_scene")
