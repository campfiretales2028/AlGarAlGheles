extends SceneTree
var failed := false

func _init():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	var level = current_scene
	level.set_process(false)
	var preview := OS.get_cmdline_user_args().has("preview")
	var strip := Image.create_empty(1200,540,false,Image.FORMAT_RGBA8)
	level._camera.position = Vector2(870,416)
	level._camera.force_update_scroll()
	for row in 2:
		var actor = level._player_sprite if row == 0 else level._neighbor_sprite
		actor.position = Vector2(938,556)
		actor.visible = true
		for i in 121:
			var phase := i/120.0
			var door = level.doors[0]
			door.open(smoothstep(0.09,0.29,phase)*(1-smoothstep(0.71,0.91,phase)))
			actor.stair_pose(phase,door.knob_position())
			if actor.door_arm.grip >= 0.999 and actor.door_arm.visible:
				var hand = actor.door_arm.to_global(actor.door_arm.wrist)
				if hand.distance_to(door.knob_position()) > 1.0:
					failed = true
					push_error("Lost knob at "+str(phase))
			var index := [12,23,34,93,106].find(i)
			if preview and index >= 0:
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				var feet: Vector2 = actor.get_global_transform_with_canvas().origin
				strip.blit_rect(frame,Rect2i(Vector2i(feet)-Vector2i(157,254),Vector2i(240,270)),Vector2i(240*index,270*row))
		actor.visible = false
	if preview: strip.save_png("res://.godot/door_poses.png")
	root.get_node("AudioManager").silence()
	await create_timer(0.45).timeout
	print("HAND_CONTACT_OK=",not failed)
	quit(int(failed))
