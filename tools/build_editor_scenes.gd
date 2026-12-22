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

func _init() -> void:
	for cfg in CHARS:
		_build_character(cfg)
	_build_prop_scene()
	_build_level()
	quit()

func _frames(cfg: Dictionary) -> SpriteFrames:
	var sheet: Texture2D = load(cfg.sheet)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var speeds := {"idle": 5.0, "walk": 10.0, "tiptoe": 8.0, "angry": 7.0, "react": 6.0}
	for r in cfg.rows.size():
		var anim: String = cfg.rows[r]
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, speeds.get(anim, 6.0))
		for c in 6:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(c * cfg.cell.x, r * cfg.cell.y, cfg.cell.x, cfg.cell.y)
			frames.add_frame(anim, atlas)
	var path: String = "res://assets/art/sprites/" + cfg.name.to_lower() + "_frames.tres"
	ResourceSaver.save(frames, path)
	return load(path)

func _anim(anim_name: String, length: float, frame_count: int, bob: float, squash: float) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	var t_anim := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_anim, "AnimatedSprite2D:animation")
	a.value_track_set_update_mode(t_anim, Animation.UPDATE_DISCRETE)
	a.track_insert_key(t_anim, 0.0, anim_name)
	var t_frame := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_frame, "AnimatedSprite2D:frame")
	a.value_track_set_update_mode(t_frame, Animation.UPDATE_DISCRETE)
	for i in frame_count:
		a.track_insert_key(t_frame, length * i / frame_count, i)
	if bob > 0.0:
		var t_pos := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t_pos, "AnimatedSprite2D:position:y")
		a.track_insert_key(t_pos, 0.0, 0.0)
		a.track_insert_key(t_pos, length * 0.25, -bob)
		a.track_insert_key(t_pos, length * 0.5, 0.0)
		a.track_insert_key(t_pos, length * 0.75, -bob)
		a.track_insert_key(t_pos, length, 0.0)
	if squash > 0.0:
		var t_scale := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t_scale, "AnimatedSprite2D:scale:y")
		a.track_insert_key(t_scale, 0.0, 1.0)
		a.track_insert_key(t_scale, length * 0.25, 1.0 + squash)
		a.track_insert_key(t_scale, length * 0.5, 1.0 - squash)
		a.track_insert_key(t_scale, length * 0.75, 1.0 + squash)
		a.track_insert_key(t_scale, length, 1.0)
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
	var s: float = cfg.height / cfg.cell.y
	sprite.scale = Vector2.ONE * s
	sprite.offset.y = -cfg.cell.y * 0.5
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
	var walk_len := 0.55 if cfg.name == "Bassem" else 1.15
	var specs := {"idle": [1.2, 6, 2.0, 0.015], "walk": [walk_len, 6, 0.0, 0.0],
		"tiptoe": [0.75, 6, 3.0, 0.04], "angry": [0.85, 6, 3.0, 0.03],
		"react": [1.0, 6, 0.0, 0.0]}
	for anim_name in cfg.rows:
		var spec: Array = specs[anim_name]
		lib.add_animation(anim_name, _anim(anim_name, spec[0], spec[1], spec[2], spec[3]))
	player.add_animation_library("", lib)
	player.autoplay = "idle"
	body.add_child(player)
	player.owner = body
	var scene := PackedScene.new()
	scene.pack(body)
	ResourceSaver.save(scene, "res://scenes/characters/" + cfg.name + ".tscn")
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
		for child in inst.get_children():
			child.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, "res://scenes/Level1.tscn")
	var text := FileAccess.get_file_as_string("res://scenes/Level1.tscn")
	text = text.replace("[gd_scene format=3]",
		"[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://scripts/Level1Controller.gd\" id=\"99_ctrl\"]")
	var root_line := text.find("[node name=\"Level1\"")
	var line_end := text.find("\n", root_line)
	text = text.insert(line_end + 1, "script = ExtResource(\"99_ctrl\")\n")
	var f := FileAccess.open("res://scenes/Level1.tscn", FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("built Level1")
