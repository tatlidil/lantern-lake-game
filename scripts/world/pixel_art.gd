class_name PixelArt
extends RefCounted
## Registry for the generated pixel art (assets/pixel/, see tools/art/generate_art.py):
## prop definitions for map characters and SpriteFrames builders.

const DIR := "res://assets/pixel/"
const TILE := 16

## Map object character -> texture, ground-contact padding from the image bottom, and collider.
## collider: [] none, ["circle", radius, y_offset] or ["rect", w, h, y_offset] in pixels.
## Characters handled by MapBuilder as interactive objects (F, L, w, l, N, Z, C) are listed too:
## their sprite and collider come from here, their behaviour from scripts/world/.
const PROPS := {
	"A": {"tex": "pine_a.png", "pad": 5, "collider": ["circle", 5.0, -2.0]},
	"I": {"tex": "pine_b.png", "pad": 5, "collider": ["circle", 5.0, -2.0]},
	"T": {"tex": "oak_a.png", "pad": 6, "collider": ["circle", 7.0, -2.0]},
	"Y": {"tex": "oak_b.png", "pad": 6, "collider": ["circle", 6.0, -2.0]},
	"W": {"tex": "birch.png", "pad": 5, "collider": ["circle", 4.0, -2.0]},
	"O": {"tex": "autumn.png", "pad": 6, "collider": ["circle", 6.0, -2.0]},
	"b": {"tex": "bush.png", "pad": 3, "collider": []},
	"B": {"tex": "berry_bush.png", "pad": 3, "collider": []},
	"f": {"tex": "fern.png", "pad": 2, "collider": []},
	"h": {"tex": "reeds.png", "pad": 2, "collider": []},
	"o": {"tex": "lily_pads.png", "pad": 3, "collider": []},
	"m": {"tex": "mushrooms.png", "pad": 1, "collider": []},
	"r": {"tex": "rock_small.png", "pad": 3, "collider": ["circle", 5.0, -3.0]},
	"R": {"tex": "rock_big.png", "pad": 3, "collider": ["rect", 28.0, 12.0, -7.0]},
	"l": {"tex": "log.png", "pad": 3, "collider": ["rect", 30.0, 6.0, -6.0]},
	"s": {"tex": "stump.png", "pad": 2, "collider": ["circle", 5.0, -3.0]},
	"*": {"tex": "flowers.png", "pad": 1, "collider": []},
	"\"": {"tex": "tall_grass.png", "pad": 1, "collider": []},
	"w": {"tex": "branch.png", "pad": 1, "collider": []},
	"n": {"tex": "pebbles.png", "pad": 1, "collider": []},
	"F": {"tex": "campfire.png", "pad": 3, "collider": ["rect", 22.0, 8.0, -5.0]},
	"Z": {"tex": "bedroll.png", "pad": 3, "collider": []},
	"C": {"tex": "crate.png", "pad": 3, "collider": ["rect", 14.0, 8.0, -5.0]},
	"N": {"tex": "notice_board.png", "pad": 2, "collider": ["rect", 20.0, 4.0, -3.0]},
	"L": {"tex": "lantern_post.png", "pad": 2, "collider": ["circle", 3.0, -2.0]},
	"K": {"tex": "chopping_block.png", "pad": 3, "collider": ["rect", 14.0, 6.0, -4.0]},
	"Q": {"tex": "apple_tree.png", "pad": 6, "collider": ["circle", 6.0, -2.0]},
	"U": {"tex": "linden.png", "pad": 6, "collider": ["circle", 6.0, -2.0]},
	"J": {"tex": "hazel.png", "pad": 3, "collider": []},
	"M": {"tex": "mint.png", "pad": 1, "collider": []},
	"H": {"tex": "cliff.png", "pad": 3, "collider": ["rect", 32.0, 14.0, -8.0]},
	"V": {"tex": "waterfall.png", "pad": 3, "frames": 2, "collider": ["rect", 34.0, 14.0, -8.0]},
}

## Placed (built) objects: sprite, padding, collider.
const PLACED := {
	"workbench": {"tex": "workbench.png", "pad": 3, "collider": ["rect", 26.0, 6.0, -4.0]},
	"chest": {"tex": "chest.png", "pad": 3, "collider": ["rect", 14.0, 6.0, -4.0]},
	"tent": {"tex": "tent.png", "pad": 6, "collider": ["rect", 34.0, 10.0, -7.0]},
	"bench": {"tex": "bench.png", "pad": 3, "collider": ["rect", 26.0, 4.0, -4.0]},
	"camp_lantern": {"tex": "camp_lantern.png", "pad": 2, "collider": ["circle", 3.0, -2.0]},
	"cooking_pot": {"tex": "cooking_pot.png", "pad": 3, "collider": ["circle", 6.0, -3.0]},
	"garden_bed": {"tex": "garden_bed.png", "pad": 2, "collider": []},
	"flower_pot": {"tex": "flower_pot.png", "pad": 2, "collider": ["rect", 10.0, 4.0, -3.0]},
	"wind_chime": {"tex": "wind_chime.png", "pad": 2, "collider": ["circle", 3.0, -2.0]},
	"trophy_bronze": {"tex": "trophy_bronze.png", "pad": 2, "collider": ["rect", 10.0, 4.0, -3.0]},
	"trophy_silver": {"tex": "trophy_silver.png", "pad": 2, "collider": ["rect", 10.0, 4.0, -3.0]},
	"trophy_gold": {"tex": "trophy_gold.png", "pad": 2, "collider": ["rect", 10.0, 4.0, -3.0]},
}
const TREES := ["A", "I", "T", "Y", "W", "O"]

## Props that never get mirrored (text, light direction or layout would look wrong).
const NO_FLIP := ["F", "Z", "C", "N", "L", "l", "K", "V"]

static var _tex_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


static func prop_def(ch: String) -> Dictionary:
	return PROPS.get(ch, {})


static func tex(file: String) -> Texture2D:
	if not _tex_cache.has(file):
		_tex_cache[file] = load(DIR + file)
	return _tex_cache[file]


## Camper sheet: 4 walk frames x rows down / up / side-right, row 3 = sit down / up / side.
static func camper_frames(variant: int) -> SpriteFrames:
	var key := "camper_%d" % variant
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sheet := tex("camper_a.png" if variant == 0 else "camper_b.png")
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var rows := {"down": 0, "up": 1, "side": 2}
	for anim in rows.keys():
		sf.add_animation(anim)
		sf.set_animation_speed(anim, 8.0)
		for i in 4:
			sf.add_frame(anim, region(sheet, Rect2(i * 16, rows[anim] * 24, 16, 24)))
	var sits := {"sit_down": 0, "sit_up": 1, "sit_side": 2}
	for anim in sits.keys():
		sf.add_animation(anim)
		sf.add_frame(anim, region(sheet, Rect2(sits[anim] * 16, 72, 16, 24)))
	_frames_cache[key] = sf
	return sf


## A horizontal strip of equal frames, looping at `fps`.
static func strip_frames(file: String, frame_count: int, fps: float) -> SpriteFrames:
	var key := "%s_%d" % [file, frame_count]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sheet := tex(file)
	var fw := sheet.get_width() / frame_count
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	for i in frame_count:
		sf.add_frame("default", region(sheet, Rect2(i * fw, 0, fw, sheet.get_height())))
	_frames_cache[key] = sf
	return sf


static func region(sheet: Texture2D, r: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = r
	return at


## A sprite whose bottom-centre (minus `pad` pixels) sits on the node's origin.
static func ground_sprite(file: String, pad: int) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = tex(file)
	spr.centered = false
	var sz := spr.texture.get_size()
	spr.offset = Vector2(-floorf(sz.x * 0.5), -sz.y + pad)
	return spr
