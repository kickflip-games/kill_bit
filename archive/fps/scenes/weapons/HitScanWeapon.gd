extends Weapon

signal fired

@export var damage = 1
@export var fire_rate = 0.3
@export var tracer_start_offset := 0.25
@export var tracer_min_distance := 3.0
@export var hook_range: float = 20.0
@export_range(0.0, 30.0, 0.5) var lock_horizontal_degrees: float = 12.0
@export_range(0.0, 45.0, 0.5) var lock_vertical_degrees: float = 35.0
@export_range(0.0, 8.0, 0.25) var lock_retention_degrees: float = 2.0

const DECAL_LIFETIME = 8.0
const BULLET_TRACER_SCENE = preload("res://scenes/weapons/bullet_tracer.tscn")

@onready var raycast = $RayCast3D
@onready var bullet_decals_mesh:DecalInstanceCompatibility = $BulletDecals
@onready var camera: Camera3D = get_parent().get_node_or_null("Camera3D")

var can_fire = true
var _next_decal_index := 0
var aim_assist_target: Node3D = null
var last_timing_result: String = ""
var _pending_target: Node3D = null
var _pending_beat: int = -1
var _used_beat: int = -1
var _last_song_position: float = 0.0
var _feedback_until: float = 0.0

func _ready() -> void:
	# Initialize bullet decals
	if bullet_decals_mesh and bullet_decals_mesh.multimesh:
		# Keep decals in world space; do not inherit weapon/camera movement.
		bullet_decals_mesh.top_level = true
		bullet_decals_mesh.multimesh.visible_instance_count = 0

func _process(_delta: float) -> void:
	if not is_inside_tree() or get_world_3d() == null:
		return
	var song_time: float = SoundManager.song_position()
	if song_time < _last_song_position - 0.25:
		_used_beat = -1
		_clear_pending()
		_feedback_until = -1.0
	_last_song_position = song_time
	aim_assist_target = _find_lock_target(camera.global_position)
	if _pending_beat >= 0:
		if not is_instance_valid(_pending_target) or aim_assist_target != _pending_target:
			_clear_pending()
			_record_timing("MISS", song_time)
		elif song_time >= SoundManager.beat_offset + _pending_beat * SoundManager.beat_interval():
			_launch(_pending_target, _pending_beat)
			_clear_pending()

func fire():
	if get_parent().parkour_mode:
		get_parent().request_dash()
		return
	if get_parent().traversal_test_mode and not get_parent().beat_dash_mode:
		_fire_traversal_shot()
		return
	if not is_inside_tree() or get_parent().is_hooking:
		return
	var song_time: float = SoundManager.song_position()
	var interval: float = SoundManager.beat_interval()
	var beat: int = roundi((song_time - SoundManager.beat_offset) / interval)
	var offset: float = song_time - (SoundManager.beat_offset + beat * interval)
	var target := _find_lock_target(camera.global_position)
	aim_assist_target = target
	if _pending_beat >= 0:
		return
	if target == null or beat == _used_beat:
		_record_timing("MISS", song_time)
		return
	if offset < 0.0 and -offset <= SoundManager.early_buffer:
		_pending_target = target
		_pending_beat = beat
		_record_timing("EARLY", song_time)
	elif offset >= 0.0 and offset <= SoundManager.late_grace:
		_record_timing("PERFECT" if offset <= SoundManager.perfect_window else "LATE", song_time)
		_launch(target, beat)
	else:
		_record_timing("MISS", song_time)

func can_hook_target(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	if target.has_method("is_grapple_available"):
		if get_parent().parkour_mode and not get_parent().is_hooking:
			if get_parent().global_position.distance_to(target.global_position) < 1.8:
				return false
			if target == get_parent()._recent_anchor and get_parent()._anchor_cooldown > 0.0:
				return false
		return target.is_grapple_available()
	if target.get("is_dead") == true:
		return get_parent().traversal_test_mode and target.has_method("is_hookable_corpse") and target.is_hookable_corpse()
	return get_parent().beat_dash_mode or target.get("is_staggered") == true

func request_hook() -> void:
	# Traversal rooms test geometry independently of the rhythm gate.
	var target := _find_lock_target(camera.global_position)
	if not get_parent().is_hooking and can_hook_target(target):
		get_parent().hook_smash(target)

func _fire_traversal_shot() -> void:
	if not can_fire or not can_shoot() or get_parent().is_hooking:
		return
	can_fire = false
	consume_ammo()
	var hit := _perform_hitscan()
	var collider: Object = hit.collider
	if collider and collider.has_method("take_damage"):
		collider.take_damage(damage)
	elif hit.hit:
		_spawn_bullet_decal(hit.hit_point, hit.hit_normal, collider)
	_create_tracer_effect(hit.origin, hit.direction, hit.hit_point)
	SoundManager.play_sfx(SoundManager.SFX_PLAYER_SHOOTS)
	fired.emit()
	get_tree().create_timer(fire_rate).timeout.connect(func(): can_fire = true)

func has_lock_target() -> bool:
	return is_inside_tree() and get_world_3d() != null and _find_lock_target(camera.global_position) != null

func _launch(target: Node3D, beat: int) -> void:
	if not can_hook_target(target):
		_record_timing("MISS", SoundManager.song_position())
		return
	_used_beat = beat
	get_parent().hook_smash(target)
	fired.emit()

func _clear_pending() -> void:
	_pending_target = null
	_pending_beat = -1

func _record_timing(result: String, song_time: float) -> void:
	last_timing_result = result
	_feedback_until = song_time + 0.15

func timing_feedback_active() -> bool:
	return SoundManager.song_position() <= _feedback_until

func is_attack_armed() -> bool:
	return _pending_beat >= 0

func is_beat_spent(song_time: float) -> bool:
	return roundi((song_time - SoundManager.beat_offset) / SoundManager.beat_interval()) == _used_beat

func _target_point(enemy: Node3D) -> Vector3:
	var body_shape := enemy.get_node_or_null("CollisionShape3D") as CollisionShape3D
	return body_shape.global_position if body_shape else enemy.global_position

func _find_lock_target(origin: Vector3) -> Node3D:
	var best_score := INF
	var best: Node3D = null
	var space_state := get_world_3d().direct_space_state
	var ray_length: float = raycast.target_position.length() if raycast else 100.0
	var body = get_parent()
	var parkour_view: bool = body.parkour_mode
	var aim_basis: Basis = body.global_basis if parkour_view else camera.global_basis
	if parkour_view:
		# Camera lean, landing dip and speed FOV are presentation. Keep the
		# original aiming origin and frustum so the FX setting cannot change locks.
		origin = body.to_global(body._camera_base_pos)
	var aspect := camera.get_viewport().get_visible_rect().size.x / maxf(camera.get_viewport().get_visible_rect().size.y, 1.0)
	var vertical_tangent := tan(deg_to_rad(body._base_fov) * 0.5) if parkour_view else 0.0
	var horizontal_tangent := vertical_tangent * aspect
	if parkour_view and camera.keep_aspect == Camera3D.KEEP_WIDTH:
		horizontal_tangent = vertical_tangent
		vertical_tangent /= aspect
	# One scoring and obstruction path for anchors and enemies, without
	# registering non-hostile anchors with combat/director systems.
	var candidates := get_tree().get_nodes_in_group("enemies")
	for anchor in get_tree().get_nodes_in_group("grapple_anchors"):
		if not candidates.has(anchor):
			candidates.append(anchor)
	for candidate in candidates:
		var enemy := candidate as Node3D
		if not can_hook_target(enemy):
			continue
		var point := _target_point(enemy)
		var offset: Vector3 = point - origin
		var distance := offset.length()
		if distance > minf(ray_length, hook_range) or distance < 0.01:
			continue
		var local_dir: Vector3 = aim_basis.inverse() * (offset / distance)
		if local_dir.z >= 0.0:
			continue
		var horizontal_angle := absf(rad_to_deg(atan2(local_dir.x, -local_dir.z)))
		var vertical_angle := absf(rad_to_deg(atan2(local_dir.y, -local_dir.z)))
		if horizontal_angle > lock_horizontal_degrees or vertical_angle > lock_vertical_degrees:
			continue
		if parkour_view:
			if absf(local_dir.x / local_dir.z) > horizontal_tangent or absf(local_dir.y / local_dir.z) > vertical_tangent:
				continue
		elif camera.is_position_behind(point) or not camera.get_viewport().get_visible_rect().has_point(camera.unproject_position(point)):
			continue
		var query := PhysicsRayQueryParameters3D.create(origin, point)
		query.collision_mask = raycast.collision_mask
		query.collide_with_areas = raycast.collide_with_areas
		query.collide_with_bodies = raycast.collide_with_bodies
		query.exclude = [self, get_parent()]
		if enemy.get("is_dead") == true:
			# Corpses have no body collision. Other enemies and walls still block sight.
			if not space_state.intersect_ray(query).is_empty():
				continue
		elif space_state.intersect_ray(query).get("collider") != enemy:
			continue
		# Horizontal centre alignment decides the lock; height only breaks close ties.
		var score := horizontal_angle + vertical_angle * 0.01 + distance * 0.001
		if enemy == aim_assist_target:
			score -= lock_retention_degrees
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _perform_hitscan() -> Dictionary:
	if not is_inside_tree() or get_world_3d() == null:
		return {
			"origin": global_position,
			"direction": -global_basis.z.normalized(),
			"hit": false,
			"hit_point": global_position,
			"hit_normal": Vector3.ZERO,
			"collider": null
		}

	var origin: Vector3
	var direction: Vector3
	if camera and camera.is_inside_tree():
		origin = camera.global_position
		var screen_center := camera.get_viewport().get_visible_rect().size * 0.5
		direction = camera.project_ray_normal(screen_center).normalized()
	elif raycast and raycast.is_inside_tree():
		origin = raycast.global_position
		direction = -raycast.global_basis.z.normalized()
	else:
		origin = global_position
		direction = -global_basis.z.normalized()
	
	var ray_length:float = raycast.target_position.length() if raycast else 100.0
	if ray_length <= 0.0:
		ray_length = 100.0
	var end := origin + direction * ray_length
	
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	if raycast:
		query.collision_mask = raycast.collision_mask
		query.collide_with_areas = raycast.collide_with_areas
		query.collide_with_bodies = raycast.collide_with_bodies
	query.exclude = [self, get_parent()]
	
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		return {
			"origin": origin,
			"direction": direction,
			"hit": true,
			"hit_point": result.position,
			"hit_normal": result.normal,
			"collider": result.collider
		}
	
	return {
		"origin": origin,
		"direction": direction,
		"hit": false,
		"hit_point": end,
		"hit_normal": Vector3.ZERO,
		"collider": null
	}

func _spawn_bullet_decal(hit_pos: Vector3, hit_normal: Vector3, hit_collider: Object) -> void:
	# Only spawn decals on walls/environment, not on enemies
	if hit_collider and hit_collider.has_method("take_damage"):
		return
	
	SoundManager.play_sfx(SoundManager.SFX_BULLET_ENV)
	_add_bullet_decal(hit_pos, hit_normal)

func _add_bullet_decal(pos: Vector3, normal: Vector3) -> void:
	if not bullet_decals_mesh or not bullet_decals_mesh.multimesh:
		return
	if bullet_decals_mesh.multimesh.instance_count <= 0:
		return
	
	var current_index = _next_decal_index
	var s:float = bullet_decals_mesh.size.x
	var world_decal_transform = _make_decal_transform(pos, normal, s)
	var local_decal_transform = bullet_decals_mesh.global_transform.affine_inverse() * world_decal_transform
	bullet_decals_mesh.multimesh.set_instance_transform(current_index, local_decal_transform)
	bullet_decals_mesh.reset_instance(current_index)
	bullet_decals_mesh.fade_out_instance(current_index, 2.0, DECAL_LIFETIME - 2.0)
	if bullet_decals_mesh.multimesh.visible_instance_count < bullet_decals_mesh.multimesh.instance_count:
		bullet_decals_mesh.multimesh.visible_instance_count += 1
	_next_decal_index = (current_index + 1) % bullet_decals_mesh.multimesh.instance_count
	Log.dbg("Decal placed at", world_decal_transform)

func _make_decal_transform(pos: Vector3, normal: Vector3, decal_scale: float) -> Transform3D:
	var y_axis = normal
	var ref = Vector3.RIGHT if abs(normal.dot(Vector3.UP)) > 0.99 else Vector3.UP
	var x_axis = ref.cross(y_axis).normalized()
	var z_axis = x_axis.cross(y_axis).normalized()
	var spin = randf() * TAU
	var rx = x_axis * cos(spin) + z_axis * sin(spin)
	var rz = -x_axis * sin(spin) + z_axis * cos(spin)
	var b = Basis(rx, y_axis, rz).scaled(Vector3.ONE * decal_scale)
	return Transform3D(b, pos + normal * 0.01)

func _create_tracer_effect(start_origin: Vector3, shot_direction: Vector3, hit_point: Vector3) -> void:
	if not is_inside_tree():
		return

	var to_target := hit_point - start_origin
	if to_target.is_zero_approx():
		return
	var bullet_dir := shot_direction if not shot_direction.is_zero_approx() else to_target.normalized()
	var start_pos := start_origin + bullet_dir * tracer_start_offset
	if start_pos.distance_to(hit_point) <= tracer_min_distance:
		return
	
	var tracer = BULLET_TRACER_SCENE.instantiate()
	var tracer_parent := get_tree().current_scene if get_tree().current_scene else self
	tracer_parent.add_child(tracer)
	tracer.target_pos = hit_point
	tracer.look_at_from_position(start_pos, hit_point)
