extends AnimatedSprite2D

# The original sheet has staggered tails and paws. Repeat the two intact
# contact poses in place of the damaged end cells, keeping both passing poses.
const SHEET := preload("res://assets/art/cat_walk.png")
const START := [395,766,1157,1537]
const BODY_LIMITS := [Vector2(20,400),Vector2(30,411),Vector2(20,411),Vector2(34,411)]
const POSES := [2,0,1,2,3,1]
const FRAME_SIZE := Vector2(416,342)

func _init() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk",7.0)
	for pose in POSES:
		var atlas := AtlasTexture.new()
		atlas.atlas = SHEET
		atlas.region = Rect2(START[pose],0,FRAME_SIZE.x,SHEET.get_height())
		atlas.margin = Rect2(0,4,0,8)
		atlas.filter_clip = true
		frames.add_frame("walk",atlas)
	sprite_frames = frames
	scale = Vector2.ONE * 78.0 / SHEET.get_height()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/cat_walk.gdshader")
	material = mat
	frame_changed.connect(_select_pose)
	play("walk")
	_select_pose()

func _select_pose() -> void:
	material.set_shader_parameter("start_x",float(START[POSES[frame]]))
	material.set_shader_parameter("body_limits",BODY_LIMITS[POSES[frame]])
