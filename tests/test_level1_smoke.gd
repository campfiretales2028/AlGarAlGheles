extends SceneTree
## Headless QA regression suite for Al-Gar Al-Gheles (Level 1)
## Run: godot_console.exe --headless --path E:\AI\Games\AlGarAlGheles -s res://tests/test_level1_smoke.gd

func _initialize() -> void:
	# Defer one frame so ProjectSettings autoloads (GameState, AudioManager) finish registering.
	call_deferred("_run_tests")

func _run_tests() -> void:
	var all_ok: bool = true

	# 1. Check required art assets
	for art_path: String in [
		"res://assets/art/apartment_bg.png",
		"res://assets/art/bassem.png",
		"res://assets/art/abdo.png",
		"res://assets/art/title.png"
	]:
		var ok: bool = ResourceLoader.exists(art_path)
		print("ASSET_%s ok=%s" % [art_path.get_file(), str(ok).to_lower()])
		if not ok:
			all_ok = false

	# 2. Check dialogue JSON
	var dlg_ok: bool = FileAccess.file_exists("res://data/dialogue_ar.json")
	print("DIALOGUE_JSON ok=%s" % str(dlg_ok).to_lower())
	if not dlg_ok:
		all_ok = false

	# 3. Verify Autoloads exist
	var gs: Node = root.get_node_or_null("GameState")
	var am: Node = root.get_node_or_null("AudioManager")
	var auto_ok: bool = gs != null and am != null
	print("AUTOLOADS ok=%s" % str(auto_ok).to_lower())
	if not auto_ok:
		all_ok = false

	# 4. Load and smoke-tick MainMenu
	var menu_packed := load("res://scenes/MainMenu.tscn") as PackedScene
	var menu_ok: bool = menu_packed != null
	print("LOAD_MAIN_MENU ok=%s" % str(menu_ok).to_lower())
	if menu_ok:
		var menu: Node = menu_packed.instantiate()
		root.add_child(menu)
		await process_frame
		menu.queue_free()
	else:
		all_ok = false

	# 5. Load and smoke-tick Level 1
	var lvl_packed := load("res://scenes/Level1.tscn") as PackedScene
	if lvl_packed == null:
		print("LOAD_LEVEL1 ok=false")
		all_ok = false
	else:
		var lvl: Node = lvl_packed.instantiate()
		if lvl.get_script() == null:
			print("LOAD_LEVEL1_SCRIPT ok=false")
			all_ok = false
		else:
			root.add_child(lvl)
			await process_frame
			await process_frame
			var pickups_var: Variant = lvl.get("pickups")
			var targets_var: Variant = lvl.get("prank_targets")
			var hides_var: Variant = lvl.get("hiding_spots")
			var p_count: int = (pickups_var as Array).size() if pickups_var is Array else -1
			var t_count: int = (targets_var as Array).size() if targets_var is Array else -1
			var h_count: int = (hides_var as Array).size() if hides_var is Array else -1
			var wiring_ok: bool = p_count == 5 and t_count == 7 and h_count == 4
			print("LEVEL1_WIRING ok=%s pickups=%d targets=%d hides=%d" % [str(wiring_ok).to_lower(), p_count, t_count, h_count])
			if not wiring_ok:
				all_ok = false
			lvl.queue_free()

	await create_timer(0.24).timeout
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	print("ALL_OK=%s" % str(all_ok).to_lower())
	quit(0 if all_ok else 1)
