class_name CampMapData
extends RefCounted
## The map picture behind the minimap and the full map: one pixel per tile (grass, forest floor,
## trail, water, planks, trees), covered by fog until the camper has walked near. The explored
## cells are saved per player.

const REVEAL_TILES := 7
const COLORS := {".": Color(0.37, 0.6, 0.29), ":": Color(0.27, 0.35, 0.2), "=": Color(0.74, 0.6, 0.42),
	"~": Color(0.2, 0.43, 0.57), "#": Color(0.58, 0.39, 0.22)}
const TREE := Color(0.15, 0.29, 0.18)
const FOG := Color(0.13, 0.1, 0.09)

var width := 0
var height := 0
var fog := PackedByteArray()      # 1 = explored
var texture: ImageTexture
var _base: Image
var _img: Image
var _dirty := true


func build(map: MapBuilder) -> void:
	width = map.width
	height = map.height
	_base = Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var c: Color = COLORS.get(map.ground_at(x, y), COLORS["."])
			if map.object_at(x, y) in PixelArt.TREES:
				c = TREE
			_base.set_pixel(x, y, c)
	_img = _base.duplicate()
	if fog.size() != width * height:
		fog = PackedByteArray()
		fog.resize(width * height)
	texture = ImageTexture.create_from_image(_img)
	_dirty = true


func explored(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height and fog[cell.y * width + cell.x] == 1


## Marks cells around `world_pos` as explored. Returns true when something new was seen.
func reveal(world_pos: Vector2) -> bool:
	var c := Vector2i(world_pos / 16.0)
	var changed := false
	for y in range(c.y - REVEAL_TILES, c.y + REVEAL_TILES + 1):
		for x in range(c.x - REVEAL_TILES, c.x + REVEAL_TILES + 1):
			if x < 0 or y < 0 or x >= width or y >= height:
				continue
			if Vector2(x - c.x, (y - c.y) * 1.2).length() > REVEAL_TILES:
				continue
			if fog[y * width + x] == 0:
				fog[y * width + x] = 1
				changed = true
	if changed:
		_dirty = true
	return changed


func explored_count() -> int:
	var n := 0
	for b in fog:
		n += b
	return n


func update_texture() -> void:
	if not _dirty or _base == null:
		return
	_dirty = false
	for y in height:
		for x in width:
			_img.set_pixel(x, y, _base.get_pixel(x, y) if fog[y * width + x] == 1 else FOG)
	texture.update(_img)


func fog_string() -> String:
	return Marshalls.raw_to_base64(fog)


func set_fog_string(s: String) -> void:
	var raw := Marshalls.base64_to_raw(s)
	if raw.size() == width * height or width == 0:
		fog = raw
		_dirty = true
