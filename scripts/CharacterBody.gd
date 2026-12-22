extends CharacterBody2D
## Editor-authored character: AnimatedSprite2D (sprite sheet) +
## AnimationPlayer (frame stepping and foot anchoring) + physics body.
## Open scenes/characters/*.tscn in the Godot editor to tweak everything.

@export var move_speed := 310.0
@export var gravity := 1600.0
@export var faces_left := false
var desired_velocity_x := 0.0
var _anim: AnimationPlayer
var _sprite: AnimatedSprite2D
var _current := ""

func _ready() -> void:
	_anim = $AnimationPlayer
	_sprite = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	velocity.x = desired_velocity_x
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	position.x = clampf(position.x, 55.0, 1225.0)

func use_level_clock() -> void:
	set_physics_process(false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play_anim("idle")

func step_animation(delta: float) -> void:
	_sprite.rotation = 0
	if _anim.is_playing():
		_anim.advance(delta)

func play_anim(anim_name: String) -> void:
	if _current == anim_name and _anim.is_playing():
		return
	_current = anim_name
	if _anim.has_animation(anim_name):
		_anim.play(anim_name)
		_anim.advance(0.0)

func set_frame(anim_name: String, frame: int) -> void:
	if _current == anim_name and not _anim.is_playing() and _sprite.frame == frame:
		return
	play_anim(anim_name)
	_anim.pause()
	_sprite.frame = frame

func face(dir: float) -> void:
	if dir != 0.0:
		_sprite.flip_h = (dir > 0.0) if faces_left else (dir < 0.0)

# Frame zero has the forward hand extended. Pivot at the planted foot as
# the actor reaches, then brace on the opposite foot for the return pull.
func reach_door(side: float, weight: float, pull: bool) -> void:
	face(side)
	set_frame("walk", 3 if pull else 0)
	rotation = 0
	_sprite.rotation = side * weight * (-0.075 if pull else 0.14)

func stair_pose(phase: float) -> void:
	var progress := minf(phase,1.0-phase)*2.0
	var step := smoothstep(0.32,0.82,progress)
	var grip := smoothstep(0,0.23,progress)*(1.0-step)
	if progress < 0.48:
		reach_door(1,grip,phase > 0.5)
		_sprite.rotation *= 0.35
	else:
		face(-1)
		set_frame("walk",int(step*5.0))
		_sprite.rotation = -0.07*(1-step)
	_sprite.position = Vector2(-(22 if faces_left else 16)*grip,-step*32-absf(sin(step*PI*2))*4)
	scale = Vector2.ONE*(1.0-step*0.26)
	modulate.a = 1.0-smoothstep(0.54,0.84,progress)
	if phase >= 1:
		_sprite.position = Vector2.ZERO
		rotation = 0
		play_anim("idle")

func teleport(x: float, y: float) -> void:
	position = Vector2(x, y)
	velocity = Vector2.ZERO
