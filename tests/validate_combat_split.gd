extends SceneTree
## Run against source or build/staging with --headless --fixed-fps 60.

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	print("CHECK ", "PASS " if condition else "FAIL ", message)
	if not condition:
		failures.append(message)

func frames(count: int) -> void:
	for index in range(count):
		await physics_frame
		await process_frame

func run() -> void:
	root.size = Vector2i(1280, 720)
	var flow = root.get_node("GameFlow")
	var sound = root.get_node("SoundManager")
	check(flow.STAGES.size() == 2, "Campaign contains both combat stages")
	check(not ResourceLoader.exists("res://levels/parkour/parkour_trial.tscn"), "Parkour courses are absent")
	check(not ResourceLoader.exists("res://scenes/parkour/grapple_controller.tscn"), "Parkour controller is absent")
	for stage in range(flow.STAGES.size()):
		flow.start_run(stage, true)
		await frames(8)
		var body = root.get_node("GameManager").player
		check(body != null and body.gameplay_active, "Combat stage starts: " + flow.STAGES[stage].title)
		check(not body.beat_dash_mode, "Campaign shooting is independent of beat timing")
		check(body.hud.gun_control.visible and body.hud.ammo_label.visible, "Gun and ammo remain visible")
		check(body.hud.health_bar.visible, "Health remains visible")
		check(body.get_collision_mask_value(2), "Player retains enemy collision")
		flow.active = false
		flow.transitioning = false
		flow.session = null
		current_scene.queue_free()
		await frames(3)
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var body = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(body)
	body.set_physics_process(false)
	body.hud._on_start_pressed()
	body.camera.current = true
	var enemy = load("res://scenes/enemies/melee/enemy_melee.tscn").instantiate()
	enemy.position = Vector3(0, 1, -10)
	world.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.set_process(false)
	enemy.stagger_duration = 60.0
	enemy.health.max_health = 2
	enemy.health.current_health = 2
	enemy.unstagger()
	await frames(4)
	check(not body.weapon.has_lock_target(), "Healthy enemy is not a hook-smash lock")
	var ammo: int = body.weapon.current_ammo
	body.weapon.fire()
	await frames(3)
	check(body.weapon.current_ammo == ammo - 1, "Hitscan consumes one round")
	check(enemy.health.current_health == 1 and enemy.is_staggered, "Hitscan damages and staggers the real enemy")
	check(body.weapon.aim_assist_target == enemy, "Staggered enemy acquires a lock")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1, -5)
	world.add_child(wall)
	await frames(3)
	check(not body.weapon.has_lock_target(), "A real wall blocks target locking")
	wall.queue_free()
	await frames(3)
	body.weapon.can_fire = true
	body.weapon.fire()
	check(body.is_hooking and body._hook_target == enemy, "Locked fire launches hook-smash")
	check(body.weapon.current_ammo == ammo - 1, "Hook-smash does not consume ammunition")
	var hp: int = body.health.current_health
	body.take_damage(1)
	check(body.health.current_health == hp, "Hook flight retains damage immunity")
	body.set_physics_process(true)
	await frames(30)
	check(enemy.is_dead and not body.is_hooking, "Collision-aware flight reaches and kills the target")
	check(root.get_node("GameManager").kill_count > 0, "Combat kill counter receives the smash")
	body.set_physics_process(false)
	body.weapon.current_ammo = 0
	body.weapon.can_fire = true
	body.weapon.fire()
	check(body.weapon.current_ammo == 0 and not body.is_hooking, "Empty weapon cannot shoot or acquire a dead target")
	# Let hit-stun/decal timers finish before releasing their nodes.
	await frames(600)
	for child in sound.get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	current_scene.queue_free()
	await frames(3)
	enemy = null
	body = null
	world = null
	flow.session = null
	print("COMBAT_SPLIT_RESULT ", JSON.stringify({"checks": checks, "failures": failures}))
	quit(0 if failures.is_empty() else 1)
