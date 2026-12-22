extends SceneTree

var failed := false

func _init() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func run() -> void:
	change_scene_to_file("res://scenes/Level1.tscn")
	await scene_changed
	var level = current_scene
	var audio = root.get_node("AudioManager")
	check(audio.play_voice("abdo_grumble", false), "Bassem blocked Abdo")
	check(audio.speaking("bassem") and audio.speaking("abdo"), "Channels should overlap")
	check(not audio.play_voice("abdo_caught", false), "Same-speaker interrupt guard")
	var abdo: AudioStreamPlayer = audio._voices["abdo"]
	var initial_x: float = level.neighbor_x
	var previous := 2.0
	for distance in [50,300,600,1000]:
		level.neighbor_x = level.player_x + distance
		level._sync_hearing()
		check(abdo.playing and abdo.volume_linear > 0 and abdo.volume_linear < previous,"Distance attenuation")
		previous = abdo.volume_linear
	level._start_reaction("abdo_prank_glue")
	level.abdo_stairs = 0.2
	level._sync_hearing()
	check(not abdo.playing and level._pending_reply.is_empty(),"Reaction leaked into stairs")
	level.abdo_stairs = -1
	level.abdo_upstairs = true
	level._sync_hearing()
	level._start_reaction("abdo_prank_tea")
	check(not abdo.playing and not level._bubble_abdo.visible and level._pending_reply.is_empty(),"Cross-floor exchange")
	check(audio.speaking("bassem") and audio._voices["bassem"].volume_db == 0,"Listener voice changed")
	level.abdo_upstairs = false
	level.neighbor_x = initial_x
	level._sync_hearing()
	check(not abdo.playing and abdo.volume_linear > 0,"Stale voice resumed")
	audio.stop_voices()
	level._start_reaction("abdo_prank_glue")
	check(not level._say_abdo("abdo_grumble", 2.8), "Grumble interrupted reaction")
	var start := Time.get_ticks_msec()
	var duration: float = audio._voices["abdo"].stream.get_length()
	while not audio.speaking("bassem") and Time.get_ticks_msec() - start < 12000:
		await process_frame
	var elapsed := (Time.get_ticks_msec() - start) / 1000.0
	print("reaction length=", duration, " reply started=", elapsed)
	check(elapsed >= duration and elapsed < duration + 1, "Reply timing")
	check(audio.speaking("bassem") and not audio.speaking("abdo"), "Missing solo reply")
	level._say_bassem("bassem_hide", 1.8)
	check(audio._voices["bassem"].stream == audio._voice_cache["bassem_laugh"], "Comment cut short")
	audio.stop_voices()
	level._start_reaction("abdo_alarm")
	check(audio.speaking("abdo"), "Alarm reaction has no voice")
	start = Time.get_ticks_msec()
	while not audio.speaking("bassem") and Time.get_ticks_msec() - start < 8000:
		level._update_dialogue(0.05)
		await process_frame
	check(audio.speaking("bassem"), "Alarm reply after natural finish")
	audio.stop_voices()
	# Text-only fallback: no recording, reply after the bubble duration.
	audio._voice_cache["abdo_alarm"] = null
	level._start_reaction("abdo_alarm")
	check(not audio.speaking("abdo"), "Text-only reaction spoke")
	level._update_dialogue(3.0)
	check(not audio.speaking("bassem"), "Text-only reaction skipped")
	level._update_dialogue(0.7)
	check(audio.speaking("bassem"), "Text-only reaction missing reply")
	audio._voice_cache.erase("abdo_alarm")
	level._start_reaction("abdo_prank_tea")
	level._say_abdo("abdo_caught", 2.8)
	check(level._pending_reply.is_empty(), "Stale reply after capture")
	unload_current_scene()
	check(not audio.speaking("abdo") and not audio.speaking("bassem"), "Voices leaked into menu")
	audio.silence()
	await create_timer(0.45).timeout
	print("DIALOGUE_OK=", not failed)
	quit(int(failed))
