extends SceneTree
func _init():
	run.call_deferred()

func snap(id):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+id+".png")

func run():
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await scene_changed
	await snap("menu")
	current_scene._help()
	await create_timer(0.35).timeout
	await snap("help")
	current_scene._play()
	await scene_changed
	await snap("game")
	for id in ["pickup_salt","target_kettle","pickup_soap","pickup_horn","target_floor_soap","hide_wardrobe"]:
		current_scene._world_badges[id].pressed.emit()
		for i in 32: current_scene._process(0.02)
	await snap("mid")
	current_scene._toggle_hide("")
	current_scene.player_target_x = 63
	current_scene.neighbor_wait_timer = 0.01
	await create_timer(0.42).timeout
	await snap("walk_game")
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	quit()
