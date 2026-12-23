extends Node2D
## Runtime uses only the orthographic renders baked by tools/render_patrol.gd.
const SPEED := 78.0
var phase := 0.0
var step_length: float
var sprite := AnimatedSprite2D.new()
var player := AnimationPlayer.new()

func _init(role: String) -> void:
	var path := "res://assets/art/sprites/"+role
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = load(path+"_frames.res")
	sprite.animation = "idle"
	add_child(sprite)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library("",load(path+"_animations.res"))
	add_child(player)
	step_length = player.get_animation("walk").length*SPEED*0.5

func _ready() -> void:
	player.play("idle")
	player.advance(0)

func advance(dx: float, delta: float, facing: float) -> void:
	scale.x = absf(scale.x)*signf(facing)
	if is_zero_approx(dx):
		if delta > 0 and player.current_animation != "idle":
			player.play("idle")
			player.advance(0)
			phase = 0.0
		return
	if player.current_animation != "walk":
		player.play("walk")
	phase = fposmod(phase+absf(dx)/(2.0*step_length),1.0)
	# Pick the nearest rendered sample, including the wrap back to contact.
	var count := sprite.sprite_frames.get_frame_count("walk")
	var frame := roundi(phase*count)%count
	player.seek(frame*player.current_animation_length/count,true)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.12))
	draw_circle(Vector2.ZERO,34,Color(0.09,0.045,0.02,0.26))
	draw_set_transform(Vector2.ZERO)
