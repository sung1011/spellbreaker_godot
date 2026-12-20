extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 10

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.volume_db = -8.0
		add_child(player)
		_players.append(player)
	_build_default_sounds()


func play(sfx_name: StringName, pitch_jitter: float = 0.05, volume_offset_db: float = 0.0) -> void:
	play_pitched(sfx_name, 1.0, pitch_jitter, volume_offset_db)


func play_pitched(sfx_name: StringName, base_pitch: float, pitch_jitter: float = 0.03, volume_offset_db: float = 0.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	player.stream = _streams[sfx_name]
	player.pitch_scale = clampf(base_pitch + randf_range(-pitch_jitter, pitch_jitter), 0.4, 2.2)
	player.volume_db = -8.0 + volume_offset_db
	player.play()


func _build_default_sounds() -> void:
	_streams[&"shoot"] = _make_sweep(0.075, 920.0, 290.0, 0.35, 0.05)
	_streams[&"charge"] = _make_sweep(0.16, 220.0, 740.0, 0.45, 0.22)
	_streams[&"kick"] = _make_sweep(0.09, 440.0, 140.0, 0.45, 0.3)
	_streams[&"interrupt"] = _make_interrupt_shatter()
	_streams[&"last_second_interrupt"] = _make_chime(0.42, 880.0, 1760.0, 0.52)
	_streams[&"cast_interruptible"] = _make_chime(0.24, 587.33, 880.0, 0.35)
	_streams[&"cast_uninterruptible"] = _make_sweep(0.28, 175.0, 110.0, 0.48, 0.15)
	_streams[&"stun"] = _make_sweep(0.26, 520.0, 95.0, 0.55, 0.25)
	_streams[&"stagger_break"] = _make_chime(0.42, 330.0, 990.0, 0.55)
	_streams[&"hit"] = _make_sweep(0.055, 280.0, 120.0, 0.3, 0.28)
	_streams[&"player_hurt"] = _make_sweep(0.22, 190.0, 65.0, 0.6, 0.35)
	_streams[&"laser"] = _make_sweep(0.32, 320.0, 260.0, 0.4, 0.18)
	_streams[&"boss_defeat"] = _make_chime(0.6, 440.0, 1320.0, 0.55)
	_streams[&"boss_finisher"] = _make_boss_finisher()


func _make_sweep(duration: float, freq_start: float, freq_end: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	var phase := 0.0
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.5)
		var tone := sin(phase)
		var noise := randf_range(-1.0, 1.0)
		var sample := clampf((tone * (1.0 - noise_mix) + noise * noise_mix) * env * amp, -1.0, 1.0)
		var pcm := int(sample * 32767.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	return _pack_wav(data)


func _make_chime(duration: float, freq_a: float, freq_b: float, amp: float) -> AudioStreamWAV:
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var env := pow(1.0 - t, 1.3)
		var time_s := float(i) / float(SAMPLE_RATE)
		var sig := 0.6 * sin(TAU * freq_a * time_s) + 0.4 * sin(TAU * freq_b * time_s)
		var sample := clampf(sig * env * amp, -1.0, 1.0)
		var pcm := int(sample * 32767.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	return _pack_wav(data)


func _make_interrupt_shatter() -> AudioStreamWAV:
	var duration := 0.34
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var punch_env := pow(1.0 - t, 2.6)
		var ring_env := pow(1.0 - t, 1.2)
		var bass := sin(TAU * lerpf(180.0, 60.0, t) * time_s) * punch_env * 0.55
		var chord := (sin(TAU * 659.25 * time_s) + sin(TAU * 987.77 * time_s) + sin(TAU * 1318.5 * time_s)) * 0.22 * ring_env
		var shatter := randf_range(-1.0, 1.0) * pow(1.0 - t, 4.0) * 0.45
		var sample := clampf((bass + chord + shatter) * 0.85, -1.0, 1.0)
		var pcm := int(sample * 32767.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	return _pack_wav(data)


func _make_boss_finisher() -> AudioStreamWAV:
	var duration := 0.72
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var sub_env := pow(1.0 - t, 1.8)
		var sub := sin(TAU * lerpf(135.0, 42.0, t) * time_s) * sub_env * 0.58
		var chord_env := clampf(t * 6.0, 0.0, 1.0) * pow(1.0 - t, 1.1)
		var chord := (sin(TAU * 440.0 * time_s) + sin(TAU * 554.37 * time_s) + sin(TAU * 659.25 * time_s) + sin(TAU * 880.0 * time_s)) * 0.16 * chord_env
		var sample := clampf((sub + chord) * 0.9, -1.0, 1.0)
		var pcm := int(sample * 32767.0)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	return _pack_wav(data)


func _pack_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
