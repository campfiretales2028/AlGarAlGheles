extends Node2D
## Distant rooftops behind the cutaway. No per-frame random sampling.
func _draw() -> void:
	var sky := Gradient.new()
	sky.offsets = PackedFloat32Array([0,0.38,0.65,1])
	sky.colors = PackedColorArray([Color("#201e41"),Color("#92465a"),Color("#ed925a"),Color("#633849")])
	for i in 202:
		draw_rect(Rect2(-80,-40+i*4,1440,4),sky.sample(i/201.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 735
	for i in 104:
		draw_circle(Vector2(rng.randf_range(-30,1310),rng.randf_range(0,280)),rng.randf_range(0.5,1.7),Color("#ffebbb99"))
	for row in 3:
		var ink: Color = [Color("#67364e"),Color("#38273e"),Color("#191830")][row]
		var x := -70
		while x < 1350:
			var w := rng.randi_range(33,82)
			var y := rng.randi_range(272,409)+row*93
			draw_rect(Rect2(x,y,w,800-y),ink)
			draw_rect(Rect2(x-2,y-4,w+4,5),ink)
			if rng.randf() < 0.55:
				draw_line(Vector2(x+13,y),Vector2(x+13,y-46),ink,2)
				for j in 3: draw_line(Vector2(x+3,y-43+j*6),Vector2(x+23,y-43+j*6),ink,2)
			for wx in range(x+6,x+w-6,13):
				for wy in range(y+7,720,20):
					if rng.randf()<0.36: draw_rect(Rect2(wx,wy,5,9),Color("#ffa855a8"))
			x += w
