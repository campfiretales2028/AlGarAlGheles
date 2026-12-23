extends SceneTree

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var state = root.get_node("GameState")
	state.SAVE = "res://.godot/progression.cfg"
	state.current_level = 1
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	for episode in range(1,6):
		var level = current_scene
		level.set_process(false)
		if state.current_level != episode or level.game_over or level.pranks_triggered != 0:
			quit(1)
			return
		for i in 4:
			var task = level.prank_targets[i]
			task.armed = true
			level.abdo_upstairs = task.upper
			level.neighbor_x = task.x
			level._check_armed_trap(task.id)
		level.clock_running = true
		level.time_left = 0.01
		level._step_gameplay(0.02)
		if not level.game_over or state.last_stars == 0 or state.last_pranks_triggered != 4:
			quit(1)
			return
		var next: Button
		for button in level._ui_layer.find_children("*","Button",true,false):
			if button.text == "الحلقة الجاية": next = button
		if (next != null) != (episode < 5):
			quit(1)
			return
		if next:
			next.pressed.emit()
			await scene_changed
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	print("PROGRESSION_OK=true")
	quit()
