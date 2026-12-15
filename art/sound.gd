extends Node
## A private mixer for the garden. Muting it never touches the global audio bus.

const MUSIC := preload("res://audio/lantern_dew.res")
const MUSIC_DB := -10.5
const RATE := 22050
const COOLDOWN_MS := {
	"shoot": 115, "hit": 94, "frost": 165, "dew": 50, "click": 40,
	"boom": 310, "petal": 190, "defeat": 155, "heavy": 340, "boss": 2000, "boss_down": 1800,
}
const LEVEL_DB := {
	"plant": -11.0, "shoot": -22.0, "hit": -23.0, "dew": -14.0, "remove": -13.0,
	"alert": -11.5, "wave": -12.5, "lost": -10.5, "win": -10.5, "click": -16.0, "shield": -12.0, "frost": -20.5,
	"boom": -11.5, "petal": -19.0, "defeat": -16.5, "heavy": -14.0,
	"boss": -11.5, "boss_down": -11.0,
}

var _music := AudioStreamPlayer.new()
var _effects := AudioStreamPlayer.new()
var _voices: AudioStreamPlaybackPolyphonic
var _samples := {}
var _last_time := {}
var _enabled := true
var _paused := false
var _quiet_until := 0
var _fade: Tween
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_random.randomize()
	add_child(_music)
	add_child(_effects)
	if AudioServer.get_driver_name() == "Dummy":
		return
	_make_samples()
	_music.stream = MUSIC
	_music.volume_db = MUSIC_DB
	var pool := AudioStreamPolyphonic.new()
	pool.polyphony = 24
	_effects.stream = pool
	if _enabled:
		_music.play()
		_start_effects()
	if _paused:
		set_paused(true)


func _exit_tree() -> void:
	if not _music.stream:
		return
	_music.stop()
	_effects.stop()
	_voices = null
	# Allow the audio thread to finish its final mix buffers before engine teardown.
	OS.delay_msec(75)


func _start_effects() -> void:
	_effects.play()
	_voices = _effects.get_stream_playback() as AudioStreamPlaybackPolyphonic


func set_enabled(value: bool) -> void:
	if value == _enabled:
		return
	_enabled = value
	if not is_node_ready() or not _music.stream:
		return
	if value:
		if not _music.playing:
			_music.play()
		_music.stream_paused = false
		_start_effects()
	else:
		_music.stream_paused = true
		_effects.stop()
		_voices = null


func set_paused(value: bool) -> void:
	_paused = value
	if not is_inside_tree():
		return
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", MUSIC_DB - (13.0 if value else 0.0), 0.18)


func play_cue(id: String) -> void:
	if not _enabled or not _voices or not _samples.has(id):
		return
	# Several defenders can fire during the same frame. Keep a single soft tick.
	var now := Time.get_ticks_msec()
	if _last_time.has(id) and now - int(_last_time[id]) < int(COOLDOWN_MS.get(id, 0)):
		return
	_last_time[id] = now
	# Leave room for the blast and boss stingers in a busy wave.
	if id in ["boss", "boss_down"]:
		_quiet_until = now + 900
	elif id == "boom":
		_quiet_until = maxi(_quiet_until, now + 300)
	var volume: float = LEVEL_DB[id]
	if now < _quiet_until and id in ["shoot", "hit", "frost", "petal", "defeat", "heavy"]:
		volume -= 7.0
	var pitch := 1.0
	if id in ["shoot", "hit", "plant", "remove", "frost", "boom", "petal", "defeat", "heavy"]:
		pitch = _random.randf_range(0.93, 1.07)
	_voices.play_stream(_samples[id], 0.0, volume, pitch)


func _make_samples() -> void:
	# Each row is [start, seconds, start Hz, end Hz, gain, overtone].
	# Short pitched sweeps give the clicks and impacts a woody, springy sound.
	_render("click", [[0, .065, 940, 652, .65, .23], [.012, .055, 460, 420, .31, .03]])
	_render("plant", [[0, .16, 207, 80, .73, .36], [.026, .13, 395, 627, .43, .19],
			[.082, .16, 530, 796, .31, .05]])
	_render("shoot", [[0, .080, 619, 289, .70, .08], [.011, .085, 345, 218, .34, .11]])
	_render("hit", [[0, .092, 306, 93, .79, .56], [.004, .058, 772, 443, .24, .32]])
	_render("dew", [[0, .128, 612, 996, .54, .10], [.05, .29, 1174, 1174, .55, .18],
			[.11, .38, 1568, 1568, .31, .09]])
	_render("remove", [[0, .17, 580, 212, .63, .22], [.076, .14, 285, 140, .60, .36]])
	_render("frost", [[0, .17, 1047, 838, .45, .24], [.024, .19, 1597, 1378, .44, .22],
			[.048, .13, 1864, 1738, .20, .13]])
	_render("alert", [[0, .51, 360, 300, .53, .32], [.08, .40, 180, 150, .29, .35],
			[.48, .54, 360, 300, .60, .30], [.96, .84, 450, 438, .52, .21],
			[.97, .68, 225, 219, .32, .19]])
	_render("wave", [[0, .27, 292, 294, .59, .35], [.13, .29, 292, 294, .62, .35],
			[.27, .58, 436, 440, .54, .37], [.27, .56, 292, 294, .31, .32]])
	_render("shield", [[0, .25, 357, 89, .82, .62], [.052, .35, 448, 780, .42, .19],
			[.13, .44, 882, 1182, .31, .23]])
	_render("lost", [[0, .54, 440, 436, .56, .16], [.19, .59, 392, 389, .52, .15],
			[.39, .62, 330, 328, .54, .16], [.68, 1.15, 247, 244, .47, .22],
			[.68, 1.23, 165, 163, .43, .21]])
	_render("win", [[0, .39, 392, 392, .54, .29], [.11, .43, 494, 494, .53, .27],
			[.22, .46, 587, 587, .49, .26], [.36, .54, 784, 784, .47, .27],
			[.54, .39, 988, 988, .42, .12], [.68, 1.06, 1175, 1175, .32, .21],
			[.68, 1.06, 784, 784, .34, .22], [.68, 1.09, 392, 392, .37, .21]])

	# A seed pod bursting open, with a shower of little pops in the aftersound.
	_render("boom", [[0, .11, 382, 80, .50, .39], [.014, .55, 136, 51, .80, .40],
			[.072, .50, 91, 58, .31, .31], [.118, .09, 746, 348, .22, .13],
			[.192, .074, 538, 220, .18, .21], [.245, .087, 933, 493, .11, .13]],
			[[0, .13, .37, .74], [.008, .64, .56, .136], [.082, .52, .30, .065]])
	_render("petal", [[0, .110, 496, 622, .45, .09], [.028, .132, 639, 805, .44, .08],
			[.060, .168, 858, 1082, .32, .06]], [[0, .220, .16, .58]])
	_render("defeat", [[0, .103, 379, 141, .62, .38], [.065, .185, 578, 263, .46, .14],
			[.114, .152, 269, 124, .38, .21]], [[.004, .103, .29, .59]])
	_render("heavy", [[0, .16, 280, 98, .68, .52], [.012, .36, 119, 67, .64, .23],
			[.116, .20, 218, 132, .39, .54], [.224, .185, 154, 81, .31, .44]],
			[[0, .135, .42, .42], [.084, .36, .31, .139]])
	# Three short horn calls, ending with a slower, lower note.
	_render("boss", [[0, .40, 152, 146.83, .64, .48], [0, .31, 192, 64, .57, .45],
			[.23, .38, 151, 146.83, .67, .48], [.23, .30, 185, 63, .45, .27],
			[.47, .45, 177, 174.61, .58, .51], [.47, .44, 117, 116.54, .34, .35],
			[.75, 1.21, 115, 110, .62, .47], [.75, 1.14, 168, 164.81, .42, .47],
			[.75, .56, 145, 54, .42, .38]], [[0, .19, .22, .34], [.75, .40, .31, .25]])
	_render("boss_down", [[0, .26, 452, 131, .53, .22], [.018, .58, 215, 63, .64, .33],
			[.112, .59, 110, 53, .52, .34], [.230, .31, 174, 80, .33, .46],
			[.36, .55, 392, 392, .34, .26], [.460, .63, 587, 587, .35, .23],
			[.56, .78, 784, 784, .34, .21], [.655, .91, 988, 988, .27, .15],
			[.75, .95, 1175, 1175, .24, .16]], [[.01, .64, .54, .16], [.16, .37, .22, .33]])


func _render(id: String, layers: Array, noises: Array = []) -> void:
	var sample_count := 0
	for layer in layers + noises:
		sample_count = maxi(sample_count, ceili((layer[0] + layer[1]) * RATE))
	var mix := PackedFloat32Array()
	mix.resize(sample_count)
	for layer in layers:
		var begin := int(layer[0] * RATE)
		var size := int(layer[1] * RATE)
		var phase := 0.0
		var start_hz: float = layer[2]
		var distance := float(layer[3]) - start_hz
		var gain: float = layer[4]
		var overtone: float = layer[5]
		for i in size:
			var x := float(i) / size
			var tail := (1.0 - x) * (1.0 - x)
			var env := minf(i / 52.0, 1.0) * tail * (1.0 - x)
			phase += TAU * (start_hz + distance * (1.0 - tail * tail)) / RATE
			mix[begin + i] += gain * env * (sin(phase) + overtone * sin(phase * 2.01) * tail)
	var scale := 1.0
	if not noises.is_empty():
		# Filtered rustles and low rumbles, generated only once at startup.
		var noise := RandomNumberGenerator.new()
		noise.seed = id.hash()
		for row in noises:
			var offset := int(row[0] * RATE)
			var count := int(row[1] * RATE)
			var strength: float = row[2]
			var cutoff: float = row[3]
			var low := 0.0
			for i in count:
				var tail := 1.0 - float(i) / count
				low += cutoff * (noise.randf_range(-1.0, 1.0) - low)
				mix[offset + i] += low * strength * minf(i / 31.0, 1.0) * tail * tail
		var peak := 0.0
		for value in mix:
			peak = maxf(peak, absf(value))
		scale = .95 / maxf(peak, .80)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in sample_count:
		pcm.encode_s16(i * 2, int(32766.0 * clampf(mix[i] * scale, -1.0, 1.0)))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = pcm
	_samples[id] = sample
