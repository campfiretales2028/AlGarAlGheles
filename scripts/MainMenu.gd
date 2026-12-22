extends Control
## MainMenu — Title screen matching assets/art/title.png & UI.gd (Egyptian comic-book style)

const UI := preload("res://scripts/UI.gd")

var _help_box: Panel

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/art/title.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.pivot_offset = Vector2(640,360)
	var zoom := bg.create_tween().set_loops()
	zoom.tween_property(bg,"scale",Vector2.ONE*1.045,7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(bg,"scale",Vector2.ONE,7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	UI.label(self, Rect2(812, 344, 424, 52), "الحلقة الأولى  •  ليلة الماتش", 22, UI.PAPER)
	var buttons := [
		UI.button(self, Rect2(854, 412, 330, 72), "ابدأ اللعب", _play, true, 28),
		UI.button(self, Rect2(854, 498, 330, 56), "إزاي تلعب؟", _help, false, 20),
		UI.button(self, Rect2(1026, 568, 158, 52), "تحدّي سريع", _fast, false, 16),
		UI.sound_button(self, Rect2(854, 568, 158, 52))
	]
	for i in buttons.size():
		var b: Button = buttons[i]
		b.pivot_offset = b.size/2
		b.scale = Vector2.ONE*0.7
		b.modulate.a = 0.0
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b,"scale",Vector2.ONE,0.42).set_delay(0.12+i*0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b,"modulate:a",1.0,0.3).set_delay(0.12+i*0.1)

	if GameState.best > 0:
		UI.label(self, Rect2(812, 636, 424, 40), "أعلى نتيجة: %d" % GameState.best, 19, UI.GOLD)

func _play() -> void:
	GameState.fast = false
	get_tree().change_scene_to_file("res://scenes/Level1.tscn")

func _fast() -> void:
	GameState.fast = true
	get_tree().change_scene_to_file("res://scenes/Level1.tscn")

func _help() -> void:
	if _help_box:
		_help_box.get_parent().queue_free()
		_help_box = null
		return
	_help_box = UI.overlay(self, 410)
	UI.label(_help_box, Rect2(0, 18, 580, 54), "إزاي تلعب؟", 30, UI.GOLD)
	var txt := UI.label(_help_box, Rect2(34, 78, 512, 230),
		"• اجمع الأدوات (أصفر) من الأوض الأربعة.\n" +
		"• ركّب المقالب (أزرق) لما تختار الأداة المناسبة.\n" +
		"• استخبّى في الدولاب أو الستارة (أخضر) لما الحاج عبده يدخل.\n" +
		"• كل مقلب يرفع غيظ عبده — وصّله ١٠٠٪ عشان تكسب!\n" +
		"• الكيبورد: A/D للحركة • E للتفاعل • Space للاستخبا • 1-5 للشنطة",
		18, UI.PAPER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(_help_box, Rect2(140, 326, 300, 56), "فهمت، يلا!", _help, true, 22)
