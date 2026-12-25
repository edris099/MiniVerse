extends Node

const SAMPLE_RATE: int = 22050
const MUSIC_SECONDS: int = 8
const MUSIC_BUILD_CHUNK: int = 8192

var _music_player: AudioStreamPlayer
var _effects_player: AudioStreamPlayer
var _music_enabled: bool = true
var _effects_enabled: bool = true


func _ready() -> void:
	# Headless CI has no audio output; avoid creating playback resources there.
	if DisplayServer.get_name() == "headless":
		return
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "AmbientMusic"
	_music_player.volume_db = -17.0
	add_child(_music_player)

	_effects_player = AudioStreamPlayer.new()
	_effects_player.name = "UIEffects"
	_effects_player.volume_db = -7.0
	add_child(_effects_player)

	# Do not synthesize the full music buffer inside _ready(). Android devices
	# can spend a long time in the native launch splash while GDScript loops.
	# Defer setup and yield periodically so the first UI frame can be rendered.
	call_deferred("_initialize_audio")


func _initialize_audio() -> void:
	if not is_instance_valid(_music_player) or not is_instance_valid(_effects_player):
		return
	var ambient_music: AudioStreamWAV = await _build_ambient_music()
	if not is_instance_valid(_music_player) or not is_instance_valid(_effects_player):
		return
	_music_player.stream = ambient_music
	_effects_player.stream = _build_click_sound()
	if _music_enabled:
		_music_player.play()


func _exit_tree() -> void:
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	if _effects_player != null:
		_effects_player.stop()
		_effects_player.stream = null


func play_click() -> void:
	if _effects_enabled and _effects_player != null:
		_effects_player.play()


func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if _music_player == null:
		return
	if enabled and not _music_player.playing and _music_player.stream != null:
		_music_player.play()
	elif not enabled and _music_player.playing:
		_music_player.stop()


func set_effects_enabled(enabled: bool) -> void:
	_effects_enabled = enabled


func _build_ambient_music() -> AudioStreamWAV:
	var sample_count: int = SAMPLE_RATE * MUSIC_SECONDS
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = false
	for index in range(sample_count):
		var time_value: float = float(index) / float(SAMPLE_RATE)
		var pulse: float = 0.82 + 0.18 * sin(TAU * 0.25 * time_value)
		var pad: float = (
			sin(TAU * 110.0 * time_value) * 0.42
			+ sin(TAU * 137.5 * time_value) * 0.30
			+ sin(TAU * 165.0 * time_value) * 0.22
			+ sin(TAU * 220.0 * time_value) * 0.14
		)
		var sample_value: float = pad * pulse * 0.055
		buffer.put_16(int(clampf(sample_value * 32767.0, -32768.0, 32767.0)))
		if index > 0 and index % MUSIC_BUILD_CHUNK == 0:
			await get_tree().process_frame
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = buffer.data_array
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream


func _build_click_sound() -> AudioStreamWAV:
	var duration: float = 0.12
	var sample_count: int = int(SAMPLE_RATE * duration)
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = false
	for index in range(sample_count):
		var time_value: float = float(index) / float(SAMPLE_RATE)
		var progress: float = float(index) / float(sample_count)
		var frequency: float = lerpf(760.0, 460.0, progress)
		var envelope: float = pow(1.0 - progress, 2.0)
		var sample_value: float = sin(TAU * frequency * time_value) * envelope * 0.24
		buffer.put_16(int(clampf(sample_value * 32767.0, -32768.0, 32767.0)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = buffer.data_array
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream
