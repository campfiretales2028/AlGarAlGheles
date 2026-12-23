extends SceneTree
const Rig := preload("res://tools/patrol_rig.gd")
const Builder := preload("res://tools/build_editor_scenes.gd")
const CELL := Vector2i(256,352)
const COUNT := 6
const RIG_COUNT := 24
const ROLES := ["wife","daughter","bawab"]
# Left/right gaps and hip pivots in the full-body artwork, like Level 1.
const GAPS := [0,300,526,768,1060,1280,1536]
const HIPS := [[153,403,653,912,1158,1400],[150,388,643,902,1149,1409],[137,384,635,895,1148,1406]]
const FLOORS := [[323,322,322,323,322,321],[670,671,671,671,671,670],[1011,1012,1012,1012,1012,1011]]
const IDLE_X := [472,1073,1664]
const STEP := [44.0,47.0,45.0]

func _init():
	run.call_deferred()

func run():
	if not OS.get_cmdline_user_args().has("--rig-preview"):
		var ok := pack_sheets()
		root.get_node("AudioManager").silence()
		await create_timer(0.45).timeout
		print("PATROL_SHEETS_OK=",ok)
		quit(int(not ok))
		return
	await preview_rig()

func pack_sheets() -> bool:
	var walk := Image.load_from_file("res://assets/art/sprites/patrol_walk.png")
	var idle := Image.load_from_file("res://assets/art/sprites/patrol_idle.png")
	if walk.get_size()!=Vector2i(1536,1024) or idle.get_size()!=Vector2i(2172,724): return false
	for row in ROLES.size():
		var atlas := Image.create(CELL.x*4,CELL.y*2,false,Image.FORMAT_RGBA8)
		for i in COUNT+1:
			var pose := Image.create(280,336,false,Image.FORMAT_RGBA8)
			if i == COUNT:
				pose = idle.get_region(Rect2i(IDLE_X[row]-280,22,560,672))
				# Match the head size and stance width of the moving character.
				var size: Vector2i = [Vector2i(336,316),Vector2i(288,328),Vector2i(308,325)][row]
				pose.resize(size.x,size.y,Image.INTERPOLATE_BILINEAR)
				var aligned := Image.create(280,336,false,Image.FORMAT_RGBA8)
				aligned.blit_rect(pose,Rect2i((size.x-280)/2,0,280,size.y),Vector2i(0,336-size.y))
				pose = aligned
			else:
				var left: int = GAPS[i]
				var top: int = [0,335,681][row]
				var height: int = FLOORS[row][i]-top
				var rect := Rect2i(left,top,GAPS[i+1]-left,height)
				pose.blit_rect(walk,rect,Vector2i(140+left-HIPS[row][i],336-height))
			# Ignore low-alpha export noise in the gutters.
			for y in pose.get_height():
				for x in pose.get_width():
					if pose.get_pixel(x,y).a < 0.1: pose.set_pixel(x,y,Color.TRANSPARENT)
			var bounds := pose.get_used_rect()
			print(ROLES[row]," ",i," ",bounds)
			if bounds.size.y < 290 or bounds.position.x < 12 or bounds.end.x > 268: return false
			var dest := Vector2i(i%4,i/4)*CELL+Vector2i(0,8)
			atlas.blit_rect(pose,Rect2i(12,0,256,336),dest)
		if not save_frames(ROLES[row],STEP[row],atlas): return false
	return true

func preview_rig():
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
		for i in RIG_COUNT+1:
			rig.pose(float(i)/RIG_COUNT,0.0 if i == RIG_COUNT else 1.0)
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
			if i%3 == 0 or i==23:
				im.resize(128,176)
				preview.blend_rect(im,Rect2i(0,0,128,176),Vector2i(128*(9 if i==23 else i/3),176*ROLES.find(role)))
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
			tile.region = Rect2(Vector2i(i%4,i/4)*CELL,CELL)
			tile.filter_clip = true
			frames.add_frame(anim,tile)
		frames.set_animation_speed(anim,frames.get_frame_count(anim)/duration)
		library.add_animation(anim,Builder._anim(anim,duration,frames,172.0,8))
	var dir := "res://assets/art/sprites/"+role
	return ResourceSaver.save(frames,dir+"_frames.res")==OK and ResourceSaver.save(library,dir+"_animations.res")==OK
