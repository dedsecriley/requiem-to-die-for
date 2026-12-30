extends RefCounted
## Fictional Isla Libre. World metres, no imported geographic data.
const ROAD := preload("res://scripts/ui/road_network.gd")
const PATH := "res://data/map/island_atlas.json"
const BOUNDS := Rect2(-1536,-1024,3072,2048)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
var roads := ROAD.new(data.nodes, data.edges, 180.0)

static func base_height(p: Vector2) -> float:
	var r := Vector2(p.x / 1380.0, p.y / 940.0).length()
	var ridge := 32.0 + 12.0 * sin(p.x * 0.006) * cos(p.y * 0.009) + 15.0 * cos(p.x * 0.003 + p.y * 0.004)
	return (1.0 - r * r) * ridge - 2.0

var approach := Vector2.ZERO
var junction := Vector2.ZERO

func connect_highway(start: Vector2, finish: Vector2) -> void:
	approach = start
	junction = finish
	roads.nodes.append(start)
	roads.edges.append([roads.nodes.size()-1, roads.nodes.find(finish)])

func deck(z: float) -> float:
	return lerpf(0.87, base_height(junction), smoothstep(approach.y, junction.y, z))

func height(p: Vector2) -> float:
	if approach != junction and p.y < junction.y and absf(p.x) < 18:
		return lerpf(deck(p.y), base_height(p), smoothstep(4, 18, absf(p.x)))
	var h := base_height(p)
	var q := roads.snap(p)
	if q.distance < 18.0:
		h = lerpf(base_height(q.point), h, smoothstep(6.0, 18.0, q.distance))
	return h

static func is_land(p: Vector2) -> bool:
	return base_height(p) > 1.0

static func tint(h: float) -> Color:
	if h < 0.0: return Color("#295c70")
	if h < 4.0: return Color("#d5c49a")
	if h < 19.0: return Color("#8b9e65")
	if h < 35.0: return Color("#627e52")
	return Color("#425e47")

## Direct pedestrian estimate only when every sampled point remains on land.
func walking_route(start: Vector2, finish: Vector2) -> Dictionary:
	var points: Array = []
	var n := maxi(1,ceili(start.distance_to(finish)/12.0))
	for i in range(n+1):
		var p := start.lerp(finish,float(i)/n)
		if not is_land(p):
			return {"points":[],"distance":0.0,"turn_hint":"No walking route","access_distance":0.0}
	points = [start,finish]
	return {"points":points,"distance":start.distance_to(finish),"turn_hint":"Cross-country estimate","access_distance":0.0}

## Cached relief from the same terrain height field; avoids thousands of UI draw calls.
func relief_texture() -> ImageTexture:
	var img := Image.create(192,128,false,Image.FORMAT_RGB8)
	var cell := BOUNDS.size / Vector2(img.get_size())
	for z in img.get_height():
		for x in img.get_width():
			var p := BOUNDS.position + (Vector2(x,z)+Vector2(0.5,0.5))*cell
			var h := base_height(p)
			var color := tint(h)
			if h > 0:
				var slope := base_height(p + Vector2(-10,-10)) - h
				color = color.lightened(clampf(slope * 0.09,0,0.15)).darkened(clampf(-slope * 0.09,0,0.15))
			img.set_pixel(x,z,color)
	return ImageTexture.create_from_image(img)
