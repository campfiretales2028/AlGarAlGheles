extends Node2D
## Hinged stair door. The full opening and the sign share one hit area.
const UI = preload("res://scripts/UI.gd")
const Wood = preload("res://scripts/WalnutDoor.gd")
var openness := 0.0
var leaf := Node2D.new()
var hit := Button.new()
var sign_label: Label
var upward := true

func setup(up: bool, action: Callable) -> void:
	upward = up
	z_index = 3
	add_child(leaf)
	leaf.position = Vector2(-47,-223)
	leaf.draw.connect(_draw_leaf)
	add_child(hit)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = Vector2(-70,-284)
	hit.size = Vector2(140,284)
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:
		hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hit.pressed.connect(action)
	hit.mouse_entered.connect(func(): leaf.modulate = Color(1.26,1.24,1.15))
	hit.mouse_exited.connect(func(): leaf.modulate = Color.WHITE)
	var signboard := UI.panel(self,Rect2(-68,-282,136,40),UI.GOLD,UI.INK,12)
	signboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_label = UI.label(signboard,Rect2(0,0,102,40),"اطلع فوق" if up else "انزل تحت",17,UI.INK)
	sign_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arrow := Polygon2D.new()
	signboard.add_child(arrow)
	arrow.color = UI.INK
	arrow.position = Vector2(112,20)
	arrow.scale.y = 1 if up else -1
	arrow.polygon = PackedVector2Array([Vector2(0,-11),Vector2(11,1),Vector2(4,1),Vector2(4,10),Vector2(-4,10),Vector2(-4,1),Vector2(-11,1)])

func open(amount: float, swing_time: float = 0.24) -> void:
	if openness == 0 and amount > 0: AudioManager.play_sfx("door_open",swing_time)
	if openness > 0 and amount <= 0: AudioManager.play_sfx("door_close")
	openness = amount
	var angle := amount * 1.46
	leaf.transform = Transform2D(Vector2(cos(angle),-0.09*sin(angle)),Vector2.DOWN,Vector2(-47,-223))
	leaf.self_modulate = Color.WHITE.darkened(amount*0.42)

func knob_position() -> Vector2:
	return leaf.to_global(Vector2(78,164))

func _draw() -> void:
	draw_rect(Rect2(-61,-238,124,243),Color("#271520"))
	draw_rect(Rect2(-57,-234,114,235),Color("#603420"))
	draw_rect(Rect2(-53,-229,106,229),Color("#ac6b3a"),false,2)
	draw_rect(Rect2(-48,-224,96,224),Color("#131122"))
	for side in [-1,1]:
		var x: float = side*55
		draw_line(Vector2(x,-232),Vector2(x,-3),Wood.INK,2)
		draw_rect(Rect2(x-7,-24,14,24),Wood.INK)
		draw_rect(Rect2(x-6,-22,12,20),Color("#754328"))
		draw_rect(Rect2(x-6,-21,12,2),Wood.HONEY)
	draw_rect(Rect2(-66,-241,132,11),Wood.INK)
	draw_rect(Rect2(-65,-239,130,7),Color("#764227"))
	draw_rect(Rect2(-65,-239,130,2),Wood.HONEY)
	for i in 8:
		var w := 92-i*5
		var y := -16-i*16 if upward else -127+i*16
		draw_rect(Rect2(-w/2.0,y,w,12),Color("#624331"))
		draw_rect(Rect2(-w/2.0,y,w,3),Color("#e8a75c"))
	draw_rect(Rect2(-65,-4,130,8),Color("#49261f"))
	draw_rect(Rect2(-65,-5,130,3),Color("#eca364"))

func _draw_leaf() -> void:
	Wood.paint(leaf,164)
