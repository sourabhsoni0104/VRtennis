class_name CourtAudio
extends Node3D













const MIX_RATE: int = 22050
const POOL_SIZE: int = 8

const PEAK: float = 0.89
const NOISE_SEED: int = 0xC0DE5


const HIT_FULL_SPEED: float = 45.0

const BOUNCE_MIN_SPEED: float = 0.35
const BOUNCE_FULL_SPEED: float = 14.0
const FENCE_MIN_SPEED: float = 0.3
const FENCE_FULL_SPEED: float = 30.0


const CROWD_QUIET_DB: float = -34.0
const CROWD_LOUD_DB: float = -14.0
const CROWD_FULL_RALLY: int = 14
const CROWD_FADE_DB_PER_SECOND: float = 18.0

const CALL_KINDS: Array[StringName] = [
	&"out", &"fault", &"let", &"point", &"game", &"set", &"match", &"serve_ready",
]
const CALL_TEXT := {
	&"out": "Out",
	&"fault": "Fault",
	&"let": "Let",
	&"game": "Game",
	&"set": "Set",
	&"match": "Game, set and match",
}



var speak_calls: bool = true

static var _library: Dictionary = {}

var _pool: Array[AudioStreamPlayer3D] = []
var _next_player: int = 0
var _call_player: AudioStreamPlayer
var _crowd_player: AudioStreamPlayer
var _applause_player: AudioStreamPlayer
var _crowd_target_db: float = CROWD_QUIET_DB


func _ready() -> void:
	var library := CourtAudio.library()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 8.0
		player.max_distance = 70.0
		player.attenuation_filter_cutoff_hz = 9000.0
		add_child(player)
		_pool.append(player)
	_call_player = AudioStreamPlayer.new()
	add_child(_call_player)
	_applause_player = AudioStreamPlayer.new()
	_applause_player.stream = library[&"applause"]
	add_child(_applause_player)
	_crowd_player = AudioStreamPlayer.new()
	_crowd_player.stream = library[&"crowd"]
	_crowd_player.volume_db = CROWD_QUIET_DB
	add_child(_crowd_player)
	_crowd_player.play()


func _process(delta: float) -> void:
	if _crowd_player != null:
		_crowd_player.volume_db = move_toward(
			_crowd_player.volume_db, _crowd_target_db, CROWD_FADE_DB_PER_SECOND * delta
		)



func get_stream(sound: StringName) -> AudioStreamWAV:
	return CourtAudio.library().get(sound) as AudioStreamWAV


func play_racket_hit(pos: Vector3, ball_speed: float, clean: bool) -> void:
	var strength: float = clampf(absf(ball_speed) / HIT_FULL_SPEED, 0.0, 1.0)
	if clean:
		_play_at(&"hit_clean", pos, lerpf(0.3, 1.0, strength), lerpf(0.88, 1.14, strength))
	else:
		_play_at(&"hit_mishit", pos, lerpf(0.3, 0.85, strength), lerpf(0.9, 1.0, strength))


func play_bounce(pos: Vector3, impact_speed: float) -> void:
	var speed: float = absf(impact_speed)
	if speed < BOUNCE_MIN_SPEED:
		return
	var strength: float = clampf(speed / BOUNCE_FULL_SPEED, 0.0, 1.0)
	_play_at(&"bounce", pos, lerpf(0.12, 1.0, strength), lerpf(0.92, 1.08, strength))


func play_net_cord(pos: Vector3) -> void:
	_play_at(&"net_cord", pos, 0.8, 1.0)


func play_net_stop(pos: Vector3) -> void:
	_play_at(&"net_stop", pos, 0.7, 1.0)


func play_post(pos: Vector3) -> void:
	_play_at(&"post", pos, 0.75, 1.0)


func play_fence(pos: Vector3, impact_speed: float) -> void:
	var speed: float = absf(impact_speed)
	if speed < FENCE_MIN_SPEED:
		return
	var strength: float = clampf(speed / FENCE_FULL_SPEED, 0.0, 1.0)
	_play_at(&"fence", pos, lerpf(0.2, 1.0, strength), lerpf(0.95, 1.05, strength))


func play_body(pos: Vector3) -> void:
	_play_at(&"body", pos, 0.8, 1.0)


func play_call(kind: StringName) -> void:
	var stream := get_stream(StringName("call_" + String(kind)))
	if stream == null or _call_player == null:
		return
	_call_player.stream = stream
	_call_player.volume_db = linear_to_db(0.7)
	_call_player.play()
	if speak_calls and CALL_TEXT.has(kind):
		_speak(CALL_TEXT[kind])


func set_rally_length(hits: int) -> void:
	var t: float = clampf(float(maxi(hits, 0)) / float(CROWD_FULL_RALLY), 0.0, 1.0)
	
	_crowd_target_db = lerpf(CROWD_QUIET_DB, CROWD_LOUD_DB, t * t * (3.0 - 2.0 * t))


func applause(strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	if s <= 0.01 or _applause_player == null:
		return
	_applause_player.volume_db = linear_to_db(lerpf(0.2, 0.9, s))
	_applause_player.pitch_scale = lerpf(1.06, 0.96, s)
	_applause_player.play()


func _play_at(sound: StringName, pos: Vector3, gain: float, pitch: float) -> void:
	if _pool.is_empty():
		return
	var player := _pool[_next_player]
	_next_player = (_next_player + 1) % _pool.size()
	player.stream = get_stream(sound)
	player.global_position = pos if is_inside_tree() else Vector3.ZERO
	player.volume_db = linear_to_db(maxf(gain, 0.001))
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()




func _speak(text: String) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)):
		return
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		var all_voices: Array[Dictionary] = DisplayServer.tts_get_voices()
		if all_voices.is_empty():
			return
		voices.append(String(all_voices[0].get("id", "")))
	if voices[0].is_empty():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, voices[0], 70, 1.0, 1.05)


static func library() -> Dictionary:
	if _library.is_empty():
		_library = _build_library()
	return _library


static func _build_library() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = NOISE_SEED
	var lib := {}
	lib[&"hit_clean"] = _to_wav(_racket(rng, true))
	lib[&"hit_mishit"] = _to_wav(_racket(rng, false))
	lib[&"bounce"] = _to_wav(_thud(rng, 0.13, 150.0, 0.35, 0.028))
	lib[&"body"] = _to_wav(_thud(rng, 0.11, 95.0, 0.12, 0.035))
	lib[&"net_cord"] = _to_wav(_net_cord(rng))
	lib[&"net_stop"] = _to_wav(_rustle(rng, 0.28))
	lib[&"post"] = _to_wav(_metal(rng))
	lib[&"fence"] = _to_wav(_rattle(rng))
	lib[&"call_out"] = _to_wav(_chime([880.0, 587.3], 0.16))
	lib[&"call_fault"] = _to_wav(_buzz(233.1, 0.3))
	lib[&"call_let"] = _to_wav(_chime([659.3, 659.3], 0.12))
	lib[&"call_point"] = _to_wav(_chime([987.8], 0.22))
	lib[&"call_game"] = _to_wav(_chime([659.3, 987.8], 0.15))
	lib[&"call_set"] = _to_wav(_chime([523.3, 659.3, 784.0], 0.13))
	lib[&"call_match"] = _to_wav(_chime([523.3, 659.3, 784.0, 1046.5], 0.14))
	lib[&"call_serve_ready"] = _to_wav(_chime([1318.5], 0.08))
	var crowd := _to_wav(_crowd(rng, 1.6))
	crowd.loop_mode = AudioStreamWAV.LOOP_FORWARD
	crowd.loop_begin = 0
	crowd.loop_end = crowd.data.size() / 2
	lib[&"crowd"] = crowd
	lib[&"applause"] = _to_wav(_applause(rng, 1.1))
	return lib


static func _frames(seconds: float) -> int:
	return int(seconds * MIX_RATE)




static func _racket(rng: RandomNumberGenerator, clean: bool) -> PackedFloat32Array:
	var n := _frames(0.12 if clean else 0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var f1: float = 1150.0 if clean else 420.0
	var f2: float = 2350.0 if clean else 690.0
	var tone_decay: float = exp(-dt / (0.018 if clean else 0.045))
	var click_decay: float = exp(-dt / 0.004)
	var tone_env: float = 1.0
	var click_env: float = 1.0
	var lp: float = 0.0
	var lp_a: float = 0.6 if clean else 0.25
	for i in range(n):
		var t: float = float(i) * dt
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp += lp_a * (noise - lp)
		var tone: float = sin(TAU * f1 * t) + 0.5 * sin(TAU * f2 * t)
		if not clean:
			
			tone = clampf(tone * 2.2, -1.0, 1.0) * 0.8 + 0.3 * sin(TAU * 131.0 * t)
		out[i] = tone * tone_env * 0.7 + lp * click_env * (1.0 if clean else 0.6)
		tone_env *= tone_decay
		click_env *= click_decay
	return out


static func _thud(rng: RandomNumberGenerator, seconds: float, freq: float,
		noise_mix: float, decay_s: float) -> PackedFloat32Array:
	var n := _frames(seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var decay: float = exp(-dt / decay_s)
	var env: float = 1.0
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		
		var f: float = freq * (0.7 + 0.3 * env)
		phase += TAU * f * dt
		lp += 0.18 * (rng.randf_range(-1.0, 1.0) - lp)
		out[i] = (sin(phase) + lp * noise_mix * 3.0) * env
		env *= decay
	return out


static func _net_cord(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := _frames(0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var decay: float = exp(-dt / 0.03)
	var env: float = 1.0
	var bp_low: float = 0.0
	var bp_high: float = 0.0
	for i in range(n):
		var t: float = float(i) * dt
		var noise: float = rng.randf_range(-1.0, 1.0)
		bp_low += 0.35 * (noise - bp_low)
		bp_high += 0.05 * (bp_low - bp_high)
		out[i] = ((bp_low - bp_high) * 1.4 + 0.6 * sin(TAU * 210.0 * t)) * env
		env *= decay
	return out


static func _rustle(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var n := _frames(seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) * dt
		var env: float = minf(t / 0.012, 1.0) * exp(-t / 0.07)
		lp += 0.12 * (rng.randf_range(-1.0, 1.0) - lp)
		out[i] = (lp * 2.5 + 0.4 * sin(TAU * 85.0 * t)) * env
	return out



static func _metal(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := _frames(0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var partials: Array[float] = [1840.0, 2710.0, 4130.0, 5270.0]
	var decays: Array[float] = [0.16, 0.11, 0.07, 0.04]
	for i in range(n):
		var t: float = float(i) * dt
		var s: float = 0.0
		for k in range(partials.size()):
			s += sin(TAU * partials[k] * t) * exp(-t / decays[k]) / float(k + 1)
		s += rng.randf_range(-1.0, 1.0) * exp(-t / 0.003) * 0.8
		out[i] = s
	return out



static func _rattle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := _frames(0.38)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var click_env: float = 0.0
	var click_decay: float = exp(-dt / 0.002)
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) * dt
		var overall: float = exp(-t / 0.11)
		if rng.randf() < 0.004 * overall + 0.0004:
			click_env = rng.randf_range(0.4, 1.0)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var hp: float = noise - hp_prev
		hp_prev = noise
		out[i] = (hp * click_env * 0.7 + sin(TAU * 120.0 * t) * exp(-t / 0.02)) * overall
		click_env *= click_decay
	return out



static func _chime(notes: Array, note_seconds: float) -> PackedFloat32Array:
	var note_frames := _frames(note_seconds)
	var tail := _frames(0.12)
	var n := note_frames * notes.size() + tail
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	for k in range(notes.size()):
		var f: float = float(notes[k])
		var start: int = k * note_frames
		for j in range(n - start):
			var t: float = float(j) * dt
			var env: float = minf(t / 0.005, 1.0) * exp(-t / (note_seconds * 0.9))
			if t > 0.01 and env < 0.001:
				break
			out[start + j] += (sin(TAU * f * t) + 0.25 * sin(TAU * 2.0 * f * t)) * env
	return out


static func _buzz(freq: float, seconds: float) -> PackedFloat32Array:
	var n := _frames(seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	for i in range(n):
		var t: float = float(i) * dt
		var env: float = minf(t / 0.01, 1.0) * minf((seconds - t) / 0.05, 1.0)
		var s: float = sin(TAU * freq * t) + 0.45 * sin(TAU * 2.0 * freq * t) \
				+ 0.25 * sin(TAU * 3.0 * freq * t)
		out[i] = s * env
	return out





static func _crowd(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var n := _frames(seconds)
	var fade := _frames(0.08)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n + fade):
		var u: float = float(i) / float(n)
		lp1 += 0.08 * (rng.randf_range(-1.0, 1.0) - lp1)
		lp2 += 0.08 * (lp1 - lp2)
		var swell: float = 0.75 + 0.15 * sin(TAU * 2.0 * u) + 0.1 * sin(TAU * 5.0 * u + 1.3)
		raw[i] = lp2 * swell
	var out := raw.slice(0, n)
	for j in range(fade):
		var w: float = float(j) / float(fade)
		out[j] = raw[j] * w + raw[n + j] * (1.0 - w)
	return out


static func _applause(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var n := _frames(seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var dt: float = 1.0 / MIX_RATE
	var voices := 10
	var env_by_voice := PackedFloat32Array()
	env_by_voice.resize(voices)
	var decay: float = exp(-dt / 0.009)
	var bp_low: float = 0.0
	var bp_high: float = 0.0
	for i in range(n):
		var t: float = float(i) * dt
		var overall: float = minf(t / 0.05, 1.0) * exp(-t / (seconds * 0.45))
		var drive: float = 0.0
		for v in range(voices):
			
			if rng.randf() < 4.0 * dt:
				env_by_voice[v] = rng.randf_range(0.5, 1.0)
			drive += env_by_voice[v]
			env_by_voice[v] *= decay
		var noise: float = rng.randf_range(-1.0, 1.0)
		bp_low += 0.5 * (noise - bp_low)
		bp_high += 0.06 * (bp_low - bp_high)
		out[i] = (bp_low - bp_high) * drive * overall
	return out


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak: float = 0.0
	for sample in samples:
		peak = maxf(peak, absf(sample))
	var scale: float = PEAK / peak if peak > 0.0 else 0.0
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in range(samples.size()):
		pcm.encode_s16(i * 2, int(round(samples[i] * scale * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm
	return wav
