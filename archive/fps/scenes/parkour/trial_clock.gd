@tool
extends RefCounted
## Course-local state. Physics time excludes pause; only RUNNING can finish.
enum State { READY, RUNNING, FINISHED }
var state := State.READY
var elapsed := 0.0
var personal_best := 0.0
var save_path := "user://parkour_bests.cfg"
var course_id := "switchback_v1"
var checkpoint_count: int = 0
var checkpoint_splits: Array[float] = []
var best_splits: Array[float] = []
var clean_run: bool = true
var last_split_delta: float = 0.0
var has_split_comparison: bool = false

func load_best() -> void:
	personal_best = 0.0
	best_splits.clear()
	var config := ConfigFile.new()
	if config.load(save_path) == OK:
		var saved_best: Variant = config.get_value(course_id, "seconds", 0.0)
		if not (saved_best is float or saved_best is int):
			return
		var value: float = float(saved_best)
		personal_best = value if is_finite(value) and value > 0.0 else 0.0
		if personal_best <= 0.0:
			return
		var saved_splits: Variant = config.get_value(course_id, "splits", [])
		if not saved_splits is Array or saved_splits.size() != checkpoint_count:
			return
		var previous := 0.0
		for split: Variant in saved_splits:
			if not (split is float or split is int):
				return
			var seconds := float(split)
			if not is_finite(seconds) or seconds < previous or seconds > personal_best:
				return
			previous = seconds
		for split: Variant in saved_splits:
			best_splits.append(float(split))

func start() -> void:
	if state == State.READY:
		state = State.RUNNING

func advance(delta: float) -> void:
	if state == State.RUNNING and is_finite(delta):
		elapsed += maxf(delta, 0.0)

func checkpoint(index: int) -> bool:
	if state != State.RUNNING or index != checkpoint_splits.size() + 1 or index > checkpoint_count:
		return false
	checkpoint_splits.append(elapsed)
	has_split_comparison = best_splits.size() == checkpoint_count
	last_split_delta = elapsed - best_splits[index - 1] if has_split_comparison else 0.0
	return true

func mark_practice() -> void:
	if state == State.RUNNING:
		clean_run = false

func finish() -> Error:
	if state != State.RUNNING or not is_finite(elapsed) or elapsed <= 0.0:
		return ERR_INVALID_DATA
	if checkpoint_splits.size() < checkpoint_count:
		return ERR_INVALID_DATA
	state = State.FINISHED
	if not clean_run:
		return OK
	if personal_best > 0.0 and elapsed >= personal_best:
		return OK
	personal_best = elapsed
	best_splits = checkpoint_splits.duplicate()
	var config := ConfigFile.new()
	config.load(save_path)
	config.set_value(course_id, "seconds", personal_best)
	config.set_value(course_id, "splits", best_splits)
	return config.save(save_path)
