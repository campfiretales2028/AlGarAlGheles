extends SceneTree

var failed := false

func _init():
	run.call_deferred()

func check(ok: bool, msg: String):
	if not ok:
		failed = true
		push_error(msg)

func run():
	var preview := OS.get_cmdline_user_args().has("preview")
	for id in ["Bassem","Abdo"]:
		var scene := load("res://scenes/characters/"+id+".tscn") as PackedScene
		var body = scene.instantiate()
		root.add_child(body)
		body.use_level_clock()
		var sprite: AnimatedSprite2D = body.get_node("AnimatedSprite2D")
		var height := 166 if id == "Bassem" else 194
		for clip in ["idle","walk","tiptoe" if id == "Bassem" else "angry","walk","react","idle"]:
			body.play_anim(clip)
			var fps := sprite.sprite_frames.get_animation_speed(clip)
			for i in 6:
				body.step_animation((0.5 if i == 0 else 1.0)/fps)
				var tex := sprite.sprite_frames.get_frame_texture(clip,i) as AtlasTexture
				var tag := "%s %s %d" % [id,clip,i]
				check(sprite.animation == clip and sprite.frame == i,"Frame mismatch "+tag)
				check(is_equal_approx(sprite.scale.x,sprite.scale.y),"Stretch "+tag)
				check(absf(tex.get_height()*sprite.scale.y-height) < 6,"Size "+tag)
				check(tex.atlas.get_size().x >= tex.region.end.x and tex.atlas.get_size().y >= tex.region.end.y,"Bounds "+tag)
				if clip == "walk":
					check(tex.atlas.resource_path.ends_with("/walk_frames.res"),"Old overlapping pose "+tag)
			body.set_frame("react",2)
			body.step_animation(1.2)
			check(sprite.frame == 2 and sprite.animation == "react","Hold reaction "+id)
		body.queue_free()
		if preview:
			for i in 6:
				var pose = scene.instantiate()
				root.add_child(pose)
				pose.use_level_clock()
				pose.set_frame("walk",i)
				pose.position = Vector2(112+210*i,245 if id=="Bassem" else 475)
				var idle = scene.instantiate()
				root.add_child(idle)
				idle.use_level_clock()
				idle.set_frame("idle",i)
				idle.position = Vector2(60+105*i+(630 if id=="Abdo" else 0),696)
	if preview:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/poses.png")
	await create_timer(0.25).timeout
	root.get_node("AudioManager").silence()
	await create_timer(0.45).timeout
	print("CHARACTERS_OK=",not failed)
	quit(1 if failed else 0)
