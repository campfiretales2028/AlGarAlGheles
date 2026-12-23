extends SceneTree
const Rig := preload("res://tools/patrol_rig.gd")
const Builder := preload("res://tools/build_editor_scenes.gd")
const CELL := Vector2i(256,352)
const COUNT := 24
const ROLES := ["wife","daughter","bawab"]

func _init():
	run.call_deferred()

func run():
	if DisplayServer.get_name() == "headless":
		push_error("Run with a rendering device to bake 3D frames.")
		quit(1)
		return
	var view := SubViewport.new()
	view.size = CELL*2
	view.transparent_bg = true
	view.own_world_3d = true
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CELL.y
	camera.position = Vector3(0,168,600)
	camera.far = 1200
	view.add_child(camera)
	var preview := Image.create(1280,528,false,Image.FORMAT_RGBA8)
	preview.fill(Color.DIM_GRAY)
	for role in ROLES:
		var rig := Rig.new(role)
		view.add_child(rig)
		var atlas := Image.create(CELL.x*5,CELL.y*5,false,Image.FORMAT_RGBA8)
		for i in COUNT+1:
			rig.pose(float(i)/COUNT,0.0 if i == COUNT else 1.0)
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var im := view.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(CELL.x,CELL.y,Image.INTERPOLATE_BILINEAR)
			var bounds := im.get_used_rect()
			if bounds.size.y < 310 or not Rect2i(1,1,254,350).encloses(bounds):
				push_error("Check %s frame %d %s" % [role,i,bounds])
				quit(1)
				return
			atlas.blit_rect(im,Rect2i(Vector2i.ZERO,CELL),Vector2i(i%5,i/5)*CELL)
			if i%3 == 0 or i==23:
				im.resize(128,176)
				preview.blend_rect(im,Rect2i(0,0,128,176),Vector2i(128*(9 if i==23 else i/3),176*ROLES.find(role)))
		if not save_frames(role,rig.step_length,atlas):
			quit(1)
			return
		rig.free()
	preview.save_png("res://.godot/patrol.png")
	view.free()
	root.get_node("AudioManager").silence()
	await create_timer(0.45).timeout
	print("PATROL_BAKE_OK=true")
	quit()

func save_frames(role: String, step: float, atlas: Image) -> bool:
	atlas.fix_alpha_edges()
	atlas.generate_mipmaps()
	var packed := PortableCompressedTexture2D.new()
	packed.set_keep_compressed_buffer(true)
	packed.create_from_image(atlas,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var library := AnimationLibrary.new()
	for anim in ["walk","idle"]:
		frames.add_animation(anim)
		var duration := 2*step/78.0 if anim=="walk" else 1.0
		for i in range(0,COUNT) if anim=="walk" else [COUNT]:
			var tile := AtlasTexture.new()
			tile.atlas = packed
			tile.region = Rect2(Vector2i(i%5,i/5)*CELL,CELL)
			tile.filter_clip = true
			frames.add_frame(anim,tile)
		frames.set_animation_speed(anim,frames.get_frame_count(anim)/duration)
		library.add_animation(anim,Builder._anim(anim,duration,frames,172.0,8))
	var dir := "res://assets/art/sprites/"+role
	return ResourceSaver.save(frames,dir+"_frames.res")==OK and ResourceSaver.save(library,dir+"_animations.res")==OK
