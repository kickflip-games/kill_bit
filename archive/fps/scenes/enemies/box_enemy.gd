extends BaseEnemy

## Arena roles share ledge-safe movement, suppression and hook eligibility.
const BULLET_SCENE = preload("res://scenes/enemies/shooter/projectile/bullet.tscn")

enum ArenaRole { SENTRY, STRAFER, RUSHER }
@export var arena_role: ArenaRole = ArenaRole.SENTRY
@export var preferred_distance: float = 8.0
@export var shot_windup: float = 0.55

@export var roam_radius: float = 1.5
@export var shot_interval_min: float = 3.0
@export var shot_interval_max: float = 5.0
@export var attack_range: float = 20.0

@export_group("Close Range Melee")
@export var melee_range: float = 2.2
@export var melee_cooldown: float = 1.0

@onready var melee_hurtbox: Area3D = $Hurtbox

@export_group("Leading Shots")
@export_range(0.0, 1.0) var lead_shot_chance: float = 0.35
@export var bullet_speed: float = 8.0
@export var max_lead_time: float = 0.6
@export var max_lead_distance: float = 4.0
@export var lead_aim_error: float = 0.25

var _home: Vector3
var _destination: Vector3
var _roam_timer: float = 0.0
var _shot_timer: float = 0.0
var _suppression_timer: float = 0.0
var _strafe_sign: float = 1.0
var _windup_timer: float = -1.0
var _role_label: Label3D

func _ready() -> void:
	movement_type = MovementType.DIRECT
	super._ready()
	_home = global_position
	_destination = _home
	_roam_timer = randf_range(0.5, 1.5)
	_shot_timer = randf_range(2.0, shot_interval_max)
	# Keep damage in the shared hurtbox; only enable it for close combat.
	melee_hurtbox.repeat_cooldown = melee_cooldown
	var melee_shape := SphereShape3D.new()
	melee_shape.radius = melee_range - 0.4
	melee_hurtbox.get_node("CollisionShape3D").shape = melee_shape
	_set_hurtbox_enabled(false)
	_strafe_sign = -1.0 if randf() < 0.5 else 1.0
	_role_label = Label3D.new()
	_role_label.text = ["SENTRY", "STRAFER", "RUSHER"][arena_role]
	_role_label.position.y = 2.1
	_role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_role_label.font_size = 32
	_role_label.pixel_size = 0.006
	add_child(_role_label)

func _calculate_target_position(delta: float) -> Vector3:
	if arena_role != ArenaRole.SENTRY and is_instance_valid(player) and player.gameplay_active:
		var toward := player.global_position - global_position
		toward.y = 0.0
		if toward.length() <= attack_range:
			_roam_timer -= delta
			if _roam_timer <= 0.0:
				_strafe_sign *= -1.0
				_roam_timer = randf_range(2.0, 3.5)
			var direction := toward.normalized()
			if arena_role == ArenaRole.STRAFER:
				var tangent := Vector3(-direction.z, 0.0, direction.x) * _strafe_sign
				var spacing := clampf((toward.length() - preferred_distance) / 4.0, -1.0, 1.0)
				direction = (tangent + direction * spacing).normalized()
			_destination = global_position + direction * 2.0
			return _destination
	_roam_timer -= delta
	if _roam_timer <= 0.0:
		var angle := randf() * TAU
		_destination = _home + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(roam_radius * 0.75, roam_radius)
		_roam_timer = randf_range(1.5, 2.5)
	return _destination

func _execute_movement(delta: float) -> void:
	# These hand-built arenas have no navigation mesh. Patrol directly,
	# letting the body handle walls and checking floor height before stepping.
	var offset := _destination - global_position
	offset.y = 0.0
	if offset.length() < 0.25:
		_apply_horizontal_damping(delta)
		return
	var direction := offset.normalized()
	var ahead := global_position + direction * 0.7
	var below := _floor_hit(global_position)
	var next_floor := _floor_hit(ahead)
	# The floor probe looks ahead for ledges; the leash checks the actual
	# next step. Checking the probe against the leash shortened every patrol.
	var home_offset: Vector3 = global_position + direction * move_speed * delta - _home
	home_offset.y = 0.0
	if next_floor.is_empty() or below.is_empty() or home_offset.length() > roam_radius:
		_destination = _home
		_strafe_sign *= -1.0
		_apply_horizontal_damping(delta)
		return
	if absf(next_floor.position.y - below.position.y) > 0.35:
		_destination = _home
		_strafe_sign *= -1.0
		_apply_horizontal_damping(delta)
		return
	var desired: Vector3 = direction * move_speed
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)
	if is_on_wall():
		_roam_timer = 0.0

func _floor_hit(origin: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 3.0, 1)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not is_instance_valid(player):
		return
	_suppression_timer = maxf(0.0, _suppression_timer - delta)
	_shot_timer = maxf(0.0, _shot_timer - delta)
	var close := _update_melee()
	if close or is_stunned or _suppression_timer > 0.0 or not player.gameplay_active:
		_cancel_windup()
		return
	if arena_role == ArenaRole.RUSHER or _shot_timer > 0.0:
		return
	if not player.get("gameplay_active") or global_position.distance_to(player.global_position) > attack_range:
		_cancel_windup()
		return
	var muzzle := global_position + Vector3.UP * 0.5
	var aim := player.global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(muzzle, aim, 1)
	query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_cancel_windup()
		return
	if _windup_timer < 0.0:
		_windup_timer = shot_windup
		_role_label.text = "● FIRING ●"
		return
	_windup_timer -= delta
	if _windup_timer > 0.0:
		return
	var leading := randf() < lead_shot_chance
	if leading:
		aim = _leading_aim(muzzle, aim)
	var bullet := BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle
	bullet.direction = (aim - muzzle).normalized()
	bullet.speed = bullet_speed
	SoundManager.play_sfx(SoundManager.SFX_ENEMY_SHOOTS)
	Log.dbg("BOX sentry fired", {"enemy": name, "leading": leading})
	_shot_timer = randf_range(shot_interval_min, shot_interval_max)
	_cancel_windup()

func _cancel_windup() -> void:
	_windup_timer = -1.0
	_role_label.text = ["SENTRY", "STRAFER", "RUSHER"][arena_role]

func _update_melee() -> bool:
	var close := global_position.distance_to(player.global_position) <= melee_range
	var can_melee: bool = close and player.gameplay_active and not player.is_hooking and not is_stunned and _suppression_timer <= 0.0
	if can_melee:
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, player.global_position + Vector3.UP * 0.5, 1)
		query.exclude = [get_rid()]
		can_melee = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if melee_hurtbox.monitoring != can_melee:
		_set_hurtbox_enabled(can_melee)
	return close

func _leading_aim(muzzle: Vector3, current_aim: Vector3) -> Vector3:
	var travel_time := minf(muzzle.distance_to(current_aim) / maxf(bullet_speed, 0.1), max_lead_time)
	# Predict horizontal movement only: jumps and falls are not linear.
	var target_velocity: Vector3 = player.velocity
	target_velocity.y = 0.0
	var lead := (target_velocity * travel_time).limit_length(max_lead_distance)
	var angle := randf() * TAU
	var error := Vector3(cos(angle), 0.0, sin(angle)) * randf_range(0.0, lead_aim_error)
	return current_aim + lead + error

func take_damage(amount) -> void:
	super.take_damage(amount)
	_suppression_timer = 2.0
