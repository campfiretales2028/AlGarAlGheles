extends Node2D
## The far hinge and door swing behind the actors. The near jamb and header
## stay in the foreground, masking the crossing at the wall plane.
var upper := false
var openness := 0.0
var _held := false
var _unlatched := false
var direction := 1.0
const Wood = preload("res://scripts/WalnutDoor.gd")
var _near := Node2D.new()

func setup(on_landing: bool, swing: float) -> void:
	upper = on_landing
	direction = swing
	z_index = 2
	add_child(_near)
	_near.z_index = 10
	_near.draw.connect(_draw_frame)

func update_door(delta: float, bassem: float, abdo: float) -> void:
	var distance := minf(absf(bassem-position.x),absf(abdo-position.x))
	var previous := openness
	# Follow the hand into the doorway and back out. Either actor holds it open.
	if distance < 26: _held = true
	if distance >= 92: _held = false
	var target := 1.0 - (smoothstep(52,92,distance) if _held else smoothstep(26,68,distance))
	openness = move_toward(openness,target,delta*9)
	if distance < 26: openness = 1.0
	if previous != openness:
		queue_redraw()
		if not _unlatched and openness > 0.04:
			_unlatched = true
			AudioManager.play_sfx("door_open")
		elif _unlatched and openness == 0:
			_unlatched = false
			AudioManager.play_sfx("door_close")

func _draw_frame() -> void:
	var post := Color("#291811")
	_near.draw_rect(Rect2(-6,-225,12,254),post)
	_near.draw_rect(Rect2(-4,-224,7,247),Color("#754129"))
	_near.draw_rect(Rect2(-4,-223,2,245),Color("#cf955b"))
	_near.draw_rect(Rect2(-9,14,18,16),post)
	_near.draw_rect(Rect2(-10,-232,20,13),post)
	_near.draw_rect(Rect2(-9,-229,18,3),Color("#c08350"))

func _draw() -> void:
	var far := Vector2(direction*42,-254)
	var front := Vector2(0,-226)
	var frame := Color("#26161b")
	var sill := Vector2(0,226)
	draw_rect(Rect2(-12,-254,24,273),Color("#38241a"))
	draw_colored_polygon(PackedVector2Array([far,front,front+sill,far+sill]),Color("#201827"))
	draw_line(far,far+sill,frame,13)
	draw_line(far,far+sill,Color("#89482e"),7)
	draw_line(far,front,frame,15,true)
	draw_line(far,front,Color("#b0663c"),8,true)
	draw_line(far+sill,front+sill,Color("#cf8a4c"),6,true)
	draw_rect(Rect2(-13,-5,26,19),Color("#74462e"))
	draw_rect(Rect2(-13,0,26,3),Color("#f0ae69"))
	var angle := openness*PI*0.5
	var dx := direction*(-40*cos(angle)+73*sin(angle))
	var rise := 27*cos(angle)
	var origin := far+Vector2(0,5)
	if absf(dx) < 3:
		draw_line(origin,origin+Vector2(0,219),Wood.DEEP,5)
		return
	draw_set_transform_matrix(Transform2D(Vector2(dx,rise)/94,Vector2.DOWN,origin))
	Wood.paint(self,139)
	draw_rect(Rect2(0,0,94,220),Color(0.07,0.03,0.07,0.11+0.20*openness))
	draw_set_transform_matrix(Transform2D.IDENTITY)
