extends SceneTree

var lvl
var failed := false
var state

func _init():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func tick(frames: int):
	for i in frames:
		lvl._process(1.0/60)

func click(id: String):
	lvl._camera.position = Vector2(640,360)
	lvl._camera.zoom = Vector2.ONE
	tick(1)
	var b: Button = lvl._world_badges[id]
	var pos := root.get_canvas_transform() * b.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	check(not lvl._pending_action.is_empty(),"Click missed "+id)
	for i in 270:
		tick(1)
		if lvl._pending_action.is_empty(): break

func new_level(fast: bool):
	state.fast = fast
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	lvl = current_scene
	lvl.set_process(false)
	await process_frame

func run():
	state = root.get_node("GameState")
	state.SAVE = "res://.godot/qa.cfg"
	state.best = 0
	for fast in [false,true]:
		await new_level(fast)
		var start = lvl.time_left
		tick(60)
		check(lvl.time_left == start,"Clock started too early")
		click("pickup_salt")
		lvl._pause()
		var paused_at = lvl.time_left
		tick(90)
		check(paused_at == lvl.time_left,"Pause failed")
		lvl._pause()
		await process_frame
		for id in ["target_kettle","pickup_soap","pickup_horn","target_floor_soap","hide_wardrobe"]:
			click(id)
		check(lvl.player_hidden,"Not hidden")
		var hidden_at = lvl.time_left
		lvl._speed()
		tick(30)
		check(absf(hidden_at-lvl.time_left-2.0)<0.01,"Fast-forward failed")
		if lvl.accelerated: lvl._speed()
		tick(240)
		for id in ["pickup_glue","target_sofa","pickup_wrench","target_chair","target_breaker","hide_wardrobe"]:
			click(id)
		tick(4000)
		print("fast=",fast," successful=",lvl.pranks_triggered," hearts=",lvl.hearts," seconds left=",lvl.time_left)
		check(lvl.game_over and lvl.rage == 100 and state.last_stars == 3 and lvl.pranks_triggered == 5,"Perfect run failed")
		state.best = 0
		state.load_settings()
		check(state.best > 0,"Score not saved")
		if OS.get_cmdline_user_args().has("preview"):
			await create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/result.png")
	await new_level(false)
	lvl.clock_running = true
	lvl.time_left = 0.05
	tick(10)
	check(lvl.game_over and state.last_stars == 0,"Timeout failed")
	await new_level(false)
	for i in 3:
		lvl.player_x = lvl.neighbor_x
		lvl.invuln_timer = 0
		lvl._queue_interaction("pickup",lvl.pickups[0])
		lvl._update_detection(1.1)
		check(lvl._pending_action.is_empty(),"Remote pickup after capture")
		tick(140) # catch, shake and toss sequence
	check(lvl.game_over and lvl.hearts == 0,"Lives loss failed")
	print("PLAYTHROUGH_OK=",not failed)
	await create_timer(1).timeout
	root.get_node("AudioManager").silence()
	await create_timer(0.15).timeout
	quit(1 if failed else 0)
