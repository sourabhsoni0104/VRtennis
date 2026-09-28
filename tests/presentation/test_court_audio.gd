class_name TestCourtAudio
extends GdUnitTestSuite





const POSITIONAL := [
	&"hit_clean", &"hit_mishit", &"bounce", &"body", &"net_cord", &"net_stop", &"post", &"fence",
]


func _audio() -> CourtAudio:
	var audio: CourtAudio = auto_free(CourtAudio.new())
	add_child(audio)
	return audio


func _peak(stream: AudioStreamWAV) -> int:
	var peak := 0
	for i in range(stream.data.size() / 2):
		peak = maxi(peak, absi(stream.data.decode_s16(i * 2)))
	return peak


func test_every_sound_is_audible_and_does_not_clip() -> void:
	var audio := _audio()
	var names: Array = POSITIONAL.duplicate()
	for kind in CourtAudio.CALL_KINDS:
		names.append(StringName("call_" + String(kind)))
	names.append(&"crowd")
	names.append(&"applause")
	for sound in names:
		var stream := audio.get_stream(sound)
		assert_object(stream).override_failure_message("missing %s" % sound).is_not_null()
		assert_int(stream.format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
		assert_int(stream.mix_rate).is_equal(22050)
		assert_bool(stream.stereo).is_false()
		assert_int(stream.data.size()).is_greater(0)
		var peak := _peak(stream)
		assert_int(peak).override_failure_message("silent %s" % sound).is_greater(8000)
		assert_int(peak).override_failure_message("clipping %s" % sound).is_less(32767)


func test_crowd_loops_over_its_whole_buffer() -> void:
	var crowd := _audio().get_stream(&"crowd")
	assert_int(crowd.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(crowd.loop_end).is_equal(crowd.data.size() / 2)




func test_crowd_loop_point_is_continuous() -> void:
	var crowd := _audio().get_stream(&"crowd")
	var frames := crowd.data.size() / 2
	var largest_step := 0
	for i in range(1, frames):
		largest_step = maxi(largest_step, absi(crowd.data.decode_s16(i * 2) - crowd.data.decode_s16((i - 1) * 2)))
	var wrap := absi(crowd.data.decode_s16(0) - crowd.data.decode_s16((frames - 1) * 2))
	assert_int(wrap).is_less_equal(largest_step)


func test_library_is_generated_once_and_shared() -> void:
	var first := _audio().get_stream(&"bounce")
	var second := _audio().get_stream(&"bounce")
	assert_object(second).is_same(first)


func test_every_method_accepts_extreme_arguments() -> void:
	var audio := _audio()
	var at := Vector3(3.0, 1.0, -11.0)
	for speed in [0.0, 0.1, 25.0, 80.0, -80.0]:
		audio.play_racket_hit(at, speed, true)
		audio.play_racket_hit(at, speed, false)
		audio.play_bounce(at, speed)
		audio.play_fence(at, speed)
	audio.play_net_cord(Vector3.ZERO)
	audio.play_net_stop(Vector3.ZERO)
	audio.play_post(Vector3(6.4, 1.07, 0.0))
	audio.play_body(at)
	for kind in CourtAudio.CALL_KINDS:
		audio.play_call(kind)
	audio.play_call(&"not_a_call")
	for hits in [-3, 0, 5, 14, 400]:
		audio.set_rally_length(hits)
	for strength in [-1.0, 0.0, 0.5, 1.0, 9.0]:
		audio.applause(strength)
	await await_idle_frame()
	assert_bool(is_instance_valid(audio)).is_true()



func test_positional_pool_is_reused_round_robin() -> void:
	var audio := _audio()
	for i in range(CourtAudio.POOL_SIZE * 3):
		audio.play_bounce(Vector3(float(i), 0.0, 0.0), 10.0)
	var players := audio.find_children("*", "AudioStreamPlayer3D", false, false)
	assert_int(players.size()).is_equal(CourtAudio.POOL_SIZE)
	for player in players:
		assert_object((player as AudioStreamPlayer3D).stream).is_same(audio.get_stream(&"bounce"))


func test_tiny_bounces_are_silent() -> void:
	var audio := _audio()
	audio.play_bounce(Vector3.ZERO, 0.05)
	audio.play_fence(Vector3.ZERO, 0.0)
	for player in audio.find_children("*", "AudioStreamPlayer3D", false, false):
		assert_object((player as AudioStreamPlayer3D).stream).is_null()


func test_harder_hits_are_louder() -> void:
	var audio := _audio()
	audio.play_racket_hit(Vector3.ZERO, 5.0, true)
	audio.play_racket_hit(Vector3.ZERO, 40.0, true)
	var players := audio.find_children("*", "AudioStreamPlayer3D", false, false)
	assert_float((players[1] as AudioStreamPlayer3D).volume_db).is_greater((players[0] as AudioStreamPlayer3D).volume_db)


func test_long_rallies_raise_the_crowd() -> void:
	var audio := _audio()
	audio.set_rally_length(0)
	var quiet: float = audio.get("_crowd_target_db")
	audio.set_rally_length(20)
	assert_float(audio.get("_crowd_target_db")).is_greater(quiet + 10.0)
