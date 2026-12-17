class_name MusicDirector
extends Node
## Calm generative background music from a few instrument notes (assets/audio/music/inst_*.wav,
## pitched per note): a soft pad (or a guitar strum, profile "chord_inst") holds each chord for an
## 8-beat bar, an optional bass marks the bar,
## and a sparse lead melody moves mostly stepwise through the place's scale. Every 16 beats the
## melody rests for 4 beats so the music breathes and never becomes busy. Plays on the Music bus,
## kept low so effects stay clear. See Soundscapes for the profiles. (From DiscoDino.)

const DIR := "res://assets/audio/music/"
const INSTRUMENTS := ["pluck", "bell", "pad", "flute", "bass", "guitar", "strum"]
const LEVEL_DB := {"pluck": -15.0, "bell": -17.0, "pad": -21.0, "flute": -19.0, "bass": -17.0,
	"guitar": -14.0, "strum": -17.0}
const VOICES := 8
const FADE_IN := 4.0
const FADE_OUT := 1.5

var profile: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _samples: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _beat_t := 0.0
var _beat := 0
var _chord := 0
var _last_degree := 2
var _fade := 0.0
var _fade_dir := 0.0
var notes_played := 0      # for tests


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in INSTRUMENTS:
		var path: String = DIR + "inst_" + i + ".wav"
		if ResourceLoader.exists(path):
			_samples[i] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_players.append(p)


func is_playing() -> bool:
	return not profile.is_empty() and _fade_dir >= 0.0


## Starts (or switches to) a music profile, fading in. Same profile again: nothing changes.
func start(music: Dictionary) -> void:
	if music == profile and _fade_dir >= 0.0:
		return
	profile = music
	rng.seed = hash(str(music))
	_beat_t = 0.0
	_beat = 0
	_chord = 0
	_last_degree = 2
	_fade_dir = 1.0


func stop() -> void:
	_fade_dir = -1.0


## Stops at once (no fade), e.g. before a scripted fanfare.
func silence() -> void:
	for p in _players:
		p.stop()
	profile = {}
	_fade = 0.0
	_fade_dir = 0.0


## One scripted note at a fixed level (not tied to the generative fade), for the finale fanfare.
func play_note(inst: String, semitones: int, volume_db: float = -12.0) -> void:
	var stream: AudioStream = _samples.get(inst)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	if p.has_meta("base_db"):
		p.remove_meta("base_db")
	p.stream = stream
	p.pitch_scale = pow(2.0, semitones / 12.0)
	p.volume_db = volume_db
	p.play()
	notes_played += 1


func _process(delta: float) -> void:
	if profile.is_empty():
		return
	if _fade_dir != 0.0:
		_fade = clampf(_fade + delta * (1.0 / FADE_IN if _fade_dir > 0.0 else -1.0 / FADE_OUT), 0.0, 1.0)
		if _fade_dir < 0.0 and _fade <= 0.0:
			for p in _players:
				p.stop()
			profile = {}
			_fade_dir = 0.0
			return
		_apply_fade()
	_beat_t += delta
	var beat := float(profile.get("beat", 0.8))
	while _beat_t >= beat:
		_beat_t -= beat
		_on_beat()


func _apply_fade() -> void:
	for p in _players:
		if p.playing and p.has_meta("base_db"):
			p.volume_db = float(p.get_meta("base_db")) + linear_to_db(maxf(_fade, 0.001))


## Pitch class folded to -5..6 semitones around the sample's C (keeps notes in a mellow range).
static func fold(semis: int) -> int:
	var c := posmod(semis, 12)
	return c - 12 if c > 6 else c


func _on_beat() -> void:
	var root := int(profile.get("root", 0))
	var chords: Array = profile.get("chords", [0])
	var bar_beat := _beat % 8
	if bar_beat == 0:
		var c := fold(root + int(chords[_chord % chords.size()]))
		_chord += 1
		var chord_inst := str(profile.get("chord_inst", "pad"))
		_note(chord_inst, c)          # pad / strum samples are C3: chord root G2..F#3
		if chord_inst == "pad":
			_note("pad", c - 5)       # + the fifth, a fourth below (the strum already has it)
		if profile.get("bass", false):
			_note("bass", c)            # bass sample is C2
	elif bar_beat == 4 and profile.get("bass", false) and rng.randf() < 0.5:
		_note("bass", fold(root + int(chords[(_chord - 1) % chords.size()])) - 5)
	var phrase_beat := _beat % 16
	if phrase_beat < 12 and rng.randf() < float(profile.get("density", 0.3)):
		_note(str(profile.get("lead", "pluck")), melody_semitones())
	_beat += 1


## Next melody note: mostly stepwise through two octaves of the scale, folded into G3..E5 relative
## to a C4 lead sample (bell and flute samples are C5, so they are shifted down an octave).
func melody_semitones() -> int:
	var scale: Array = profile.get("scale", [0, 2, 4, 7, 9])
	var n := scale.size()
	var step: int = [-1, -1, 1, 1, -2, 2, 0][rng.randi() % 7]
	_last_degree = clampi(_last_degree + step, 0, n * 2 - 1)
	var semis := fold(int(profile.get("root", 0))) + int(scale[_last_degree % n]) + 12 * floori(_last_degree / float(n))
	while semis > 16:
		semis -= 12
	while semis < -5:
		semis += 12
	if str(profile.get("lead", "pluck")) in ["bell", "flute"]:
		semis -= 12
	return semis


func _note(inst: String, semitones: int) -> void:
	var stream: AudioStream = _samples.get(inst)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = pow(2.0, semitones / 12.0)
	var base: float = LEVEL_DB.get(inst, -18.0) + rng.randf_range(-1.5, 0.0)
	p.set_meta("base_db", base)
	p.volume_db = base + linear_to_db(maxf(_fade, 0.001))
	p.play()
	notes_played += 1
