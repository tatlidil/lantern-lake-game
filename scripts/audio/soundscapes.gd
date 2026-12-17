class_name Soundscapes
extends RefCounted
## Music profiles for MusicDirector, chosen by the time of day and by what the camper is doing.
## `root` semitones from C, `scale` semitone steps, `beat` seconds, `lead` instrument (inst_<name>.wav,
## see tools/audio/generate_sfx.py), `density` = chance of a melody note per beat, `chords` = chord
## roots in semitones (one per 8-beat bar), `chord_inst` = "pad" (default) or "strum" (guitar).

const MUSIC := {
	"day": {"root": 0, "scale": [0, 2, 4, 7, 9], "beat": 0.75, "lead": "pluck", "density": 0.3,
		"chords": [0, 9, 5, 7], "bass": true},
	"dawn": {"root": 2, "scale": [0, 2, 4, 7, 9], "beat": 0.9, "lead": "flute", "density": 0.22,
		"chords": [0, 5, 9, 5], "bass": false},
	"dusk": {"root": 5, "scale": [0, 2, 4, 7, 9], "beat": 0.85, "lead": "guitar", "density": 0.28,
		"chords": [0, 9, 5, 7], "bass": true, "chord_inst": "strum"},
	"night": {"root": -3, "scale": [0, 2, 3, 7, 9], "beat": 1.05, "lead": "bell", "density": 0.18,
		"chords": [0, 8, 3, 10], "bass": false},
	"campfire": {"root": 7, "scale": [0, 2, 4, 7, 9], "beat": 0.8, "lead": "guitar", "density": 0.34,
		"chords": [0, 5, 9, 7], "bass": true, "chord_inst": "strum"},
}


static func music(name: String) -> Dictionary:
	return MUSIC.get(name, MUSIC["day"]).duplicate(true)
