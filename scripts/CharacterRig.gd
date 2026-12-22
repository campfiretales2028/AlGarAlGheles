extends Node2D
## CharacterRig — procedural 2D puppet built from a single character painting.
## The sprite is sliced into feathered bands (head / torso / legs / feet) plus
## separate arm overlays and movable pupils, so walk, idle, tiptoe, hiding,
## catching and prank reactions all animate without a sprite sheet.

var tex_size := Vector2.ZERO
var _head: Node2D
var _torso: Node2D
var _legs: Node2D
var _feet: Node2D
var _arm_l: Node2D
var _arm_r: Node2D
var _pupils: Array[Polygon2D] = []
var _lids: Array[Polygon2D] = []
var _eye_centers: Array[Vector2] = []
var _eye_radius := 10.0
var _time := 0.0
var _blink := 0.0
var _next_blink := 2.4
var look := Vector2.ZERO # -1..1, set by the controller
var _facing := 1.0
var _base_scale := 1.0
var _sheet: AnimatedSprite2D
var _sheet_anim := ""

func setup(tex: Texture2D, height: float, cfg: Dictionary) -> void:
	tex_size = tex.get_size()
	_base_scale = height / tex_size.y
	scale = Vector2.ONE * _base_scale
	var img := tex.get_image()
	# Draw order: legs, feet, torso, arms, head (eyes live on the head pivot).
	_legs = _band(img, cfg.legs, cfg.hip)
	_feet = _band(img, cfg.feet, cfg.ankle)
	_torso = _band(img, cfg.torso, cfg.waist)
	_arm_r = _patch(img, cfg.arm_r, cfg.shoulder_r)
	_arm_l = _patch(img, cfg.arm_l, cfg.shoulder_l)
	_head = _band(img, cfg.head, cfg.neck)
	_build_eyes(cfg)
	if cfg.has("sheet_dir"):
		_build_sheet(cfg)

func set_facing(dir: float) -> void:
	_facing = signf(dir) if dir != 0.0 else _facing
	scale.x = _base_scale * _facing

func _masked(img: Image, rect: Rect2, feather: float) -> ImageTexture:
	var out := img.get_region(Rect2i(rect))
	var rows := int(feather)
	for y in rows:
		var a := clampf(float(y) / feather, 0.0, 1.0)
		for yy in [y, out.get_height() - 1 - y]:
			for x in out.get_width():
				var c := out.get_pixel(x, yy)
				if c.a > 0.0:
					c.a *= a
					out.set_pixel(x, yy, c)
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)

func _pivot(at_frac: Vector2) -> Node2D:
	var p := Node2D.new()
	p.position = Vector2(at_frac.x * tex_size.x, at_frac.y * tex_size.y) - Vector2(tex_size.x * 0.5, tex_size.y)
	add_child(p)
	return p

func _band(img: Image, y_frac: Vector2, pivot_frac: Vector2) -> Node2D:
	var rect := Rect2(0, y_frac.x * tex_size.y, tex_size.x, (y_frac.y - y_frac.x) * tex_size.y)
	return _piece(img, rect, pivot_frac)

func _patch(img: Image, rect_frac: Rect2, pivot_frac: Vector2) -> Node2D:
	var rect := Rect2(rect_frac.position * tex_size, rect_frac.size * tex_size)
	return _piece(img, rect, pivot_frac)

func _piece(img: Image, rect: Rect2, pivot_frac: Vector2) -> Node2D:
	var pivot := _pivot(pivot_frac)
	var sprite := Sprite2D.new()
	sprite.texture = _masked(img, rect, tex_size.y * 0.04)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = rect.get_center() - Vector2(pivot_frac.x * tex_size.x, pivot_frac.y * tex_size.y)
	pivot.add_child(sprite)
	return pivot

func _ellipse(radius: Vector2, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 24:
		points.append(Vector2.from_angle(i * TAU / 24.0) * radius)
	p.polygon = points
	p.color = color
	return p

func _build_eyes(cfg: Dictionary) -> void:
	_eye_radius = cfg.eye_r * tex_size.x
	for eye_frac in cfg.eyes:
		var center := Vector2(eye_frac.x * tex_size.x, eye_frac.y * tex_size.y) - Vector2(tex_size.x * 0.5, tex_size.y) - _head.position
		_eye_centers.append(center)
		var white := _ellipse(Vector2(_eye_radius * 1.55, _eye_radius * 1.35), Color.WHITE)
		white.position = center
		_head.add_child(white)
		var pupil := _ellipse(Vector2.ONE * _eye_radius, Color("#1a120b"))
		pupil.position = center
		_head.add_child(pupil)
		var glint := _ellipse(Vector2.ONE * _eye_radius * 0.32, Color.WHITE)
		glint.position = Vector2(-_eye_radius * 0.35, -_eye_radius * 0.35)
		pupil.add_child(glint)
		_pupils.append(pupil)
		var lid := _ellipse(Vector2(_eye_radius * 1.7, _eye_radius * 1.5), cfg.skin)
		lid.position = center
		lid.scale.y = 0.0
		_head.add_child(lid)
		_lids.append(lid)

func _process(delta: float) -> void:
	_time += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 4.2)
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta * 7.0)
	var lid_scale := sin(clampf(_blink, 0.0, 1.0) * PI)
	for i in _pupils.size():
		_pupils[i].position = _eye_centers[i] + look * Vector2(_eye_radius * 0.62, _eye_radius * 0.45)
		_lids[i].scale.y = lid_scale

func _reset() -> void:
	for part in [_head, _torso, _legs, _feet, _arm_l, _arm_r]:
		part.rotation = 0.0
		part.position.y = part.get_meta("y", part.position.y)
		part.position.x = part.get_meta("x", part.position.x)

func _remember() -> void:
	for part in [_head, _torso, _legs, _feet, _arm_l, _arm_r]:
		if not part.has_meta("y"):
			part.set_meta("y", part.position.y)
			part.set_meta("x", part.position.x)

func pose_walk(phase: float, tiptoe: bool) -> void:
	if _use_sheet("tiptoe" if tiptoe else "walk", int(absf(phase)/(TAU/6.0))%6):
		look = Vector2(0.85,0.35 if tiptoe else 0.0)
		return
	_remember()
	_reset()
	var s := sin(phase)
	var c := cos(phase)
	_legs.rotation = s * (0.05 if tiptoe else 0.11)
	_feet.rotation = c * (0.04 if tiptoe else 0.09)
	_feet.position.y += -absf(s) * tex_size.y * (0.012 if tiptoe else 0.02)
	_torso.rotation = s * 0.045
	_torso.position.y += -absf(c) * tex_size.y * 0.014
	# Arms swing opposite the legs; tiptoe hands creep up in front.
	_arm_l.rotation = -s * (0.16 if tiptoe else 0.3) + (-0.22 if tiptoe else 0.0)
	_arm_r.rotation = s * (0.16 if tiptoe else 0.3) + (-0.3 if tiptoe else 0.0)
	_head.rotation = -s * 0.05 + (0.1 if tiptoe else 0.0)
	_head.position.y += -absf(s) * tex_size.y * 0.01
	look = Vector2(0.85, 0.35 if tiptoe else 0.0)

func pose_idle(t: float, angry: bool) -> void:
	if _use_sheet("angry" if angry else "idle"):
		return
	_remember()
	_reset()
	var breathe := sin(t * 2.4)
	_torso.position.y += breathe * tex_size.y * 0.006
	_torso.rotation = sin(t * 0.9) * 0.02
	_head.rotation = sin(t * 0.55) * (0.03 if angry else 0.07)
	_head.position.x += sin(t * 0.55) * tex_size.x * 0.012
	# Hand fidget: fingers-on-hips sway, or angry fist pumping.
	_arm_l.rotation = sin(t * (5.2 if angry else 1.7)) * (0.14 if angry else 0.05)
	_arm_r.rotation = cos(t * (5.2 if angry else 1.4)) * (0.14 if angry else 0.05)
	# Foot tap.
	_feet.rotation = maxf(0.0, sin(t * 6.0)) * 0.05
	look = Vector2(sin(t * 0.55) * 0.9, sin(t * 0.8) * 0.3)

func pose_hide(t: float) -> void:
	if _use_sheet("react",0):
		_sheet.position.x = sin(t*1.6)*tex_size.x*0.04
		return
	_remember()
	_reset()
	# Crouched down, head peeking side to side, hands gripping the edge.
	_torso.position.y += tex_size.y * 0.05
	_head.position.y += tex_size.y * 0.045
	_head.position.x += sin(t * 1.6) * tex_size.x * 0.05
	_head.rotation = sin(t * 1.6) * 0.1
	_arm_l.rotation = -0.35
	_arm_r.rotation = -0.45
	_legs.rotation = 0.06
	look = Vector2(signf(sin(t * 1.6)) * 1.0, -0.2)

func pose_react(kind: String, impact: float) -> void:
	var frame: int = {"floor_soap":0,"sofa":1,"chair":2,"kettle":3,"breaker":5}.get(kind,5)
	if _use_sheet("react",frame):
		_sheet.rotation = sin(_time*20.0)*0.04*sin(clampf(impact,0.0,1.0)*PI)
		return
	_remember()
	_reset()
	var k := sin(clampf(impact, 0.0, 1.0) * PI)
	match kind:
		"floor_soap": # feet fly out, arms windmill
			_legs.rotation = -0.85 * k
			_feet.rotation = -1.1 * k
			_torso.rotation = 0.5 * k
			_head.rotation = 0.6 * k
			_arm_l.rotation = -2.4 * k
			_arm_r.rotation = 2.2 * k
		"sofa": # launched upward, limbs star-shaped
			_legs.rotation = 0.4 * k
			_feet.rotation = -0.5 * k
			_arm_l.rotation = -1.9 * k
			_arm_r.rotation = 1.9 * k
			_head.rotation = -0.35 * k
		"chair": # stuck, rocking and pulling
			_torso.rotation = sin(_time * 18.0) * 0.16 * k
			_arm_l.rotation = -0.9 * k
			_arm_r.rotation = 0.9 * k
			_head.rotation = sin(_time * 18.0) * 0.12 * k
		"kettle": # spits, head shakes, hands fan the mouth
			_head.rotation = sin(_time * 26.0) * 0.18 * k
			_arm_l.rotation = -1.2 * k + sin(_time * 22.0) * 0.2
			_arm_r.rotation = -1.0 * k + cos(_time * 22.0) * 0.2
			_torso.rotation = 0.14 * k
		_: # breaker: jolt and point at the dark TV
			_torso.rotation = -0.18 * k
			_arm_l.rotation = -1.5 * k
			_arm_r.rotation = 0.5 * k
			_head.rotation = -0.3 * k
	look = Vector2(0.0, -0.6)

func pose_catch(t: float) -> void:
	if _use_sheet("react",4):
		_sheet.rotation = sin(_time*18.0)*0.03
		return
	_remember()
	_reset()
	# Lunge in, grab with both hands, shake the culprit.
	var grab := clampf(t * 3.0, 0.0, 1.0)
	_torso.rotation = 0.34 * grab
	_head.rotation = 0.22 * grab
	_arm_l.rotation = -1.35 * grab + sin(_time * 20.0) * 0.08 * grab
	_arm_r.rotation = -1.15 * grab + cos(_time * 20.0) * 0.08 * grab
	_legs.rotation = -0.18 * grab
	look = Vector2(1.0, 0.25)

func pose_caught(t: float) -> void:
	if _use_sheet("react",2):
		_sheet.rotation = sin(_time*14.0)*0.08
		return
	_remember()
	_reset()
	# Dangling and kicking while Abdo shakes him.
	_legs.rotation = sin(_time * 16.0) * 0.4
	_feet.rotation = cos(_time * 16.0) * 0.45
	_arm_l.rotation = -2.2 + sin(_time * 14.0) * 0.3
	_arm_r.rotation = -1.9 + cos(_time * 14.0) * 0.3
	_head.rotation = sin(_time * 12.0) * 0.16
	_torso.rotation = sin(_time * 12.0) * 0.08
	look = Vector2(-0.6, -0.5)


func _build_sheet(cfg: Dictionary) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in cfg.sheet_anims:
		frames.add_animation(anim)
		frames.set_animation_loop(anim,true)
		frames.set_animation_speed(anim,{"idle":5.0,"walk":10.0,"tiptoe":8.0,"angry":7.0}.get(anim,6.0))
		for i in 6:
			var path: String = cfg.sheet_dir+"/"+anim+"_"+str(i)+".png"
			if ResourceLoader.exists(path):
				frames.add_frame(anim,load(path))
	_sheet = AnimatedSprite2D.new()
	_sheet.sprite_frames = frames
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frame_h: float = frames.get_frame_texture(cfg.sheet_anims[0],0).get_height()
	_sheet.scale = Vector2.ONE*tex_size.y/frame_h
	_sheet.offset.y = -frame_h*0.5
	add_child(_sheet)
	_sheet.play("idle")

func _use_sheet(anim: String, frame := -1) -> bool:
	if not _sheet or not _sheet.sprite_frames.has_animation(anim):
		return false
	for part in [_head,_torso,_legs,_feet,_arm_l,_arm_r]:
		part.visible = false
	_sheet.visible = true
	if _sheet_anim != anim:
		_sheet.position = Vector2.ZERO
		_sheet.rotation = 0.0
		_sheet_anim = anim
		_sheet.play(anim)
	if frame >= 0:
		_sheet.pause()
		_sheet.frame = frame
	elif not _sheet.is_playing():
		_sheet.play(anim)
	return true

func _use_bands() -> void:
	_sheet_anim = ""
	if _sheet: _sheet.visible = false
	for part in [_head,_torso,_legs,_feet,_arm_l,_arm_r]:
		part.visible = true
