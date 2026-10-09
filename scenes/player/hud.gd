extends CanvasLayer

signal start_game_requested
signal game_over

const MOBILE_CONTROLS = preload("res://scenes/player/mobile_controls.gd")
var mobile_controls = MOBILE_CONTROLS.new()

@export var show_beat_debug: bool = false

@onready var anim_player = $AnimationPlayer
@onready var health_bar = $HealthBar
@onready var ammo_label = $AmmoLabel
@onready var vignette = $VignetteOverlay
@onready var start_screen = $StartScreen
@onready var end_screen = $EndScreen
@onready var end_title = $EndScreen/PanelContainer/VBoxContainer/EndTitle
@onready var gun_control = $Control
@onready var gun_sprite = $Control/GunSprite
@onready var speedlines = $SpeedlinesOverlay
@onready var pause_screen = $PauseScreen
@onready var combo_meter = $ComboMeter

const SPEEDLINES_MIN_SPEED: float = 4.6
const SPEEDLINES_MAX_DENSITY: float = 0.25
const SPEEDLINES_DENSITY_LERP: float = 6.0

const BOB_SPEED: float = 9.0
const BOB_AMOUNT_X: float = 4.0   # pixels, side-to-side
const BOB_AMOUNT_Y: float = 2.5   # pixels, up-down (half of X for figure-eight)
const SWAY_AMOUNT: float = 400.0  # scale factor for rotation delta → pixels
const SWAY_MAX: float = 18.0      # clamp sway so it doesn't fly off screen
const SWAY_LERP: float = 7.0

var player: CharacterBody3D
var _weapon: Node = null
var _aim_assist_indicator: TextureRect
var _reticle: ColorRect
var _beat_debug: Label
var fade_timer = 0.0
var fade_duration = 2.0
var game_started = false
var is_paused = false

var _gun_base_pos: Vector2
var _bob_time: float = 0.0
var _sway_current: float = 0.0
var _prev_player_rotation_y: float = 0.0

func _ready():
	player = get_parent()
	mobile_controls.name = "MobileControls"
	add_child(mobile_controls)
	mobile_controls.dash_requested.connect(player.request_dash)
	mobile_controls.jump_requested.connect(player.request_jump)
	mobile_controls.pause_requested.connect(toggle_pause)
	if player and player.has_node("Health"):
		var health = player.get_node("Health")
		health.damaged.connect(_on_player_damaged)
		health.died.connect(_on_player_died)
		sync_health_bar()
		if vignette:
			vignette.modulate.a = 0.0

	if player and player.has_node("Weapon"):
		_weapon = player.get_node("Weapon")
		_weapon.ammo_changed.connect(_on_ammo_changed)

	$StartScreen/PanelContainer/VBoxContainer/StartButton.pressed.connect(_on_start_pressed)
	$StartScreen/PanelContainer/VBoxContainer/OptionsButton.pressed.connect(_on_options_pressed)
	$EndScreen/PanelContainer/VBoxContainer/RestartButton.pressed.connect(_on_restart_pressed)
	$PauseScreen/PanelContainer/VBoxContainer/ResumeButton.pressed.connect(_on_resume_pressed)
	$PauseScreen/PanelContainer/VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)

	# Store base gun position
	if gun_sprite:
		_gun_base_pos = gun_sprite.position
	_prev_player_rotation_y = player.rotation.y

	_reticle = ColorRect.new()
	_reticle.name = "Reticle"
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_reticle.offset_left = -2
	_reticle.offset_top = -2
	_reticle.offset_right = 2
	_reticle.offset_bottom = 2
	_reticle.color = Color.WHITE
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.hide()
	add_child(_reticle)
	_setup_aim_assist_indicator()
	_beat_debug = Label.new()
	_beat_debug.name = "BeatDebug"
	_beat_debug.position = Vector2(16, 48)
	_beat_debug.add_theme_color_override("font_color", Color.WHITE)
	_beat_debug.add_theme_color_override("font_shadow_color", Color.BLACK)
	_beat_debug.add_theme_constant_override("shadow_offset_x", 1)
	_beat_debug.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_beat_debug)
	_show_start_screen()

func _process(delta: float) -> void:
	_reticle.visible = game_started and player.gameplay_active and not player.beat_dash_mode
	mobile_controls.set_active(game_started and player.gameplay_active and not get_tree().paused)
	_update_speedlines(delta)
	_update_weapon_bob_sway(delta)
	_update_aim_assist_indicator()
	_update_beat_debug()
	# Handle vignette fade-out over time
	if fade_timer > 0.0:
		fade_timer -= delta
		if vignette:
			# Calculate the resting opacity based on health (max opacity when at max health is 0)
			var resting_opacity = calculate_resting_opacity()
			# Fade toward resting opacity
			var target_opacity = resting_opacity
			vignette.modulate.a = lerpf(vignette.modulate.a, target_opacity, delta / fade_duration)

func _setup_aim_assist_indicator() -> void:
	_aim_assist_indicator = TextureRect.new()
	_aim_assist_indicator.name = "AimAssistIndicator"
	_aim_assist_indicator.texture = load("res://scenes/player/lock-target.png") as Texture2D
	_aim_assist_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aim_assist_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aim_assist_indicator.size = Vector2(80.0, 80.0)
	_aim_assist_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_assist_indicator.z_index = 20
	_aim_assist_indicator.hide()
	add_child(_aim_assist_indicator)

func _update_aim_assist_indicator() -> void:
	if not game_started or not is_instance_valid(_weapon):
		_aim_assist_indicator.hide()
		return

	var target := _weapon.get("aim_assist_target") as Node3D
	if not _weapon.can_hook_target(target):
		_aim_assist_indicator.hide()
		return

	var camera := player.get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		_aim_assist_indicator.hide()
		return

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

	if not player.beat_dash_mode:
		_aim_assist_indicator.size = Vector2.ONE * 80.0
		_aim_assist_indicator.modulate = Color(1.0, 0.7, 0.2) if target.get("is_dead") == true else Color.WHITE
		_aim_assist_indicator.position = screen_point - _aim_assist_indicator.size * 0.5
		_aim_assist_indicator.show()
		return

	var song_time: float = SoundManager.song_position()
	var interval: float = SoundManager.beat_interval()
	var until_next: float = fposmod(SoundManager.beat_offset - song_time, interval)
	var offset: float = SoundManager.nearest_beat_offset(song_time)
	var approach: float = clampf(1.0 - until_next / 0.30, 0.0, 1.0)
	var armed: bool = _weapon.is_attack_armed()
	var until_beat: float = interval * (1.0 - SoundManager.beat_phase(song_time))
	var snap: float = maxf(0.08 - until_beat, 0.0) / 0.08
	if offset >= 0.0 and offset <= SoundManager.late_grace:
		snap = maxf(snap, 1.0 - offset / maxf(SoundManager.late_grace, 0.001))
	var on_beat: bool = snap > 0.0 and not _weapon.is_beat_spent(song_time)
	var indicator_size := 90.0 - 20.0 * approach
	if on_beat:
		indicator_size = 105.0
	if armed:
		indicator_size = 72.0
	_aim_assist_indicator.size = Vector2.ONE * indicator_size
	_aim_assist_indicator.modulate = Color(1.0, 0.8, 0.8, 0.85)
	if on_beat:
		_aim_assist_indicator.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if armed:
		_aim_assist_indicator.modulate = Color(1.0, 0.75, 0.15, 1.0)
	var missed: bool = _weapon.timing_feedback_active() and _weapon.last_timing_result == "MISS"
	if missed:
		_aim_assist_indicator.modulate = Color(0.55, 0.55, 0.55, 0.55)
	_aim_assist_indicator.position = screen_point - _aim_assist_indicator.size * 0.5
	_aim_assist_indicator.show()

func _update_beat_debug() -> void:
	_beat_debug.visible = show_beat_debug and game_started
	if not _beat_debug.visible:
		return
	var song_time: float = SoundManager.song_position()
	var beat: int = roundi((song_time - SoundManager.beat_offset) / SoundManager.beat_interval())
	var target_name := "none"
	if is_instance_valid(_weapon) and is_instance_valid(_weapon.aim_assist_target):
		target_name = str(_weapon.aim_assist_target.name)
	_beat_debug.text = "Song %.3f  Beat %d  Phase %.2f  Offset %+.3f\nInput %s  Target %s" % [song_time, beat, SoundManager.beat_phase(song_time), SoundManager.nearest_beat_offset(song_time), _weapon.last_timing_result, target_name]

func _on_weapon_fired():
	if not game_started or player.beat_dash_mode:
		return
	anim_player.play("shoot")

func _on_player_damaged():
	if not game_started:
		return
	sync_health_bar()
	combo_meter.reset_combo()
	show_damage_vignette()

func _on_player_died():
	SoundManager.play_sfx(SoundManager.SFX_PLAYER_DEATH)
	if is_paused:
		toggle_pause()
	_show_end_screen("You Died")
	emit_signal("game_over")

func sync_health_bar():
	if not is_instance_valid(health_bar) or not player.has_node("Health"):
		return
	if not health_bar.has_method("set_value"):
		return

	var health = player.get_node("Health")
	var max_health := float(health.max_health)
	if max_health <= 0.0:
		return
	var hp_percent := (float(health.current_health) / max_health) * 100.0
	health_bar.min_value = 0.0
	health_bar.max_value = 100.0
	health_bar.value = hp_percent

func _on_ammo_changed(current_ammo: int, max_ammo: int):
	if not ammo_label:
		return
	ammo_label.text = str(current_ammo) + "/" + str(max_ammo)

func calculate_resting_opacity() -> float:
	var health_ratio = _get_health_ratio()
	if health_ratio < 0.0:
		return 0.0
	# Opacity increases as health decreases (inverse of health percent)
	return 1.0 - health_ratio

func _get_health_ratio() -> float:
	if not player.has_node("Health"):
		return -1.0

	var health = player.get_node("Health")
	if health.max_health <= 0:
		return -1.0
	return float(health.current_health) / float(health.max_health)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if game_started and not GameFlow.stage_complete:
			toggle_pause()

func toggle_pause() -> void:
	is_paused = !is_paused
	get_tree().paused = is_paused
	pause_screen.visible = is_paused
	mobile_controls.set_active(not is_paused and game_started)
	if is_paused:
		SoundManager.play_sfx(SoundManager.SFX_PAUSE)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		SoundManager.play_sfx(SoundManager.SFX_UNPAUSE)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if mobile_controls.enabled else Input.MOUSE_MODE_CAPTURED)

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_quit_pressed() -> void:
	if GameFlow.active:
		GameFlow.return_to_menu()
		return
	get_tree().paused = false
	get_tree().reload_current_scene()

func _update_speedlines(delta: float) -> void:
	if not game_started or not speedlines:
		return
	var speed = player.velocity.length()
	var minimum_speed: float = SPEEDLINES_MIN_SPEED
	var maximum_speed: float = player.MAX_SPEED
	var target_density = clampf(remap(speed, minimum_speed, maximum_speed, 0.0, SPEEDLINES_MAX_DENSITY), 0.0, SPEEDLINES_MAX_DENSITY)
	var current_density = speedlines.material.get_shader_parameter("line_density")
	var new_density = lerpf(current_density, target_density, SPEEDLINES_DENSITY_LERP * delta)
	speedlines.material.set_shader_parameter("line_density", new_density)
	speedlines.visible = new_density > 0.01

func _update_weapon_bob_sway(delta: float) -> void:
	if not game_started or not gun_sprite:
		return

	# Figure-eight bob (Lissajous curve: sin(t) for X, sin(2t) for Y)
	var speed = player.velocity.length()
	var move_amount = clampf(speed / player.MAX_SPEED, 0.0, 1.0)

	if move_amount > 0.01:
		_bob_time += delta * BOB_SPEED
	else:
		# Decay bob time when not moving so gun settles
		_bob_time = lerpf(_bob_time, 0.0, 10.0 * delta)

	# Lissajous curve for figure-eight
	var bob_offset_x = sin(_bob_time) * BOB_AMOUNT_X * move_amount
	var bob_offset_y = sin(_bob_time * 2.0) * BOB_AMOUNT_Y * move_amount

	# Turn-based sway
	var rotation_delta = player.rotation.y - _prev_player_rotation_y
	var target_sway = clampf(rotation_delta * SWAY_AMOUNT, -SWAY_MAX, SWAY_MAX)
	_sway_current = lerpf(_sway_current, target_sway, SWAY_LERP * delta)
	_prev_player_rotation_y = player.rotation.y

	# Apply combined offset and camera tilt to gun
	gun_sprite.position = _gun_base_pos + Vector2(bob_offset_x + _sway_current, bob_offset_y)
	gun_sprite.rotation = player.camera_tilt  # Match camera tilt

func show_damage_vignette():
	if not vignette or not player.has_node("Health"):
		return

	var target_opacity = calculate_resting_opacity()
	vignette.modulate.a = min(target_opacity + 0.3, 1.0)
	fade_timer = fade_duration

func show_win_screen():
	SoundManager.play_sfx(SoundManager.SFX_WIN)
	_show_end_screen("You Won")
	emit_signal("game_over")

func _on_start_pressed():
	combo_meter.set_active(true)
	game_started = true
	mobile_controls.set_active(true)
	start_screen.visible = false
	end_screen.visible = false
	gun_control.visible = not player.beat_dash_mode
	health_bar.visible = true
	ammo_label.visible = not player.beat_dash_mode
	vignette.visible = true
	sync_health_bar()
	emit_signal("start_game_requested")

func _on_options_pressed():
	pass

func _on_restart_pressed():
	if GameFlow.active:
		GameFlow.retry_stage()
		return
	get_tree().reload_current_scene()

func _show_start_screen():
	mobile_controls.set_active(false)
	combo_meter.set_active(false)
	start_screen.visible = true
	end_screen.visible = false
	gun_control.visible = false
	health_bar.visible = false
	ammo_label.visible = false
	vignette.visible = false

func _show_end_screen(title: String):
	mobile_controls.set_active(false)
	combo_meter.set_active(false)
	end_title.text = title
	end_screen.visible = true
	start_screen.visible = false
	gun_control.visible = false
	health_bar.visible = false
	ammo_label.visible = false
