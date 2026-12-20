extends Node
## Dynamic procedural synthwave / dark-sanctum BGM synthesizer with Boss Phase intensity layers.
## Pre-bakes clean seamless loopable PCM WAV buffers (zero runtime audio glitches, headless-safe).

const SAMPLE_RATE := 22050

var muted: bool = false
var current_intensity: int = 0  # 0 = Lobby/Calm, 1 = Combat P1, 2 = Boss P2, 3 = Boss P3 Climax

var _player: AudioStreamPlayer
var _loops: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = -14.0
	add_child(_player)

	# Pre-bake compact seamless 4-bar synth loops for each intensity layer
	_loops[0] = _bake_loop(0)
	_loops[1] = _bake_loop(1)
	_loops[2] = _bake_loop(2)
	_loops[3] = _bake_loop(3)

	GameEvents.arena_phase_changed.connect(func(phase: int) -> void:
		set_intensity(clampi(phase, 1, 3))
	)


func set_intensity(level: int) -> void:
	var clamped := clampi(level, 0, 3)
	if clamped == current_intensity and _player.playing:
		return
	current_intensity = clamped
	if muted:
		return
	_start_current_loop()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		_player.stop()
	else:
		_start_current_loop()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func _start_current_loop() -> void:
	if _player == null or muted:
		return
	var stream: AudioStreamWAV = _loops.get(current_intensity, null)
	if stream == null:
		return
	_player.stream = stream
	_player.play()


func _bake_loop(intensity: int) -> AudioStreamWAV:
	# 16 sixteenth-note steps per bar; tempo scales smoothly with phase intensity
	var bpm := 104.0 if intensity == 0 else (124.0 if intensity == 1 else (136.0 if intensity == 2 else 150.0))
	var step_dur := 60.0 / bpm / 4.0
	var total_steps := 32  # 2 seamless bars
	var duration := step_dur * float(total_steps)
	var sample_count := int(roundf(duration * float(SAMPLE_RATE)))

	var data := PackedByteArray()
	data.resize(sample_count * 2)

	# Dark D-minor / Phrygian bass & arpeggio pattern (Hz)
	var bass_notes: Array[float] = [73.42, 73.42, 87.31, 82.41]  # D2, D2, F2, E2
	var arp_notes: Array[float] = [293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 329.63, 440.00]
	var high_notes: Array[float] = [587.33, 659.25, 698.46, 880.00]

	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var step_f := t / step_dur
		var step_idx := int(floorf(step_f)) % total_steps
		var step_frac := fmod(step_f, 1.0)
		var bar_q := (step_idx / 8) % bass_notes.size()

		# Sub/saw bass pulse
		var bass_freq: float = bass_notes[bar_q]
		var bass_env := clampf(1.0 - step_frac * 0.65, 0.15, 1.0)
		var bass := (sin(TAU * bass_freq * t) * 0.65 + (2.0 * fmod(bass_freq * t, 1.0) - 1.0) * 0.25) * bass_env * 0.28

		var mix := bass

		# Layer 1+: Driving 16th-note arpeggio + kick pulse on beats
		if intensity >= 1:
			var arp_freq: float = arp_notes[step_idx % arp_notes.size()]
			var arp_env := pow(maxf(0.0, 1.0 - step_frac), 2.2)
			var arp := sin(TAU * arp_freq * t) * arp_env * 0.16
			mix += arp

			if step_idx % 4 == 0:
				var kick_f := lerpf(135.0, 44.0, clampf(step_frac * 3.0, 0.0, 1.0))
				var kick_env := pow(maxf(0.0, 1.0 - step_frac * 2.5), 2.0)
				mix += sin(TAU * kick_f * t) * kick_env * 0.30

		# Layer 2+: High sanctum lead accent + crisp offbeat pulse
		if intensity >= 2 and step_idx % 2 == 1:
			var lead_freq: float = high_notes[(step_idx / 2) % high_notes.size()]
			var lead_env := pow(maxf(0.0, 1.0 - step_frac), 2.8)
			mix += sin(TAU * lead_freq * t) * lead_env * 0.11

		# Layer 3: Climax double-time tension shimmer
		if intensity >= 3:
			var shimmer_freq: float = high_notes[step_idx % high_notes.size()] * 1.5
			var shimmer_env := pow(maxf(0.0, 1.0 - step_frac), 3.0)
			mix += sin(TAU * shimmer_freq * t) * shimmer_env * 0.09

		# Soft clip & 16-bit PCM encode
		var sample_clamped := clampf(mix, -0.95, 0.95)
		var pcm := int(roundf(sample_clamped * 32767.0))
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = data
	return wav
