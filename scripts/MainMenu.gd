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

	UI.label(self, Rect2(812, 344, 424, 52), "اختار الحلقة", 22, UI.PAPER)
	var buttons := [
		UI.button(self, Rect2(854, 398, 330, 64), "الحلقة الأولى • ليلة الماتش", _play, true, 28),
		
		UI.button(self, Rect2(1026, 579, 158, 43), "ماتش سريع", _fast, false, 16),
		UI.sound_button(self, Rect2(854, 579, 158, 43)),
		UI.button(self, Rect2(854, 632, 158, 44), "الإعدادات", _settings, false, 16),
		UI.button(self, Rect2(1026, 632, 158, 44), "صنّاع اللعبة", _credits, false, 16),
		UI.button(self, Rect2(854, 470, 330, 50), "الحلقة التانية • يوم الغسيل", _episode2, false, 20),
		UI.button(self, Rect2(854, 528, 105, 44), "٣ عزومة", _episode.bind(3), false, 15),
		UI.button(self, Rect2(967, 528, 105, 44), "٤ تنفيضة", _episode.bind(4), false, 15),
		UI.button(self, Rect2(1079, 528, 105, 44), "٥ اتحاد", _episode.bind(5), false, 15),
		UI.button(self, Rect2(854, 682, 158, 32), "إزاي تلعب؟", _help, false, 14)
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
		UI.label(self, Rect2(1018, 682, 178, 32), "أعلى نتيجة: %d" % GameState.best, 16, UI.GOLD)

func _play() -> void:
	GameState.current_level = 1
	GameState.fast = false
	Transition.to_scene("res://scenes/Level1.tscn")

func _episode(n: int) -> void:
	GameState.current_level = n
	GameState.fast = false
	Transition.to_scene("res://scenes/Level1.tscn")

func _episode2() -> void:
	GameState.current_level = 2
	GameState.fast = false
	Transition.to_scene("res://scenes/Level1.tscn")

func _fast() -> void:
	GameState.current_level = 1
	GameState.fast = true
	Transition.to_scene("res://scenes/Level1.tscn")

func _help() -> void:
	if _help_box:
		_help_box.get_parent().queue_free()
		_help_box = null
		return
	_help_box = UI.overlay(self, 410)
	UI.label(_help_box, Rect2(0, 18, 580, 54), "إزاي تلعب؟", 30, UI.GOLD)
	var txt := UI.label(_help_box, Rect2(34, 78, 512, 230),
		"• لو عبده وقع في ٤ مقالب قبل نهاية الوقت تعدّي الحلقة. كمّل الـ٧ للفوز الكامل.\n" +
		"• اختار الأداة في الشنطة عشان تعرف مكان المقلب. في حلقة العيد خد الدهان والمشابك فوق.\n" +
		"• اثبت لحد ما الشريط يتملي، وراقب عبده وهو طالع.\n" +
		"• استخبّى تحت السرير أو ورا الزرع قبل ما يشوفك.\n" +
		"• الكيبورد: A/D للحركة • E للتفاعل • Space للاستخبا • 1-5 للشنطة",
		18, UI.PAPER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(_help_box, Rect2(140, 326, 300, 56), "فهمت، يلا!", _help, true, 22)

var _settings_box: Panel
var _credits_box: Panel

func _slider(parent: Control, y: float, label: String, value: float, on_change: Callable) -> void:
	UI.label(parent, Rect2(34, y, 180, 36), label, 18, UI.PAPER)
	var s := HSlider.new()
	s.position = Vector2(220, y + 4)
	s.size = Vector2(300, 28)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = value
	s.value_changed.connect(on_change)
	parent.add_child(s)

func _settings() -> void:
	if _settings_box:
		_settings_box.get_parent().queue_free()
		_settings_box = null
		return
	_settings_box = UI.overlay(self, 470)
	UI.label(_settings_box, Rect2(0, 18, 580, 54), "الإعدادات", 30, UI.GOLD)
	_slider(_settings_box, 92, "الموسيقى", GameState.vol_music, func(v):
		GameState.vol_music = v; AudioManager.apply_volumes(); GameState.save_audio())
	_slider(_settings_box, 140, "المؤثرات", GameState.vol_sfx, func(v):
		GameState.vol_sfx = v; AudioManager.apply_volumes(); GameState.save_audio())
	_slider(_settings_box, 188, "الأصوات", GameState.vol_voice, func(v):
		GameState.vol_voice = v; AudioManager.apply_volumes(); GameState.save_audio())
	UI.button(_settings_box, Rect2(140, 240, 300, 50), "اهتزاز الكاميرا: " + ("شغال" if GameState.shake else "مقفول"), func():
		GameState.shake = not GameState.shake; GameState.save_audio(); _settings(); _settings(), false, 18)
	UI.button(_settings_box, Rect2(140, 302, 300, 50), "ملء الشاشة", func():
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN), false, 18)
	UI.button(_settings_box, Rect2(140, 368, 300, 56), "تمام", _settings, true, 22)

func _credits() -> void:
	if _credits_box:
		_credits_box.get_parent().queue_free()
		_credits_box = null
		return
	_credits_box = UI.overlay(self, 410)
	UI.label(_credits_box, Rect2(0, 18, 580, 54), "صنّاع اللعبة", 30, UI.GOLD)
	var txt := UI.label(_credits_box, Rect2(34, 84, 512, 220),
		"الجار الغلس — لعبة مقالب مصرية من Abcareno Studios\n\n" +
		"تصميم وبرمجة: Ahmed وموسيقيوه الرقميون\n" +
		"أصوات الأبواب: Sadiquecat (CC0) عبر Freesound\n" +
		"باقي المؤثرات والأصوات: توليد رقمي\n" +
		"المحرك: Godot 4.8", 18, UI.PAPER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(_credits_box, Rect2(140, 326, 300, 56), "رجوع", _credits, true, 22)
