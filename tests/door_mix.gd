extends SceneTree

var failed := false
var capture := AudioEffectCapture.new()

func _init():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func peak() -> float:
	var highest := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		highest = maxf(highest,maxf(absf(sample.x),absf(sample.y)))
	return highest

func run():
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	var level = current_scene
	level.set_process(false)
	var audio = root.get_node("AudioManager")
	audio.silence()
	AudioServer.set_bus_mute(0,false)
	check(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter,"Missing master limiter")
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0,capture)
	await create_timer(0.2).timeout
	for time in [0.12,0.25,0.30]:
		var p = audio._sfx_pool[audio._sfx_idx]
		audio.play_sfx("door_open",time)
		check(p.pitch_scale < 1.3,"Latch pitch too high")
		check(absf(p.stream.get_length()/p.pitch_scale-time)<0.01,"Swing duration mismatch")
		p.stop()
	await create_timer(0.15).timeout
	capture.clear_buffer()
	audio.play_sfx("door_close")
	await create_timer(0.12).timeout
	check(peak()>0.2,"Impact is delayed")
	await create_timer(0.35).timeout
	for trip in 4:
		capture.clear_buffer()
		var first: int = audio._sfx_idx
		var bassem := trip < 2
		var up := trip % 2 == 0
		if bassem:
			level._start_travel()
		else:
			for i in level.neighbor_routine.size():
				var step = level.neighbor_routine[i]
				if step.room == ("up" if up else "down"):
					level.neighbor_routine_idx = i
					level.neighbor_x = step.x
					break
			level._update_neighbor(0.0)
		check(audio._sfx_idx == first,"Extra stair sound before the door opened")
		while level.door_time >= 0 or level.abdo_stairs >= 0:
			await process_frame
			var dt := minf(0.05,root.get_process_delta_time())
			if bassem: level._travel(dt)
			else: level._abdo_on_stairs(dt)
		check((level.upstairs if bassem else level.abdo_upstairs) == up,"Wrong arrival floor")
		var count: int = audio._sfx_pool.size()
		check(audio._sfx_idx == (first+4)%count,"Expected only two door opens and two closes")
		for i in 4:
			var cue := "door_open" if i < 2 else "door_close"
			var stream = audio._sfx_pool[(first+i)%count].stream
			check(stream != null and stream.resource_path == "res://assets/audio/sfx/"+cue+".wav","Unexpected stair audio")
		await create_timer(0.45).timeout
		var measured := peak()
		print("Stair effects peak dBFS: ",linear_to_db(measured))
		check(measured > 0.01 and measured < 0.84,"Stair effects should leave headroom")
		var opening = audio._sfx_cache["door_open"]
		check(absf(opening.get_length()-0.24)<0.01,"Opening asset duration")
		var closing = audio._sfx_cache["door_close"]
		check(absf(closing.get_length()-0.4)<0.01,"Closing asset duration")
	capture.clear_buffer()
	for i in audio._sfx_pool.size():
		audio.play_sfx("door_close")
	await create_timer(0.55).timeout
	var stress := peak()
	print("Six simultaneous impacts peak dBFS: ",linear_to_db(stress))
	check(stress > 0.7 and stress < 0.86,"Limiter did not control simultaneous impacts")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	audio.silence()
	await create_timer(0.45).timeout
	print("DOOR_MIX_OK=",not failed)
	quit(int(failed))
