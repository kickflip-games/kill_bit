extends "res://levels/test_box.gd"

var total_enemies := 0
var remaining_enemies := 0
var finished := false
var arena_enemies: Array[Node] = []

func _ready() -> void:
	super._ready()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_ancestor_of(enemy):
			arena_enemies.append(enemy)
	total_enemies = arena_enemies.size()
	remaining_enemies = total_enemies
	GameManager.kill_registered.connect(_on_kill_registered)

func _on_kill_registered() -> void:
	remaining_enemies = 0
	for enemy in arena_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			remaining_enemies += 1
	if remaining_enemies == 0 and total_enemies > 0 and not finished and player.gameplay_active:
		finished = true
		# Clearing the arena ends the hazard challenge and opens the existing victory screen.
		for area in $Hazards.find_children("*", "Area3D", true, false):
			area.set_deferred("monitoring", false)
		$Hazards.process_mode = Node.PROCESS_MODE_DISABLED
		Log.info("BOX arena cleared", {"seconds": elapsed, "enemies": total_enemies})
		_update_objective_label()
		player.trigger_win()

func _process(delta: float) -> void:
	if not player.gameplay_active or get_tree().paused:
		return
	if not finished:
		elapsed += delta
	_update_objective_label()

func _update_objective_label() -> void:
	var objective := "ARENA CLEAR" if finished else "KILL ALL ENEMIES"
	stopwatch.text = "%s  |  %d / %d LEFT  |  %05.2f  |  F5 restart" % [objective, remaining_enemies, total_enemies, elapsed]
