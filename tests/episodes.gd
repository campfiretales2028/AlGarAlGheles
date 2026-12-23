extends SceneTree

var ok := true

func _init() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		ok = false
		push_error(message)

func run() -> void:
	var state = root.get_node("GameState")
	var audio = root.get_node("AudioManager")
	var previous_legs: WeakRef
	for ep in range(1,6):
		state.current_level = ep
		change_scene_to_file("res://scenes/Level1.tscn")
		await scene_changed
		var level = current_scene
		level.set_process(false)
		await process_frame
		if previous_legs:
			check(previous_legs.get_ref() == null,"Detached door overlay survived scene change")
		previous_legs = weakref(level._player_sprite.door_arm.legs)
		check(is_equal_approx(audio.music.pitch_scale,[1.0,1.06,0.94,1.12,0.88][ep-1]),"Music pitch in episode %d" % ep)
		check(level.pickups.size() == 5 and level.prank_targets.size() == 7,"Episode %d data" % ep)
		for item in level.pickups:
			var prop = level._world_props["pickup_"+item.id]
			check(prop.texture.resource_path == "res://assets/art/tools/"+item.id+".png","Missing pickup art "+item.id)
			check(is_equal_approx(prop.texture.get_width()*prop.scale.x,58.0),"Pickup size "+item.id)
			check(prop.z_index > level._player_sprite.z_index,"Pickup hidden by Bassem "+item.id)
			level.inventory.append(item.id)
			level._refresh_inventory_ui()
			check(level._inv_buttons[level.inventory.size()-1].icon == prop.texture,"Bag art mismatch "+item.id)
		level.inventory.clear()
		level._refresh_inventory_ui()
		for target in level.prank_targets:
			var icon = level._world_badges["target_"+target.id].icon
			check(icon != null and icon.resource_path.begins_with("res://assets/art/tools/"),"Missing target art "+target.id)
		for key in level._world_badges:
			var button = level._world_badges[key]
			for other in level._world_badges:
				if key >= other: continue
				var second = level._world_badges[other]
				if second.get_parent() == button.get_parent():
					check(not button.get_rect().intersects(second.get_rect()),"Overlap %d %s %s" % [ep,key,other])
		check(level.prank_targets.any(func(t): return t.id == level.golden_prank_id),"No golden target")
		var hint: String = level._hint_label.text
		level._step_gameplay(0.016)
		check(hint.contains("٥٠٠") and level._hint_label.text == hint,"Lost opening announcement")
		if ep == 1:
			level.elapsed = level.GOLD_HINT_TIME
			level._step_gameplay(0.016)
			check(level._hint_label.text.contains("الملح"),"Tutorial never resumed")
		for task in level.prank_targets:
			level.upstairs = task.upper
			level.player_x = task.x
			if task.needs != "": level.inventory.append(task.needs)
			level._interact_nearby()
			check(level._pending_action.get("data",{}).get("id","") == task.id,"Wrong E action at "+task.id)
			level._pending_action.clear()
			level.inventory.clear()
		level.upstairs = false
		if ep >= 3:
			var walker = level._npc
			check(walker.sprite.sprite_frames.get_frame_count("walk") == 6,"Missing rendered strides")
			var seen := {}
			for frame in 6:
				walker.advance(walker.step_length/3,1.0/6,1)
				seen[walker.sprite.frame] = true
			check(seen.size() == 6,"Skipped walk frames")
			walker.advance(0,0.3,1)
			check(walker.sprite.animation == "idle" and walker.position.y == level.FLOOR_Y,"Patrol should start standing")
			for direction in [1.0,-1.0]:
				for frame in 30:
					walker.advance(direction*walker.step_length/30.0,1.0/60.0,direction)
				check(signf(walker.scale.x) == direction and walker.sprite.animation == "walk","Walk direction or stride failed")
				check(absf(cos(TAU*walker.phase)+direction)<0.0001,"Step length mismatch")
			walker.advance(0.0,0.5,1)
			check(walker.sprite.animation == "idle","Legs did not settle after stopping")
			var speaker: String = ["wife","daughter","bawab"][ep-3]
			level.upstairs = ep == 4
			level.player_x = 965.0 if level.upstairs else 410.0
			level._npc_x = level.player_x
			level._npc_pause = 0
			level._npc_cooldown = 0
			level._update_npc(0)
			check(audio.speaking(speaker),"No NPC voice for "+speaker)
			check(audio.speaking("bassem"),"NPC cut off Bassem")
			level._start_travel()
			check(not audio.speaking(speaker),"NPC alert carried through the stairs")
			level._travel(level.STAIR_TIME)
		for t in level.prank_targets:
			if t.needs != "":
				check(level.pickups.any(func(p): return p.id == t.needs),"Missing item "+t.needs)
			level.golden_prank_id = t.id
			level._update_badge_highlights()
			var glow = level._prop_glows.get("target_"+t.id)
			check(glow != null and glow.visible and glow.modulate.a > 0.4,"Missing gold glow for "+t.id)
		var target = level.prank_targets[0]
		level.golden_prank_id = target.id
		level.abdo_upstairs = target.get("upper",false)
		level.neighbor_x = target.x
		target.armed = true
		check(level._check_armed_trap(target.id),"Failed golden prank")
		check(level.golden_done and level.bonus == 500,"Incorrect bonus")
		check(not level._check_armed_trap(target.id) and level.bonus == 500,"Repeated bonus")
		var parent = level.landing if level.abdo_upstairs else level._world_layer
		var messages := 0
		for node in parent.get_children():
			if node is Label and (node.text.contains("٥٠٠") or node.text.contains("×")):
				messages += 1
				check(node.text.contains("٥٠٠\n") and node.text.contains("×"),"Score split across popups")
		check(messages == 1,"Expected one score popup")
		Engine.time_scale = 1.0
	unload_current_scene()
	audio.silence()
	await create_timer(0.5).timeout
	check(previous_legs.get_ref() == null,"Last door overlay leaked")
	check(not audio.ambience.playing and not audio.music.playing,"Music bus still active")
	print("EPISODES_OK=",ok)
	quit(int(not ok))
