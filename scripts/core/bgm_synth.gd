extends Node
## Dynamic Gothic-Arcane BGM Synthesizer (v1.2):
## Multi-voice procedural pipe organ + atmospheric minor pad + driving synth bass + kick/snare/hi-hat + lead arp,
## with 6 distinct Boss-specific musical themes (Default, Void, Vaelk, Ragg, Twins, Archon) and 4 intensity layers.
## Pre-bakes default layers (0..3) at startup and lazy-caches Boss themes on demand (zero runtime glitches, headless-safe).

const SAMPLE_RATE := 22050
const BASE_VOLUME_DB := -13.5

const THEME_DEFS := {
	&"default": {
		"bpm": [104.0, 124.0, 136.0, 150.0],
		"bass": [73.42, 73.42, 87.31, 82.41],  # D2, D2, F2, E2 (D Phrygian)
		"chords": [
			[146.83, 174.61, 220.00],  # Dm
			[146.83, 174.61, 220.00],  # Dm
			[174.61, 220.00, 261.63],  # F
			[155.56, 196.00, 233.08],  # Eb (Phrygian bII)
		],
		"arp": [293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 311.13, 440.00],
		"lead": [587.33, 622.25, 698.46, 880.00, 698.46, 622.25, 587.33, 523.25],
	},
	&"void": {
		"bpm": [100.0, 120.0, 134.0, 148.0],
		"bass": [69.30, 73.42, 69.30, 65.41],  # C#2, D2, C#2, C2 (Dark Locrian)
		"chords": [
			[138.59, 164.81, 196.00],  # C#dim
			[146.83, 174.61, 220.00],  # Dm
			[138.59, 164.81, 207.65],  # C#m
			[130.81, 155.56, 196.00],  # Cm
		],
		"arp": [277.18, 329.63, 392.00, 466.16, 392.00, 329.63, 293.66, 392.00],
		"lead": [554.37, 587.33, 659.25, 783.99, 659.25, 587.33, 554.37, 493.88],
	},
	&"vaelk": {
		"bpm": [106.0, 128.0, 140.0, 154.0],
		"bass": [73.42, 87.31, 98.00, 82.41],  # D2, F2, G2, E2 (Cathedral Crusade)
		"chords": [
			[146.83, 174.61, 220.00],  # Dm
			[174.61, 220.00, 261.63],  # F
			[196.00, 233.08, 293.66],  # Gm
			[164.81, 207.65, 246.94],  # E7/A-leading
		],
		"arp": [293.66, 440.00, 523.25, 587.33, 554.37, 440.00, 349.23, 440.00],
		"lead": [587.33, 698.46, 880.00, 830.61, 880.00, 698.46, 659.25, 554.37],
	},
	&"ragg": {
		"bpm": [108.0, 132.0, 146.0, 158.0],
		"bass": [82.41, 87.31, 82.41, 73.42],  # E2, F2, E2, D2 (E Phrygian Dominant)
		"chords": [
			[164.81, 207.65, 246.94],  # E major (Phrygian Dom)
			[174.61, 220.00, 261.63],  # F major
			[164.81, 207.65, 246.94],  # E major
			[146.83, 174.61, 220.00],  # Dm
		],
		"arp": [329.63, 349.23, 415.30, 493.88, 415.30, 349.23, 329.63, 293.66],
		"lead": [659.25, 698.46, 830.61, 987.77, 830.61, 698.46, 659.25, 587.33],
	},
	&"twins": {
		"bpm": [104.0, 126.0, 138.0, 152.0],
		"bass": [110.00, 98.00, 87.31, 82.41],  # A2, G2, F2, E2 (Eclipse Counterpoint)
		"chords": [
			[220.00, 261.63, 329.63],  # Am
			[196.00, 246.94, 293.66],  # G
			[174.61, 220.00, 261.63],  # F
			[164.81, 207.65, 246.94],  # E
		],
		"arp": [440.00, 523.25, 659.25, 523.25, 392.00, 493.88, 587.33, 493.88],
		"lead": [880.00, 783.99, 698.46, 659.25, 783.99, 659.25, 587.33, 659.25],
	},
	&"archon": {
		"bpm": [112.0, 136.0, 150.0, 164.0],
		"bass": [92.50, 98.00, 110.00, 82.41],  # F#2, G2, A2, E2 (Celestial Climax)
		"chords": [
			[185.00, 220.00, 277.18],  # F#m
			[196.00, 246.94, 293.66],  # G
			[220.00, 261.63, 329.63],  # Am
			[185.00, 233.08, 277.18],  # F#maj tension
		],
		"arp": [369.99, 440.00, 554.37, 587.33, 554.37, 440.00, 392.00, 440.00],
		"lead": [739.99, 783.99, 880.00, 1108.73, 987.77, 880.00, 783.99, 739.99],
	},
}

var muted: bool = false
var current_intensity: int = 0  # 0 = Lobby/Calm, 1 = Combat P1, 2 = Boss P2, 3 = Boss P3 Climax
var current_theme: StringName = &"default"

var _player: AudioStreamPlayer
var _loops: Dictionary = {}        # Default theme loops 0..3 (kept for fast startup & API compatibility)
var _theme_loops: Dictionary = {}  # Lazy-cached Boss theme loops keyed by "%s_%d"
var _fade_timer: float = 0.0
var _fade_duration: float = 0.28
var _duck_db: float = 0.0
var _duck_timer: float = 0.0
var _duck_duration: float = 0.45


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = BASE_VOLUME_DB
	add_child(_player)

	# Pre-bake default theme across all 4 intensity layers
	for lvl in range(4):
		var wav := _bake_loop(lvl, &"default")
		_loops[lvl] = wav
		_theme_loops["default_%d" % lvl] = wav

	GameEvents.arena_phase_changed.connect(func(phase: int) -> void:
		set_intensity(clampi(phase, 1, 3))
		if phase >= 2:
			duck(-6.5, 0.55)
	)
	GameEvents.player_interrupt_succeeded.connect(func(_t: Node2D, _s: String) -> void:
		duck(-5.5, 0.34)
	)
	GameEvents.player_last_second_interrupt.connect(func(_t: Node2D, _s: String) -> void:
		duck(-7.5, 0.48)
	)
	GameEvents.encounter_cleared.connect(func(_n: String) -> void:
		duck(-8.0, 0.65)
	)


func _process(delta: float) -> void:
	if _player == null or muted:
		return
	var changed := false
	if _fade_timer > 0.0:
		_fade_timer = maxf(0.0, _fade_timer - delta)
		changed = true
	if _duck_timer > 0.0:
		_duck_timer = maxf(0.0, _duck_timer - delta)
		changed = true
	if changed:
		_player.volume_db = get_effective_volume_db()


func duck(amount_db: float = -7.5, duration: float = 0.45) -> void:
	_duck_db = minf(_duck_db if _duck_timer > 0.0 else 0.0, clampf(amount_db, -18.0, 0.0))
	_duck_duration = maxf(0.08, duration)
	_duck_timer = maxf(_duck_timer, _duck_duration)
	if _player != null and not muted:
		_player.volume_db = get_effective_volume_db()


func get_effective_volume_db() -> float:
	var vol := BASE_VOLUME_DB
	if _fade_timer > 0.0:
		var ft := 1.0 - (_fade_timer / maxf(0.01, _fade_duration))
		vol = lerpf(BASE_VOLUME_DB - 14.0, BASE_VOLUME_DB, ft)
	if _duck_timer > 0.0:
		var dt := clampf(_duck_timer / maxf(0.01, _duck_duration), 0.0, 1.0)
		vol += _duck_db * dt
	return vol


func set_boss_theme(theme_name: StringName) -> void:
	var resolved := theme_name if THEME_DEFS.has(theme_name) else &"default"
	if resolved == current_theme:
		return
	current_theme = resolved
	if muted:
		return
	_start_current_loop(true)


func set_intensity(level: int) -> void:
	var clamped := clampi(level, 0, 3)
	if clamped == current_intensity and _player.playing:
		return
	current_intensity = clamped
	if muted:
		return
	_start_current_loop(true)


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		_player.stop()
	else:
		_start_current_loop(false)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func _get_or_bake_stream(theme_name: StringName, intensity: int) -> AudioStreamWAV:
	var key := "%s_%d" % [String(theme_name), intensity]
	if _theme_loops.has(key):
		return _theme_loops[key] as AudioStreamWAV
	var wav := _bake_loop(intensity, theme_name)
	_theme_loops[key] = wav
	return wav


func _start_current_loop(smooth_fade: bool = true) -> void:
	if _player == null or muted:
		return
	var stream := _get_or_bake_stream(current_theme, current_intensity)
	if stream == null:
		return
	_player.stream = stream
	if smooth_fade:
		_fade_timer = _fade_duration
		_player.volume_db = BASE_VOLUME_DB - 14.0
	else:
		_fade_timer = 0.0
		_player.volume_db = BASE_VOLUME_DB
	_player.play()


func _bake_loop(intensity: int, theme_name: StringName = &"default") -> AudioStreamWAV:
	var def: Dictionary = THEME_DEFS.get(theme_name, THEME_DEFS[&"default"])
	var bpms: Array = def["bpm"]
	var bpm: float = float(bpms[clampi(intensity, 0, bpms.size() - 1)])
	var step_dur := 60.0 / bpm / 4.0
	var total_steps := 32  # 2 seamless high-energy bars (4 chords)
	var duration := step_dur * float(total_steps)
	var sample_count := int(roundf(duration * float(SAMPLE_RATE)))

	var data := PackedByteArray()
	data.resize(sample_count * 2)

	var bass_notes: Array = def["bass"]
	var chords: Array = def["chords"]
	var arp_notes: Array = def["arp"]
	var lead_notes: Array = def["lead"]
	var noise_seed: int = 1337 + intensity * 97 + String(theme_name).hash()

	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var step_f := t / step_dur
		var step_idx := int(floorf(step_f)) % total_steps
		var step_frac := fmod(step_f, 1.0)
		var bar_q := (step_idx / 8) % bass_notes.size()
		var chord: Array = chords[bar_q]

		# Deterministic lightweight white-noise PRNG for crisp snare & hi-hat
		noise_seed = (noise_seed * 1103515245 + 12345) & 0x7FFFFFFF
		var noise := (float(noise_seed & 0xFFFF) / 32768.0) - 1.0

		# 1. Gothic Cathedral Pipe Organ / Warm Atmospheric Pad (always active, richer harmonics)
		var c0: float = float(chord[0])
		var c1: float = float(chord[1])
		var c2: float = float(chord[2])
		var pad_sw := 0.85 + 0.15 * sin(TAU * t / duration * 2.0)
		var organ := (
			sin(TAU * c0 * t) * 0.42 +
			sin(TAU * c1 * t) * 0.30 +
			sin(TAU * c2 * t) * 0.28 +
			sin(TAU * (c0 * 2.0) * t) * 0.16 +
			sin(TAU * (c2 * 2.0) * t) * 0.08
		) * (0.20 if intensity == 0 else 0.14) * pad_sw

		# 2. Driving Sub + Grit Synth-Bass with 8th/16th rhythmic syncopation
		var bass_freq: float = float(bass_notes[bar_q])
		var bass_accent := 1.0 if (step_idx % 2 == 0 or intensity >= 2) else 0.48
		var bass_env := clampf(1.0 - step_frac * 0.72, 0.14, 1.0) * bass_accent
		var saw := 2.0 * fmod(bass_freq * t, 1.0) - 1.0
		var bass := (sin(TAU * bass_freq * t) * 0.62 + saw * 0.28 + sin(TAU * bass_freq * 2.0 * t) * 0.14) * bass_env * (0.22 if intensity == 0 else 0.28)

		var mix := organ + bass

		# 3. Intensity 0 subtle cathedral bell chime on downbeats
		if intensity == 0 and (step_idx % 8 == 0):
			var chime_f: float = float(arp_notes[(step_idx / 8) % arp_notes.size()])
			var chime_env := pow(maxf(0.0, 1.0 - step_frac * 0.55), 2.4)
			mix += (sin(TAU * chime_f * t) + 0.35 * sin(TAU * chime_f * 2.0 * t)) * chime_env * 0.12

		# 4. Intensity 1+: Harpsichord/Synth 16th Arpeggio + Punchy Kick/Snare/Hi-Hat
		if intensity >= 1:
			var arp_freq: float = float(arp_notes[step_idx % arp_notes.size()])
			var arp_env := pow(maxf(0.0, 1.0 - step_frac), 2.3)
			var arp_sig := sin(TAU * arp_freq * t) * 0.72 + sin(TAU * arp_freq * 2.0 * t) * 0.28
			mix += arp_sig * arp_env * 0.15

			# Kick on 4-on-the-floor + syncopated kick in Phase 2/3
			var is_kick := (step_idx % 4 == 0) or (intensity >= 2 and (step_idx == 14 or step_idx == 30))
			if is_kick:
				var kick_f := lerpf(142.0, 44.0, clampf(step_frac * 3.2, 0.0, 1.0))
				var kick_env := pow(maxf(0.0, 1.0 - step_frac * 2.4), 2.0)
				mix += sin(TAU * kick_f * t) * kick_env * 0.32

			# Snare backbeat on beats 2 & 4 (steps 4, 12, 20, 28)
			if step_idx % 8 == 4:
				var sn_env := pow(maxf(0.0, 1.0 - step_frac * 2.2), 2.2)
				mix += (noise * 0.65 + sin(TAU * 190.0 * t) * 0.35) * sn_env * 0.18

			# Crisp offbeat Hi-Hat (every odd 16th in P2/P3, every 8th offbeat in P1)
			var is_hat := (step_idx % 2 == 1) if intensity >= 2 else (step_idx % 4 == 2)
			if is_hat:
				var hat_env := pow(maxf(0.0, 1.0 - step_frac * 3.8), 2.6)
				mix += noise * hat_env * (0.08 if intensity >= 2 else 0.06)

		# 5. Intensity 2+: Soaring Gothic Counter-Melody Lead
		if intensity >= 2 and (step_idx % 2 == 0):
			var lead_freq: float = float(lead_notes[(step_idx / 2) % lead_notes.size()])
			var lead_env := pow(maxf(0.0, 1.0 - step_frac * 0.85), 1.9)
			var lead_sig := sin(TAU * lead_freq * t) * 0.68 + sin(TAU * lead_freq * 2.0 * t) * 0.22 + sin(TAU * lead_freq * 3.0 * t) * 0.10
			mix += lead_sig * lead_env * 0.13

		# 6. Intensity 3: Climax Double-Time Octave Shimmer + Urgent Pulse
		if intensity >= 3:
			var shim_freq: float = float(lead_notes[step_idx % lead_notes.size()]) * 1.5
			var shim_env := pow(maxf(0.0, 1.0 - step_frac), 2.8)
			mix += sin(TAU * shim_freq * t) * shim_env * 0.085

		# Micro-fade at loop edges (first/last 64 samples) for guaranteed zero-click loop seam
		var edge := 1.0
		if i < 64:
			edge = float(i) / 64.0
		elif i > sample_count - 65:
			edge = float(sample_count - 1 - i) / 64.0

		# Soft saturator + 16-bit PCM encode
		var driven := tanh(mix * 1.18) * 0.92 * edge
		var pcm := int(roundf(clampf(driven, -0.96, 0.96) * 32767.0))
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
