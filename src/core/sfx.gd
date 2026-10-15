extends Node
## Procedural audio. Every effect and both music loops are synthesised from code at
## startup, so the game ships without audio files. Music renders on a worker thread.

const RATE := 22050
enum W { SINE, SQUARE, TRI, SAW, NOISE }

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice = 0
var _last_played: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _music_index = 0
var _tracks: Dictionary = {}
var _wanted_track = ""
var _current_track = ""
var _task = -1
var _rendered: Dictionary = {}
var _mutex = Mutex.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_effects()
	for i in 12:
		var voice = AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		_voices.append(voice)
	for i in 2:
		var player = AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = -80.0
		add_child(player)
		_music.append(player)
	_task = WorkerThreadPool.add_task(_render_music)


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_mutex.lock()
		for key: String in _rendered:
			_tracks[key] = _stream(_rendered[key], true)
		_rendered.clear()
		_mutex.unlock()
		if _wanted_track != "":
			play_music(_wanted_track)


func has_cue(cue: String) -> bool:
	return _streams.has(cue)


func play(cue: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not _streams.has(cue):
		return
	var now = Time.get_ticks_msec()
	if now - int(_last_played.get(cue, -1000)) < 35:
		return
	_last_played[cue] = now
	var voice = _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	voice.stream = _streams[cue]
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()


func stop() -> void:
	for voice in _voices:
		voice.stop()


## Crossfades to "menu" or "match". Safe to call before the worker finishes.
func play_music(track: String) -> void:
	_wanted_track = track
	if not _tracks.has(track) or _current_track == track:
		return
	_current_track = track
	var old = _music[_music_index]
	_music_index = 1 - _music_index
	var fresh = _music[_music_index]
	fresh.stream = _tracks[track]
	fresh.pitch_scale = 1.0
	fresh.volume_db = -40.0
	fresh.play()
	var tween = create_tween().set_parallel(true)
	tween.tween_property(fresh, "volume_db", -6.0, 1.2)
	tween.tween_property(old, "volume_db", -80.0, 1.2)
	tween.chain().tween_callback(old.stop)


func set_music_tension(amount: float) -> void:
	_music[_music_index].pitch_scale = lerpf(1.0, 1.08, clampf(amount, 0.0, 1.0))


# ------------------------------------------------------------- synthesis ---

func _buf(seconds: float) -> PackedFloat32Array:
	var b = PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


static func _midi(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


## Adds one enveloped, optionally swept note to the buffer.
func _tone(b: PackedFloat32Array, start: float, duration: float, f0: float, f1: float, wave: int, volume: float, decay := 6.0, attack := 0.004, vibrato := 0.0) -> void:
	var first = int(start * RATE)
	var count = int(duration * RATE)
	var phase = 0.0
	var smooth = 0.0
	var rng = RandomNumberGenerator.new()
	rng.seed = int(f0 * 1000.0) + first
	for i in count:
		var index = first + i
		if index >= b.size():
			break
		var t = float(i) / RATE
		var k = float(i) / count
		var f = lerpf(f0, f1, k) * (1.0 + sin(TAU * 6.0 * t) * vibrato)
		phase += f / RATE
		var p = phase - floorf(phase)
		var w = 0.0
		if wave == W.SINE:
			w = sin(TAU * p)
		elif wave == W.SQUARE:
			w = 1.0 if p < 0.5 else -1.0
		elif wave == W.TRI:
			w = 4.0 * absf(p - 0.5) - 1.0
		elif wave == W.SAW:
			w = 2.0 * p - 1.0
		else:
			# Lowpassed noise; f0 controls brightness (0..1).
			smooth += (rng.randf_range(-1.0, 1.0) - smooth) * clampf(f / 10000.0, 0.02, 1.0)
			w = smooth * 2.0
		var envelope = minf(1.0, t / attack) * exp(-t * decay) * minf(1.0, (1.0 - k) * 40.0)
		b[index] += w * envelope * volume


func _stream(b: PackedFloat32Array, loop := false, peak_target := 0.85) -> AudioStreamWAV:
	var peak = 0.0001
	for v in b:
		peak = maxf(peak, absf(v))
	var gain = peak_target / peak if peak > peak_target else 1.0
	var data = PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i] * gain, -1.0, 1.0) * 32000.0))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = b.size()
	return stream


func _arp(notes: Array, step: float, wave: int, volume: float, decay := 8.0, tail := 0.25) -> AudioStreamWAV:
	var b = _buf(step * notes.size() + tail)
	for i in notes.size():
		var f = _midi(float(notes[i]))
		_tone(b, i * step, step + tail, f, f, wave, volume, decay)
	return _stream(b)


func _build_effects() -> void:
	var b: PackedFloat32Array
	# School bell: inharmonic partials with two strikes.
	b = _buf(1.6)
	for strike in [0.0, 0.32]:
		for partial in [[1.0, 0.5], [2.76, 0.25], [5.4, 0.12], [8.93, 0.05]]:
			_tone(b, strike, 1.25, 784.0 * partial[0], 784.0 * partial[0], W.SINE, partial[1], 3.0)
	_streams["bell"] = _stream(b, false, 0.8)
	_streams["warning"] = _arp([81, 81], 0.12, W.SQUARE, 0.25, 18.0, 0.04)
	b = _buf(0.45)
	_tone(b, 0.0, 0.42, 330.0, 170.0, W.SAW, 0.4, 4.0)
	_tone(b, 0.0, 0.42, 165.0, 85.0, W.SQUARE, 0.2, 4.0)
	_streams["red"] = _stream(b)
	_streams["green"] = _arp([72, 76, 79, 84], 0.06, W.TRI, 0.45, 9.0)
	b = _buf(0.22)
	_tone(b, 0.0, 0.08, 6000.0, 2000.0, W.NOISE, 0.6, 30.0)
	_tone(b, 0.0, 0.2, 190.0, 55.0, W.SINE, 0.8, 14.0)
	_streams["hit"] = _stream(b)
	b = _buf(0.05)
	_tone(b, 0.0, 0.04, 1250.0, 1250.0, W.SINE, 0.5, 40.0)
	_streams["tick"] = _stream(b)
	_streams["score"] = _arp([76, 83, 88], 0.07, W.TRI, 0.45, 8.0)
	b = _buf(0.35)
	_tone(b, 0.0, 0.32, 294.0, 160.0, W.SQUARE, 0.3, 5.0)
	_streams["penalty"] = _stream(b)
	b = _buf(1.6)
	for i in 4:
		var f = _midi([72, 76, 79, 84][i])
		_tone(b, i * 0.12, 1.4 - i * 0.12, f, f, W.TRI, 0.3, 2.2)
		_tone(b, i * 0.12, 1.4 - i * 0.12, f * 2.0, f * 2.0, W.SINE, 0.08, 3.0)
	_streams["finish"] = _stream(b)
	_streams["coin"] = _arp([88, 95], 0.055, W.SQUARE, 0.22, 14.0, 0.12)
	_streams["coin_big"] = _arp([84, 88, 91, 96], 0.05, W.SQUARE, 0.22, 10.0, 0.2)
	b = _buf(0.3)
	_tone(b, 0.0, 0.28, 900.0, 5000.0, W.NOISE, 0.6, 9.0, 0.03)
	_streams["dash"] = _stream(b)
	b = _buf(0.35)
	_tone(b, 0.0, 0.32, 200.0, 900.0, W.SINE, 0.6, 5.0, 0.004, 0.04)
	_streams["pogo"] = _stream(b)
	b = _buf(0.7)
	for n in [81, 85, 88, 93]:
		_tone(b, 0.0, 0.65, _midi(n), _midi(n) * 1.01, W.SINE, 0.15, 3.0, 0.08, 0.02)
	_streams["shield"] = _stream(b)
	b = _buf(0.5)
	_tone(b, 0.0, 0.45, 120.0, 38.0, W.SINE, 0.9, 6.0)
	_tone(b, 0.0, 0.3, 1800.0, 300.0, W.NOISE, 0.5, 12.0)
	_streams["stomp"] = _stream(b)
	b = _buf(0.5)
	_tone(b, 0.0, 0.48, 440.0, 660.0, W.TRI, 0.35, 3.0, 0.02, 0.08)
	_streams["magnet"] = _stream(b)
	b = _buf(0.4)
	_tone(b, 0.0, 0.38, 880.0, 330.0, W.TRI, 0.3, 4.0, 0.02)
	_streams["sneak"] = _stream(b)
	b = _buf(0.14)
	_tone(b, 0.0, 0.12, 110.0, 100.0, W.SQUARE, 0.2, 10.0)
	_streams["denied"] = _stream(b)
	b = _buf(0.06)
	_tone(b, 0.0, 0.05, 1100.0, 900.0, W.TRI, 0.45, 30.0)
	_streams["click"] = _stream(b)
	b = _buf(0.08)
	_tone(b, 0.0, 0.07, 700.0, 420.0, W.TRI, 0.4, 25.0)
	_streams["back"] = _stream(b)
	_streams["buy"] = _arp([84, 88, 91, 96, 100], 0.045, W.SQUARE, 0.18, 9.0, 0.25)
	b = _buf(0.22)
	_tone(b, 0.0, 0.2, 170.0, 120.0, W.SINE, 0.7, 14.0)
	_tone(b, 0.0, 0.08, 2500.0, 800.0, W.NOISE, 0.35, 30.0)
	_streams["box_shake"] = _stream(b)
	b = _buf(1.4)
	_tone(b, 0.0, 0.5, 7000.0, 1500.0, W.NOISE, 0.5, 7.0)
	for i in 5:
		var f = _midi([72, 76, 79, 84, 88][i])
		_tone(b, 0.05 + i * 0.06, 1.2, f, f, W.TRI, 0.25, 2.5)
	_streams["box_open"] = _stream(b)
	_streams["reveal_rare"] = _arp([79, 83, 86], 0.08, W.TRI, 0.4, 3.0, 0.6)
	_streams["reveal_epic"] = _arp([76, 80, 83, 88], 0.08, W.TRI, 0.4, 2.5, 0.8)
	_streams["reveal_legendary"] = _arp([72, 76, 79, 84, 88, 91, 96], 0.07, W.TRI, 0.4, 1.8, 1.0)
	_streams["level_up"] = _arp([72, 76, 79, 84, 79, 84, 88], 0.075, W.SQUARE, 0.2, 3.5, 0.6)
	_streams["rank_up"] = _arp([67, 72, 76, 79, 84, 91], 0.09, W.TRI, 0.4, 2.0, 1.0)
	_streams["rank_down"] = _arp([72, 67, 64], 0.14, W.TRI, 0.35, 4.0, 0.3)
	b = _buf(0.6)
	for i in 4:
		_tone(b, i * 0.14, 0.12, 880.0 if i % 2 == 0 else 660.0, 880.0 if i % 2 == 0 else 660.0, W.SQUARE, 0.25, 6.0)
	_streams["tagged"] = _stream(b)
	b = _buf(0.5)
	_tone(b, 0.0, 0.14, 70.0, 50.0, W.SINE, 0.9, 18.0)
	_tone(b, 0.18, 0.14, 65.0, 48.0, W.SINE, 0.7, 18.0)
	_streams["heartbeat"] = _stream(b)
	b = _buf(0.7)
	_tone(b, 0.0, 0.65, 620.0, 140.0, W.TRI, 0.45, 3.0)
	_streams["eliminated"] = _stream(b)
	_streams["milestone"] = _arp([79, 84, 91], 0.09, W.TRI, 0.4, 4.0, 0.4)
	_streams["countdown"] = _arp([81], 0.12, W.SQUARE, 0.25, 12.0, 0.05)
	_streams["go"] = _arp([93], 0.25, W.SQUARE, 0.25, 6.0, 0.1)
	b = _buf(0.18)
	_tone(b, 0.0, 0.16, 300.0, 600.0, W.TRI, 0.4, 12.0)
	_streams["jump"] = _stream(b)
	b = _buf(0.12)
	_tone(b, 0.0, 0.1, 3000.0, 1200.0, W.NOISE, 0.35, 30.0)
	_streams["swish"] = _stream(b)


## Runs on a worker thread: pure buffer math, no scene access.
func _render_music() -> void:
	var menu = _render_track(96.0, false)
	var game = _render_track(124.0, true)
	_mutex.lock()
	_rendered["menu"] = menu
	_rendered["match"] = game
	_mutex.unlock()


func _render_track(bpm: float, energetic: bool) -> PackedFloat32Array:
	var beat = 60.0 / bpm
	var bars = 8
	var b = _buf(bars * 4 * beat + 0.01)
	var progression = [[48, 52, 55, 59], [45, 48, 52, 55], [41, 45, 48, 52], [43, 47, 50, 53]]
	if energetic:
		progression = [[48, 52, 55], [43, 47, 50], [45, 48, 52], [41, 45, 48]]
	var melody = [
		[67, -1, 72, -1, 74, 72, 69, -1], [67, -1, -1, 67, 69, -1, 67, -1],
		[64, -1, 69, -1, 72, 69, 67, -1], [65, -1, 64, -1, 62, -1, 60, -1],
	]
	if not energetic:
		melody = [[76, -1, -1, -1, 74, -1, 72, -1], [72, -1, -1, -1, -1, -1, 69, -1], [72, -1, -1, 74, 76, -1, -1, -1], [74, -1, -1, -1, 71, -1, -1, -1]]
	for bar in bars:
		var chord: Array = progression[bar % 4]
		var t0 = bar * 4 * beat
		var root = _midi(float(chord[0]) - 12.0)
		var bass_hits = 8 if energetic else 2
		for i in bass_hits:
			var step = 4.0 * beat / bass_hits
			_tone(b, t0 + i * step, step * 0.92, root, root, W.TRI, 0.42 if energetic else 0.3, 4.0 if energetic else 1.2)
		for i in 8:
			var note = float(chord[i % chord.size()]) + (12.0 if energetic or i % 2 == 0 else 24.0)
			_tone(b, t0 + i * beat * 0.5, beat * 0.5, _midi(note), _midi(note), W.TRI if energetic else W.SINE, 0.1, 8.0 if energetic else 4.0)
		if not energetic:
			for note in chord:
				var f = _midi(float(note))
				_tone(b, t0, 4.0 * beat, f, f, W.SINE, 0.05, 0.4, 0.6)
		var line: Array = melody[bar % 4]
		if energetic or bar >= 4:
			for i in line.size():
				if line[i] < 0:
					continue
				var f = _midi(float(line[i]) + (12.0 if bar >= 4 and energetic else 0.0))
				_tone(b, t0 + i * beat * 0.5, beat * 0.9, f, f, W.SQUARE if energetic else W.SINE, 0.08 if energetic else 0.12, 4.0 if energetic else 2.0, 0.01, 0.01)
		for q in 4:
			var t = t0 + q * beat
			if energetic:
				if q % 2 == 0:
					_tone(b, t, 0.2, 150.0, 42.0, W.SINE, 0.7, 16.0)
				else:
					_tone(b, t, 0.14, 4500.0, 1800.0, W.NOISE, 0.28, 24.0)
				_tone(b, t + beat * 0.5, 0.04, 9000.0, 9000.0, W.NOISE, 0.06, 90.0)
			_tone(b, t, 0.04, 9000.0, 9000.0, W.NOISE, 0.05 if energetic else 0.025, 90.0)
	return b
