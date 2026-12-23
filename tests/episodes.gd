extends SceneTree
func _init() -> void:
	await create_timer(0.3).timeout
	var ok := true
	for ep in [2,3,4,5]:
		root.get_node("GameState").current_level = ep
		change_scene_to_file("res://scenes/Level1.tscn")
		await create_timer(0.6).timeout
		var level = current_scene
		if level.pickups.size() != 5 or level.prank_targets.size() != 7:
			ok = false
			push_error("Episode %d data wrong" % ep)
		if not level.prank_targets.any(func(t): return t.id == level.golden_prank_id):
			ok = false
			push_error("Episode %d golden prank missing" % ep)
		for t in level.prank_targets:
			if t.needs != "" and not level.pickups.any(func(p): return p.id == t.needs):
				ok = false
				push_error("Episode %d target %s needs missing %s" % [ep,t.id,t.needs])
	print("EPISODES_OK=", ok)
	quit()
