extends Node2D
## Level1Controller — المستوى الأول: ليلة الماتش (Match Night)
## Full playable Egyptian Neighbours-from-Hell style prototype in Godot 4.

const VIEW_W := 1280.0
const VIEW_H := 720.0
const FLOOR_Y := 556.0
const PLAYER_SPEED := 310.0
var neighbor_speed := 125.0
const RAGE_GOAL := 100
const PASS_RAGE := 57 # 4 of 7 pranks: episode passed, chase 100% for gold
const TIME_LIMIT := 150.0
const MAX_HEARTS := 3

# 4 cutaway rooms side-by-side (aligned to comic apartment_bg.png walls)
const ROOMS := [
	{"id": "kitchen", "x0": 0.0, "x1": 278.0, "center": 139.0},
	{"id": "hallway", "x0": 278.0, "x1": 560.0, "center": 419.0},
	{"id": "living", "x0": 560.0, "x1": 1040.0, "center": 800.0},
	{"id": "balcony", "x0": 1040.0, "x1": 1280.0, "center": 1160.0}
]

# State
var rage: int = 0
var hearts: int = MAX_HEARTS
var time_left: float = TIME_LIMIT
var game_over: bool = false
var pranks_triggered: int = 0
var player_hidden: bool = false
var hidden_spot_id: String = ""
var invuln_timer: float = 0.0
var spotted_grace: float = 0.0
var power_cut_timer: float = 0.0
var win_delay_timer: float = -1.0

# Player
var player_x: float = 150.0
var player_target_x: float = 150.0
var player_facing: int = 1
var player_walk_anim: float = 0.0
var inventory: Array[String] = []
var selected_item: String = ""

# Neighbor AI
var neighbor_x: float = 740.0
var neighbor_facing: int = 1
var neighbor_walk_anim: float = 0.0
var neighbor_wait_timer: float = 0.0
var neighbor_stun_timer: float = 0.0
var neighbor_routine_idx: int = 0
var neighbor_routine: Array[Dictionary] = [
	{"room": "living", "x": 740.0, "wait": 4.2, "voice": "abdo_match_watch", "target": "sofa"},
	{"room": "hallway", "x": 465.0, "wait": 1.6, "voice": "abdo_hallway", "target": "floor_soap"},
	{"room": "kitchen", "x": 115.0, "wait": 3.8, "voice": "abdo_tea_make", "target": "kettle"},
	{"room": "hallway", "x": 465.0, "wait": 1.6, "voice": "", "target": "breaker"},
	{"room": "balcony", "x": 1125.0, "wait": 4.0, "voice": "abdo_balcony", "target": "chair"},
	{"room":"up","x":938.0,"wait":0.0,"voice":"","target":"stairs"},
	{"room":"bedroom","x":175.0,"wait":3.4,"voice":"abdo_bedroom","target":"alarm"},
	{"room":"roof","x":1020.0,"wait":3.0,"voice":"abdo_roof","target":"pigeons"},
	{"room":"down","x":640.0,"wait":0.0,"voice":"","target":"stairs"},
	{"room": "hallway", "x": 465.0, "wait": 1.4, "voice": "", "target": "floor_soap"}
]

# Interactive world definitions (aligned to comic apartment_bg.png props)
var pickups: Array[Dictionary] = [
	{"id": "salt", "room": "kitchen", "x": 118.0, "y": 452.0, "collected": false},
	{"id": "soap", "room": "kitchen", "x": 262.0, "y": 458.0, "collected": false},
	{"id": "horn", "room": "hallway", "x": 397.0, "y": 432.0, "collected": false},
	{"id": "glue", "room": "living", "x": 784.0, "y": 466.0, "collected": false},
	{"id": "wrench", "room": "balcony", "x": 1216.0, "y": 516.0, "collected": false}
]

var prank_targets: Array[Dictionary] = [
	{"id":"alarm","upper":true,"x":175.0,"y":350.0,"label":"ظبّط المنبّه","duration":1.5,"needs":"","voice":"abdo_alarm","armed":false,"done":false},
	{"id":"pigeons","upper":true,"x":1020.0,"y":336.0,"label":"افتح العشّ","duration":2.1,"needs":"","voice":"abdo_pigeons","armed":false,"done":false},
	{"id": "kettle", "room": "kitchen", "x": 72.0, "y": 380.0, "needs": "salt", "voice": "abdo_prank_tea", "armed": false, "done": false},
	{"id": "floor_soap", "room": "hallway", "x": 485.0, "y": 518.0, "needs": "soap", "voice": "abdo_prank_soap", "armed": false, "done": false},
	{"id": "breaker", "room": "hallway", "x": 378.0, "y": 308.0, "needs": "wrench", "voice": "abdo_prank_tv", "armed": false, "done": false},
	{"id": "sofa", "room": "living", "x": 655.0, "y": 418.0, "needs": "horn", "voice": "abdo_prank_horn", "armed": false, "done": false},
	{"id": "chair", "room": "balcony", "x": 1129.0, "y": 452.0, "needs": "glue", "voice": "abdo_prank_glue", "armed": false, "done": false}
]

var hiding_spots: Array[Dictionary] = [
	{"id":"bed","upper":true,"room":"bedroom","x":244.0,"y":492.0,"hint":"استخبّى تحت السرير"},
	{"id":"plants","upper":true,"room":"roof","x":1194.0,"y":465.0,"hint":"استخبّى ورا الزرع"},
	{"id": "wardrobe", "room": "hallway", "x": 458.0, "y": 338.0},
	{"id": "curtain", "room": "living", "x": 706.0, "y": 284.0}
]

# Scene nodes
var _world_layer: Node2D
var _player_sprite: Node2D
var _neighbor_sprite: Node2D
const ApartmentCamera = preload("res://scripts/ApartmentCamera.gd")
const RoomDoor = preload("res://scripts/RoomDoor.gd")
var _camera: ApartmentCamera
var passages: Array[RoomDoor] = []
var _catch_timer := -1.0
var _catch_from := 0.0
var _toss_to := 0.0
var _toss_from := 0.0
var _power_overlay: ColorRect
var _ui_layer: CanvasLayer
var _rage_bar: ProgressBar
var _rage_label: Label
var hearts_ui: Array[TextureRect] = []
var _timer_label: Label
var _pranks_label: Label
var _hint_label: Label
var _inv_buttons: Array[Button] = []
var _bubble_bassem: PanelContainer
var _bubble_bassem_label: Label
var _bubble_bassem_timer: float = 0.0
var _bubble_abdo: PanelContainer
var _bubble_abdo_label: Label
var _bubble_abdo_timer: float = 0.0
var _pending_reply := ""
var _reply_delay := 0.0
var _commenting := false
var _world_badges: Dictionary = {}
var _prop_shadows: Dictionary = {}
var _world_props: Dictionary = {}
var _prop_glows: Dictionary = {}
var _hud_thought_icon: TextureRect
var _pending_action: Dictionary = {}


const UI = preload("res://scripts/UI.gd")
const Icons = preload("res://scripts/Icons.gd")
const GRACE := 1.05
var pause_box: Panel
var route: Label
var warning: ProgressBar
var shadow_p: Polygon2D
var shadow_n: Polygon2D
var elapsed := 0.0
var reaction := ""
var streak := 0
var golden_prank_id := "" # one random prank per run is golden (+500): replay surprise
var golden_done := false
var combo_time := 0.0
var bonus := 0
var speed_button: Button
var accelerated := false
var clock_running := false
var _dust_timer := 0.0
var _anger_timer := 0.0
var _jump_offset := 0.0
var _prev_hearts := MAX_HEARTS
var _flash: ColorRect
var _tv_light: PointLight2D
var _whistle_timer := 0.0
var _grumble_timer := 14.0

const Door = preload("res://scripts/StairDoor.gd")
const DOOR_X := [938.0,640.0]
const STOREY := ApartmentCamera.STOREY
var upstairs := false
var landing := Node2D.new()
var doors: Array[Node2D] = []
var door_time := -1.0
const STAIR_TIME := 2.0
var descending := false
var bonus_button: Button
var _cat: AnimatedSprite2D
var _cat_x := 640.0
var _cat_dir := 1.0
var _cat_cooldown := 0.0
var floor_label: Label
var hide_button: Button

var abdo_upstairs := false
var abdo_stairs := -1.0
var setting := {}
var setup_time := 0.0
var setup_bar: ProgressBar

func _build_upper_tasks() -> void:
	for task in prank_targets:
		if not task.get("upper",false): continue
		var b := UI.button(landing,Rect2(task.x-26,task.y-26,52,52),"",_queue_interaction.bind("target",task),true,17)
		UI.paint(b,UI.GOLD,UI.PAPER,UI.INK,26)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.z_index = 6
		b.icon = Icons.get_icon(task.id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",38)
		b.mouse_entered.connect(func():
			if not task.armed: _hint_label.text = task.label + " واستنّى لحد ما الشريط يتملي، وبعدها استخبّى عند علامة العين."
		)
		_world_badges["target_"+task.id] = b
	for h in hiding_spots:
		if not h.get("upper",false): continue
		var b := UI.button(landing,Rect2(h.x-30,h.y-30,60,60),"",_queue_interaction.bind("hide",h))
		UI.paint(b,UI.MINT,UI.INK,UI.INK,30)
		b.icon = Icons.get_icon("hide")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.z_index = 6
		b.mouse_entered.connect(func(): _hint_label.text = h.hint)
		_world_badges["hide_"+h.id] = b

func _cancel_setup() -> void:
	if setting.is_empty(): return
	setting = {}
	setup_bar.hide()
	_hint_label.text = "اتحركت قبل ما تخلّص! ارجع جرّب تاني."

func _work_on_prank(delta: float) -> void:
	if setting.is_empty(): return
	if not upstairs or absf(player_x-setting.x)>10 or player_hidden or player_walk_anim > 0:
		_cancel_setup()
		return
	setup_time += delta
	setup_bar.value = 100.0*setup_time/setting.duration
	_player_sprite.set_frame("react",0)
	if setup_time < setting.duration: return
	setting.armed = true
	var b: Button = _world_badges["target_"+setting.id]
	b.icon = Icons.get_icon("done")
	b.disabled = true
	UI.paint(b,UI.MINT,UI.INK,UI.INK,26)
	AudioManager.play_sfx("arm")
	_hint_label.text = "المقلب جاهز! استخبّى قبل ما عبده ييجي."
	setup_bar.hide()
	setting = {}

func _advance_patrol() -> void:
	neighbor_routine_idx = (neighbor_routine_idx+1)%neighbor_routine.size()
	neighbor_wait_timer = 0

func _stair_animation(actor, shadow, source_upper: bool, time: float) -> void:
	var phase := clampf(time/STAIR_TIME,0,1)
	var entry := doors[int(source_upper)]
	var exit_door := doors[int(not source_upper)]
	entry.open(smoothstep(0.09,0.29,phase)*(1-smoothstep(0.39,0.55,phase)))
	exit_door.open(smoothstep(0.45,0.61,phase)*(1-smoothstep(0.71,0.91,phase)))
	actor.stair_pose(phase,(entry if phase < 0.5 else exit_door).knob_position())
	shadow.visible = phase < 0.39 or phase > 0.61
	shadow.position = actor.position + actor._sprite.position

func _abdo_on_stairs(delta: float) -> void:
	var previous := abdo_stairs
	abdo_stairs += delta
	var t := abdo_stairs
	var source_upper := abdo_upstairs if previous < STAIR_TIME/2 else not abdo_upstairs
	if previous < STAIR_TIME/2 and t >= STAIR_TIME/2:
		abdo_upstairs = not abdo_upstairs
		var parent := landing if abdo_upstairs else _world_layer
		for node in [_neighbor_sprite,shadow_n,_bubble_abdo,warning,_flash]:
			node.reparent(parent,false)
		neighbor_x = DOOR_X[int(abdo_upstairs)]
		_neighbor_sprite.position = Vector2(neighbor_x,FLOOR_Y)
		_neighbor_sprite.rotation = 0
		neighbor_facing = -1
		_neighbor_sprite.face(neighbor_facing)
	_stair_animation(_neighbor_sprite,shadow_n,source_upper,t)
	if t >= STAIR_TIME:
		abdo_stairs = -1
		_advance_patrol()

func _abdo_y(y: float) -> float:
	return y - (STOREY if abdo_upstairs else 0.0)

func _player_y(y: float) -> float:
	return y - (STOREY if upstairs else 0.0)

func _build_upstairs() -> void:
	landing.name = "Upstairs"
	landing.position.y = -STOREY
	_world_layer.add_child(landing)
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/art/roof_bg.png") if GameState.current_level == 4 else preload("res://assets/art/upstairs.png")
	bg.centered = false
	bg.scale = Vector2(1280,720)/bg.texture.get_size()
	_slice_floor(bg,160)
	landing.add_child(bg)
	var trim := Node2D.new()
	trim.z_index = 15
	_world_layer.add_child(trim)
	trim.draw.connect(func():
		trim.draw_rect(Rect2(-3,160-STOREY-3,1286,2*STOREY+6),Color("#241728"),false,8)
		trim.draw_rect(Rect2(-7,154,1294,12),Color("#27151d"))
		trim.draw_rect(Rect2(-6,155,1292,3),Color("#bb7544"))
	)
	for boundary in [[ROOMS[0].x1,false,1],[ROOMS[1].x1,false,1],[ROOMS[2].x1,false,1],[444,true,1],[837,true,-1]]:
		var passage := RoomDoor.new()
		passage.glazed = boundary[0] == ROOMS[2].x1 or boundary[2] < 0
		var parent := landing if boundary[1] else _world_layer
		parent.add_child(passage)
		passage.position = Vector2(boundary[0],FLOOR_Y)
		if boundary[0] == ROOMS[0].x1:
			passage.setup(false,1,72,90)
		elif boundary[0] == ROOMS[1].x1:
			passage.setup(false,1,42,90)
		else:
			passage.setup(boundary[1],boundary[2])
		passages.append(passage)
	var floor_body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(1280,40)
	collision.shape = rectangle
	floor_body.add_child(collision)
	floor_body.position = Vector2(640,FLOOR_Y+22)
	landing.add_child(floor_body)
	for i in 2:
		var door := Door.new()
		var parent := landing if i else _world_layer
		parent.add_child(door)
		door.position = Vector2(DOOR_X[i],526)
		door.setup(i == 0,_go_to_door.bind(i))
		doors.append(door)
	_cat = AnimatedSprite2D.new()
	var sheet: Texture2D = preload("res://assets/art/cat_sheet.png")
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 7.0)
	frames.set_animation_loop("walk", true)
	var cell_w := sheet.get_width() / 6
	for i in 6:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * cell_w, 0, cell_w, sheet.get_height())
		frames.add_frame("walk", atlas)
	_cat.sprite_frames = frames
	_cat.scale = Vector2.ONE * 78.0 / sheet.get_height()
	_cat.position = Vector2(_cat_x, FLOOR_Y - 39)
	_cat.play("walk")
	_cat.z_index = 6
	landing.add_child(_cat)
	bonus_button = UI.button(landing,Rect2(318,324,72,32),"+١٥ ث",func(): _queue_interaction("bonus",{"x":354.0}),true,14)
	var clock_hit := Button.new()
	bonus_button.add_child(clock_hit)
	clock_hit.position = Vector2(2,-99)
	clock_hit.size = Vector2(68,99)
	clock_hit.modulate.a = 0.0
	clock_hit.focus_mode = Control.FOCUS_NONE
	clock_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clock_hit.pressed.connect(func(): bonus_button.pressed.emit())

func _slice_floor(bg: Sprite2D, top: float) -> void:
	bg.region_enabled = true
	bg.region_rect = Rect2(0,top/bg.scale.y,bg.texture.get_width(),STOREY/bg.scale.y)
	bg.position.y = 160

func _go_to_door(_index: int) -> void:
	_queue_interaction("stairs",{"x":DOOR_X[int(upstairs)],"id":"door"})

func _start_travel() -> void:
	door_time = 0.0
	descending = upstairs
	player_x = DOOR_X[int(upstairs)]
	player_target_x = player_x
	player_walk_anim = 0
	_player_sprite.position = Vector2(player_x,FLOOR_Y)
	_player_sprite.rotation = 0
	_player_sprite.play_anim("idle")
	_bubble_bassem.visible = false
	_bubble_bassem_timer = 0
	spotted_grace = 0
	warning.visible = false

func _travel(delta: float) -> void:
	door_time += delta
	var t := door_time
	if t >= STAIR_TIME/2 and upstairs == descending:
		upstairs = not upstairs
		var parent := landing if upstairs else _world_layer
		_player_sprite.reparent(parent,false)
		shadow_p.reparent(parent,false)
		_bubble_bassem.reparent(parent,false)
		player_x = DOOR_X[int(upstairs)]
		player_target_x = player_x
		_player_sprite.position = Vector2(player_x,FLOOR_Y)
		shadow_p.position = _player_sprite.position
		floor_label.text = "الدور التاني" if upstairs else "الدور الأول"
		hide_button.text = "استخبّى"
		_hint_label.text = "ظبّط المنبّه وافتح عش الحمام. استخبّى تحت السرير أو ورا الزرع!" if upstairs else "رجعت للدور الأول. خد بالك من عبده!"
	_stair_animation(_player_sprite,shadow_p,descending,t)
	if t >= STAIR_TIME:
		door_time = -1
		_player_sprite.modulate = Color.WHITE
		invuln_timer = 0.0 if upstairs else 0.8
		_update_route()

func _ready() -> void:
	if GameState.fast: time_left = 90
	if GameState.current_level >= 2:
		_setup_episode(GameState.current_level)
	_pick_golden_prank()
	_build_world()
	_build_upstairs()
	_episode_theme()
	_build_upper_tasks()
	_build_ui()
	_refresh_hud()
	_update_badge_highlights()
	_update_route()
	_sync_hearing()
	if golden_prank_id != "":
		_hint_label.text = "⭐ المقلب الذهبي المرة دي: " + GameState.get_target_name(golden_prank_id) + " (+٥٠٠) — وبيتبدّل كل مرة تلعب!"
	_say_bassem("bassem_intro" if GameState.current_level == 1 else "bassem_intro%d" % GameState.current_level, 4.5)
	_update_bubbles(0)

var _npc: AnimatedSprite2D
var _npc_x := 500.0
var _npc_dir := 1.0
var _npc_cooldown := 0.0
var _npc_name := ""
var _npc_kind := ""
var _npc_pause := 0.0
var _warn_active := false
var _saved_hint := ""

func _pick_golden_prank() -> void:
	if prank_targets.is_empty(): return
	golden_prank_id = prank_targets[randi() % prank_targets.size()].id

func _setup_episode(ep: int) -> void:
	# Difficulty progression: faster Abdo, less time, extra watcher per episode.
	time_left = [0,150,180,170,160,150][ep]
	neighbor_speed = [0,125.0,150.0,158.0,166.0,175.0][ep] * [0.8,1.0,1.2][GameState.difficulty]
	if ep == 2:
		_setup_episode2()
		return
	var sets := {
		3: {"npc":"wife","name":"الحاجة سعاد","items":["chili","sugar","oil","soap","horn"],
			"targets":[["pot","chili"],["tea","sugar"],["doorstep","oil"],["floor_soap","soap"],["sofa","horn"]]},
		4: {"npc":"daughter","name":"ندى","items":["paint","clothespin","bleach","soap","glue"],
			"targets":[["roof_chair","paint"],["clothesline","clothespin"],["whites","bleach"],["floor_soap","soap"],["chair","glue"]]},
		5: {"npc":"bawab","name":"عم حسن","items":["keys","flashlight","oil","wrench","horn"],
			"targets":[["garage","keys"],["basement","flashlight"],["doorstep","oil"],["breaker","wrench"],["sofa","horn"]]}
	}
	var cfg: Dictionary = sets[ep]
	_npc_name = cfg.name
	var spots := [[118.0,452.0],[262.0,458.0],[397.0,432.0],[784.0,466.0],[1216.0,516.0]]
	pickups.clear()
	for i in cfg.items.size():
		pickups.append({"id":cfg.items[i],"room":"","x":spots[i][0],"y":spots[i][1],"collected":false})
	var tspots := [[72.0,380.0],[378.0,308.0],[485.0,518.0],[655.0,418.0],[1129.0,452.0]]
	var voices := ["abdo_prank_tea","abdo_prank_tv","abdo_prank_soap","abdo_prank_horn","abdo_prank_glue"]
	prank_targets = [
		{"id":"alarm","upper":true,"x":175.0,"y":350.0,"label":"ظبّط المنبّه","duration":1.5,"needs":"","voice":"abdo_alarm","armed":false,"done":false},
		{"id":"pigeons","upper":true,"x":1020.0,"y":336.0,"label":"افتح العشّ","duration":2.1,"needs":"","voice":"abdo_pigeons","armed":false,"done":false}]
	for i in cfg.targets.size():
		prank_targets.append({"id":cfg.targets[i][0],"room":"","x":tspots[i][0],"y":tspots[i][1],"needs":cfg.targets[i][1],"voice":voices[i],"armed":false,"done":false})
	var remap := {}
	for i in cfg.targets.size():
		remap[["kettle","breaker","floor_soap","sofa","chair"][i]] = cfg.targets[i][0]
	for stop in neighbor_routine:
		if remap.has(stop.target): stop.target = remap[stop.target]
	_npc_kind = cfg.npc
	_spawn_npc(cfg.npc)

func _spawn_npc(kind: String) -> void:
	_npc = AnimatedSprite2D.new()
	var sheet: Texture2D = load("res://assets/art/%s_sheet.png" % kind)
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 8.0)
	frames.set_animation_loop("walk", true)
	var cell_w := sheet.get_width() / 6
	for i in 6:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * cell_w, 0, cell_w, sheet.get_height())
		frames.add_frame("walk", atlas)
	_npc.sprite_frames = frames
	_npc.scale = Vector2.ONE * 168.0 / sheet.get_height()
	_npc.position = Vector2(_npc_x, FLOOR_Y - 84)
	_npc.z_index = 6
	_npc.play("walk")
	# Added to world layer in _build_actors via deferred call.
	call_deferred("_attach_npc")

func _attach_npc() -> void:
	if _npc and _world_layer and not _npc.get_parent():
		_world_layer.add_child(_npc)

func _update_npc(delta: float) -> void:
	if not _npc or not _npc.get_parent(): return
	_npc_cooldown = maxf(0.0, _npc_cooldown - delta)
	if _npc_pause > 0.0:
		_npc_pause -= delta
		_npc.pause()
		return
	_npc.play("walk")
	if randf() < delta * 0.08: _npc_pause = randf_range(0.8,1.8)
	for dx in [355.0,625.0,938.0]:
		if absf(_npc_x-dx) < 4.0: _npc_pause = maxf(_npc_pause,0.45)
	_npc_x += _npc_dir * 78.0 * delta
	if _npc_x > 1050.0: _npc_dir = -1.0
	if _npc_x < 220.0: _npc_dir = 1.0
	_npc.position = Vector2(_npc_x, FLOOR_Y - 84)
	_npc.flip_h = _npc_dir < 0
	if not upstairs and not player_hidden and absf(player_x - _npc_x) < 64.0 and _npc_cooldown <= 0.0:
		_npc_cooldown = 7.0
		_pop(_npc_x, _npc_name + ": عبده! تعالى شوف!", UI.RED)
		_npc_pause = 1.2
		_npc.flip_h = player_x < _npc_x
		AudioManager.play_voice(_npc_kind + "_alert")
		_pop(neighbor_x, "!", UI.RED)
		if not abdo_upstairs and abdo_stairs < 0:
			neighbor_wait_timer = 0.0

func _setup_episode2() -> void:
	# يوم الغسيل: laundry pranks with real objects and real consequences.
	pickups = [
		{"id": "detergent", "room": "kitchen", "x": 118.0, "y": 452.0, "collected": false},
		{"id": "soap", "room": "kitchen", "x": 262.0, "y": 458.0, "collected": false},
		{"id": "clothespin", "room": "hallway", "x": 397.0, "y": 432.0, "collected": false},
		{"id": "dye", "room": "living", "x": 784.0, "y": 466.0, "collected": false},
		{"id": "bleach", "room": "balcony", "x": 1216.0, "y": 516.0, "collected": false}
	]
	prank_targets = [
		{"id":"alarm","upper":true,"x":175.0,"y":350.0,"label":"ظبّط المنبّه","duration":1.5,"needs":"","voice":"abdo_alarm","armed":false,"done":false},
		{"id":"pigeons","upper":true,"x":1020.0,"y":336.0,"label":"افتح العشّ","duration":2.1,"needs":"","voice":"abdo_pigeons","armed":false,"done":false},
		{"id": "washer", "room": "kitchen", "x": 72.0, "y": 380.0, "needs": "detergent", "voice": "abdo_washer", "armed": false, "done": false},
		{"id": "floor_soap", "room": "hallway", "x": 485.0, "y": 518.0, "needs": "soap", "voice": "abdo_prank_soap", "armed": false, "done": false},
		{"id": "iron", "room": "hallway", "x": 378.0, "y": 308.0, "needs": "bleach", "voice": "abdo_prank_tv", "armed": false, "done": false},
		{"id": "whites", "room": "living", "x": 655.0, "y": 418.0, "needs": "dye", "voice": "abdo_prank_horn", "armed": false, "done": false},
		{"id": "clothesline", "room": "balcony", "x": 1129.0, "y": 452.0, "needs": "clothespin", "voice": "abdo_prank_glue", "armed": false, "done": false}
	]
	var remap := {"sofa": "whites", "kettle": "washer", "breaker": "iron", "chair": "clothesline"}
	for stop in neighbor_routine:
		if remap.has(stop.target): stop.target = remap[stop.target]

func _episode_theme() -> void:
	# Roof (ep4) = bright daylight; basement/garage (ep5) = dark concrete mood.
	if GameState.current_level == 5:
		var sign := Label.new()
		sign.text = "البدروم • الجراش"
		sign.position = Vector2(480,150)
		sign.add_theme_font_size_override("font_size",26)
		sign.add_theme_color_override("font_color",UI.GOLD)
		_world_layer.add_child(sign)
	if GameState.current_level == 4:
		var floor_line := ColorRect.new()
		floor_line.color = Color(0.25,0.16,0.1,0.85)
		floor_line.position = Vector2(0,-6)
		floor_line.size = Vector2(1280,6)
		_world_layer.add_child(floor_line)
		var sign := Label.new()
		sign.text = "السطح • تنفيضة العيد"
		sign.position = Vector2(560,-250)
		sign.add_theme_font_size_override("font_size",26)
		sign.add_theme_color_override("font_color",UI.GOLD)
		_world_layer.add_child(sign)

func _build_world() -> void:
	_world_layer = Node2D.new()
	add_child(_world_layer)
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/art/basement_bg.png") if GameState.current_level == 5 else preload("res://assets/art/apartment_bg.png")
	bg.centered = false
	bg.scale = Vector2(1280,706)/bg.texture.get_size()
	_slice_floor(bg,172)
	_world_layer.add_child(bg)
	_power_overlay = ColorRect.new()
	_power_overlay.color = Color(0.03,0.03,0.08,0.78)
	_power_overlay.position = Vector2(570,160)
	_power_overlay.size = Vector2(465,430)
	_power_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_overlay.visible = false
	_world_layer.add_child(_power_overlay)
	_flash = ColorRect.new()
	_flash.color = Color(1,0.16,0.1,0)
	_flash.position.y = 160
	_flash.size = Vector2(VIEW_W,STOREY)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.z_index = 30
	_world_layer.add_child(_flash)
	_build_lighting()
	_build_actors()

func _radial_texture(inner: Color, outer: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0,inner)
	gradient.set_color(1,outer)
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	tex.width = 256
	tex.height = 256
	return tex

func _build_lighting() -> void:
	# Warm evening apartment: dim the cutaway, then pool lamplight per room,
	# TV glow flickering in the living room, cool moonlight on the balcony.
	var canvas_mod := CanvasModulate.new()
	canvas_mod.color = {4:Color(1.0,0.97,0.86),5:Color(0.55,0.58,0.7),3:Color(0.92,0.84,0.74)}.get(GameState.current_level,Color(0.86,0.8,0.78))
	add_child(canvas_mod)
	var lamp_tex := _radial_texture(Color(1,1,1,1),Color(1,1,1,0))
	var lamps := [
		[135.0,190.0,Color(1.0,0.82,0.55),1.15,0.5],
		[420.0,200.0,Color(1.0,0.88,0.66),1.3,0.42],
		[802.0,185.0,Color(1.0,0.8,0.52),1.9,0.5],
		[1157.0,170.0,Color(0.62,0.76,1.0),1.05,0.45]
	]
	for lamp in lamps:
		var light := PointLight2D.new()
		light.texture = lamp_tex
		light.position = Vector2(lamp[0],lamp[1])
		light.color = lamp[2]
		light.texture_scale = lamp[3]
		light.energy = lamp[4]
		light.blend_mode = Light2D.BLEND_MODE_ADD
		_world_layer.add_child(light)
	_tv_light = PointLight2D.new()
	_tv_light.texture = lamp_tex
	_tv_light.position = Vector2(905,330)
	_tv_light.color = Color(0.55,0.78,1.0)
	_tv_light.texture_scale = 1.25
	_tv_light.energy = 0.4
	_tv_light.blend_mode = Light2D.BLEND_MODE_ADD
	_world_layer.add_child(_tv_light)
	var vignette := TextureRect.new()
	vignette.texture = _radial_texture(Color(0,0,0,0),Color(0.02,0.01,0.05,0.21))
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.position.y = 160-STOREY
	vignette.size = Vector2(VIEW_W,2*STOREY)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.z_index = 28
	_world_layer.add_child(vignette)

func _build_actors() -> void:
	shadow_n = _shadow(49)
	shadow_p = _shadow(40)
	# Editor-authored character scenes (physics bodies + AnimationPlayer).
	_neighbor_sprite = get_node("Abdo")
	_player_sprite = get_node("Bassem")
	for body in [_neighbor_sprite,_player_sprite]:
		body.reparent(_world_layer)
		body.use_level_clock()
	neighbor_x = _neighbor_sprite.position.x
	player_x = _player_sprite.position.x
	_camera = ApartmentCamera.new()
	add_child(_camera)
	_camera.make_current()
	# Hide authored scene props that are not part of this episode.
	var active := {}
	for p in pickups: active["pickup_"+p.id] = true
	for t in prank_targets: active["target_"+t.id] = true
	var props_node := get_node_or_null("Props")
	if props_node:
		for child in props_node.get_children():
			if not active.has(child.name): child.visible = false
	for p in pickups: _badge("pickup",p,UI.GOLD)
	for t in prank_targets:
		if not t.get("upper",false): _badge("target",t,Color("#aedcff"))
	for h in hiding_spots:
		if not h.get("upper",false): _badge("hide",h,UI.MINT)
	warning = _bar(_world_layer,Rect2(0,327,100,12),UI.RED)
	warning.visible = false
	var b1 := _create_speech_bubble(UI.PAPER,UI.INK)
	_bubble_bassem = b1.panel
	_bubble_bassem_label = b1.label
	_world_layer.add_child(_bubble_bassem)
	var b2 := _create_speech_bubble(Color("#ffdfce"),Color("#862920"))
	_bubble_abdo = b2.panel
	_bubble_abdo_label = b2.label
	_world_layer.add_child(_bubble_abdo)

func _shadow(width: float) -> Polygon2D:
	var p := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(i*TAU/32)*Vector2(width,8))
	p.polygon = points
	p.color = Color(0.09,0.03,0.02,0.46)
	_world_layer.add_child(p)
	return p

func _badge(kind: String, data: Dictionary, fill: Color) -> void:
	# The item itself sits in the room as a realistic prop with a soft glow;
	# an invisible button over it handles clicks and hover.
	var key: String = kind+"_"+data.id
	var glow := Sprite2D.new()
	glow.texture = _radial_texture(Color(1,1,1,0.85),Color(1,1,1,0))
	glow.position = Vector2(data.x,data.y)
	glow.scale = Vector2.ONE*0.34
	glow.modulate = Color(fill,0.14 if kind == "pickup" else 0.0)
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = glow_mat
	glow.z_index = 4
	_world_layer.add_child(glow)
	_prop_glows[key] = glow
	var prop: Sprite2D
	var scene_prop := get_node_or_null("Props/"+key)
	if scene_prop:
		scene_prop.reparent(_world_layer)
		scene_prop.position = Vector2(data.x,data.y)
		var anim: AnimationPlayer = scene_prop.get_node_or_null("AnimationPlayer")
		if anim: anim.stop() # items rest on surfaces, they do not bob
		prop = scene_prop.get_node("Sprite2D")
		prop.position = Vector2.ZERO
	else:
		prop = Sprite2D.new()
		prop.texture = Icons.get_icon("hide" if kind == "hide" else data.id)
		var prop_size := 30.0 if kind == "hide" else (58.0 if kind == "pickup" else 66.0)
		prop.scale = Vector2.ONE*prop_size/prop.texture.get_width()
		prop.position = Vector2(data.x,data.y)
		prop.z_index = 5
		_world_layer.add_child(prop)
	if not scene_prop:
		prop.position = Vector2(data.x,data.y)
	if kind == "target":
		prop.visible = false # the real furniture is painted in the room
	if kind == "pickup":
		var contact := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 24:
			pts.append(Vector2.from_angle(i*TAU/24)*Vector2(26,6))
		contact.polygon = pts
		contact.color = Color(0.05,0.03,0.02,0.4)
		contact.position = Vector2(data.x,data.y+26)
		contact.z_index = 4
		_world_layer.add_child(contact)
		_prop_shadows[key] = contact
	var prop_mat := CanvasItemMaterial.new()
	prop_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	prop.material = prop_mat
	prop.set_meta("base_scale",prop.scale)
	prop.set_meta("base_y",data.y)
	_world_props[key] = prop
	var b := UI.button(_world_layer,Rect2(data.x-52,data.y-52,104,104),"",_queue_interaction.bind(kind,data))
	UI.paint(b,Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,0),34)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
		sb.shadow_size = 0
		sb.shadow_offset = Vector2.ZERO
		b.add_theme_stylebox_override(state,sb)
	b.z_index = 6
	b.mouse_entered.connect(func():
		prop.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(prop,"scale",prop.get_meta("base_scale")*1.22,0.16)
		glow.modulate.a = 0.75
		if kind == "pickup":
			var info := GameState.get_item_info(data.id)
			_hint_label.text = info.name+"   •   "+info.hint
		elif kind == "target":
			_hint_label.text = GameState.get_target_name(data.id)+"   •   "+("المقلب جاهز!" if data.armed else "محتاج "+GameState.get_item_info(data.needs).name)
		else: _hint_label.text = "استخبّى هنا لحد ما عبده يعدّي"
	)
	b.mouse_exited.connect(func():
		prop.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(prop,"scale",prop.get_meta("base_scale"),0.14)
		glow.modulate.a = 0.14 if kind == "pickup" else 0.35
	)
	_world_badges[key] = b

func _hide_prop(kind: String, id: String) -> void:
	var key := kind+"_"+id
	if _world_props.has(key): _world_props[key].visible = false
	if _prop_glows.has(key): _prop_glows[key].visible = false
	if _prop_shadows.has(key): _prop_shadows[key].visible = false

func _create_speech_bubble(bg_col: Color, border_col: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.z_index = 20
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(3)
	st.set_corner_radius_all(12)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", st)

	var lbl := Label.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font",UI.face())
	lbl.text_direction = Control.TEXT_DIRECTION_RTL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(204, 0)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color("#22150c"))
	panel.add_child(lbl)
	return {"panel": panel, "label": lbl}


func _bar(parent: Node, rect: Rect2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	parent.add_child(bar)
	bar.position = rect.position
	bar.show_percentage = false
	bar.size = rect.size
	bar.add_theme_stylebox_override("background",UI.style(UI.INK,Color("#486573"),8,1,0))
	bar.add_theme_stylebox_override("fill",UI.style(color,color,8,0,0))
	return bar

func _icon(parent: Node, id: String, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	parent.add_child(icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = Icons.get_icon(id)
	icon.position = rect.position
	icon.size = rect.size
	return icon

func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	var dock := UI.panel(_ui_layer,Rect2(-4,628,1288,98),UI.INK,UI.BRASS,10)
	var strip := UI.panel(dock,Rect2(5,1,1278,31),UI.SEA,UI.SEA,6)
	setup_bar = _bar(strip,Rect2(435,25,512,6),UI.GOLD)
	setup_bar.hide()
	route = UI.label(strip,Rect2(4,0,284,30),"",15,UI.GOLD)
	var hints := {1:"٥ مقالب تحت و٢ فوق! ابدأ بالملح فوق البوتاجاز وبعدها دوس على البرّاد.",2:"يوم الغسيل! عبده أسرع وبسبوسة صاحية على طول — جهّز المقالب واستخبّى.",3:"عزومة المحشي! الحاجة سعاد بتلف في الشقة — لو شافتك هتنادي عبده!",4:"تنفيضة العيد! ندى بالموبايل على السطح — متخليهاش تصورك!",5:"اتحاد الملاك! عم حسن البواب في البدروم — أصعب حلقة!"}
	_hint_label = UI.label(strip,Rect2(292,0,798,30),hints.get(GameState.current_level,hints[1]),17,UI.PAPER)
	var ep_names := {1:"الدور الأول",2:"الحلقة ٢ • يوم الغسيل",3:"الحلقة ٣ • عزومة المحشي",4:"الحلقة ٤ • تنفيضة العيد",5:"الحلقة ٥ • اتحاد الملاك"}
	floor_label = UI.label(strip,Rect2(1100,0,170,30),ep_names.get(GameState.current_level,"الدور الأول"),16,UI.MINT)
	UI.button(dock,Rect2(15,39,82,43),"توقيف",_pause,false,15)
	_timer_label = UI.label(dock,Rect2(102,34,103,52),"",25,UI.GOLD)
	_timer_label.text_direction = Control.TEXT_DIRECTION_LTR
	for i in MAX_HEARTS:
		hearts_ui.append(_icon(dock,"heart",Rect2(275-i*33,43,33,33)))
	var thought := UI.panel(dock,Rect2(320,39,43,43),UI.PAPER,UI.BRASS,14)
	_hud_thought_icon = _icon(thought,"sofa",Rect2(4,4,35,35))
	_hud_thought_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.label(dock,Rect2(430,35,83,28),"غيظ عبده",15,UI.PAPER)
	_rage_label = UI.label(dock,Rect2(365,35,67,28),"",16,UI.GOLD)
	_rage_bar = _bar(dock,Rect2(375,66,134,11),UI.RED)
	_pranks_label = UI.label(dock,Rect2(515,36,153,48),"",17,UI.PAPER)
	for i in 5:
		var slot := UI.button(dock,Rect2(997-i*81,38,74,45),"",_select_inventory_slot.bind(i),false,15)
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_theme_constant_override("icon_max_width",38)
		slot.expand_icon = true
		_inv_buttons.append(slot)
	hide_button = UI.button(dock,Rect2(1088,39,177,43),"استخبّى",_try_quick_hide,true,17)
	speed_button = UI.button(dock,Rect2(1080,39,105,43),"سرّع ×٤",_speed,false,13)
	speed_button.visible = false
	speed_button.visibility_changed.connect(func():
		hide_button.position.x = 1193 if player_hidden else 1088
		hide_button.size.x = 74 if player_hidden else 177
		hide_button.pivot_offset = hide_button.size/2
		hide_button.text = "اخرج" if player_hidden else "استخبّى"
	)
	_refresh_inventory_ui()

func _speed() -> void:
	if player_hidden and not pause_box and not game_over:
		accelerated = not accelerated
		speed_button.text = "السرعة العادية" if accelerated else "سرّع الوقت ×٤"

func _pause() -> void:
	if game_over or win_delay_timer > 0: return
	if pause_box:
		pause_box.get_parent().queue_free()
		pause_box = null
		return
	pause_box = UI.overlay(_ui_layer,408)
	UI.label(pause_box,Rect2(0,18,580,60),"استراحة بين الشوطين",29,UI.GOLD)
	UI.button(pause_box,Rect2(133,94,314,54),"كمّل اللعب",_pause,true)
	UI.sound_button(pause_box,Rect2(133,161,314,54))
	UI.button(pause_box,Rect2(133,228,314,54),"ابدأ من الأول",_retry)
	UI.button(pause_box,Rect2(133,295,314,54),"القائمة الرئيسية",_menu)

func _retry() -> void:
	get_tree().reload_current_scene()

func _menu() -> void:
	Transition.to_scene("res://scenes/MainMenu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and clock_running and not pause_box:
		_pause()

func _unhandled_input(event: InputEvent) -> void:
	if game_over or win_delay_timer > 0: return
	if event.is_action_pressed("ui_cancel"):
		_pause()
		return
	if pause_box or door_time >= 0 or _catch_timer >= 0: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if upstairs: world_pos.y += STOREY
		if world_pos.y > 160 and world_pos.y < 590 and world_pos.x >= 0 and world_pos.x <= VIEW_W:
			clock_running = true
			_toggle_hide("")
			_pending_action.clear()
			player_target_x = clampf(world_pos.x,55,1225)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _select_inventory_slot(event.keycode-KEY_1)
			KEY_F: _speed()
			KEY_SPACE: _try_quick_hide()
			KEY_E: _interact_nearby()

func _interact_nearby() -> void:
	if absf(player_x-DOOR_X[int(upstairs)]) < 75:
		_go_to_door(int(upstairs))
		return
	if upstairs:
		for task in prank_targets:
			if task.get("upper",false) and not task.done and not task.armed and absf(player_x-task.x)<110:
				_queue_interaction("target",task)
				return
		if bonus_button.visible and absf(player_x-354) < 105:
			_queue_interaction("bonus",{"x":354.0})
		else:
			_hint_label.text = "قرّب من الباب واضغط E عشان تنزل."
		return
	var distance := 118.0
	var chosen := {}
	for p in pickups:
		if not p.collected and absf(p.x-player_x) < distance:
			distance = absf(p.x-player_x)
			chosen = p
	for t in prank_targets:
		if inventory.has(t.needs) and absf(t.x-player_x) < distance:
			distance = absf(t.x-player_x)
			chosen = t
	if chosen.is_empty():
		_hint_label.text = "قرّب من الأداة أو مكان المقلب واضغط E"
	else:
		_queue_interaction("target" if chosen.has("needs") else "pickup",chosen)

func _update_route() -> void:
	var idx := (neighbor_routine_idx + (1 if neighbor_wait_timer > 0 else 0)) % neighbor_routine.size()
	route.text = "عبده رايح " + GameState.get_room_name(neighbor_routine[idx].room)
	if neighbor_wait_timer > 0:
		route.text += " بعد %d ث" % ceili(neighbor_wait_timer)
	if not clock_running: route.text = "عبده بيتفرّج ع الماتش"
	if neighbor_stun_timer > 0:
		route.text = "مقلب ناجح!   × %d" % streak
	if abdo_upstairs != upstairs and abdo_stairs < 0 and neighbor_stun_timer <= 0:
		route.text = ("فوق • " if abdo_upstairs else "تحت • ") + route.text
	if abdo_stairs >= 0: route.text = "عبده طالع فوق!" if neighbor_routine[neighbor_routine_idx].room == "up" else "عبده نازل تحت!"
	if spotted_grace > 0: route.text = "عبده شافك! اهرب!"
	route.add_theme_color_override("font_color",UI.RED if spotted_grace > 0 else UI.PAPER)
	_timer_label.text = "%02d:%02d" % [floori(ceili(time_left)/60.0),ceili(time_left)%60]
	_timer_label.add_theme_color_override("font_color",UI.RED if time_left <= 15 else UI.GOLD)
	_timer_label.pivot_offset = _timer_label.size/2
	_timer_label.scale = Vector2.ONE*(1.0+0.13*absf(sin(elapsed*7.0)) if time_left <= 15 and clock_running else 1.0)
	warning.visible = spotted_grace > 0
	warning.position.x = neighbor_x-50
	warning.value = spotted_grace/GRACE*100
	shadow_p.position = Vector2(player_x,FLOOR_Y)
	if abdo_stairs < 0: shadow_n.position = Vector2(neighbor_x,FLOOR_Y)
	shadow_p.visible = not player_hidden
	var p_h := clampf((FLOOR_Y-_player_sprite.position.y)/160.0,0.0,1.0)
	shadow_p.scale = Vector2.ONE*(1.0-p_h*0.45)
	shadow_p.modulate.a = 1.0-p_h*0.55
	var n_h := clampf((FLOOR_Y-_neighbor_sprite.position.y)/160.0,0.0,1.0)
	shadow_n.scale = Vector2.ONE*(1.0-n_h*0.45)
	shadow_n.modulate.a = 1.0-n_h*0.55
	_update_thought()
	if _tv_light:
		_tv_light.energy = 0.0 if power_cut_timer > 0 else 0.34+0.14*absf(sin(elapsed*9.0)+0.4*sin(elapsed*23.0))

func _update_thought() -> void:
	var idx := (neighbor_routine_idx + (1 if neighbor_wait_timer > 0 else 0)) % neighbor_routine.size()
	var tid: String = neighbor_routine[idx].target
	var icon_map := {"washer":"detergent","whites":"dye","clothesline":"clothespin","iron":"bleach","pot":"chili","tea":"sugar","doorstep":"oil","roof_chair":"paint","garage":"keys","basement":"flashlight"}
	_hud_thought_icon.texture = Icons.get_icon(icon_map.get(tid,tid))

func _exit_tree() -> void:
	AudioManager.stop_voices()

func _process(delta: float) -> void:
	if pause_box: return
	if game_over:
		_update_dialogue(delta)
		return
	if door_time >= 0:
		_travel(delta)
	else:
		if accelerated:
			for i in 3:
				if not accelerated or game_over: break
				_step(delta)
		if not game_over: _step(delta)
	_sync_hearing()
	_update_dialogue(delta)
	_update_camera(delta)

func _step(delta: float) -> void:
	_step_gameplay(delta)
	for passage in passages:
		passage.update_door(delta,player_x if upstairs == passage.upper else INF,neighbor_x if abdo_upstairs == passage.upper and abdo_stairs < 0 else INF,accelerated)
		if _catch_timer >= 0: continue
		if passage.upper == upstairs and player_walk_anim > 0 and not player_hidden and door_time < 0:
			_reach_passage(_player_sprite,passage,player_facing)
		if passage.upper == abdo_upstairs and neighbor_walk_anim > 0 and abdo_stairs < 0 and neighbor_stun_timer <= 0:
			_reach_passage(_neighbor_sprite,passage,neighbor_facing)

func _reach_passage(actor, passage: RoomDoor, facing: float) -> void:
	var offset: float = passage.position.x-actor.position.x
	var distance := absf(offset)
	if distance < 25 or distance > 85: return
	var pull := offset*facing < 0
	var strength := smoothstep(25,52,distance)*(1.0-smoothstep(60,85,distance))
	actor.reach_door(signf(offset),strength,pull,passage.knob_position(),roundi((distance-25)/20))

func _update_cat(delta: float) -> void:
	if not _cat: return
	_cat_cooldown = maxf(0.0, _cat_cooldown - delta)
	_cat_x += _cat_dir * 42.0 * delta
	if _cat_x > 800.0: _cat_dir = -1.0
	if _cat_x < 480.0: _cat_dir = 1.0
	_cat.position = Vector2(_cat_x, FLOOR_Y - 39)
	_cat.flip_h = _cat_dir < 0
	# Basbousa alerts Abdo if Bassem rushes past her upstairs.
	if upstairs and not player_hidden and player_walk_anim > 0 and absf(player_x - _cat_x) < 70.0 and _cat_cooldown <= 0.0:
		_cat_cooldown = 6.0
		AudioManager.play_sfx("meow")
		_pop(_cat_x, "مياو!", UI.RED, true)
		if (rage >= 40 or GameState.current_level >= 2) and not abdo_upstairs and abdo_stairs < 0:
			neighbor_routine_idx = 5
			neighbor_wait_timer = 0.0

func _step_gameplay(delta: float) -> void:
	elapsed += delta
	if GameState.current_level == 1 and elapsed < 24.0 and pranks_triggered == 0:
		var steps := ["١) دوس على الملح فوق الكاونتر عشان تاخده","٢) دوس على براد الشاي عشان تركب المقلب","٣) استخبى عند علامة العين واستنى عبده","٤) راقب فقاعة تفكير عبده عشان تعرف رايح فين"]
		_hint_label.text = steps[mini(int(elapsed/6.0),3)]
	_update_cat(delta)
	_update_npc(delta)
	_player_sprite.step_animation(delta)
	_neighbor_sprite.step_animation(delta)
	if not clock_running:
		clock_running = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)
		_update_badge_highlights()
		_update_bubbles(delta)
		return
	if _catch_timer >= 0.0:
		_update_catch(delta)
		_update_bubbles(delta)
		return
	combo_time = maxf(0,combo_time-delta)
	if combo_time == 0: streak = 0
	# Countdown timer
	if win_delay_timer > 0.0:
		_update_neighbor(delta)
		win_delay_timer -= delta
		_update_bubbles(delta)
		if win_delay_timer <= 0.0:
			_finish_level(true)
		return

	if ceili(time_left) != ceili(time_left-delta) and time_left <= 11: AudioManager.play_sfx("tick")
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_level(rage >= PASS_RAGE)
		return

	# Timers
	if invuln_timer > 0.0:
		invuln_timer -= delta
	if power_cut_timer > 0.0:
		power_cut_timer -= delta
		_power_overlay.visible = power_cut_timer > 0.0

	_update_player(delta)
	_work_on_prank(delta)
	if door_time >= 0: return
	_update_neighbor(delta)
	_grumble_timer -= delta
	if _grumble_timer <= 0.0:
		_grumble_timer = randf_range(16.0,24.0)
		if neighbor_stun_timer <= 0 and rage >= 40:
			_say_abdo("abdo_grumble",2.8)
	_update_detection(delta)
	_update_route()
	_update_bubbles(delta)
	_update_badge_highlights()

func _update_camera(delta: float) -> void:
	var blend := float(upstairs)
	var focus := player_x
	var lead := player_facing*87.0 if player_walk_anim > 0 and _catch_timer < 0 else 0.0
	if door_time >= 0:
		var t := smoothstep(0.30,0.70,door_time/STAIR_TIME)
		blend = 1.0-t if descending else t
		focus = lerpf(DOOR_X[0],DOOR_X[1],blend)
		lead = 0.0
	_camera.track(delta,focus,blend,lead)

func _update_catch(delta: float) -> void:
	_catch_timer += delta
	var t := _catch_timer
	var grab_x := player_x-72.0*signf(player_x-neighbor_x if player_x != neighbor_x else 1.0)
	if t < 0.35:
		# Abdo lunges in.
		neighbor_x = lerpf(_catch_from,grab_x,clampf(t/0.35,0,1))
		neighbor_facing = 1 if player_x > neighbor_x else -1
		_neighbor_sprite.face(neighbor_facing)
		_neighbor_sprite.position = Vector2(neighbor_x,FLOOR_Y-absf(sin(t*22.0))*8.0)
		_neighbor_sprite.set_frame("react",4)
		_player_sprite.play_anim("idle")
	elif t < 1.05:
		# Grabbed: Abdo shakes Bassem, who dangles and kicks.
		neighbor_x = grab_x
		_neighbor_sprite.position = Vector2(neighbor_x,FLOOR_Y)
		_neighbor_sprite.set_frame("react",4)
		_player_sprite.position = Vector2(player_x+sin(elapsed*30.0)*5.0,FLOOR_Y-34.0+sin(elapsed*24.0)*4.0)
		_player_sprite.set_frame("react",2)
		if int(t*14.0) != int((t-delta)*14.0):
			_float_icon("star",Vector2(player_x+randf_range(-30,30),_player_y(FLOOR_Y-170)),0.3,44.0)
	elif t < 1.55:
		# Tossed across the apartment in an arc, spinning.
		var k := (t-1.05)/0.5
		player_x = lerpf(_toss_from,_toss_to,k)
		_player_sprite.position = Vector2(player_x,FLOOR_Y-sin(k*PI)*150.0)
		_player_sprite.rotation = k*TAU*signf(_toss_to-_toss_from)
		_player_sprite.set_frame("react",2)
		_neighbor_sprite.play_anim("angry")
	else:
		_catch_timer = -1.0
		player_x = _toss_to
		player_target_x = player_x
		_player_sprite.rotation = 0.0
		_player_sprite.position = Vector2(player_x,FLOOR_Y)
		_puff(Vector2(player_x,_player_y(FLOOR_Y-6)),1.1)
		AudioManager.play_sfx("stomp")
		invuln_timer = 2.5
		if hearts <= 0:
			_finish_level(false)

func _update_player(delta: float) -> void:
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0

	if absf(dir) > 0.0:
		if player_hidden:
			_toggle_hide("")
		_pending_action.clear()
		_player_sprite.move_and_collide(Vector2(dir*PLAYER_SPEED*delta,0))
		player_x = clampf(_player_sprite.position.x,55.0,VIEW_W-55.0)
		player_target_x = player_x
		player_facing = 1 if dir > 0 else -1
		player_walk_anim += delta * 12.0
	elif absf(player_target_x - player_x) > 8.0:
		var step_dir := signf(player_target_x - player_x)
		_player_sprite.move_and_collide(Vector2(step_dir*minf(PLAYER_SPEED*delta,absf(player_target_x-player_x)),0))
		player_x = _player_sprite.position.x
		player_facing = 1 if step_dir > 0 else -1
		player_walk_anim += delta * 12.0
	else:
		player_walk_anim = 0.0
		if not _pending_action.is_empty():
			_execute_pending_action()

	var walking := player_walk_anim > 0.0
	var tiptoe := upstairs == abdo_upstairs and abdo_stairs < 0 and walking and not player_hidden and _get_room_id(player_x) == _get_room_id(neighbor_x) and absf(player_x-neighbor_x) < 300.0
	var near: bool = upstairs == abdo_upstairs and not player_hidden and abdo_stairs < 0 and absf(player_x-neighbor_x) < (230.0 if _warn_active else 190.0)
	if near and not _warn_active:
		_saved_hint = _hint_label.text
		AudioManager.play_sfx("tick")
	if near:
		_hint_label.text = "⚠️ عبده قريب! استخبى بسرعة!"
		_hint_label.add_theme_color_override("font_color",UI.RED)
	elif _warn_active:
		_hint_label.text = _saved_hint
		_hint_label.add_theme_color_override("font_color",UI.PAPER)
	_warn_active = near
	if tiptoe:
		_whistle_timer -= delta
		if _whistle_timer <= 0.0:
			_whistle_timer = 3.4
			AudioManager.play_sfx("whistle")
	var squash := sin(player_walk_anim*(3.2 if tiptoe else 2.0))*(0.06 if tiptoe else 0.045) if walking else sin(elapsed*2.6)*0.012
	var crouch := 0.82 if player_hidden else (0.93 if tiptoe else 1.0)
	_player_sprite.position = Vector2(player_x, FLOOR_Y - _jump_offset)
	_player_sprite.rotation = 0.05*player_facing if walking else 0.0
	_player_sprite.scale.y = crouch*(1.0+squash)
	if player_hidden:
		_player_sprite.set_frame("react",0)
	elif walking:
		_player_sprite.play_anim("tiptoe" if tiptoe else "walk")
	else:
		_player_sprite.play_anim("idle")
	if walking:
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.16
			_puff(Vector2(player_x-player_facing*16,FLOOR_Y-4-(STOREY if upstairs else 0.0)),0.55)
	_player_sprite.face(player_facing)
	if player_hidden:
		_player_sprite.modulate = Color(1, 1, 1, 0.22)
	elif invuln_timer > 0.0:
		_player_sprite.modulate = Color(1, 1, 1, 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.02))
	else:
		_player_sprite.modulate = Color.WHITE

func _update_neighbor(delta: float) -> void:
	if abdo_stairs >= 0:
		_abdo_on_stairs(delta)
		return
	if neighbor_stun_timer > 0.0:
		neighbor_stun_timer -= delta
		_anger_timer -= delta
		if _anger_timer <= 0.0:
			_anger_timer = 0.22
			_float_icon("anger",Vector2(neighbor_x+randf_range(-26,26),_abdo_y(FLOOR_Y-196)),0.34,74.0)
		var impact := clampf(neighbor_stun_timer-1.6,0,1)
		_neighbor_sprite.rotation = sin(impact*PI)*(-0.55 if reaction == "floor_soap" else 0.12)
		_neighbor_sprite.set_frame("react",{"floor_soap":0,"sofa":1,"chair":2,"kettle":3,"breaker":5,"alarm":1,"pigeons":3}.get(reaction,5))
		_neighbor_sprite.scale.y = 1.0-(0.2 if reaction == "chair" else 0.07)*sin(impact*PI)
		_neighbor_sprite.modulate = Color(1.0, 0.45, 0.45) if int(neighbor_stun_timer * 10) % 2 == 0 else Color.WHITE
		_neighbor_sprite.position = Vector2(neighbor_x + sin(neighbor_stun_timer * 35.0) * 6.0, FLOOR_Y - (65 if reaction in ["sofa","alarm"] else 12)*sin(impact*PI))
		return
	var heat := clampf(rage/100.0,0.0,1.0)
	_neighbor_sprite.modulate = Color(1.0,1.0-heat*0.38,1.0-heat*0.42)
	if rage >= 60:
		_anger_timer -= delta
		if _anger_timer <= 0.0:
			_anger_timer = 0.55
			_float_icon("steam",Vector2(neighbor_x+randf_range(-20,20),_abdo_y(FLOOR_Y-198)),0.3,58.0)
	var n_squash := sin(neighbor_walk_anim*2.0)*0.035 if neighbor_walk_anim > 0.0 else sin(elapsed*2.2)*0.01
	_neighbor_sprite.rotation = sin(elapsed*26.0)*0.012*heat if neighbor_walk_anim == 0.0 else 0.0
	_neighbor_sprite.scale.y = 1.0+n_squash
	var step: Dictionary = neighbor_routine[neighbor_routine_idx]
	var target_x: float = step.x

	if absf(target_x - neighbor_x) > 8.0:
		_neighbor_sprite.play_anim("walk")
		var move_dir := signf(target_x - neighbor_x)
		_neighbor_sprite.move_and_collide(Vector2(move_dir*minf(neighbor_speed*delta*(1.32 if GameState.fast else 1.0),absf(target_x-neighbor_x)),0))
		neighbor_x = _neighbor_sprite.position.x
		neighbor_facing = 1 if move_dir > 0 else -1
		neighbor_walk_anim += delta * 7.5
		_neighbor_sprite.position = Vector2(neighbor_x, FLOOR_Y)
		_neighbor_sprite.face(neighbor_facing)
		# Check soap slip in hallway while walking
		_check_armed_trap("floor_soap")
	else:
		neighbor_walk_anim = 0.0
		_neighbor_sprite.play_anim("angry" if rage >= 60 else "idle")
		var stomp := absf(sin(elapsed*7.0))*7.0 if rage >= 60 else 0.0
		_neighbor_sprite.position = Vector2(neighbor_x, FLOOR_Y-stomp)
		if rage >= 60 and sin(elapsed*7.0) > 0.96:
			_puff(Vector2(neighbor_x+randf_range(-24,24),_abdo_y(FLOOR_Y-3)),0.7)
		if rage < 60:
			_neighbor_sprite.face(1.0 if sin(elapsed*0.55) > 0.35 else -1.0)
		if step.target == "stairs":
			abdo_stairs = 0.0
			if accelerated: _speed()
			return
		if neighbor_wait_timer <= 0.0:
			neighbor_wait_timer = step.wait
			if step.target != "" and _check_armed_trap(step.target):
				return
			if step.voice != "":
				_say_abdo(step.voice, 2.8)
		else:
			neighbor_wait_timer -= delta
			if neighbor_wait_timer <= 0.0:
				_advance_patrol()

func _check_armed_trap(target_id: String) -> bool:
	for t in prank_targets:
		if t.get("upper",false) == abdo_upstairs and t.id == target_id and t.armed and not t.done:
			if absf(neighbor_x - t.x) < (28.0 if target_id == "floor_soap" else 110.0):
				t.done = true
				t.armed = false
				pranks_triggered += 1
				var previous_rage := rage
				rage = roundi(RAGE_GOAL*float(pranks_triggered)/prank_targets.size())
				reaction = target_id
				if accelerated: _speed()
				_burst(neighbor_x,target_id)
				Engine.time_scale = 0.32
				get_tree().create_timer(0.34,true,false,true).timeout.connect(func(): Engine.time_scale = 1.0)
				AudioManager.play_sfx("boing" if target_id in ["sofa","chair","floor_soap"] else "drumroll")
				var jump := create_tween()
				jump.tween_property(self,"_jump_offset",46.0,0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				jump.tween_property(self,"_jump_offset",0.0,0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				streak += 1
				combo_time = 12
				bonus += (streak-1)*100
				if target_id == golden_prank_id and not golden_done:
					golden_done = true
					bonus += 500
					_pop(neighbor_x,"⭐ مقلب ذهبي +٥٠٠",UI.GOLD,abdo_upstairs)
				_pop(neighbor_x,"+%d%%   × %d" % [rage-previous_rage,streak],UI.GOLD,abdo_upstairs)
				neighbor_stun_timer = 2.6
				if upstairs == abdo_upstairs and absf(neighbor_x-_camera.position.x)<420:
					_trigger_shake(0.45, 9.0)
				_start_reaction("abdo_"+t.id if ResourceLoader.exists("res://assets/audio/voices/abdo_"+t.id+".mp3") else t.voice)
				_play_trap_sfx(target_id)
				if target_id == "breaker":
					power_cut_timer = 4.5
					_power_overlay.visible = true
				_refresh_hud()
				var badge: Button = _world_badges.get("target_" + t.id)
				if badge != null:
					badge.visible = false
				_hide_prop("target",t.id)
				if rage >= RAGE_GOAL:
					win_delay_timer = 1.6
				return true
	return false

func _play_trap_sfx(target_id: String) -> void:
	match target_id:
		"alarm","pigeons": AudioManager.play_sfx(target_id)
		"floor_soap": AudioManager.play_sfx("sfx_slip")
		"breaker": AudioManager.play_sfx("sfx_power_off")
		"chair": AudioManager.play_sfx("glue")
		"sofa": AudioManager.play_sfx("sfx_horn")
		_: AudioManager.play_sfx("sfx_steam")

func _update_detection(delta: float) -> void:
	if upstairs != abdo_upstairs or abdo_stairs >= 0 or player_hidden or invuln_timer > 0.0 or neighbor_stun_timer > 0.0 or (power_cut_timer > 0 and _get_room_id(player_x) == "living"):
		spotted_grace = 0.0
		return
	var p_room := _get_room_id(player_x)
	var n_room := _get_room_id(neighbor_x)
	var ahead := (player_x-neighbor_x)*neighbor_facing
	if p_room == n_room and ahead > -68 and ahead < 240:
		if spotted_grace <= 0: AudioManager.play_sfx("alert")
		spotted_grace += delta
		if spotted_grace >= GRACE:
			spotted_grace = 0.0
			hearts -= 1
			_cancel_setup()
			_pending_action.clear()
			AudioManager.play_sfx("caught")
			_float_icon("exclaim",Vector2(neighbor_x,_abdo_y(FLOOR_Y-215)),0.62,34.0)
			_flash.color.a = 0.34
			_flash.create_tween().tween_property(_flash,"color:a",0.0,0.55)
			_hint_label.text = "خسرت قلب! استخبّى عند علامة العين أو عدّي من ورا عبده."
			invuln_timer = 2.5
			_say_abdo("abdo_caught", 2.8)
			_trigger_shake(0.35, 11.0)
			# Abdo grabs Bassem and tosses him to a safe distant room.
			_catch_timer = 0.0
			_catch_from = neighbor_x
			_toss_from = player_x
			_toss_to = 1120.0 if n_room in ["kitchen","hallway","bedroom","landing"] else 130.0
			_pending_action.clear()
			_refresh_hud()
	else:
		spotted_grace = maxf(0.0, spotted_grace - delta * 2.0)

func _queue_interaction(kind: String, data: Dictionary) -> void:
	if game_over:
		return
	if pause_box or win_delay_timer > 0 or door_time >= 0 or _catch_timer >= 0: return
	if kind != "stairs" and upstairs != (kind == "bonus" or data.get("upper",false)):
		_hint_label.text = "اطلع من باب السلّم الأول." if not upstairs else "انزل من باب السلّم الأول."
		return
	if kind == "stairs" and abdo_stairs >= 0:
		_hint_label.text = "عبده على السلّم! استنّى لحد ما يعدّي."
		return
	_cancel_setup()
	clock_running = true
	if player_hidden:
		var leave_only: bool = kind == "hide" and hidden_spot_id == data.id
		_toggle_hide("")
		if leave_only: return
	_pending_action = {"kind": kind, "data": data}
	player_target_x = clampf(data.x, 55.0, VIEW_W - 55.0)

func _execute_pending_action() -> void:
	var action := _pending_action.duplicate()
	_pending_action.clear()
	var kind: String = action.kind
	var data: Dictionary = action.data

	match kind:
		"stairs":
			if abdo_stairs < 0: _start_travel()
			else: _hint_label.text = "عبده على السلّم! استنّى لحد ما يعدّي."
		"bonus":
			if bonus_button.visible:
				bonus_button.hide()
				time_left += 15.0
				AudioManager.play_sfx("sfx_pickup")
				_hint_label.text = "كسبت ١٥ ثانية! راقب عبده وجهّز مقالب الدور التاني."
		"pickup":
			if not data.collected:
				data.collected = true
				inventory.append(data.id)
				selected_item = data.id
				var badge: Button = _world_badges.get("pickup_" + data.id)
				if badge != null:
					badge.visible = false
				_collect_animation(data)
				AudioManager.play_sfx("sfx_pickup")
				_particles(Vector2(data.x,data.y),"spark",16,UI.GOLD,150.0,120.0)
				_hint_label.text = GameState.get_item_info(data.id).hint
				_say_bassem("bassem_pickup", 2.0)
				_refresh_inventory_ui()
		"target":
			if data.done or data.armed:
				return
			if data.get("upper",false):
				setting = data
				setup_time = 0
				setup_bar.value = 0
				setup_bar.show()
				_hint_label.text = "خليك ثابت لحد ما تجهّز المقلب. لو عبده قرب اتحرك!"
				return
			if inventory.has(data.needs):
				AudioManager.play_sfx("arm")
				_pop(data.x,"جاهز!",UI.MINT)
				_particles(Vector2(data.x,data.y),"spark",18,UI.MINT,160.0,140.0)
				_ring(Vector2(data.x,data.y),UI.MINT,58.0)
				data.armed = true
				inventory.erase(data.needs)
				selected_item = inventory.back() if inventory else ""
				_say_bassem("bassem_trap_set", 2.4)
				var info := GameState.get_target_name(data.id)
				_hint_label.text = "تمام! ركّبت المقلب في: " + info + " — استخبّى واستنّى الحاج عبده!"
				_refresh_inventory_ui()
			else:
				_say_bassem("bassem_need_item", 2.0)
				var needed := GameState.get_item_info(data.needs)
				_hint_label.text = "محتاج أداة (" + str(needed.name) + ") عشان تركّب المقلب ده!"
		"hide":
			_toggle_hide(data.id)

func _toggle_hide(spot_id: String) -> void:
	if player_hidden or spot_id == "":
		if accelerated: _speed()
		if player_hidden:
			var exit_sfx: String = {"bed":"bed_springs","plants":"plants_rustle"}.get(hidden_spot_id,"")
			if exit_sfx != "": AudioManager.play_sfx(exit_sfx)
		player_hidden = false
		speed_button.visible = false
		hidden_spot_id = ""
		if _hint_label.text.begins_with("إنت في"): _hint_label.text = "راقب عبده واستخبّى قبل ما يشوفك."
	else:
		player_hidden = true
		speed_button.visible = true
		AudioManager.play_sfx({"bed":"bed_springs","plants":"plants_rustle"}.get(spot_id,"hide"))
		_particles(Vector2(player_x,_player_y(FLOOR_Y-70)),"poof",14,Color(1,1,1,0.85),120.0,60.0)
		_ring(Vector2(player_x,_player_y(FLOOR_Y-70)),UI.MINT,64.0)
		_hint_label.text = "إنت في أمان! دوس مسافة أو اتحرك عشان تخرج."
		hidden_spot_id = spot_id
		_say_bassem("bassem_hide", 1.8)

func _try_quick_hide() -> void:
	if player_hidden:
		_toggle_hide("")
		return
	var p_room := _get_room_id(player_x)
	for h in hiding_spots:
		if h.room == p_room:
			_queue_interaction("hide", h)
			return

	_hint_label.text = "قرّب من السرير أو الزرع عشان تستخبّى." if upstairs else "قرّب من الدولاب في الطرقة أو الستارة في الصالة عشان تستخبّى."

func _select_inventory_slot(idx: int) -> void:
	if idx < inventory.size():
		var item_id := inventory[idx]
		selected_item = "" if selected_item == item_id else item_id
		if selected_item != "":
			var info := GameState.get_item_info(selected_item)
			_hint_label.text = str(info.name) + ": " + str(info.hint)
		else:
			_hint_label.text = "اختار أداة من الحقيبة تحت عشان تركّب بيها مقلب."
		_refresh_inventory_ui()


func _refresh_inventory_ui() -> void:
	for i in _inv_buttons.size():
		var btn := _inv_buttons[i]
		btn.disabled = i >= inventory.size()
		if btn.disabled:
			btn.text = str(i+1)
			btn.tooltip_text = ""
			btn.icon = null
			UI.paint(btn,Color("#235c69"),Color("#478a90"),Color("#b5deda"))
		else:
			var id := inventory[i]
			btn.icon = Icons.get_icon(id)
			btn.text = ""
			btn.tooltip_text = GameState.get_item_info(id).name
			var chosen := selected_item == id
			UI.paint(btn,UI.GOLD if chosen else UI.PANEL,UI.GOLD,UI.INK if chosen else UI.PAPER)

func _update_badge_highlights() -> void:
	for t in prank_targets:
		if t.done or t.get("upper",false): continue
		var is_ready := inventory.has(t.needs)
		var glow: Sprite2D = _prop_glows["target_"+t.id]
		var prop: Sprite2D = _world_props["target_"+t.id]
		glow.modulate = Color(UI.MINT,0.55) if t.armed else (Color(UI.GOLD,0.65+0.25*sin(elapsed*7)) if t.id == golden_prank_id and not golden_done else (Color(UI.GOLD,0.5+0.15*sin(elapsed*7)) if is_ready and selected_item == t.needs else Color(1,1,1,0)))
	for h in hiding_spots:
		if h.get("upper",false): continue
		var prop: Sprite2D = _world_props["hide_"+h.id]
		prop.scale = prop.get_meta("base_scale")*(1.25 if h.id == hidden_spot_id else 1.0+0.05*sin(elapsed*3))
	# Pickups rest on real surfaces: no floating, no bobbing.

func _refresh_hud() -> void:
	if _rage_bar.value != rage:
		_rage_bar.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_rage_bar,"value",float(rage),0.55)
		_rage_label.pivot_offset = _rage_label.size/2
		_rage_label.scale = Vector2.ONE*1.22
		_rage_label.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_rage_label,"scale",Vector2.ONE,0.4)
	else:
		_rage_bar.value = rage
	_rage_label.text = "\u200e%d%%" % rage
	_pranks_label.text = "المقالب   %d من 7" % pranks_triggered
	for i in hearts_ui.size():
		hearts_ui[i].modulate = Color.WHITE if i < hearts else Color(0.3,0.3,0.3,0.5)
		if hearts < _prev_hearts and i == hearts:
			var heart := hearts_ui[i]
			heart.pivot_offset = heart.size/2
			heart.scale = Vector2.ONE*1.7
			heart.rotation = 0.5
			var tw := heart.create_tween().set_parallel()
			tw.tween_property(heart,"scale",Vector2.ONE,0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(heart,"rotation",0.0,0.45)
	_prev_hearts = hearts

func _collect_animation(data: Dictionary) -> void:
	# The real item lifts off its surface into Bassem's hand, then to the bag.
	var key: String = "pickup_"+data.id
	var prop: Sprite2D = _world_props.get(key)
	if _prop_glows.has(key): _prop_glows[key].visible = false
	if _prop_shadows.has(key): _prop_shadows[key].visible = false
	if prop == null:
		_fly_to_bag(data)
		return
	prop.z_index = 12
	var hand := Vector2(player_x + (26.0 if _player_sprite.scale.x >= 0 else -26.0), FLOOR_Y - 96.0)
	var tw := prop.create_tween().set_parallel()
	tw.tween_property(prop,"position",hand,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(prop,"scale",prop.get_meta("base_scale")*0.55,0.32)
	tw.chain().tween_callback(func():
		prop.visible = false
		_fly_to_bag(data))

func _fly_to_bag(data: Dictionary) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Icons.get_icon(data.id)
	sprite.position = _world_layer.get_global_transform_with_canvas()*Vector2(data.x,data.y)
	sprite.scale = Vector2.ONE*46/sprite.texture.get_width()
	sprite.z_index = 40
	_ui_layer.add_child(sprite)
	var slot := clampi(inventory.size()-1,0,4)
	var target := _inv_buttons[slot].get_global_rect().get_center()
	var tw := sprite.create_tween()
	tw.tween_property(sprite,"position",Vector2((sprite.position.x+target.x)/2.0,maxf(22,minf(sprite.position.y,target.y)-110.0)),0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite,"position",target,0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(sprite,"scale",Vector2.ONE*32/sprite.texture.get_width(),0.34)
	tw.tween_callback(func():
		sprite.queue_free()
		var btn := _inv_buttons[slot]
		btn.pivot_offset = btn.size/2
		btn.scale = Vector2.ONE*1.18
		btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(btn,"scale",Vector2.ONE,0.28)
	)

func _particles(pos: Vector2, icon_id: String, amount: int, tint: Color, speed := 190.0, gravity := 420.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 25
	p.amount = amount
	p.lifetime = 0.75
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector2(0,-1)
	p.spread = 72.0
	p.gravity = Vector2(0,gravity)
	p.initial_velocity_min = speed*0.55
	p.initial_velocity_max = speed
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.scale_amount_min = 0.14
	p.scale_amount_max = 0.3
	p.texture = Icons.get_icon(icon_id)
	p.color = tint
	_world_layer.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

func _ring(pos: Vector2, color: Color, radius := 74.0) -> void:
	var line := Line2D.new()
	var points := PackedVector2Array()
	for i in 41:
		points.append(Vector2.from_angle(i*TAU/40.0)*radius)
	line.points = points
	line.width = 5.0
	line.default_color = color
	line.position = pos
	line.z_index = 24
	line.scale = Vector2.ONE*0.25
	_world_layer.add_child(line)
	var tw := line.create_tween().set_parallel()
	tw.tween_property(line,"scale",Vector2.ONE,0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(line,"modulate:a",0.0,0.42)
	tw.chain().tween_callback(line.queue_free)

func _puff(pos: Vector2, strength := 1.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Icons.get_icon("poof")
	sprite.position = pos
	sprite.scale = Vector2.ONE*0.22*strength
	sprite.modulate = Color(1,1,1,0.5)
	sprite.z_index = 3
	_world_layer.add_child(sprite)
	var tw := sprite.create_tween().set_parallel()
	tw.tween_property(sprite,"position:y",pos.y-16.0,0.5)
	tw.tween_property(sprite,"scale",Vector2.ONE*0.5*strength,0.5)
	tw.tween_property(sprite,"modulate:a",0.0,0.5)
	tw.chain().tween_callback(sprite.queue_free)

func _float_icon(icon_id: String, pos: Vector2, icon_scale: float, rise: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = Icons.get_icon(icon_id)
	sprite.position = pos
	sprite.scale = Vector2.ONE*icon_scale
	sprite.z_index = 26
	_world_layer.add_child(sprite)
	var tw := sprite.create_tween().set_parallel()
	tw.tween_property(sprite,"position:y",pos.y-rise,0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite,"rotation",randf_range(-0.35,0.35),0.85)
	tw.tween_property(sprite,"modulate:a",0.0,0.4).set_delay(0.45)
	tw.chain().tween_callback(sprite.queue_free)

func _burst(x: float, id: String) -> void:
	var themed := {
		"floor_soap": ["bubble",Color("#bff3ff")],
		"breaker": ["spark",Color("#ffe89a")],
		"kettle": ["steam",Color("#dff8ff")],
		"chair": ["spark",Color("#ffb59d")],
		"sofa": ["spark",Color("#ffd0a3")]
	}
	var theme: Array = themed.get(id,["star",UI.GOLD])
	_particles(Vector2(x,_abdo_y(413)),theme[0],26,theme[1],240.0,300.0 if id != "kettle" else -60.0)
	_particles(Vector2(x,_abdo_y(413)),"star",14,UI.GOLD,200.0)
	_ring(Vector2(x,_abdo_y(413)),theme[1],86.0)
	var prop := {"alarm":"alarm","pigeons":"pigeons","floor_soap":"floor_soap","breaker":"breaker","kettle":"salt","chair":"glue","sofa":"horn","washer":"detergent","iron":"bleach","whites":"dye","clothesline":"clothespin","pot":"chili","tea":"sugar","doorstep":"oil","roof_chair":"paint","garage":"keys","basement":"flashlight"}
	for i in 11:
		var sprite := Sprite2D.new()
		sprite.texture = Icons.get_icon(prop.get(id,"star") if i%3 == 0 else "star")
		sprite.position = Vector2(x,_abdo_y(413))
		sprite.scale = Vector2.ONE*randf_range(0.18,0.34)
		_world_layer.add_child(sprite)
		var direction := Vector2.from_angle(PI*(1.04+0.092*i))
		var end := sprite.position + direction*randf_range(106,179)
		var tw := sprite.create_tween().set_parallel()
		tw.tween_property(sprite,"position",end,0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite,"rotation",direction.x*4,0.65)
		tw.tween_property(sprite,"scale",Vector2.ZERO,0.25).set_delay(0.44)
		tw.chain().tween_callback(sprite.queue_free)

func _pop(x: float, value: String, color: Color, upper := false) -> void:
	var l := UI.label(landing if upper else _world_layer,Rect2(clampf(x-75,0,1130),303,150,48),value,26,color)
	l.add_theme_constant_override("outline_size",9)
	l.add_theme_color_override("font_outline_color",UI.INK)
	l.text_direction = Control.TEXT_DIRECTION_LTR
	var tween := l.create_tween()
	tween.tween_property(l,"position:y",248,0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(l,"modulate:a",0,0.35)
	tween.tween_callback(l.queue_free)

func _pop_bubble(panel: PanelContainer) -> void:
	panel.visible = true
	panel.pivot_offset = Vector2(105,26)
	panel.scale = Vector2.ONE*0.55
	panel.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(panel,"scale",Vector2.ONE,0.26)

func _can_hear_abdo() -> bool:
	return upstairs == abdo_upstairs and door_time < 0 and abdo_stairs < 0

func _sync_hearing() -> void:
	if _can_hear_abdo():
		AudioManager.set_abdo_distance(absf(neighbor_x-player_x))
	else:
		AudioManager.set_abdo_distance(INF)
		_pending_reply = ""
		_bubble_abdo_timer = 0
		_bubble_abdo.visible = false

func _start_reaction(voice_key: String) -> void:
	_pending_reply = ""
	if not _can_hear_abdo(): return
	var recorded := _say_abdo(voice_key, 3.6)
	_pending_reply = "bassem_win" if rage >= RAGE_GOAL else "bassem_laugh"
	_reply_delay = 0.16 if recorded else 3.6

# Check actual playback once per frame, even when gameplay runs at 4x.
func _update_dialogue(delta: float) -> void:
	if not AudioManager.speaking("bassem"):
		_commenting = false
	if _pending_reply.is_empty() or AudioManager.speaking("abdo"): return
	_reply_delay -= delta
	if _reply_delay > 0 or AudioManager.speaking("bassem"): return
	if _pending_reply == "bassem_win" and not game_over: return
	var reply := _pending_reply
	_pending_reply = ""
	if game_over:
		AudioManager.play_voice(reply)
	else:
		_say_bassem(reply, 2.2)
		_commenting = true

func _say_bassem(voice_key: String, duration: float) -> void:
	if _commenting: return
	_bubble_bassem_label.text = GameState.get_voice_text(voice_key)
	_pop_bubble(_bubble_bassem)
	_bubble_bassem_timer = duration
	AudioManager.play_voice(voice_key, true)

func _say_abdo(voice_key: String, duration: float) -> bool:
	if not _can_hear_abdo(): return false
	if voice_key == "abdo_caught":
		_pending_reply = ""
	elif not _pending_reply.is_empty():
		return false
	_bubble_abdo_label.text = GameState.get_voice_text(voice_key)
	_pop_bubble(_bubble_abdo)
	_bubble_abdo_timer = duration
	return AudioManager.play_voice(voice_key, true)

func _update_bubbles(delta: float) -> void:
	var bubble_y := 180.0
	if _bubble_bassem_timer > 0.0:
		_bubble_bassem_timer = maxf(0.01 if AudioManager.speaking("bassem") else 0.0, _bubble_bassem_timer - delta)
		_bubble_bassem.position = Vector2(clampf(player_x-114.0,10.0,VIEW_W-240.0), bubble_y)
		if _bubble_bassem_timer <= 0.0:
			_bubble_bassem.visible = false
	if _bubble_abdo_timer > 0.0:
		_bubble_abdo_timer = maxf(0.01 if AudioManager.speaking("abdo") else 0.0, _bubble_abdo_timer - delta)
		_bubble_abdo.position = Vector2(clampf(neighbor_x - 114.0, 10.0, VIEW_W - 240.0), bubble_y+91.0 if upstairs == abdo_upstairs and _bubble_bassem.visible and absf(player_x-neighbor_x)<240 else bubble_y)
		if _bubble_abdo_timer <= 0.0:
			_bubble_abdo.visible = false

func _trigger_shake(duration: float, strength: float) -> void:
	_camera.impact(duration,strength)

func _get_room_id(x: float) -> String:
	if upstairs:
		return "bedroom" if x < 444 else ("roof" if x > 837 else "landing")
	for r in ROOMS:
		if x >= r.x0 and x <= r.x1:
			return r.id
	return "living"


func _finish_level(won: bool) -> void:
	if game_over: return
	game_over = true
	var stars := hearts if won else 0
	var score := pranks_triggered*500+bonus+(ceili(time_left)*10+stars*250 if won else 0)
	GameState.last_stars = stars
	GameState.last_pranks_triggered = pranks_triggered
	GameState.last_rage = rage
	if won:
		GameState.record(score)
		GameState.unlock(GameState.current_level + 1)
	AudioManager.play_sfx("sfx_win" if won else "loss")
	if not won:
		_pending_reply = ""
		if _can_hear_abdo() and (hearts > 0 or not AudioManager.speaking("abdo")):
			AudioManager.play_voice("abdo_caught")
	elif _pending_reply.is_empty():
		AudioManager.play_voice("bassem_win")
	var box := UI.overlay(_ui_layer,422)
	var title := ("اتحاد الملاك اتفكك! 🏆" if GameState.current_level == 5 else "ملك المقالب!" if rage >= RAGE_GOAL else "عدّيت الحلقة!") if won else ("الوقت خلص!" if time_left <= 0 else "عبده قفشك!")
	UI.label(box,Rect2(0,20,580,65),title,36,UI.GOLD if won else UI.RED)
	if won:
		for x in [180.0,420.0,640.0,860.0,1100.0]:
			_particles(Vector2(x,-10),"star",22,UI.GOLD,90.0,300.0)
			_particles(Vector2(x+60,-10),"spark",16,UI.MINT,80.0,280.0)
	for i in 3:
		var star := _icon(box,"star" if i < stars else "star",Rect2(181+i*76,96,66,66))
		if i >= stars:
			star.modulate = Color(0.3,0.4,0.5)
		else:
			star.pivot_offset = star.size/2
			star.scale = Vector2.ZERO
			star.rotation = -0.9
			var tw := star.create_tween().set_parallel()
			tw.tween_property(star,"scale",Vector2.ONE,0.5).set_delay(0.25+i*0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(star,"rotation",0.0,0.5).set_delay(0.25+i*0.28)
	UI.label(box,Rect2(0,175,580,42),"الغيظ %d%%   •   المقالب %d من 7   •   مكافأة %d%s" % [rage,pranks_triggered,bonus,"   •   ⭐ الذهبي اتعمل!" if golden_done else ""],19)
	UI.label(box,Rect2(0,226,580,42),"النتيجة   %d" % score,26,UI.MINT)
	UI.label(box,Rect2(0,273,580,40),"أعلى نتيجة   %d" % GameState.best,18)
	UI.button(box,Rect2(300,333,225,58),"العب تاني",_retry,true)
	UI.button(box,Rect2(55,333,225,58),"القائمة الرئيسية",_menu)

