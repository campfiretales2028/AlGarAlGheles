extends SceneTree
var level
var failed := false

func _init():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func click(button: Button):
	var pos := button.get_global_transform_with_canvas()* (button.size/2)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func tick(n: int):
	for i in n: level._process(1.0/60)
	level._camera.force_update_scroll()
	var canvas: Transform2D = level._world_layer.get_global_transform_with_canvas()
	if level.door_time < 0:
		var feet: Vector2 = canvas * level._player_sprite.global_position
		check(feet.x >= 0 and feet.x <= 1280 and feet.y > 0 and feet.y < 628,"Bassem outside camera")
		var seam := (canvas * Vector2(640,160)).y
		var preview_height := 628.0-seam if level.upstairs else seam
		check(preview_height > 110 and preview_height < 170,"Adjacent floor framing")
		check((canvas*Vector2(0,-270)).y <= 0 and (canvas*Vector2(0,590)).y >= 628,"Outside apartment")
		check((canvas*Vector2(0,0)).x <= 0.01 and (canvas*Vector2(1280,0)).x >= 1279.99,"Pan outside apartment")

func snap(id: String):
	if OS.get_cmdline_user_args().has("preview"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+id+".png")

func run():
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	level = current_scene
	level.set_process(false)
	await process_frame
	await snap("ground")
	var audio = root.get_node("AudioManager")
	for door in [level.passages[0],level.doors[0]]:
		var index: int = audio._sfx_idx
		for amount in [0.5,1.0,1.0,0.5,0.0,0.0]:
			if door == level.passages[0]:
				door.update_door(0.2,door.position.x if amount > 0 else INF,INF)
			else:
				door.open(amount)
		check(audio._sfx_idx == (index+2)%audio._sfx_pool.size(),"Expected one open and one close")
		for cue in ["door_open","door_close"]:
			var effect = audio._sfx_pool[index].stream
			check(effect != null and effect == audio._sfx_cache.get(cue) and effect.get_length() > 0.2,cue)
			index = (index+1)%audio._sfx_pool.size()
	click(level._world_badges["pickup_salt"])
	tick(30)
	if OS.get_cmdline_user_args().has("preview"): await create_timer(0.85).timeout
	level.player_target_x = 710
	tick(32)
	check(level.passages[0].openness == 1,"Kitchen door blocked the crossing")
	await snap("crossing")
	tick(58)
	check(level.passages[1].openness == 1 and level.passages[0].openness == 0,"Hallway door or kitchen latch")
	click(level.doors[0].hit)
	tick(105)
	check(level.door_time >= 0,"Door not opening")
	await snap("stair_view")
	level._pause()
	var t = level.door_time
	tick(30)
	check(level.door_time == t,"Transition during pause")
	level._pause()
	await process_frame
	tick(85+roundi((level.STAIR_TIME-1.25)*60))
	check(level.upstairs and level._player_sprite.get_parent() == level.landing,"Failed ascent")
	check(level.inventory.has("salt"),"Lost inventory")
	await snap("upper")
	var before = level.time_left
	click(level.bonus_button)
	tick(38)
	check(level.passages[3].openness == 1,"Bedroom did not open")
	await snap("bedroom")
	tick(37)
	check(level.time_left > before + 13 and not level.bonus_button.visible,"Clock failed")
	level._queue_interaction("pickup",level.pickups[1])
	tick(56)
	check(level.passages[1].openness == 1,"Abdo missed the living room door")
	await snap("abdo_walk")
	tick(94)
	level.player_target_x = 1190
	tick(94)
	check(level.passages[4].openness == 1,"Terrace did not open")
	tick(90)
	await snap("roof")
	check(level.passages[4].openness == 0,"Terrace did not close")
	check(not level.inventory.has("soap") and level.hearts == 3,"Cross-floor contact")
	level.player_target_x = 800
	tick(52)
	click(level.doors[1].hit)
	tick(163+roundi((level.STAIR_TIME-1.25)*60))
	check(not level.upstairs and level._player_sprite.get_parent() == level._world_layer,"Failed descent")
	for i in 2:
		var event := InputEventKey.new()
		event.keycode = KEY_E
		event.pressed = true
		level._unhandled_input(event)
		tick(ceili(level.STAIR_TIME*60)+5)
		check(level.upstairs == (i==0),"E interaction failed")
	check(not level.bonus_button.visible,"Clock restored on revisit")
	await snap("returned")
	level.player_target_x = 1220
	tick(20)
	check(level.passages[2].openness == 1,"Balcony did not open")
	tick(55)
	check(level.passages[2].openness == 0,"Balcony did not close")
	for passage in level.passages:
		var x: float = passage.position.x
		passage.update_door(0.2,INF,x)
		check(passage.openness == 1,"Neighbor could not open door")
		passage.update_door(0.4,x,INF)
		check(passage.openness == 1,"Closed on the second character")
		passage.update_door(0.5,INF,INF)
		check(passage.openness == 0,"Latch did not close")
	# Start a fresh run and wait under the bed for the first real upstairs visit.
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	level = current_scene
	level.set_process(false)
	await process_frame
	level._go_to_door(0)
	tick(250+roundi((level.STAIR_TIME-1.25)*60))
	level.player_target_x = 210
	tick(94)
	click(level._world_badges["target_alarm"])
	tick(36)
	check(level.setup_bar.visible,"Alarm setup did not begin")
	click(level._world_badges["hide_bed"])
	tick(35)
	check(level.player_hidden and level.setting.is_empty() and not level.prank_targets[0].armed,"Interrupted prank or hiding failed")
	for frame in 2700:
		tick(1)
		if level.abdo_upstairs and level.neighbor_wait_timer > 0: break
	check(level.abdo_upstairs and level.neighbor_x<250 and level.hearts == 3,"Bedroom patrol or hiding failed")
	if OS.get_cmdline_user_args().has("preview"): await create_timer(0.9).timeout
	await snap("bed_patrol")
	level._try_quick_hide()
	level.player_target_x = level.neighbor_x
	tick(79)
	check(level.hearts == 2 and level._catch_timer >= 0,"No upstairs catch")
	tick(110)
	check(level.upstairs and level._catch_timer < 0 and level.player_x>850,"Toss did not stay upstairs")
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	print("FLOORS_OK=",not failed)
	quit(1 if failed else 0)
