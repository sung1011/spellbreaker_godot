extends Node
## Multi-Layered Procedural Foley SFX Synthesizer (Project Spellbreaker v1.1)
## Generates punchy transient + sub-bass + harmonic resonance WAV buffers in memory (zero external files, WebGL2 safe).

const SAMPLE_RATE := 22050
const POOL_SIZE := 14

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


func get_headroom_trim_db(active_voices: int) -> float:
	if active_voices <= 2:
		return 0.0
	return -minf(6.0, float(active_voices - 2) * 1.6)


func play_pitched(sfx_name: StringName, base_pitch: float, pitch_jitter: float = 0.03, volume_offset_db: float = 0.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var active_voices := 0
	for p: AudioStreamPlayer in _players:
		if p.playing:
			active_voices += 1
	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	player.stream = _streams[sfx_name]
	player.pitch_scale = clampf(base_pitch + randf_range(-pitch_jitter, pitch_jitter), 0.4, 2.2)
	player.volume_db = -8.0 + volume_offset_db + get_headroom_trim_db(active_voices)
	player.play()


func _build_default_sounds() -> void:
	_streams[&"shoot"] = _make_plasma_shot()
	_streams[&"charge"] = _make_dash_whoosh()
	_streams[&"kick"] = _make_kick_slash()
	_streams[&"interrupt"] = _make_interrupt_shatter()
	_streams[&"last_second_interrupt"] = _make_last_sec_bell()
	_streams[&"cast_interruptible"] = _make_chime(0.24, 587.33, 880.0, 0.36)
	_streams[&"cast_uninterruptible"] = _make_heavy_warning()
	_streams[&"stun"] = _make_shockwave_boom()
	_streams[&"stagger_break"] = _make_stagger_shatter()
	_streams[&"hit"] = _make_hit_confirm()
	_streams[&"player_hurt"] = _make_player_hurt()
	_streams[&"laser"] = _make_sweep(0.32, 340.0, 220.0, 0.45, 0.22)
	_streams[&"boss_defeat"] = _make_chime(0.62, 440.0, 1320.0, 0.56)
	_streams[&"boss_finisher"] = _make_boss_finisher()
	_streams[&"ui_hover"] = _make_ui_tick(0.032, 1180.0, 0.22)
	_streams[&"ui_click"] = _make_ui_tick(0.065, 840.0, 0.34)
	_streams[&"skill_ready"] = _make_chime(0.16, 1046.5, 1567.98, 0.24)
	_streams[&"perfect_dash"] = _make_perfect_dash_warp()
	_streams[&"rail_shot"] = _make_rail_cannon()
	_streams[&"boss_intro"] = _make_boss_intro_horn()
	_streams[&"grade_stamp"] = _make_grade_stamp()


func _make_plasma_shot() -> AudioStreamWAV:
	# Crisp transient snap + tight plasma chirp + subtle low kick
	var duration := 0.085
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var sub_phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var freq := lerpf(1350.0, 280.0, pow(t, 0.65))
		phase += TAU * freq / float(SAMPLE_RATE)
		sub_phase += TAU * lerpf(220.0, 95.0, t) / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.9)
		var click := randf_range(-1.0, 1.0) * pow(1.0 - t, 8.0) * 0.45
		var body := (sin(phase) * 0.65 + sin(phase * 2.0) * 0.20) * env * 0.42
		var thump := sin(sub_phase) * pow(1.0 - t, 3.5) * 0.28
		var s := clampf(click + body + thump, -1.0, 1.0)
		_write_pcm(data, i, s)
	return _pack_wav(data)


func _make_hit_confirm() -> AudioStreamWAV:
	# Tactile short punch + crisp metallic tick (makes rapid fire hits super satisfying)
	var duration := 0.062
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var freq := lerpf(360.0, 110.0, pow(t, 0.7))
		phase += TAU * freq / float(SAMPLE_RATE)
		var punch := sin(phase) * pow(1.0 - t, 2.2) * 0.46
		var crack := randf_range(-1.0, 1.0) * pow(1.0 - t, 6.0) * 0.34
		var ping := sin(TAU * 1680.0 * (float(i) / float(SAMPLE_RATE))) * pow(1.0 - t, 5.0) * 0.16
		_write_pcm(data, i, clampf(punch + crack + ping, -1.0, 1.0))
	return _pack_wav(data)


func _make_kick_slash() -> AudioStreamWAV:
	# Kinetic air-rip whoosh + crisp sub punch
	var duration := 0.13
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var freq := lerpf(580.0, 115.0, pow(t, 0.75))
		phase += TAU * freq / float(SAMPLE_RATE)
		var raw_n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_n, 0.32)
		var whoosh := lp * sin(t * PI) * 0.55
		var punch := sin(phase) * pow(1.0 - t, 2.0) * 0.52
		_write_pcm(data, i, clampf(whoosh + punch, -1.0, 1.0))
	return _pack_wav(data)


func _make_dash_whoosh() -> AudioStreamWAV:
	var duration := 0.18
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var freq := lerpf(210.0, 880.0, pow(t, 0.6))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25 + 0.35 * t)
		var env := pow(1.0 - t, 1.4) * clampf(t * 14.0, 0.0, 1.0)
		var s := (sin(phase) * 0.42 + lp * 0.48) * env * 0.85
		_write_pcm(data, i, clampf(s, -1.0, 1.0))
	return _pack_wav(data)


func _make_shockwave_boom() -> AudioStreamWAV:
	# Deep arcane shockwave bass drop + resonant crystal wash
	var duration := 0.34
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var freq := lerpf(240.0, 46.0, pow(t, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var sub := sin(phase) * pow(1.0 - t, 1.7) * 0.68
		var crack := randf_range(-1.0, 1.0) * pow(1.0 - t, 5.0) * 0.40
		var ring := (sin(TAU * 493.88 * time_s) + sin(TAU * 739.99 * time_s)) * 0.16 * pow(1.0 - t, 1.4)
		_write_pcm(data, i, clampf(sub + crack + ring, -1.0, 1.0))
	return _pack_wav(data)


func _make_stagger_shatter() -> AudioStreamWAV:
	# Dramatic glass/armor shatter + triumphant golden major chord
	var duration := 0.48
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		phase += TAU * lerpf(190.0, 52.0, t) / float(SAMPLE_RATE)
		var bass := sin(phase) * pow(1.0 - t, 2.0) * 0.56
		var shimmer := (sin(TAU * 523.25 * time_s) + sin(TAU * 659.25 * time_s) + sin(TAU * 783.99 * time_s) + sin(TAU * 1046.5 * time_s)) * 0.17 * pow(1.0 - t, 1.2)
		var shatter := randf_range(-1.0, 1.0) * pow(1.0 - t, 4.5) * 0.44
		_write_pcm(data, i, clampf((bass + shimmer + shatter) * 0.9, -1.0, 1.0))
	return _pack_wav(data)


func _make_last_sec_bell() -> AudioStreamWAV:
	# Iconic heroic golden bell chime for Last-Second Interrupt!
	var duration := 0.46
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.25)
		var sig := (sin(TAU * 880.0 * time_s) * 0.45 + sin(TAU * 1318.5 * time_s) * 0.35 + sin(TAU * 1760.0 * time_s) * 0.28 + sin(TAU * 2637.0 * time_s) * 0.14)
		_write_pcm(data, i, clampf(sig * env * 0.62, -1.0, 1.0))
	return _pack_wav(data)


func _make_heavy_warning() -> AudioStreamWAV:
	var duration := 0.30
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.3)
		var sig := sin(TAU * 145.0 * time_s) * 0.55 + sin(TAU * 218.0 * time_s) * 0.30 + sin(TAU * 108.0 * time_s) * 0.35
		_write_pcm(data, i, clampf(sig * env * 0.52, -1.0, 1.0))
	return _pack_wav(data)


func _make_player_hurt() -> AudioStreamWAV:
	var duration := 0.24
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		phase += TAU * lerpf(210.0, 54.0, pow(t, 0.7)) / float(SAMPLE_RATE)
		var thud := sin(phase) * pow(1.0 - t, 1.8) * 0.68
		var grit := randf_range(-1.0, 1.0) * pow(1.0 - t, 3.8) * 0.42
		_write_pcm(data, i, clampf(thud + grit, -1.0, 1.0))
	return _pack_wav(data)


func _make_ui_tick(duration: float, freq: float, amp: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 2.8)
		var sig := sin(TAU * freq * time_s) * 0.7 + sin(TAU * freq * 1.5 * time_s) * 0.3
		_write_pcm(data, i, clampf(sig * env * amp, -1.0, 1.0))
	return _pack_wav(data)


func _make_perfect_dash_warp() -> AudioStreamWAV:
	# Crystalline time-warp shimmer + airy reverse-whoosh snap (Hades / Bayonetta feel)
	var duration := 0.34
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var freq := lerpf(320.0, 1480.0, pow(t, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.35) * clampf(t * 22.0, 0.0, 1.0)
		var bell := (sin(TAU * 1046.5 * time_s) * 0.35 + sin(TAU * 1567.98 * time_s) * 0.25) * pow(1.0 - t, 1.5)
		var warp := sin(phase) * 0.38 * env
		_write_pcm(data, i, clampf((warp + bell) * 0.85, -1.0, 1.0))
	return _pack_wav(data)


func _make_rail_cannon() -> AudioStreamWAV:
	# Mega Man X charged rail-cannon punch: deep sub boom + crackling laser discharge
	var duration := 0.26
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var sub_p := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		phase += TAU * lerpf(1850.0, 220.0, pow(t, 0.5)) / float(SAMPLE_RATE)
		sub_p += TAU * lerpf(165.0, 48.0, pow(t, 0.65)) / float(SAMPLE_RATE)
		var boom := sin(sub_p) * pow(1.0 - t, 1.7) * 0.64
		var beam := (sin(phase) * 0.5 + sin(phase * 2.0) * 0.25) * pow(1.0 - t, 1.4) * 0.42
		var snap := randf_range(-1.0, 1.0) * pow(1.0 - t, 6.0) * 0.45
		_write_pcm(data, i, clampf((boom + beam + snap) * 0.9, -1.0, 1.0))
	return _pack_wav(data)


func _make_boss_intro_horn() -> AudioStreamWAV:
	# Deep gothic cathedral brass horn + fifth resonance
	var duration := 0.78
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var attack := clampf(t * 7.0, 0.0, 1.0)
		var release := pow(maxf(0.0, 1.0 - maxf(0.0, t - 0.35) / 0.65), 1.4)
		var env := attack * release
		var root := 73.42 # D2
		var horn := sin(TAU * root * time_s) * 0.45 + sin(TAU * root * 2.0 * time_s) * 0.32 + sin(TAU * root * 3.0 * time_s) * 0.22 + sin(TAU * root * 4.0 * time_s) * 0.12
		_write_pcm(data, i, clampf(horn * env * 0.72, -1.0, 1.0))
	return _pack_wav(data)


func _make_grade_stamp() -> AudioStreamWAV:
	# Heavy tactile slam + resonant triumph ping for S/A/B/C rank stamp!
	var duration := 0.36
	var n := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(maxi(1, n - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		phase += TAU * lerpf(160.0, 42.0, pow(t, 0.6)) / float(SAMPLE_RATE)
		var slam := sin(phase) * pow(1.0 - t, 2.2) * 0.68
		var grit := randf_range(-1.0, 1.0) * pow(1.0 - t, 7.0) * 0.42
		var ping := sin(TAU * 1318.5 * time_s) * pow(1.0 - t, 1.4) * 0.22
		_write_pcm(data, i, clampf(slam + grit + ping, -1.0, 1.0))
	return _pack_wav(data)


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
		_write_pcm(data, i, sample)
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
		_write_pcm(data, i, clampf(sig * env * amp, -1.0, 1.0))
	return _pack_wav(data)


func _make_interrupt_shatter() -> AudioStreamWAV:
	var duration := 0.36
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var punch_env := pow(1.0 - t, 2.4)
		var ring_env := pow(1.0 - t, 1.15)
		var bass := sin(TAU * lerpf(195.0, 56.0, t) * time_s) * punch_env * 0.62
		var chord := (sin(TAU * 659.25 * time_s) + sin(TAU * 987.77 * time_s) + sin(TAU * 1318.5 * time_s)) * 0.24 * ring_env
		var shatter := randf_range(-1.0, 1.0) * pow(1.0 - t, 3.8) * 0.48
		_write_pcm(data, i, clampf((bass + chord + shatter) * 0.88, -1.0, 1.0))
	return _pack_wav(data)


func _make_boss_finisher() -> AudioStreamWAV:
	var duration := 0.78
	var frame_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frame_count * 2)
	for i in frame_count:
		var t := float(i) / float(maxi(1, frame_count - 1))
		var time_s := float(i) / float(SAMPLE_RATE)
		var sub_env := pow(1.0 - t, 1.7)
		var sub := sin(TAU * lerpf(145.0, 38.0, t) * time_s) * sub_env * 0.62
		var chord_env := clampf(t * 6.0, 0.0, 1.0) * pow(1.0 - t, 1.05)
		var chord := (sin(TAU * 440.0 * time_s) + sin(TAU * 554.37 * time_s) + sin(TAU * 659.25 * time_s) + sin(TAU * 880.0 * time_s)) * 0.17 * chord_env
		_write_pcm(data, i, clampf((sub + chord) * 0.92, -1.0, 1.0))
	return _pack_wav(data)


func _write_pcm(data: PackedByteArray, idx: int, sample: float) -> void:
	var pcm := int(clampf(sample, -1.0, 1.0) * 32767.0)
	data[idx * 2] = pcm & 0xFF
	data[idx * 2 + 1] = (pcm >> 8) & 0xFF


func _pack_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
