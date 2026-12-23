extends Node2D
## Articulated far arm for the two side-on walk poses. The upper arm sits
## behind the torso. All targets and segment lengths are in level pixels.
var big := false
var wrist := Vector2.ZERO
var grip := 0.0
var mask := ShaderMaterial.new()
var legs := AnimatedSprite2D.new()
const INK := Color("#492317")
const SHADE := Color("#a3532b")

func setup(is_abdo: bool, sprite: AnimatedSprite2D) -> void:
	big = is_abdo
	show_behind_parent = true
	visible = false
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 pixel_scale;
uniform vec4 arm_rect;
uniform float hip;
uniform bool legs_only = false;
varying vec2 point;
void vertex() { point = VERTEX * pixel_scale; }
void fragment() {
	if (legs_only != (point.y >= hip)) discard;
	if (!legs_only && point.x > arm_rect.x && point.y > arm_rect.y && point.y < arm_rect.z && point.x > arm_rect.w + 0.45 * (point.y - arm_rect.y)) discard;
}
"""
	mask.shader = shader
	mask.set_shader_parameter("arm_rect",Vector4(24,-115,-86,21) if big else Vector4(8,-99,-68,3))
	mask.set_shader_parameter("hip",-71.0 if big else -57.0)
	# Parent the overlay immediately so it is freed even if no door is touched.
	sprite.add_child(legs)
	legs.sprite_frames = sprite.sprite_frames
	legs.animation = "walk"
	legs.material = mask.duplicate()
	legs.material.set_shader_parameter("legs_only",true)
	legs.visible = false

func step(sprite: AnimatedSprite2D, frame: int) -> void:
	legs.frame = frame
	legs.flip_h = sprite.flip_h
	legs.offset = sprite.offset
	legs.material.set_shader_parameter("pixel_scale",sprite.scale)
	legs.visible = true

func pose(sprite: AnimatedSprite2D, side: float, target: Vector2, amount: float) -> void:
	visible = true
	sprite.material = mask
	mask.set_shader_parameter("pixel_scale",sprite.scale*Vector2(side,1))
	position = sprite.position
	scale.x = side
	rotation = sprite.rotation
	grip = amount
	var shoulder := Vector2(11,-119) if big else Vector2(4,-94)
	var rest := Vector2(33,-78) if big else Vector2(25,-62)
	var point := (target-position).rotated(-rotation)*Vector2(side,1)
	var reach := rest.lerp(point,amount)-shoulder
	wrist = shoulder+reach.limit_length(55 if big else 48)
	queue_redraw()

func _draw() -> void:
	var skin := Color("#e2965a") if big else Color("#d78348")
	var shoulder := Vector2(11,-119) if big else Vector2(4,-94)
	var axis := wrist-shoulder
	var length := 28.0 if big else 24.5
	var elbow := shoulder+axis*0.5+axis.normalized().orthogonal()*-sqrt(maxf(0,length*length-axis.length_squared()*0.25))
	var thick := 14.0 if big else 9.0
	var points := PackedVector2Array([shoulder,elbow,wrist])
	for layer in [[INK,thick+2.4],[SHADE,thick],[skin,thick-2.0]]:
		draw_polyline(points,layer[0],layer[1],true)
		draw_circle(elbow,layer[1]*0.5,layer[0],true,-1,true)
	draw_line(elbow+Vector2(1,-2),wrist+Vector2(0,-2),Color("#f9b978"),thick*0.28,true)
	var radius := 8.4 if big else 6.3
	draw_circle(wrist,radius+1.3,INK,true,-1,true)
	draw_circle(wrist,radius,skin,true,-1,true)
	for i in 3:
		var finger := wrist+Vector2(2,(i-1)*radius*0.6)
		var tip := finger+Vector2(radius*(1.2-0.68*grip),i-1+grip*1.5)
		draw_line(finger,tip,INK,4.4,true)
		draw_line(finger,tip,skin,2.9,true)
	draw_line(wrist+Vector2(-4,-4),wrist+Vector2(4,-3),SHADE,5,true)
	draw_line(wrist+Vector2(-4,-5),wrist+Vector2(4,-4),Color("#f8b471"),3.4,true)
