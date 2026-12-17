class_name AnimalDirector
extends RefCounted
## Puts the animals into the world: wild ones in their regions (AnimalData.POPULATION), ducks on the
## lake, the cove and the marsh pools, owls in trees, and the four friends around the camp.
## Deterministic, so in co-op (M2) both games place the same animals.

static func populate(map: MapBuilder, seed_value: int = 31) -> Array[Animal]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Animal] = []
	var cells_by_region := {}
	var water_by := {"lake": [], "v": [], "m": []}
	var trees_by := {}
	for y in map.height:
		for x in map.width:
			var r := map.region_at(x, y)
			var g := map.ground_at(x, y)
			if g == "~":
				var key := r if r in ["v", "m"] else "lake"
				if key != "lake" or map.water_kind(Vector2i(x, y)) != "stream":
					water_by[key].append(Vector2i(x, y))
			elif map.is_land(Vector2i(x, y)) and g != "=" and map.object_at(x, y) in ["_", "*", "\"", "f"]:
				if not cells_by_region.has(r):
					cells_by_region[r] = []
				cells_by_region[r].append(Vector2i(x, y))
			if map.object_at(x, y) in PixelArt.TREES:
				if not trees_by.has(r):
					trees_by[r] = []
				trees_by[r].append(Vector2i(x, y))
	var n := 0
	for species in AnimalData.POPULATION.keys():
		var per: Dictionary = AnimalData.POPULATION[species]
		for region in per.keys():
			var pool: Array
			if species == "duck":
				pool = water_by.get(region, [])
			elif species == "owl":
				pool = trees_by.get(region, [])
			else:
				pool = cells_by_region.get(region, [])
			for i in int(per[region]):
				if pool.is_empty():
					break
				var cell: Vector2i = pool[rng.randi() % pool.size()]
				out.append(_make(map, species, "", "animal@%s@%d" % [species, n], cell))
				n += 1
	var camp := Vector2i(map.spawn_position / 16.0)
	for f in [["fox", Vector2i(14, -2)], ["raccoon", Vector2i(-13, 2)], ["cat", Vector2i(3, -3)], ["squirrel", Vector2i(-8, -6)]]:
		var cell: Vector2i = _land_near(map, camp + f[1])
		out.append(_make(map, f[0], f[0], "friend_animal@" + f[0], cell))
	return out


static func _make(map: MapBuilder, species: String, friend: String, id: String, cell: Vector2i) -> Animal:
	var a := Animal.new()
	a.species = species
	a.friend = friend
	a.id = id
	a.map = map
	a.name = id.replace("@", "_")
	a.home = Vector2(cell.x * 16 + 8, cell.y * 16 + 12)
	a.position = a.home
	map.ysort.add_child(a)
	return a


static func _land_near(map: MapBuilder, c: Vector2i) -> Vector2i:
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p: Vector2i = c + Vector2i(dx, dy)
				if map.is_land(p) and map.object_at(p.x, p.y) in ["_", "*", "\""]:
					return p
	return c
