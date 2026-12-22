extends RefCounted
## Both door types project this 94 × 220 joinery into their own hinge plane.
const INK := Color("#24150f")
const DEEP := Color("#42231a")
const HONEY := Color("#bb7644")

static func molding(c: Node2D, r: Rect2, high: Color, low: Color) -> void:
	c.draw_polyline(PackedVector2Array([r.end-Vector2(r.size.x,0),r.position,Vector2(r.end.x,r.position.y)]),high,1.8,true)
	c.draw_polyline(PackedVector2Array([Vector2(r.position.x,r.end.y),r.end,Vector2(r.end.x,r.position.y)]),low,2,true)

static func paint(c: Node2D, handle_y: float) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = 844
	c.draw_rect(Rect2(0,0,94,220),INK)
	c.draw_rect(Rect2(2,2,90,216),Color("#75422a"))
	for r: Rect2 in [Rect2(10,11,74,28),Rect2(10,46,74,handle_y-56),Rect2(10,handle_y+14,74,194-handle_y)]:
		c.draw_rect(r,DEEP)
		molding(c,r,INK,HONEY)
		c.draw_rect(r.grow(-4),Color("#864e2e"))
		molding(c,r.grow(-4),HONEY,INK)
		molding(c,r.grow(-7),Color("#965730"),DEEP)
	for i in 150:
		var p := Vector2(rand.randf_range(2,92),rand.randf_range(3,210))
		var length := minf(217-p.y,rand.randf_range(6,89))
		var tint := Color(0.12,0.03,0.01,0.18) if i%3 else Color(1,0.69,0.31,0.12)
		c.draw_polyline(PackedVector2Array([p,p+Vector2(rand.randf_range(-1,1),length*0.6),p+Vector2(0,length)]),tint,0.85,true)
	for y: float in [(handle_y+36)/2,(handle_y+222)/2]:
		if y > 185: continue
		var diamond := PackedVector2Array([Vector2(47,y-19),Vector2(66,y),Vector2(47,y+19),Vector2(28,y),Vector2(47,y-19)])
		c.draw_colored_polygon(diamond,Color("#68371f"))
		c.draw_polyline(diamond,DEEP,2,true)
		c.draw_line(diamond[2],diamond[3],HONEY,1.4,true)
		c.draw_line(diamond[2],diamond[1],HONEY,1.4,true)
		c.draw_circle(Vector2(47,y),5,DEEP)
		c.draw_circle(Vector2(47,y-1),3,HONEY)
	for y in [24,179]:
		c.draw_rect(Rect2(0,y,5,16),INK)
		c.draw_rect(Rect2(1,y+1,2,13),Color("#bd8340"))
	c.draw_rect(Rect2(2,2,90,216),Color("#30190633"))
	molding(c,Rect2(3,3,88,214),HONEY,DEEP)
	c.draw_rect(Rect2(72,handle_y-9,12,22),INK)
	c.draw_rect(Rect2(73,handle_y-8,10,20),Color("#98602b"))
	c.draw_circle(Vector2(78,handle_y+9),2,INK)
	c.draw_circle(Vector2(78,handle_y+1),7,INK)
	c.draw_circle(Vector2(78,handle_y),5,Color("#a05a21"))
	c.draw_circle(Vector2(77,handle_y-2),4,Color("#e6a844"))
	c.draw_circle(Vector2(76,handle_y-3),1.8,Color("#fff1ba"))
