extends Node

var stream: AudioStreamGenerator
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var sample_rate := 44100.0
var phase := 0.0
var unlocked := false
var song_time := 0.0

func _ready() -> void:
	stream = AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = 0.35
	player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -11.0
	add_child(player)

func unlock_audio() -> void:
	if unlocked: return
	unlocked = true
	player.play()
	playback = player.get_stream_playback()
	blip(420.0, 0.08, 0.10)

func _process(delta: float) -> void:
	if not unlocked: return
	song_time += delta
	if playback == null: playback = player.get_stream_playback()

func blip(frequency: float, duration: float, volume: float = 0.12) -> void:
	if not unlocked or playback == null: return
	var frames := mini(int(duration * sample_rate), 5000)
	for i in frames:
		var envelope := 1.0 - float(i) / float(frames)
		var sample := sin(phase * TAU) * volume * envelope
		phase = fmod(phase + frequency / sample_rate, 1.0)
		playback.push_frame(Vector2(sample, sample))

func jump() -> void:
	blip(520.0, 0.07, 0.13)

func slide() -> void:
	blip(190.0, 0.10, 0.10)

func rescue() -> void:
	blip(260.0, 0.08, 0.12)
	blip(390.0, 0.12, 0.12)

func cooperate() -> void:
	blip(440.0, 0.08, 0.13)
	blip(660.0, 0.13, 0.13)

func breath_note(zone: int) -> void:
	var notes := [220.0, 247.0, 294.0, 330.0, 392.0]
	blip(notes[clampi(zone, 0, notes.size() - 1)], 0.20, 0.045)

func fanfare() -> void:
	blip(392.0, 0.12, 0.12)
	blip(523.0, 0.12, 0.12)
	blip(659.0, 0.18, 0.14)

func start_song() -> void:
	if unlocked: blip(330.0, 0.16, 0.08)
