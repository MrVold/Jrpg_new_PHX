extends RefCounted

static func path_distance(pos: Vector2, paths: Array) -> float:
	var best := INF
	for path: Array in paths:
		for i in range(path.size() - 1):
			var point := Geometry2D.get_closest_point_to_segment(pos, path[i], path[i + 1])
			best = minf(best, pos.distance_to(point))
	return best

# Regions that can hold water, including the ripple along lake shores.
static func water_bounds(layout: Dictionary) -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	for lake: Vector4 in layout.lakes:
		# The ripple peaks at 1.15, so the shore ends within sqrt(1.15) radii.
		var reach := Vector2(lake.z, lake.w) * 1.08
		bounds.append(Rect2(Vector2(lake.x, lake.y) - reach, reach * 2.0))
	for i in range(layout.river.size() - 1):
		var segment := Rect2(layout.river[i], Vector2.ZERO).expand(layout.river[i + 1])
		bounds.append(segment.grow(float(layout.width) + 1.0))
	return bounds

static func water_at(pos: Vector2, layout: Dictionary, margin: float = 0.0) -> bool:
	# Roads cross water on bridges.
	if path_distance(pos, layout.routes) < 23.0 + margin:
		return false
	var sample := Vector2(2560 - pos.x if layout.get("flip_x", false) else pos.x,
		1664 - pos.y if layout.get("flip_y", false) else pos.y)
	var ripple := 1.0 + 0.09 * sin(sample.x * 0.045) + 0.06 * cos(sample.y * 0.055)
	for lake: Vector4 in layout.lakes:
		var d := Vector2((pos.x - lake.x) / (lake.z + margin), (pos.y - lake.y) / (lake.w + margin))
		if d.length_squared() < ripple:
			return true
	if not layout.river.is_empty():
		if path_distance(pos, [layout.river]) < float(layout.width) + margin:
			return true
	return false

static func safe_spawn(pos: Vector2, layout: Dictionary) -> bool:
	return pos.x > 100 and pos.y > 100 and pos.x < 2460 and pos.y < 1564 \
		and not water_at(pos, layout, 18) and pos.distance_to(layout.center) > 85
