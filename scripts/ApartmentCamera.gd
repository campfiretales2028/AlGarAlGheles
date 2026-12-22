extends Camera2D
## Follow Bassem in the 1280 x 628 play area above the bottom controls.
const STOREY := 430.0
const LENS := 1.14
const HALF_VIEW := 640.0 / LENS
const SEAM := 160.0
const EDGE_INSET := 5.0
# Pin the outside edge of the active floor to the play area. The remaining
# height looks toward the other storey, clear of the 92 px bottom bar.
const DOWNSTAIRS_Y := SEAM + STOREY - EDGE_INSET - (628.0 - 360.0) / LENS
const UPSTAIRS_Y := SEAM - STOREY + EDGE_INSET + 360.0 / LENS
var _focus := HALF_VIEW
var _velocity := 0.0
var _shake := 0.0
var _duration := 0.0
var _strength := 0.0

func _ready() -> void:
	zoom = Vector2.ONE*LENS
	position = Vector2(_focus,DOWNSTAIRS_Y)

func impact(duration: float, pixels: float) -> void:
	if not GameState.shake: return
	_duration = duration
	_shake = duration
	_strength = minf(3.0,pixels*0.32)

func track(delta: float, subject: float, floor_blend: float, lead: float) -> void:
	# Keep pan velocity continuous across changes of direction. Stair travel
	# supplies its own eased vertical blend so the landing is ready on arrival.
	var goal := clampf(subject+lead,HALF_VIEW,1280-HALF_VIEW)
	var response := 9.5
	var error := _focus-goal
	var tangent := _velocity+response*error
	var decay := exp(-response*delta)
	_focus = goal+(error+tangent*delta)*decay
	_velocity = (_velocity-response*tangent*delta)*decay
	var safe_subject := clampf(subject,HALF_VIEW,1280-HALF_VIEW)
	_focus = clampf(_focus,safe_subject-265,safe_subject+265)
	_shake = maxf(0,_shake-delta)
	var shift := Vector2.ZERO
	if _shake > 0:
		var t := _duration-_shake
		shift = Vector2(sin(68*t),sin(91*t))*_strength*pow(_shake/_duration,2)/LENS
	position.x = clampf(_focus+shift.x,HALF_VIEW,1280-HALF_VIEW)
	position.y = lerpf(DOWNSTAIRS_Y,UPSTAIRS_Y,floor_blend)+shift.y
	force_update_scroll()
