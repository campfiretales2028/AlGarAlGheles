extends Node
## GameState — Autoload holding progression, localization JSON, and level results.

const DIALOGUE_PATH := "res://data/dialogue_ar.json"

var dialogue: Dictionary = {}
var current_level: int = 1
var last_stars: int = 0
var last_pranks_triggered: int = 0
var last_rage: int = 0
var unlocked_levels: int = 1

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

func load_settings() -> void:
	if settings.load(SAVE) == OK:
		best = settings.get_value("game","best",0)

func record(score: int) -> void:
	best = maxi(score,best)
	settings.set_value("game","best",best)
	settings.save(SAVE)



