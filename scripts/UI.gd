extends RefCounted

const INK := Color("#17152d")
const PANEL := Color("#165961")
const GOLD := Color("#ffbf38")
const PAPER := Color("#fff1ce")
const MINT := Color("#72f5cf")
const RED := Color("#ff594b")
const SEA := Color("#0b3946")
const BRASS := Color("#e69735")
static var font: SystemFont

static func face() -> SystemFont:
	if not font:
		font = SystemFont.new()
		font.font_names = PackedStringArray(["Tahoma", "Arial", "Noto Sans Arabic", "DejaVu Sans"])
		font.font_weight = 700
	return font

static func style(fill: Color, rim: Color, radius := 14, edge := 2, depth := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = rim
	s.set_border_width_all(edge)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.06,0.025,0.09,0.65)
	s.shadow_size = 2 if depth else 0
	s.shadow_offset = Vector2(0,depth)
	return s

static func panel(parent: Node, rect: Rect2, fill := PANEL, rim := INK, radius := 14) -> Panel:
	var p := Panel.new()
	parent.add_child(p)
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",style(fill,rim,radius))
	return p

static func label(parent: Node, rect: Rect2, value: String, pts := 18, color := PAPER) -> Label:
	var l := Label.new()
	parent.add_child(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.add_theme_font_override("font",face())
	l.add_theme_font_size_override("font_size",pts)
	l.add_theme_color_override("font_color",color)
	l.text = value
	return l

static func paint(b: Button, fill: Color, rim: Color, ink: Color, radius := 14) -> void:
	for state in ["normal","hover","pressed","disabled","focus"]:
		var c := fill
		if state == "hover": c = c.lightened(0.16)
		if state == "pressed": c = c.darkened(0.16)
		b.add_theme_stylebox_override(state,style(c,PAPER if state in ["hover","focus"] else rim,radius,2,1 if state == "pressed" else 4))
		b.add_theme_color_override("font_color" if state == "normal" else "font_"+state+"_color",ink)

static func button(parent: Node, rect: Rect2, value: String, action: Callable, primary := false, pts := 19) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.position = rect.position
	b.size = rect.size
	b.text_direction = Control.TEXT_DIRECTION_RTL
	b.text = value
	b.add_theme_font_override("font",face())
	b.add_theme_font_size_override("font_size",pts)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	paint(b,GOLD if primary else PANEL,PAPER if primary else Color("#5ec5b4"),INK if primary else PAPER)
	b.pivot_offset = rect.size/2
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b,"scale",Vector2.ONE*1.05,0.14))
	b.mouse_exited.connect(func():
		b.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(b,"scale",Vector2.ONE,0.12))
	b.button_down.connect(func():
		if not b.disabled:
			b.create_tween().tween_property(b,"scale",Vector2(1.02,0.92),0.07))
	b.button_up.connect(func():
		b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b,"scale",Vector2.ONE,0.16))
	b.pressed.connect(func():
		AudioManager.play_sfx("click")
		action.call()
	)
	return b

static func overlay(parent: Node, height: int) -> Panel:
	var shade := ColorRect.new()
	shade.size = Vector2(1280,720)
	shade.color = Color(0.01,0.045,0.09,0.79)
	parent.add_child(shade)
	var box := panel(shade,Rect2(350,360-height/2.0,580,height),INK,GOLD,26)
	box.pivot_offset = box.size/2
	box.scale = Vector2.ONE*0.9
	box.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(box,"scale",Vector2.ONE,0.22)
	return box

static func sound_button(parent: Node, rect: Rect2) -> Button:
	var b := button(parent,rect,"",AudioManager.toggle_sound,false,16)
	var sync := func(): b.text = "الصوت مقفول" if AudioManager.muted else "الصوت شغّال"
	b.pressed.connect(sync)
	sync.call()
	return b
