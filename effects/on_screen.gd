extends RefCounted

# Reports whether an animated node is close enough to the view to need a redraw.
# The margin covers the largest telegraph and one tick of camera travel.
const MARGIN := 260.0

static func near_view(node: CanvasItem) -> bool:
	var at := node.get_global_transform_with_canvas().origin
	return node.get_viewport_rect().grow(MARGIN).has_point(at)
