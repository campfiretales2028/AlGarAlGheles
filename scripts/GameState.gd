extends Node
## GameState — Autoload holding progression, localization JSON, and level results.

const DIALOGUE_PATH := "res://data/dialogue_ar.json"

var dialogue: Dictionary = {}
var current_level: int = 1
var last_stars: int = 0
var last_pranks_triggered: int = 0
var last_rage: int = 0
var unlocked_levels: int = 5

func _ready() -> void:
	load_dialogue()
	load_settings()

func load_dialogue() -> void:
	if not FileAccess.file_exists(DIALOGUE_PATH):
		push_warning("Missing dialogue file: " + DIALOGUE_PATH)
		return
	var file := FileAccess.open(DIALOGUE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		dialogue = parsed
	file.close()

func get_voice_text(key: String) -> String:
	var voices: Dictionary = dialogue.get("voices", {})
	return str(voices.get(key, key))

func get_room_name(room_id: String) -> String:
	var rooms: Dictionary = dialogue.get("rooms", {})
	return str(rooms.get(room_id, room_id))

func get_item_info(item_id: String) -> Dictionary:
	var items: Dictionary = dialogue.get("items", {})
	return items.get(item_id, {"name": item_id, "hint": ""})

func get_target_name(target_id: String) -> String:
	var targets: Dictionary = dialogue.get("targets", {})
	return str(targets.get(target_id, target_id))
var fast := false
var best := 0
var SAVE := "user://match_night.cfg"
var settings := ConfigFile.new()

var vol_music := 0.8
var vol_sfx := 1.0
var vol_voice := 1.0
var shake := true
var difficulty := 1 # 0 easy, 1 normal, 2 hard

func load_settings() -> void:
	if settings.load(SAVE) == OK:
		best = settings.get_value("game","best",0)
		vol_music = settings.get_value("audio","music",0.8)
		vol_sfx = settings.get_value("audio","sfx",1.0)
		vol_voice = settings.get_value("audio","voice",1.0)
		shake = settings.get_value("game","shake",true)
		unlocked_levels = settings.get_value("game","unlocked",5)

func unlock(n: int) -> void:
	unlocked_levels = maxi(unlocked_levels, mini(n,5))
	settings.set_value("game","unlocked",unlocked_levels)
	settings.save(SAVE)

func save_audio() -> void:
	settings.set_value("audio","music",vol_music)
	settings.set_value("audio","sfx",vol_sfx)
	settings.set_value("audio","voice",vol_voice)
	settings.set_value("game","shake",shake)
	settings.save(SAVE)

func record(score: int) -> void:
	best = maxi(score,best)
	settings.set_value("game","best",best)
	settings.save(SAVE)



