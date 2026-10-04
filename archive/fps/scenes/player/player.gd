extends CharacterBody3D

const ParkourJuice = preload("res://scenes/parkour/parkour_juice.gd")
var parkour_juice

# Only the parkour course opts into momentum steering; combat defaults stay intact.
@export var parkour_mode := false
@export var surf_mode := false
@export_range(0.0, 0.5, 0.01) var surf_drag := 0.03
@export var parkour_air_acceleration := 12.0
@export var parkour_air_drag := 0.12
@export var parkour_speed_limit := 32.0
@export var hook_blocked_timeout := 0.18
@export var anchor_reuse_delay := 0.45
var _hook_blocked_time := 0.0
var _hook_previous_position := Vector3.ZERO
var _recent_anchor: Node3D
var _anchor_cooldown := 0.0
var _grapple_input_consumed := false

@export var traversal_test_mode := false
@export var beat_dash_mode := false
@export var air_dash_enabled := true
@export var air_dash_speed := 42.0
var _air_dash_available := true

const MAX_SPEED = 8.0
const ACCEL = 14.0
const FRICTION = 14.0
const JUMP_SPEED = 5.5
const MOUSE_SENS = 0.002
const FLOOR_SNAP_LENGTH: float = 0.35

const SHAKE_FIRE: float = 0.018
const SHAKE_DAMAGE: float = 0.05
const SHAKE_HOOK: float = 0.12
const SHAKE_DECAY: float = 8.0

const HOOK_SPEED: float = 38.0
const HOOK_ARRIVE_DIST: float = 1.2
const HOOK_RANGE: float = 20.0
const HOOK_SPLASH_RADIUS: float = 4.0
const HOOK_SPLASH_DAMAGE: int = 1
const HOOK_SPLASH_KNOCKBACK: float = 10.0
const HOOK_SLIDE_DURATION: float = 0.5
const HOOK_SLIDE_FRICTION: float = 1.5
@export var hook_exit_speed: float = 26.0
@export_range(0.0, 1.0, 0.05) var hook_exit_vertical_fraction: float = 0.4
@export_range(0.5, 1.0, 0.05) var hook_capsule_scale: float = 0.75

const TILT_MAX: float = 0.25     # max tilt in radians (~14 degrees)
const TILT_LERP: float = 8.0
const TILT_MIN_SPEED: float = 6.5  # match speedlines threshold

# Pitch tilt on slopes/stairs — commented out for now (not clean enough)
#const PITCH_TILT_MAX: float = 0.15  # max pitch tilt in radians (~8.6 degrees)
#const PITCH_TILT_LERP: float = 6.0

const FOV_INCREASE: float = 10.0  # degrees added to FOV at max speed
const FOV_LERP: float = 5.0       # how fast FOV transitions

@onready var camera = $Camera3D
@onready var weapon = $Weapon
@onready var hud = $Hud
@onready var health = $Health
@onready var _body_collision: CollisionShape3D = $CollisionShape3D

var _full_capsule: CapsuleShape3D
var _flight_capsule: CapsuleShape3D
var _full_capsule_position: Vector3
var _capsule_reduced: bool = false

var input_dir = Vector3.ZERO
var gameplay_active = false
var is_hooking: bool = false
var _hook_target: Node3D = null
var _hook_launch_direction: Vector3 = Vector3.ZERO
var _hook_slide_timer: float = 0.0
var _shake_strength: float = 0.0
var _camera_base_pos: Vector3
var camera_tilt: float = 0.0  # Exposed for HUD to sync gun rotation
var _base_fov: float = 75.0
var _gravity: float = 9.8

func _is_debug_fly_active() -> bool:
	var debug_fly_camera := get_node_or_null("/root/DebugFlyCamera")
	return debug_fly_camera != null and debug_fly_camera.has_method("is_active") and debug_fly_camera.is_active()

func _ready():
	_full_capsule = _body_collision.shape.duplicate() as CapsuleShape3D
	_flight_capsule = _full_capsule.duplicate() as CapsuleShape3D
	_flight_capsule.radius *= hook_capsule_scale
	_flight_capsule.height *= hook_capsule_scale
	_full_capsule_position = _body_collision.position
	_body_collision.shape = _full_capsule
	add_to_group("player")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	floor_snap_length = FLOOR_SNAP_LENGTH
	if surf_mode:
		floor_stop_on_slope = false
		floor_constant_speed = false
		floor_block_on_wall = false
	_camera_base_pos = camera.position
	_base_fov = camera.fov
	weapon.fired.connect(hud._on_weapon_fired)
	weapon.fired.connect(func(): _shake_camera(SHAKE_FIRE))
	hud.start_game_requested.connect(_on_start_game_requested)
	hud.game_over.connect(_on_game_over)
	if parkour_mode:
		parkour_juice = ParkourJuice.new()
		parkour_juice.name = "ParkourJuice"
		add_child(parkour_juice)
		parkour_juice.configure(self)

func _process(delta: float) -> void:
	if gameplay_active and not get_tree().paused and not _is_debug_fly_active():
		rotate_y(-hud.mobile_controls.turn * hud.mobile_controls.TURN_SPEED * delta)
	if parkour_mode and is_instance_valid(parkour_juice):
		parkour_juice.update_effects(delta)
		return
	# Camera shake
	if _shake_strength > 0.0:
		_shake_strength = lerpf(_shake_strength, 0.0, SHAKE_DECAY * delta)
		if _shake_strength < 0.001:
			_shake_strength = 0.0
		camera.position = _camera_base_pos + Vector3(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength),
			0.0
		)
	else:
		camera.position = _camera_base_pos
	
	# Camera tilt/roll while strafing (left/right movement).
	if gameplay_active:
		var speed = velocity.length()
		var tilt_speed_factor = clampf(remap(speed, TILT_MIN_SPEED, MAX_SPEED, 0.0, 1.0), 0.0, 1.0)
		var local_velocity = global_transform.basis.inverse() * velocity
		var strafe_factor = clampf(local_velocity.x / MAX_SPEED, -1.0, 1.0)
		var target_tilt = -strafe_factor * TILT_MAX * tilt_speed_factor
		camera_tilt = lerpf(camera_tilt, target_tilt, TILT_LERP * delta)
		camera.rotation.z = camera_tilt
		
		# Camera pitch down on slopes/stairs — commented out (not clean enough)
		#if is_on_floor():
		#	var floor_normal = get_floor_normal()
		#	# Calculate pitch angle from floor normal (positive = looking down)
		#	var pitch_angle = atan2(floor_normal.z, floor_normal.y) - PI/2
		#	var target_pitch = clampf(pitch_angle, -PITCH_TILT_MAX, PITCH_TILT_MAX)
		#	camera.rotation.x = lerpf(camera.rotation.x, target_pitch, PITCH_TILT_LERP * delta)
		#else:
		#	camera.rotation.x = lerpf(camera.rotation.x, 0.0, PITCH_TILT_LERP * delta)
		
		# Dynamic FOV based on speed
		var speed_factor = clampf(speed / MAX_SPEED, 0.0, 1.0)
		var target_fov = _base_fov + (FOV_INCREASE * speed_factor)
		camera.fov = lerpf(camera.fov, target_fov, FOV_LERP * delta)
	else:
		# Reset tilt and FOV when not in gameplay
		camera_tilt = 0.0
		camera.rotation.z = 0.0
		camera.fov = _base_fov

func _shake_camera(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)

func take_damage(amount):
	if not gameplay_active or is_hooking:
		return
	health.take_damage(amount)
	Log.dbg("Player took damage", {"amount": amount, "hp_remaining": health.current_health})
	SoundManager.play_sfx(SoundManager.SFX_PLAYER_TAKES_DAMAGE)
	_shake_camera(SHAKE_DAMAGE)

func trigger_win():
	if not gameplay_active:
		return
	if GameFlow.active:
		GameFlow.complete_stage()
		return

	hud.show_win_screen()

func _on_start_game_requested():
	if gameplay_active:
		return

	gameplay_active = true
	Log.info("Game started")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if hud.mobile_controls.enabled else Input.MOUSE_MODE_CAPTURED)
	GameManager.register_player(self)

func _on_game_over():
	gameplay_active = false
	Log.info("Game over")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _input(event):
	if not gameplay_active or get_tree().paused:
		return
	if _is_debug_fly_active():
		return
	if hud.mobile_controls.enabled and (event is InputEventMouseMotion or event is InputEventMouseButton):
		return

	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * MOUSE_SENS)
		# Keep the Doom-style horizon level; locks supply vertical attack travel.
		camera.rotation.x = 0.0
	
	if event is InputEventMouseButton and event.pressed:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		if (traversal_test_mode or beat_dash_mode) and event.button_index == MOUSE_BUTTON_RIGHT:
			request_dash()

func request_dash() -> void:
	if not gameplay_active or get_tree().paused or _is_debug_fly_active():
		return
	if parkour_mode:
		if is_hooking:
			_end_hook(false)
			velocity = velocity.limit_length(parkour_speed_limit)
			_hook_slide_timer = HOOK_SLIDE_DURATION
			_shake_camera(SHAKE_FIRE)
			if is_instance_valid(parkour_juice):
				parkour_juice.grapple_release()
		else:
			weapon.request_hook()
	elif is_hooking and (traversal_test_mode or beat_dash_mode):
		_end_hook(false)
		_hook_slide_timer = HOOK_SLIDE_DURATION
	elif traversal_test_mode and not beat_dash_mode:
		weapon.request_hook()
	else:
		weapon.fire()


func _physics_process(delta):
	if is_instance_valid(parkour_juice):
		parkour_juice.begin_physics_step()
	_anchor_cooldown = maxf(0.0, _anchor_cooldown - delta)
	_grapple_input_consumed = false
	# Inputs are normally read outside flight. Trial release must remain responsive.
	if parkour_mode and gameplay_active and is_hooking and Input.is_action_just_pressed("shoot"):
		request_dash()
		_grapple_input_consumed = true
	if traversal_test_mode and is_on_floor():
		_air_dash_available = true
	if _capsule_reduced and not is_hooking:
		_try_restore_capsule()
	if is_hooking:
		_handle_hook_movement(delta)
		move_and_slide()
		if is_instance_valid(parkour_juice):
			parkour_juice.finish_physics_step()
		return

	if gameplay_active:
		handle_input()
		handle_movement(delta)
		_apply_gravity(delta)
	else:
		var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
		horizontal_velocity = horizontal_velocity.lerp(Vector3.ZERO, FRICTION * delta)
		velocity.x = horizontal_velocity.x
		velocity.z = horizontal_velocity.z
		_apply_gravity(delta)

	if parkour_mode:
		velocity = velocity.limit_length(parkour_speed_limit)
	move_and_slide()

	if _hook_slide_timer > 0.0:
		for i in get_slide_collision_count():
			var normal_y: float = get_slide_collision(i).get_normal().y
			# Upward-facing steep banks support surfing. Upright obstacles still
			# end the hook exit slide; move_and_slide keeps their collision response.
			if normal_y < 0.7 and not (surf_mode and normal_y > 0.05):
				_hook_slide_timer = 0.0
				if not surf_mode:
					velocity.x = 0.0
					velocity.z = 0.0
				break

	if is_instance_valid(parkour_juice):
		parkour_juice.finish_physics_step()

func hook_smash(target: Node3D) -> void:
	if is_hooking or not is_instance_valid(target):
		return
	if target.has_method("is_grapple_available"):
		if target == _recent_anchor and _anchor_cooldown > 0.0:
			return
		_recent_anchor = target
		_anchor_cooldown = anchor_reuse_delay
	_hook_blocked_time = 0.0
	_hook_previous_position = global_position
	_body_collision.shape = _flight_capsule
	# Keep the feet at the same height so shrinking does not drop us into floors.
	_body_collision.position = _full_capsule_position - Vector3.UP * ((_full_capsule.height - _flight_capsule.height) * 0.5)
	_capsule_reduced = true
	is_hooking = true
	_hook_target = target
	_hook_launch_direction = global_position.direction_to(target.global_position)
	if is_instance_valid(parkour_juice):
		parkour_juice.grapple_start()
	set_collision_mask_value(2, false)  # Pass through enemies during smash
	Log.info("Hook-Smash launched", {"target": target.name})

func _handle_hook_movement(delta: float) -> void:
	if not is_instance_valid(_hook_target):
		_end_hook(false)
		return
	if _hook_target.has_method("is_grapple_available") and not _hook_target.is_grapple_available():
		_end_hook(false)
		return
	if _hook_target.get("is_dead") == true and not (traversal_test_mode and _hook_target.is_hookable_corpse()):
		_end_hook(false)
		return

	var to_target: Vector3 = _hook_target.global_position - global_position
	if parkour_mode:
		# move_and_slide sweeps geometry; detect a flight blocked against a wall.
		if is_on_wall() or global_position.distance_to(_hook_previous_position) < 0.02:
			_hook_blocked_time += delta
		else:
			_hook_blocked_time = 0.0
		_hook_previous_position = global_position
		if _hook_blocked_time >= hook_blocked_timeout:
			_end_hook(true)
			return
	# Stop before overshooting a small target at low frame rates. No teleport.
	var arrival_distance := maxf(HOOK_ARRIVE_DIST, HOOK_SPEED * delta) if parkour_mode else HOOK_ARRIVE_DIST
	if to_target.length() < arrival_distance:
		_on_hook_impact()
		return

	velocity = to_target.normalized() * HOOK_SPEED

func _on_hook_impact() -> void:
	var target := _hook_target
	var impact_pos := target.global_position
	_end_hook(false)
	SoundManager.play_sfx(SoundManager.SFX_PLAYER_HIT_ENEMY)
	var travel_direction := velocity.normalized() if parkour_mode and not velocity.is_zero_approx() else _hook_launch_direction
	var exit_direction := Vector3(travel_direction.x, travel_direction.y * hook_exit_vertical_fraction, travel_direction.z).normalized()
	velocity = exit_direction * hook_exit_speed
	if target.has_method("on_grapple_arrival"):
		target.on_grapple_arrival()
		if is_instance_valid(parkour_juice):
			parkour_juice.grapple_arrival(impact_pos)
		_hook_slide_timer = HOOK_SLIDE_DURATION
		velocity = velocity.limit_length(parkour_speed_limit) if parkour_mode else velocity
		_shake_camera(SHAKE_FIRE)
		return
	if traversal_test_mode:
		target.consume_hook_anchor()
	_hook_slide_timer = HOOK_SLIDE_DURATION
	if is_instance_valid(target) and not target.is_dead:
		target.die()
	_shake_camera(SHAKE_HOOK)
	_apply_hook_splash(impact_pos, target)
	Log.info("Hook-Smash impact executed")

func _apply_hook_splash(impact_pos: Vector3, killed_target: Node3D) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == killed_target or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var dist: float = enemy.global_position.distance_to(impact_pos)
		if dist > HOOK_SPLASH_RADIUS:
			continue
		var falloff: float = 1.0 - dist / HOOK_SPLASH_RADIUS
		var away_dir: Vector3 = (enemy.global_position - impact_pos).normalized()
		away_dir.y = maxf(away_dir.y + 0.3, 0.3)  # slight upward kick
		away_dir = away_dir.normalized()
		enemy.apply_splash_damage(HOOK_SPLASH_DAMAGE)
		enemy.apply_knockback(away_dir * HOOK_SPLASH_KNOCKBACK * falloff)
		Log.dbg("Hook splash hit", {"enemy": enemy.name, "dist": dist, "falloff": falloff})

func _end_hook(zero_velocity: bool = true) -> void:
	if is_instance_valid(_hook_target) and _hook_target.has_method("is_grapple_available"):
		_recent_anchor = _hook_target
		_anchor_cooldown = anchor_reuse_delay
	is_hooking = false
	_hook_target = null
	set_collision_mask_value(2, not (traversal_test_mode or beat_dash_mode))  # Traversal releases pass through anchors.
	if zero_velocity:
		velocity = Vector3.ZERO
	elif parkour_mode:
		velocity = velocity.limit_length(parkour_speed_limit)

func _try_restore_capsule() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _full_capsule
	query.transform = _body_collision.global_transform
	query.transform.origin = to_global(_full_capsule_position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.0
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return
	_body_collision.shape = _full_capsule
	_body_collision.position = _full_capsule_position
	_capsule_reduced = false

func handle_input():
	if _is_debug_fly_active():
		input_dir = Vector3.ZERO
		return

	input_dir = Vector3.ZERO
	
	if Input.is_action_pressed("move_forwards"):
		input_dir.z -= 1
	if Input.is_action_pressed("move_backwards"):
		input_dir.z += 1
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1
		
	var touch_move: Vector2 = hud.mobile_controls.movement
	input_dir += Vector3(touch_move.x, 0.0, touch_move.y)
	input_dir = input_dir.limit_length()
	# Use global basis so movement follows view direction even if parent nodes are rotated.
	input_dir = global_transform.basis.orthonormalized() * input_dir
	input_dir.y = 0.0
	
	if Input.is_action_just_pressed("shoot") and not hud.mobile_controls.enabled and not _grapple_input_consumed:
		Log.dbg("Player shot, going to weapon")
		weapon.fire()
	if Input.is_action_just_pressed("jump_or_dash"):
		request_jump()

func request_jump() -> void:
	if not gameplay_active or get_tree().paused or is_hooking or _is_debug_fly_active():
		return
	if beat_dash_mode:
		if is_on_floor():
			_hook_slide_timer = 0.0
			velocity.y = JUMP_SPEED
	elif traversal_test_mode:
		if is_on_floor():
			_hook_slide_timer = 0.0
			velocity.y = JUMP_SPEED
		elif air_dash_enabled and _air_dash_available:
			_air_dash_available = false
			var direction: Vector3 = input_dir.normalized() if input_dir != Vector3.ZERO else -global_basis.z
			velocity.x = direction.x * air_dash_speed
			velocity.z = direction.z * air_dash_speed
			_hook_slide_timer = HOOK_SLIDE_DURATION
	elif weapon.has_lock_target():
		weapon.fire()
	elif is_on_floor():
		_hook_slide_timer = 0.0
		velocity.y = JUMP_SPEED

	if is_instance_valid(parkour_juice) and is_on_floor() and velocity.y == JUMP_SPEED:
		parkour_juice.jump()

func handle_movement(delta):
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)

	if parkour_mode and (surf_mode or not is_on_floor() or _hook_slide_timer > 0.0):
		_hook_slide_timer = maxf(0.0, _hook_slide_timer - delta)
		# Add only the missing component along the desired direction. Looking or
		# steering cannot rotate all of the existing momentum into a new heading.
		horizontal_velocity *= exp(-(surf_drag if surf_mode else parkour_air_drag) * delta)
		if input_dir != Vector3.ZERO:
			var desired := input_dir.normalized()
			var add_speed := maxf(0.0, MAX_SPEED - horizontal_velocity.dot(desired))
			horizontal_velocity += desired * minf(add_speed, parkour_air_acceleration * delta)
		horizontal_velocity = horizontal_velocity.limit_length(parkour_speed_limit)
	elif _hook_slide_timer > 0.0:
		_hook_slide_timer -= delta
		horizontal_velocity = horizontal_velocity.lerp(Vector3.ZERO, HOOK_SLIDE_FRICTION * delta)
	elif input_dir != Vector3.ZERO:
		var target_velocity:Vector3 = input_dir * MAX_SPEED
		horizontal_velocity = horizontal_velocity.lerp(target_velocity, ACCEL * delta)
	else:
		horizontal_velocity = horizontal_velocity.lerp(Vector3.ZERO, FRICTION * delta)
	
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

func _apply_gravity(delta: float) -> void:
	if surf_mode:
		# Continuous gravity lets swept collision project motion down the banks.
		# Existing jump input and floor snap still handle takeoff/landing.
		if is_on_floor() and velocity.y <= 0.0:
			# Grounded CharacterBody motion clears downward velocity. Carry the
			# tangent force explicitly so a shallow downhill can build speed too.
			velocity += Vector3.DOWN.slide(get_floor_normal()) * _gravity * delta
		velocity.y -= _gravity * delta
		return
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta


func add_pickup(type, amount):
	SoundManager.play_sfx(SoundManager.SFX_PICKUP)
	match type:
		0: # Health (Matches PickupType.HEALTH)
			if health:
				health.current_health = mini(health.current_health + amount, health.max_health)
				hud.sync_health_bar()
				Log.info("Pickup collected", {"type": "HEALTH", "amount": amount, "new_health": health.current_health})
		1: # Ammo (Matches PickupType.AMMO)
			if weapon:
				weapon.current_ammo = mini(weapon.current_ammo + amount, weapon.max_ammo)
				weapon.emit_signal("ammo_changed", weapon.current_ammo, weapon.max_ammo)
				Log.info("Pickup collected", {"type": "AMMO", "amount": amount, "new_ammo": weapon.current_ammo})


func apply_spring_launch(launch_velocity: Vector3) -> void:
	if not gameplay_active:
		return
	_end_hook(false)
	velocity = launch_velocity.limit_length(parkour_speed_limit)
	_hook_slide_timer = HOOK_SLIDE_DURATION
	weapon._clear_pending()
	_shake_camera(SHAKE_FIRE)

	if is_instance_valid(parkour_juice):
		parkour_juice.spring_launch()
