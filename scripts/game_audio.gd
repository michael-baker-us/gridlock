class_name GameAudio
extends Node
## Bounded polyphony keeps important cues audible through overlapping traffic.

const SOUNDS := {
	"release": preload("res://assets/release.wav"),
	"ready": preload("res://assets/ready.wav"),
	"catch": preload("res://assets/catch.wav"),
	"bonus": preload("res://assets/bonus.wav"),
	"warning": preload("res://assets/warning.wav"),
	"loss": preload("res://assets/loss.wav"),
	"reject": preload("res://assets/reject.wav")
}
const PRIORITY := {"release": 1, "ready": 1, "reject": 0, "bonus": 2, "catch": 3, "warning": 4, "loss": 5}
var voices: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for i in range(3):
		var player := AudioStreamPlayer.new()
		player.volume_db = -6
		player.set_meta("priority", -1)
		add_child(player)
		voices.append(player)

func play_cue(kind: String, chain: int = 0) -> void:
	if not SOUNDS.has(kind):
		return
	if kind == "loss":
		stop_all()
	var priority: int = PRIORITY[kind]
	var chosen: AudioStreamPlayer = null
	for voice in voices:
		if not voice.playing:
			chosen = voice
			break
		if int(voice.get_meta("priority")) < priority:
			if chosen == null or int(voice.get_meta("priority")) < int(chosen.get_meta("priority")):
				chosen = voice
	if chosen == null:
		return
	chosen.stop()
	chosen.stream = SOUNDS[kind]
	chosen.pitch_scale = pow(2.0, (chain - 1) / 12.0) if kind == "catch" or kind == "bonus" else 1.0
	chosen.set_meta("priority", priority)
	chosen.play()

func stop_all() -> void:
	for voice in voices:
		voice.stop()
		voice.stream = null
