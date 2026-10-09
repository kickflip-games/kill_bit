extends Control

const UI = preload("res://scenes/playtest/playtest_ui.gd")

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false
	SoundManager.music_player.stop()
	theme = UI.theme()
	var background := ColorRect.new()
	background.color = Color(0.025, 0.025, 0.025)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 600
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	column.add_child(UI.label("KILL BIT", 50))
	column.add_child(UI.label("Fast combat. Lock on. Shoot. Hook-smash.", 22))
	var start := UI.button("START CAMPAIGN", func(): GameFlow.start_run())
	start.name = "StartCampaign"
	column.add_child(start)
	for index in range(GameFlow.STAGES.size()):
		column.add_child(UI.button(GameFlow.STAGES[index].title, GameFlow.start_run.bind(index, true)))
	column.add_child(UI.label("WASD / arrows move · Mouse look · Left click shoot / smash
Space jump / locked smash · Esc pause · F5 retry", 16))
	start.grab_focus()
