class_name MapBuilder
extends Node2D
## Builds the world from a text .map file (data/maps/, see README there): an auto-tiled ground
## TileMapLayer (grass, forest floor, trail, animated water with shore collision, wooden planks,
## beach sand, rocky ground, marsh grass) and y-sorted props with small colliders. Interactive objects
## (branches, trees, campfire, logs, lanterns...) become Interactable nodes with stable IDs, kept in a
## coarse spatial grid so "what's near me" stays cheap on the big map. Actors (campers, animals) are
## added to `ysort`. Adapted from DiscoDino's MapBuilder.

const TILE := 16

@export_file("*.map") var map_path := "res://data/maps/camp.map"
@export var map_seed := 7

var width := 0
var height := 0
var ground_rows: PackedStringArray = []
var object_rows: PackedStringArray = []
var region_rows: PackedStringArray = []
var ground: TileMapLayer
var ysort: Node2D
var spawn_position := Vector2.ZERO
var interactables: Array[Interactable] = []
var water_cells: Array[Vector2i] = []
const GRID := 4                       # spatial grid cell size in tiles
var _grid: Dictionary = {}            # Vector2i -> Array[Interactable] (things that never move)


func _ready() -> void:
	add_to_group("map")
	_parse()
	_build_ground()
	ysort = Node2D.new()
	ysort.name = "YSort"
	ysort.y_sort_enabled = true
	add_child(ysort)
	_build_objects()
	_build_bounds()


func size_px() -> Vector2:
	return Vector2(width * TILE, height * TILE)


func _parse() -> void:
	var text := FileAccess.get_file_as_string(map_path)
	if text == "":
		push_error("MapBuilder: map file missing or empty: %s (is it in the export include_filter?)" % map_path)
	var section := ""
	for line in text.split("\n"):
		if line.begins_with("#") or line.strip_edges() == "":
			continue
		if line.begins_with("["):
			section = line.strip_edges()
			continue
		if section == "[ground]":
			ground_rows.append(line)
		elif section == "[objects]":
			object_rows.append(line)
		elif section == "[regions]":
			region_rows.append(line)
	height = ground_rows.size()
	width = ground_rows[0].length() if height > 0 else 0
	if object_rows.size() != height:
		push_error("MapBuilder: object grid height %d != ground %d in %s" % [object_rows.size(), height, map_path])


func ground_at(x: int, y: int) -> String:
	if y < 0 or y >= height or x < 0 or x >= width:
		return ":"
	return ground_rows[y][x]


## Region letter of a tile (c, n, e, s, w, m marsh water, v cove water); "c" if the map has none.
func region_at(x: int, y: int) -> String:
	if y < 0 or y >= region_rows.size() or x < 0 or x >= region_rows[y].length():
		return "c"
	return region_rows[y][x]


func object_at(x: int, y: int) -> String:
	if y < 0 or y >= object_rows.size() or x < 0 or x >= object_rows[y].length():
		return "_"
	return object_rows[y][x]


func _mask(x: int, y: int, chars: String) -> int:
	var m := 0
	if chars.contains(ground_at(x, y - 1)): m |= 1
	if chars.contains(ground_at(x + 1, y)): m |= 2
	if chars.contains(ground_at(x, y + 1)): m |= 4
	if chars.contains(ground_at(x - 1, y)): m |= 8
	return m


func _build_ground() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = PixelArt.tex("tiles.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	for x in 16:
		src.create_tile(Vector2i(x, 0))      # grass 0-7, forest floor 8-15
		src.create_tile(Vector2i(x, 1))      # trail masks
		src.create_tile(Vector2i(x, 2))      # water masks (2 animation frames stacked)
		src.set_tile_animation_columns(Vector2i(x, 2), 1)
		src.set_tile_animation_frames_count(Vector2i(x, 2), 2)
		src.set_tile_animation_frame_duration(Vector2i(x, 2), 0, 0.9)
		src.set_tile_animation_frame_duration(Vector2i(x, 2), 1, 0.9)
		_water_collision(src.get_tile_data(Vector2i(x, 2), 0), x)
		src.create_tile(Vector2i(x, 5))      # dock / bridge planks (walkable)
		src.create_tile(Vector2i(x, 6))      # beach sand masks
		src.create_tile(Vector2i(x, 7))      # rocky ground masks
	for x in 8:
		src.create_tile(Vector2i(x, 4))      # grass with small flowers
		src.create_tile(Vector2i(x, 8))      # marsh grass
	ground = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	add_child(ground)
	for y in height:
		for x in width:
			var ch := ground_at(x, y)
			var h := _hash(x, y)
			var coords := Vector2i(int(h * 8), 0)
			match ch:
				":":
					coords = Vector2i(8 + int(h * 8), 0)
				"=":
					coords = Vector2i(_mask(x, y, "="), 1)
				"~":
					coords = Vector2i(_mask(x, y, "~#"), 2)
					water_cells.append(Vector2i(x, y))
				"#":
					coords = Vector2i(_mask(x, y, "#"), 5)
				"s":
					coords = Vector2i(_mask(x, y, "s~"), 6)
				"^":
					coords = Vector2i(_mask(x, y, "^"), 7)
				",":
					coords = Vector2i(int(h * 8), 8)
				_:
					if _hash(x + 91, y + 17) < 0.06:
						coords = Vector2i(int(h * 8), 4)
			ground.set_cell(Vector2i(x, y), 0, coords)


## Full-tile blocker, inset on shore sides so the sandy edge stays walkable.
func _water_collision(td: TileData, mask: int) -> void:
	var l := -8.0 + (0.0 if mask & 8 else 5.0)
	var r := 8.0 - (0.0 if mask & 2 else 5.0)
	var t := -8.0 + (0.0 if mask & 1 else 5.0)
	var b := 8.0 - (0.0 if mask & 4 else 5.0)
	td.add_collision_polygon(0)
	td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(l, t), Vector2(r, t), Vector2(r, b), Vector2(l, b)]))


func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263 + map_seed * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float(h ^ (h >> 16)) / 4294967296.0


func _build_objects() -> void:
	_name_lanterns()
	for y in height:
		var row := object_rows[y] if y < object_rows.size() else ""
		for x in row.length():
			var ch := row[x]
			if ch == "_" or ch == " ":
				continue
			var base := Vector2(x * TILE + TILE * 0.5, y * TILE + TILE - 2)
			if ch == "P":
				spawn_position = base
				continue
			var def: Dictionary = PixelArt.prop_def(ch)
			if def.is_empty():
				push_warning("MapBuilder: unknown object '%s' at %d,%d" % [ch, x, y])
				continue
			var fixed := ch in PixelArt.NO_FLIP or ch == "w"
			var jitter := Vector2.ZERO if fixed else Vector2(roundf((_hash(x, y + 5) - 0.5) * 6.0), roundf((_hash(x + 3, y) - 0.5) * 4.0))
			var flip := not fixed and _hash(x, y + 9) < 0.5
			var node: Node2D = _interactive(ch, x, y, def, flip)
			if node == null:
				node = Node2D.new()
			node.position = base + jitter
			_dress(node, def, flip)
			ysort.add_child(node)
			if node is Interactable:
				interactables.append(node)
				_grid_add(node)


var _lantern_names: Dictionary = {}   # Vector2i -> lantern name


## The lantern nearest the campfire is the Hearth Lantern, the island one the Moon Lantern; the
## other three are named west to east: Water, Pot, Home (see Items.LANTERNS).
func _name_lanterns() -> void:
	var cells: Array[Vector2i] = []
	var fire := Vector2i.ZERO
	for y in height:
		for x in object_rows[y].length():
			if object_rows[y][x] == "L":
				cells.append(Vector2i(x, y))
			elif object_rows[y][x] == "F":
				fire = Vector2i(x, y)
	if cells.size() != 5:
		return
	cells.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(fire)) < Vector2(b).distance_to(Vector2(fire)))
	_lantern_names[cells[0]] = "hearth"
	var rest: Array[Vector2i] = cells.slice(1)
	var island: Vector2i = rest[0]
	for c in rest:
		if _water_count(c, 3) > _water_count(island, 3):
			island = c
	_lantern_names[island] = "moon"
	rest.erase(island)
	rest.sort_custom(func(a, b): return a.x < b.x)
	for i in rest.size():
		_lantern_names[rest[i]] = ["water", "pot", "home"][i]


func _water_count(c: Vector2i, r: int) -> int:
	var n := 0
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			if ground_at(x, y) == "~":
				n += 1
	return n


## Interactive objects by map character (null for plain props).
func _interactive(ch: String, x: int, y: int, def: Dictionary, flip: bool) -> Interactable:
	var node: Interactable = null
	var kind := ""
	match ch:
		"w", "n", "m":
			var p := Pickup.new()
			p.item = {"w": "branch", "n": "stone", "m": "mushroom"}[ch]
			p.draws_self = true
			node = p
			kind = p.item
		"B", "\"", "Q", "U", "J", "M":
			var h := Harvestable.new()
			h.kind = {"B": "bush", "\"": "grass", "Q": "apple", "U": "linden", "J": "hazel", "M": "mint"}[ch]
			h.flip = flip
			h.draws_self = true
			node = h
			kind = h.kind
		"F":
			node = Campfire.new()
			kind = "campfire"
		"C":
			var c := ChestObject.new()
			c.crate = true
			node = c
			kind = "crate"
		"l", "N", "Z", "L", "K":
			var o := CampObject.new()
			o.kind = {"l": "seat", "N": "board", "Z": "bed", "L": "lantern", "K": "block"}[ch]
			o.lantern_name = _lantern_names.get(Vector2i(x, y), "")
			node = o
			kind = o.kind
		_:
			if ch in PixelArt.TREES:
				var t := TreeObject.new()
				t.tex = def["tex"]
				t.pad = def["pad"]
				t.flip = flip
				t.draws_self = true
				node = t
				kind = "tree"
	if node:
		node.id = "%s@%d,%d" % [kind, x, y]
		node.name = node.id.replace("@", "_").replace(",", "_")
	return node


## Builds the node for something a player placed (WorldState "placed" object).
func spawn_placed(id: String) -> Interactable:
	var o := WorldState.get_object(id)
	var item: String = o.get("item", "")
	var def: Dictionary = PixelArt.PLACED.get(item, {})
	if def.is_empty():
		return null
	var node: Interactable
	match item:
		"chest":
			node = ChestObject.new()
			node.draws_self = true
		_:
			var c := CampObject.new()
			c.kind = {"workbench": "workbench", "tent": "bed", "bench": "seat", "camp_lantern": "lamp",
				"wind_chime": "chime", "cooking_pot": "pot", "garden_bed": "garden"}.get(item, "deco")
			c.draws_self = c.kind == "garden"
			node = c
	node.id = id
	node.name = id.replace("@", "_").replace(",", "_")
	var cells: Array = o["cells"]
	var w := cells.size()
	node.position = Vector2((float(cells[0][0]) + w / 2.0) * TILE, float(cells[0][1]) * TILE + TILE - 2)
	_dress(node, def, false)
	ysort.add_child(node)
	interactables.append(node)
	_grid_add(node)
	return node


func _grid_add(node: Interactable) -> void:
	var k := Vector2i(floori(node.position.x / (TILE * GRID)), floori(node.position.y / (TILE * GRID)))
	if not _grid.has(k):
		_grid[k] = []
	_grid[k].append(node)


## Fixed interactables within `radius` pixels of `pos` (moving ones live in the "mobile" group).
func interactables_near(pos: Vector2, radius: float) -> Array:
	var out: Array = []
	var span := TILE * GRID
	var k0 := Vector2i(floori((pos.x - radius) / span), floori((pos.y - radius) / span))
	var k1 := Vector2i(floori((pos.x + radius) / span), floori((pos.y + radius) / span))
	for ky in range(k0.y, k1.y + 1):
		for kx in range(k0.x, k1.x + 1):
			for n in _grid.get(Vector2i(kx, ky), []):
				if is_instance_valid(n) and n.position.distance_to(pos) <= radius:
					out.append(n)
	return out


## Cells a placeable of `width` tiles would cover with its middle at `cell`.
static func footprint(cell: Vector2i, width: int) -> Array:
	var x0 := cell.x - int((width - 1) / 2.0)
	var out: Array = []
	for i in width:
		out.append([x0 + i, cell.y])
	return out


## True where the map itself does not allow building: water, planks, trees, rocks, camp things.
func cell_blocked(cell: Vector2i) -> bool:
	if cell.x < 1 or cell.y < 1 or cell.x >= width - 1 or cell.y >= height - 1:
		return true
	if not ground_at(cell.x, cell.y) in [".", ":", "=", "s", "^", ","]:
		return true
	return not object_at(cell.x, cell.y) in ["_", "*", "P"]


## A shore spot by the dock for the travelling merchant: land with open water just north of it.
func merchant_spot() -> Vector2:
	var dock_x := -1
	var dock_y := -1
	for y in height:
		for x in width:
			if ground_at(x, y) == "#" and y > dock_y and x < width / 2 + 10:
				dock_x = x
				dock_y = y
	var best := Vector2.INF
	var best_d := INF
	for y in range(dock_y - 3, dock_y + 6):
		for x in range(dock_x + 4, dock_x + 11):
			var water := true
			for dx in range(-2, 3):
				water = water and ground_at(x + dx, y - 1) == "~" and object_at(x + dx, y - 1) != "o"
			if ground_at(x, y) in [".", "="] and water and object_at(x, y) == "_" and object_at(x, y + 1) in ["_", "*"]:
				var d := Vector2(x - dock_x - 5, y - dock_y).length()
				if d < best_d:
					best_d = d
					best = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE - 2)
	return best


## Fishing spot type of a water cell: "marsh" (marsh pools), "cove" (Pebble Cove), "stream"
## (narrow water: creek, river), "deep" (no land within two tiles) or "shore".
func water_kind(cell: Vector2i) -> String:
	match region_at(cell.x, cell.y):
		"m":
			return "marsh"
		"v":
			return "cove"
	var water := 0
	var land := 0
	for y in range(cell.y - 2, cell.y + 3):
		for x in range(cell.x - 2, cell.x + 3):
			if ground_at(x, y) in ["~", "#"]:
				water += 1
			else:
				land += 1
	if water < 14:
		return "stream"
	return "deep" if land == 0 else "shore"


## Sprite (bottom-centre on the node) and an optional static collider.
func _dress(node: Node2D, def: Dictionary, flip: bool) -> void:
	var col: Array = def["collider"]
	if not col.is_empty():
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		if col[0] == "circle":
			var c := CircleShape2D.new()
			c.radius = col[1]
			shape.shape = c
			shape.position = Vector2(0, col[2])
		else:
			var rs := RectangleShape2D.new()
			rs.size = Vector2(col[1], col[2])
			shape.shape = rs
			shape.position = Vector2(0, col[3])
		body.add_child(shape)
		node.add_child(body)
	if node is Interactable and node.draws_self:
		return   # pickups, trees, plants and chests draw their own sprites
	if def.get("frames", 1) > 1:   # animated prop (the waterfall)
		var a := AnimatedSprite2D.new()
		a.sprite_frames = PixelArt.strip_frames(def["tex"], def["frames"], 6.0)
		a.centered = false
		var fw: float = a.sprite_frames.get_frame_texture("default", 0).get_width()
		var fh: float = a.sprite_frames.get_frame_texture("default", 0).get_height()
		a.offset = Vector2(-floorf(fw * 0.5), -fh + float(def["pad"]))
		a.play()
		node.add_child(a)
		return
	var spr := PixelArt.ground_sprite(def["tex"], def["pad"])
	spr.flip_h = flip
	node.add_child(spr)
	node.move_child(spr, 0)


## Footstep surface: "wood" (planks), "dirt" (trail, rocks), "sand" (shore, beach), "needles"
## (forest), "grass".
func surface_at(world_pos: Vector2) -> String:
	match ground_at(floori(world_pos.x / TILE), floori(world_pos.y / TILE)):
		"#":
			return "wood"
		"=", "^":
			return "dirt"
		"~", "s":
			return "sand"
		":":
			return "needles"
	return "grass"


## Distance in pixels from `world_pos` to the nearest water tile centre (searches `max_tiles`).
func water_distance(world_pos: Vector2, max_tiles: int = 10) -> float:
	var c := Vector2i(world_pos / TILE)
	var best := INF
	for y in range(c.y - max_tiles, c.y + max_tiles + 1):
		for x in range(c.x - max_tiles, c.x + max_tiles + 1):
			if ground_at(x, y) == "~":
				best = minf(best, world_pos.distance_to(Vector2(x * TILE + 8, y * TILE + 8)))
	return best


## A random water tile centre within `radius_tiles` of `world_pos` (or Vector2.INF).
func random_water_near(world_pos: Vector2, radius_tiles: int, rng: RandomNumberGenerator) -> Vector2:
	var c := Vector2i(world_pos / TILE)
	var options: Array[Vector2i] = []
	for cell in water_cells:
		if absi(cell.x - c.x) <= radius_tiles and absi(cell.y - c.y) <= radius_tiles:
			options.append(cell)
	if options.is_empty():
		return Vector2.INF
	var pick := options[rng.randi() % options.size()]
	return Vector2(pick.x * TILE + 8, pick.y * TILE + 8)


func is_water_at(world_pos: Vector2) -> bool:
	return ground_at(floori(world_pos.x / TILE), floori(world_pos.y / TILE)) == "~"


func is_land(cell: Vector2i) -> bool:
	return ground_at(cell.x, cell.y) in [".", ":", "=", "s", "^", ","]


func _build_bounds() -> void:
	var s := size_px()
	var body := StaticBody2D.new()
	body.name = "Bounds"
	add_child(body)
	for r in [Rect2(-32, -32, s.x + 64, 32), Rect2(-32, s.y, s.x + 64, 32), Rect2(-32, 0, 32, s.y), Rect2(s.x, 0, 32, s.y)]:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		cs.shape = rs
		cs.position = r.get_center()
		body.add_child(cs)
