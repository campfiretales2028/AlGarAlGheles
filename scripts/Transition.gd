extends CanvasLayer
## Smooth fade transitions between scenes (menu <-> levels).
var _rect := ColorRect.new()
var _busy := false

func _ready() -> void:
	layer = 100
	_rect.color = Color(0.02, 0.05, 0.08, 0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

func to_scene(path: String) -> void:
	if _busy: return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_rect, "color:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): get_tree().change_scene_to_file(path))
	tw.tween_property(_rect, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_busy = false)
