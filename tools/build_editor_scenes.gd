extends SceneTree
## Builds editor-authored scenes/resources so animation and physics live in
## the Godot editor, not in code:
##   assets/art/sprites/{bassem,abdo}_frames.tres  (SpriteFrames from sheets)
##   scenes/characters/{Bassem,Abdo}.tscn          (CharacterBody2D +
##     AnimatedSprite2D + CollisionShape2D + AnimationPlayer)
##   scenes/Prop.tscn                              (Area2D prop with bob)
##   scenes/Level1.tscn                            (floor body, characters,
##     prop instances placed in the rooms)
## Run: godot --headless --path . -s tools/build_editor_scenes.gd

const CHARS := [
	{"name": "Bassem", "sheet": "res://assets/art/sprites/bassem_sheet.png",
	 "rows": ["idle", "walk", "tiptoe", "react"], "cell": Vector2(280, 355),
	 "height": 166.0, "speed": 310.0, "faces_left": false, "pos": Vector2(150, 556)},
	{"name": "Abdo", "sheet": "res://assets/art/sprites/abdo_sheet.png",
	 "rows": ["idle", "walk", "angry", "react"], "cell": Vector2(340, 358),
	 "height": 194.0, "speed": 125.0, "faces_left": true, "pos": Vector2(740, 556)},
]

const PROPS := [
	["pickup", "salt", 108, 286], ["pickup", "soap", 236, 388],
	["pickup", "horn", 397, 424], ["pickup", "glue", 784, 448],
	["pickup", "wrench", 1222, 390],
	["target", "kettle", 72, 380], ["target", "floor_soap", 485, 518],
	["target", "breaker", 378, 308], ["target", "sofa", 655, 418],
	["target", "chair", 1129, 452],
]

# The walking artwork has variable-width poses. Each entry is [left, right,
# hip pivot, floor]. Do not split this sheet into equal-width columns.
const WALK := {
	"Bassem": [[6,303,141,457], [324,525,412,460], [563,766,651,459],
		[767,1054,898,457], [1087,1286,1177,459], [1325,1524,1398,459]],
	"Abdo": [[6,315,161,991], [315,507,420,993], [538,730,641,993],
		[734,1047,891,992], [1049,1256,1161,993], [1290,1502,1411,992]]
}

const PACKED_WALK := "res://assets/art/sprites/walk_frames.res"

# Split the shared gaps at waist height. A single rectangular crop would
# put Abdo's second nose beside the first head, or cut off the first shoe.
func _pack_walk(source: Image) -> Error:
	var result := Image.create(2160,940,false,Image.FORMAT_RGBA8)
	source.convert(Image.FORMAT_RGBA8)
	for row in 2:
		var height := 440 if row == 0 else 480
		var poses: Array = WALK[CHARS[row].name]
		for c in 6:
			var pose: Array = poses[c]
			for half in 2:
				var left: int = pose[0]
				var right: int = pose[1]
				if row == 1 and half == 0:
					if c == 0: right = 296
					if c == 1: left = 296
					if c == 3: right = 1045
					if c == 4: left = 1045
				if row == 0 and half == 0:
					if c == 2: right = 780
					if c == 3: left = 780
				var y: int = pose[3]-height
				var cut := height/2
				var part := Rect2i(left,y+half*cut,right-left,cut+2*half)
				var dest := Vector2i(360*c+180+left-pose[2],450*row+half*cut)
				result.blit_rect(source,part,dest)
	result.fix_alpha_edges()
	result.generate_mipmaps()
	var texture := PortableCompressedTexture2D.new()
	texture.set_keep_compressed_buffer(true)
	texture.create_from_image(result,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	return ResourceSaver.save(texture,PACKED_WALK)

func _init() -> void:
	_build.call_deferred()

func _build() -> void:
	var walk := load("res://assets/art/sprites/walk.png") as Texture2D
	if not walk or walk.get_size() != Vector2(1536,1024):
		push_error("Expected a 1536x1024 walk atlas. Check the pose bounds before rebuilding.")
		quit(1)
		return
	if _pack_walk(walk.get_image()) != OK:
		push_error("Cannot save the isolated walking frames.")
		quit(1)
		return
	for cfg in CHARS:
		_build_character(cfg)
	if "--characters-only" not in OS.get_cmdline_user_args():
		_build_prop_scene()
		_build_level()
	root.get_node("AudioManager").silence()
	await create_timer(0.45).timeout
	quit()

func _frames(cfg: Dictionary) -> SpriteFrames:
	var sheet: Texture2D = load(cfg.sheet)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var speeds := {"idle": 5.0, "walk": 6.0 / (0.55 if cfg.name == "Bassem" else 1.15), "tiptoe": 8.0, "angry": 5.0, "react": 6.0}
	# Keep kicks, reverse-facing poses and isolated reactions out of loops.
	var cycles := {"idle": [0,1,2,3,4,5] if cfg.name == "Bassem" else [0,0,1,0,0,1],
		"tiptoe": [0,1,2,1,4,5], "angry": [0,1,0,3,4,3]}
	for r in cfg.rows.size():
		var anim: String = cfg.rows[r]
		frames.add_animation(anim)
		frames.set_animation_loop(anim, anim != "react")
		frames.set_animation_speed(anim, speeds.get(anim, 6.0))
		for c in 6:
			var atlas := AtlasTexture.new()
			atlas.filter_clip = true
			if anim == "walk":
				atlas.atlas = load(PACKED_WALK)
				atlas.region = Rect2(360*c,0,360,442) if cfg.name == "Bassem" else Rect2(360*c,450,360,482)
			elif anim == "idle" and cfg.name == "Abdo":
				atlas.atlas = load("res://assets/art/abdo.png")
				atlas.region = Rect2(Vector2.ZERO,atlas.atlas.get_size())
			else:
				var col: int = cycles.get(anim,[0,1,2,3,4,5])[c]
				atlas.atlas = sheet
				atlas.region = Rect2(col*cfg.cell.x,r*cfg.cell.y,cfg.cell.x,cfg.cell.y)
			frames.add_frame(anim, atlas)
	var path: String = "res://assets/art/sprites/" + cfg.name.to_lower() + "_frames.tres"
	ResourceSaver.save(frames, path)
	return load(path)

static func _anim(anim_name: String, length: float, frames: SpriteFrames, height: float, floor_pad := -1) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_NONE if anim_name == "react" else Animation.LOOP_LINEAR
	var frame_count := frames.get_frame_count(anim_name)
	var t_anim := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_anim, "AnimatedSprite2D:animation")
	a.value_track_set_update_mode(t_anim, Animation.UPDATE_DISCRETE)
	a.track_insert_key(t_anim, 0.0, StringName(anim_name))
	var t_frame := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_frame, "AnimatedSprite2D:frame")
	a.value_track_set_update_mode(t_frame, Animation.UPDATE_DISCRETE)
	for i in frame_count:
		a.track_insert_key(t_frame, length * i / frame_count, i)
	# Every clip owns both axes and the foot anchor, even after a held reaction.
	var cell_h := frames.get_frame_texture(anim_name,0).get_height()
	var pad := 2 if anim_name == "walk" else (0 if cell_h == 936 else 8)
	if floor_pad >= 0: pad = floor_pad
	var scale_factor := height / (cell_h - pad)
	for prop in ["scale","offset"]:
		var track := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(track,NodePath("AnimatedSprite2D:"+prop))
		a.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		var value := Vector2.ONE*scale_factor if prop == "scale" else Vector2(0,-cell_h*0.5+pad)
		a.track_insert_key(track,0.0,value)
	return a

func _build_character(cfg: Dictionary) -> void:
	var body := CharacterBody2D.new()
	body.name = cfg.name
	body.set_script(load("res://scripts/CharacterBody.gd"))
	body.collision_layer = 2
	body.collision_mask = 1
	body.set("move_speed", cfg.speed)
	body.set("faces_left", cfg.faces_left)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = _frames(cfg)
	sprite.animation = "idle"
	var idle_h := sprite.sprite_frames.get_frame_texture("idle",0).get_height()
	var s: float = cfg.height / idle_h
	sprite.scale = Vector2.ONE * s
	sprite.offset.y = -idle_h * 0.5
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	body.add_child(sprite)
	sprite.owner = body
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, cfg.height * 0.92)
	shape.shape = rect
	shape.position.y = -cfg.height * 0.46
	body.add_child(shape)
	shape.owner = body
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()
	for anim_name in cfg.rows:
		var length := sprite.sprite_frames.get_frame_count(anim_name) / sprite.sprite_frames.get_animation_speed(anim_name)
		lib.add_animation(anim_name, _anim(anim_name,length,sprite.sprite_frames,cfg.height))
	player.add_animation_library("", lib)
	player.autoplay = "idle"
	body.add_child(player)
	player.owner = body
	var scene := PackedScene.new()
	scene.pack(body)
	ResourceSaver.save(scene, "res://scenes/characters/" + cfg.name + ".tscn")
	body.free()
	print("built ", cfg.name)

func _build_prop_scene() -> void:
	var area := Area2D.new()
	area.name = "Prop"
	area.collision_layer = 4
	area.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	area.add_child(sprite)
	sprite.owner = area
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = 34.0
	shape.shape = circle
	area.add_child(shape)
	shape.owner = area
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()
	var bob := Animation.new()
	bob.length = 1.6
	bob.loop_mode = Animation.LOOP_LINEAR
	var t := bob.add_track(Animation.TYPE_VALUE)
	bob.track_set_path(t, "Sprite2D:position:y")
	bob.track_insert_key(t, 0.0, 0.0)
	bob.track_insert_key(t, 0.8, -6.0)
	bob.track_insert_key(t, 1.6, 0.0)
	lib.add_animation("bob", bob)
	player.add_animation_library("", lib)
	player.autoplay = "bob"
	area.add_child(player)
	player.owner = area
	var scene := PackedScene.new()
	scene.pack(area)
	ResourceSaver.save(scene, "res://scenes/Prop.tscn")
	area.free()
	print("built Prop")

func _build_level() -> void:
	var root := Node2D.new()
	root.name = "Level1"
	root.set_script(load("res://scripts/Level1Controller.gd"))
	var floor_body := StaticBody2D.new()
	floor_body.name = "Floor"
	var floor_shape := CollisionShape2D.new()
	floor_shape.name = "CollisionShape2D"
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(2560, 40)
	floor_shape.shape = floor_rect
	floor_shape.position = Vector2(640, 578)
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	floor_body.owner = root
	floor_shape.owner = root
	for cfg in CHARS:
		var inst: Node = load("res://scenes/characters/" + cfg.name + ".tscn").instantiate()
		inst.position = cfg.pos
		inst.z_index = 7
		root.add_child(inst)
		inst.owner = root
	var props := Node2D.new()
	props.name = "Props"
	props.z_index = 5
	root.add_child(props)
	props.owner = root
	var prop_scene: PackedScene = load("res://scenes/Prop.tscn")
	for p in PROPS:
		var inst: Area2D = prop_scene.instantiate()
		inst.name = p[0] + "_" + p[1]
		inst.position = Vector2(p[2], p[3])
		inst.set_meta("kind", p[0])
		inst.set_meta("id", p[1])
		var sprite: Sprite2D = inst.get_node("Sprite2D")
		sprite.texture = load("res://assets/art/tools/" + p[1] + ".png")
		var size := 58.0 if p[0] == "pickup" else 66.0
		sprite.scale = Vector2.ONE * size / sprite.texture.get_width()
		props.add_child(inst)
		inst.owner = root
		root.set_editable_instance(inst,true)
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, "res://scenes/Level1.tscn")
	root.free()
	print("built Level1")


