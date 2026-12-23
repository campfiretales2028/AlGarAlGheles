extends "res://tests/playthrough.gd"
# Use the real input and patrol paths. No teleporting or forced trigger calls.
const RUNS := {
	2:["pickup_detergent","target_washer","pickup_soap","pickup_clothespin","target_floor_soap","hide_wardrobe","wait","pickup_dye","target_whites","pickup_bleach","target_clothesline","target_iron"],
	3:["pickup_chili","target_pot","pickup_sugar","target_tea","pickup_oil","target_doorstep","hide_wardrobe","wait","pickup_soap","pickup_horn","target_sofa","target_floor_soap"],
	4:["pickup_paint","pickup_clothespin","pickup_bleach","target_iron","hide_wardrobe","wait","pickup_soap","pickup_glue","target_chair","target_floor_soap"],
	5:["pickup_keys","target_garage","pickup_flashlight","pickup_oil","hide_wardrobe","wait","pickup_wrench","target_fuse","target_garage_step","pickup_horn","target_basement","target_car","hide_wardrobe","wait"]
}

func run():
	state = root.get_node("GameState")
	state.SAVE = "res://.godot/routes.cfg"
	for ep in RUNS:
		seed(100+ep)
		state.current_level = ep
		await new_level(false)
		for action in RUNS[ep]:
			if action == "wait":
				tick(330)
				continue
			click(action)
			if lvl._world_badges[action].visible and not lvl._world_badges[action].disabled and not action.begins_with("hide"):
				print("Missed ",action," inventory=",lvl.inventory," hearts=",lvl.hearts)
				failed = true
		for i in 480:
			if lvl.abdo_stairs < 0: break
			tick(1)
		lvl._go_to_door(0)
		for i in 400:
			tick(1)
			if lvl.upstairs and lvl.door_time < 0: break
		check(lvl.upstairs,"Missed stairs in "+str(ep))
		if not lvl.upstairs: continue
		for id in (["alarm","roof_chair","pigeons","roof_line"] if ep==4 else ["alarm","pigeons"]):
			click("target_"+id)
			tick(132 if id=="pigeons" else 96)
			check(lvl._world_badges["target_"+id].disabled,"Not armed "+id)
		click("hide_plants")
		check(lvl.player_hidden,"Failed to hide")
		for i in 10000:
			if lvl.game_over: break
			tick(1)
		print("Episode ",ep," triggered=",lvl.pranks_triggered," hearts=",lvl.hearts," left=",lvl.time_left," inventory=",lvl.inventory)
		for t in lvl.prank_targets:
			if not t.done: print("Pending ",t.id," armed=",t.armed)
		check(lvl.game_over and lvl.hearts>0 and lvl.pranks_triggered==7 and lvl.inventory.is_empty(),"Incomplete episode "+str(ep))
	root.get_node("AudioManager").silence()
	await create_timer(0.5).timeout
	print("ROUTES_OK=",not failed)
	quit(int(failed))
