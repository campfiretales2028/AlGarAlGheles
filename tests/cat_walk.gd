extends SceneTree
## Run with a rendering driver to verify the atlas after the shader clips it.
func _init():
	run.call_deferred()

func run():
	if DisplayServer.get_name() == "headless":
		print("Cat render check requires a display driver")
		quit(2)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1248,684)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for i in 6:
		var cat = preload("res://scripts/CatWalk.gd").new()
		viewport.add_child(cat)
		cat.pause()
		cat.frame = i
		cat.scale = Vector2.ONE
		cat.position = Vector2(208+416*(i%3),171+342*(i/3))
	await RenderingServer.frame_post_draw
	var rendered := viewport.get_texture().get_image()
	rendered.save_png("res://.godot/walk_check.png")
	var ok := true
	for i in 6:
		var tile := rendered.get_region(Rect2i(416*(i%3),342*(i/3),416,342))
		var bounds := tile.get_used_rect()
		print("cat pose ",i," ",bounds)
		if bounds.size.x < 370 or bounds.size.y < 300 or bounds.position.x < 2 or bounds.position.y < 2 or bounds.end.x > 414 or bounds.end.y > 340:
			push_error("Missing or clipped cat pose "+str(i))
			ok = false
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	print("CAT_WALK_OK=",ok)
	quit(int(not ok))
