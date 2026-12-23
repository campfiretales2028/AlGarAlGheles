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
var door_arm := preload("res://scripts/DoorArm.gd").new()

func _ready() -> void:
	_anim = $AnimationPlayer
	_sprite = $AnimatedSprite2D
	add_child(door_arm)
	door_arm.setup(faces_left,_sprite)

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
	_clear_grip()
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

func _clear_grip() -> void:
	door_arm.visible = false
	door_arm.legs.visible = false
	_sprite.material = null
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0

func reach_door(side: float, weight: float, pull: bool, knob: Vector2, stride: int) -> void:
	face(side)
	set_frame("walk", 3 if pull else 0)
	rotation = 0
	_sprite.rotation = side * weight * (-0.045 if pull else 0.065)
	door_arm.pose(_sprite,side,to_local(knob),weight)
	door_arm.step(_sprite,stride)

func stair_pose(phase: float, knob: Vector2) -> void:
	var closing := phase > 0.5
	var t := minf(phase,1.0-phase)
	var through := smoothstep(0.30,0.46,t)
	var grip := smoothstep(0.01,0.09,t)*(1.0-smoothstep(0.29,0.34,t))
	var swing := smoothstep(0.09,0.29,t)
	var brace := sin(PI*swing)
	var offset := knob.x-global_position.x-(46.0 if faces_left else 41.0)+brace*(7 if closing else 12)
	var foot_x := offset*smoothstep(0,0.09,t)*(1.0-through)
	rotation = 0
	scale = Vector2.ONE*(1.0-through*0.22)
	modulate.a = 1.0-smoothstep(0.55,1.0,through)
	_clear_grip()
	_sprite.position = Vector2(foot_x,-through*31-absf(sin(through*TAU))*4+brace*3)
	if t < 0.34:
		reach_door(1,grip,closing,knob,roundi((1.0-swing)*3))
	else:
		face(1 if not closing else -1)
		set_frame("walk",mini(5,int(through*6)))
	if phase >= 1.0:
		_clear_grip()
		play_anim("idle")

func teleport(x: float, y: float) -> void:
	position = Vector2(x, y)
	velocity = Vector2.ZERO
