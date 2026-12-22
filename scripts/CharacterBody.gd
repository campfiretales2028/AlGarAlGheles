extends CharacterBody2D
## Editor-authored character: AnimatedSprite2D (sprite sheet) +
## AnimationPlayer (frame stepping, bob, squash) + physics body.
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

func play_anim(anim_name: String) -> void:
	if _current == anim_name:
		return
	_current = anim_name
	if _anim.has_animation(anim_name):
		_anim.play(anim_name)

func set_frame(anim_name: String, frame: int) -> void:
	_current = anim_name
	_anim.stop()
	_sprite.animation = anim_name
	_sprite.frame = frame

func face(dir: float) -> void:
	if dir != 0.0:
		_sprite.flip_h = (dir > 0.0) if faces_left else (dir < 0.0)

func teleport(x: float, y: float) -> void:
	position = Vector2(x, y)
	velocity = Vector2.ZERO
