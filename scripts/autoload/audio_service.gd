extends Node
## Sound: effects, footsteps, ambience beds (forest by day, crickets by night, lake shore), distant
## birds by day, night calls (owl, loon, frogs) and fish jumping, all placed in the world when a
## position is given, plus calm generative music (MusicDirector + Soundscapes).
## Audio starts only after the first button press (browser autoplay policy).
## Every sound is generated: tools/audio/generate_sfx.py.

const BUSES := ["Music", "Ambience", "SFX"]
const SFX_DIR := "res://assets/audio/sfx/"
const AMB_DIR := "res://assets/audio/ambience/"
## Every effect in assets/audio/sfx (a test checks this list against the folder).
const SFX_FILES := ["pickup_stick", "ignite", "add_wood", "sit", "ui_tick", "fail_soft",
	"chop", "timber", "pull_grass", "berry_pick", "craft", "place", "chest_open", "chest_close", "cast", "plop",
	"nibble", "bite", "reel_tick", "splash", "catch", "escape", "sizzle", "eat", "lantern", "page", "pop",
	"meteor", "wish", "aurora", "merchant_bell", "trade", "derby_horn", "split_crack", "split_miss", "flare",
	"chime_1", "chime_2", "chime_3", "card"]
const STEP_KINDS := ["grass", "dirt", "sand", "needles", "wood"]
const STEP_DB := {"grass": -17.0, "dirt": -15.0, "sand": -17.0, "needles": -16.0, "wood": -13.0}
const BED_DB := -14.0
const LAKE_DB := -9.0
const BIRD_DB := -21.0
const CALLS := {"owl": -12.0, "loon": -13.0, "frog": -14.0, "fish_jump": -12.0}

var enabled := false
var music: MusicDirector
var music_name := ""
var night_mix := 0.0          # 0 day bed .. 1 night bed
var _sfx: Dictionary = {}
var _steps: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _step_player: AudioStreamPlayer
var _bed_day: AudioStreamPlayer
var _bed_night: AudioStreamPlayer
var _lake: AudioStreamPlayer
var _bird: AudioStreamPlayer
var _bird_t := 5.0
var _lake_db := -60.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -2.0)
	for i in 6:
		_players.append(_player("SFX"))
	_step_player = _player("SFX")
	_bed_day = _player("Ambience")
	_bed_night = _player("Ambience")
	_lake = _player("Ambience")
	_bird = _player("Ambience")
	music = MusicDirector.new()
	music.name = "Music"
	add_child(music)
	for n in SFX_FILES:
		_sfx[n] = _load(SFX_DIR + n + ".wav")
	for n in CALLS.keys():
		_sfx[n] = _load(AMB_DIR + n + ".wav")
	for k in STEP_KINDS:
		var list: Array = []
		for i in [1, 2, 3]:
			var s := _load(SFX_DIR + "step_%s_%d.wav" % [k, i])
			if s:
				list.append(s)
		_steps[k] = list


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null


## Called from the first button press (user gesture). Starts the ambience beds.
func enable() -> void:
	if enabled:
		return
	enabled = true
	for pair in [[_bed_day, "amb_forest"], [_bed_night, "amb_night"], [_lake, "amb_lake"]]:
		var p: AudioStreamPlayer = pair[0]
		p.stream = loop_stream(AMB_DIR + pair[1] + ".wav")
		p.volume_db = -60.0
		if p.stream:
			p.play()
	_apply_beds()
	if music_name != "":
		music.start(Soundscapes.music(music_name))


func has_sound(name: String) -> bool:
	return _sfx.get(name) != null


func play(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var st: AudioStream = _sfx.get(name)
	if not enabled or st == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = st
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


## A one-shot sound placed in the world (panned and fading with distance from the camera).
func play_at(name: String, world_pos: Vector2, volume_db: float = 0.0, max_distance: float = 520.0) -> void:
	var st: AudioStream = _sfx.get(name)
	var scene := get_tree().current_scene
	if not enabled or st == null or scene == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = st
	p.bus = "Ambience"
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.attenuation = 1.2
	p.pitch_scale = _rng.randf_range(0.94, 1.06)
	p.global_position = world_pos
	scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A soft footstep on `kind` ground (STEP_KINDS).
func play_step(kind: String) -> void:
	var list: Array = _steps.get(kind, [])
	if not enabled or list.is_empty():
		return
	_step_player.stream = list[_rng.randi() % list.size()]
	_step_player.volume_db = float(STEP_DB.get(kind, -17.0)) + _rng.randf_range(-2.0, 0.0)
	_step_player.pitch_scale = _rng.randf_range(0.9, 1.1)
	_step_player.play()


func set_music(name: String) -> void:
	if name == music_name:
		return
	music_name = name
	if enabled:
		music.start(Soundscapes.music(name))


## Day / night bed balance (0..1, follows Clock.darkness()).
func set_night_mix(n: float) -> void:
	night_mix = clampf(n, 0.0, 1.0)
	_apply_beds()


## How close the shore is: 0 (far) .. 1 (at the water).
func set_lake_closeness(k: float) -> void:
	_lake_db = LAKE_DB + linear_to_db(maxf(clampf(k, 0.0, 1.0), 0.001))
	_apply_beds()


func _apply_beds() -> void:
	if not enabled:
		return
	_bed_day.volume_db = BED_DB + linear_to_db(maxf(1.0 - night_mix, 0.001))
	_bed_night.volume_db = BED_DB + 1.0 + linear_to_db(maxf(night_mix, 0.001))
	_lake.volume_db = _lake_db


func _process(delta: float) -> void:
	if not enabled or night_mix > 0.6:
		return
	_bird_t -= delta
	if _bird_t > 0.0:
		return
	_bird_t = _rng.randf_range(4.0, 10.0) / maxf(1.0 - night_mix, 0.2)
	var path: String = AMB_DIR + "bird_%d.wav" % _rng.randi_range(1, 4)
	if ResourceLoader.exists(path):
		_bird.stream = load(path)
		_bird.volume_db = BIRD_DB + _rng.randf_range(-6.0, 0.0)
		_bird.pitch_scale = _rng.randf_range(0.9, 1.15)
		_bird.play()


## Loads an ambience bed and makes sure it loops (the generator marks loops in the WAV file).
func loop_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st: AudioStream = load(path)
	if st is AudioStreamWAV and st.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	return st
