extends Node

const SAMPLE_RATE = 22050.0
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var sample_cursor = 0
var effect_frequency = 0.0
var effect_remaining = 0.0
var effect_duration = 0.0
var effect_volume = 0.0

func _ready():
	player = AudioStreamPlayer.new()
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = int(SAMPLE_RATE)
	generator.buffer_length = 0.6
	player.stream = generator
	player.volume_db = -8.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta):
	if playback == null:
		return
	var frames = playback.get_frames_available()
	if frames <= 0:
		return
	var buffer = PackedVector2Array()
	buffer.resize(frames)
	for index in range(frames):
		var time = float(sample_cursor) / SAMPLE_RATE
		var note_index = int(time * 1.5) % 8
		var notes = [110.0, 164.81, 196.0, 146.83, 110.0, 164.81, 220.0, 196.0]
		var frequency = notes[note_index]
		var music = sin(TAU * frequency * time) * 0.025
		music += sin(TAU * frequency * 2.0 * time) * 0.008
		var effect = 0.0
		if effect_remaining > 0.0:
			var effect_time = effect_duration - effect_remaining
			effect = sin(TAU * effect_frequency * effect_time) * effect_volume
			effect_remaining -= 1.0 / SAMPLE_RATE
		buffer[index] = Vector2(music + effect, music + effect)
		sample_cursor += 1
	playback.push_buffer(buffer)

func play_coin():
	_start_effect(880.0, 0.13, 0.12)

func play_jump():
	_start_effect(420.0, 0.16, 0.09)

func play_crash():
	_start_effect(75.0, 0.65, 0.22)

func _start_effect(frequency: float, duration: float, volume: float):
	effect_frequency = frequency
	effect_duration = duration
	effect_remaining = duration
	effect_volume = volume
