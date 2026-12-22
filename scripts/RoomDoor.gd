extends Node2D
## The far hinge and door swing behind the actors. The near jamb and header
## stay in the foreground, masking the crossing at the wall plane.
var upper := false
var glazed := false
var openness := 0.0
var _held := false
var _unlatched := false
var _last_distance := INF
var direction := 1.0
var frame_width := 42.0
var transom_height := 0.0
const Wood = preload("res://scripts/WalnutDoor.gd")
var _near := Node2D.new()

func setup(on_landing: bool, swing: float, width: float = 42.0, transom: float = 0.0) -> void:
	upper = on_landing
	direction = swing
	frame_width = width
	transom_height = transom
	z_index = 2
	add_child(_near)
	_near.z_index = 10
	_near.draw.connect(_draw_frame)

func update_door(delta: float, bassem: float, abdo: float, accelerated := false) -> void:
	var distance := minf(absf(bassem-position.x),absf(abdo-position.x))
	var previous_distance := _last_distance
	_last_distance = distance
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
			# Remaining swing from the latch threshold to the clear opening.
			var swing_time := 0.24
			if is_finite(previous_distance) and previous_distance > distance:
				swing_time = (distance-26.0)*delta/(previous_distance-distance)
			AudioManager.play_sfx("door_open",maxf(0.12,swing_time/(4.0 if accelerated else 1.0)))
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

# Fit a single lintel and transom over the painted openings on the ground floor.
func _draw_transom() -> void:
	var height := transom_height
	var width := frame_width
	draw_rect(Rect2(0,-254-height,width+6,height+1),Wood.INK)
	draw_rect(Rect2(4,-250-height,width-2,height-4),Wood.DEEP)
	draw_rect(Rect2(9,-245-height,width-12,height-14),Color("#231b19"))
	for i in range(0,int(height)-18,7):
		var y := -244-height+i
		draw_line(Vector2(10,y),Vector2(width-4,y),Color("#70442d"),4)
		draw_line(Vector2(10,y-2),Vector2(width-4,y-2),Color("#af7142"),1)
	draw_rect(Rect2(-4,-257-height,width+14,8),Wood.INK)
	draw_rect(Rect2(-3,-255-height,width+12,3),Wood.HONEY)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-254),Vector2(width,-254),Vector2(0,-226)]),Wood.DEEP)

func knob_position() -> Vector2:
	var angle := openness*PI*0.5
	var dx := direction*((2-frame_width)*cos(angle)+73*sin(angle))
	return to_global(Vector2(direction*frame_width,-249)+Vector2(dx,27*cos(angle))*78.0/94.0+Vector2(0,139))

func _draw() -> void:
	var far := Vector2(direction*frame_width,-254)
	var front := Vector2(0,-226)
	var frame := Color("#26161b")
	var sill := Vector2(0,226)
	draw_rect(Rect2(-12,-254,24,273),Color("#38241a"))
	if transom_height > 0: _draw_transom()
	draw_colored_polygon(PackedVector2Array([far,front,front+sill,far+sill]),Color("#44213280") if glazed else Color("#201827"))
	draw_line(far,far+sill,frame,13)
	draw_line(far,far+sill,Color("#89482e"),7)
	draw_line(far,front,frame,15,true)
	draw_line(far,front,Color("#b0663c"),8,true)
	draw_line(far+sill,front+sill,Color("#cf8a4c"),6,true)
	draw_rect(Rect2(-13,-5,26,19),Color("#74462e"))
	draw_rect(Rect2(-13,0,26,3),Color("#f0ae69"))
	var angle := openness*PI*0.5
	var dx := direction*((2-frame_width)*cos(angle)+73*sin(angle))
	var rise := 27*cos(angle)
	var origin := far+Vector2(0,5)
	if absf(dx) < 3:
		draw_line(origin,origin+Vector2(0,219),Wood.DEEP,5)
		return
	draw_set_transform_matrix(Transform2D(Vector2(dx,rise)/94,Vector2.DOWN,origin))
	Wood.paint(self,139)
	draw_rect(Rect2(0,0,94,220),Color(0.07,0.03,0.07,0.11+0.20*openness))
	if glazed:
		draw_rect(Rect2(8,9,78,118),Wood.INK)
		for row in 3:
			for col in 2:
				var p := Vector2(12+col*37,13+row*38)
				var glass := Rect2(p,Vector2(33,34))
				draw_rect(glass,[Color("#b97e74"),Color("#dd945f"),Color("#f4b56c")][row].darkened(0.22*openness))
				draw_line(p+Vector2(3,25),p+Vector2(24,3),Color("#ffe5b766"),4,true)
				draw_line(p+Vector2(6,31),p+Vector2(30,7),Color("#fff6cc44"),2,true)
				Wood.molding(self,glass,Wood.DEEP,Wood.HONEY)
	draw_set_transform_matrix(Transform2D.IDENTITY)
