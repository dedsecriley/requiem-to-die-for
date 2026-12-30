extends RefCounted
## Fictional Isla Libre. World metres, no imported geographic data.
const River := preload("res://scripts/world/esperanza.gd")
const Highlands := preload("res://scripts/world/highlands.gd")
const ROAD := preload("res://scripts/ui/road_network.gd")
const PATH := "res://data/map/island_atlas.json"
const BOUNDS := Rect2(-1536,-1024,3072,2048)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
var roads := ROAD.new(data.nodes, data.edges, 180.0)

# Index all road segments within the 18 m grading corridor once. Atlas
# routing still uses the full graph, including distant approach segments.
var _nearby: Dictionary = {}

func _init() -> void:
	for edge in roads.edges:
		var a: Vector2 = roads.nodes[edge[0]]
		var b: Vector2 = roads.nodes[edge[1]]
		var box := Rect2(a,Vector2.ZERO).expand(b).grow(18.0)
		for x in range(floori(box.position.x/64),floori(box.end.x/64)+1):
			for z in range(floori(box.position.y/64),floori(box.end.y/64)+1):
				var key := Vector2i(x,z)
				if not _nearby.has(key): _nearby[key] = []
				_nearby[key].append([a,b])

func road_point(p: Vector2) -> Vector2:
	var best := Vector2.INF
	var limit := 18.0 * 18.0
	for pair in _nearby.get(Vector2i((p/64).floor()),[]):
		var q := Geometry2D.get_closest_point_to_segment(p,pair[0],pair[1])
		var d := p.distance_squared_to(q)
		if d < limit:
			limit = d
			best = q
	return best

static func base_height(p: Vector2) -> float:
	var r := Vector2(p.x / 1380.0, p.y / 940.0).length()
	var ridge := 32.0 + 12.0 * sin(p.x * 0.006) * cos(p.y * 0.009) + 15.0 * cos(p.x * 0.003 + p.y * 0.004)
	var h := (1.0 - r * r) * ridge - 2.0 + Highlands.relief(p)
	# A wave-cut headland east of the lookout. Preserve the low southern beach.
	if p.x > 1100 and p.y > 120 and p.y < 460:
		var shelf := 1280.0-.29*(p.y-180)+12*sin(p.y*.078)+5*cos(p.y*.17)
		var mask := smoothstep(1100,1200,p.x)*smoothstep(120,210,p.y)*(1.0-smoothstep(365,460,p.y))
		h += mask*((16.0+3.0*sin(p.y*.089))*(1.0-smoothstep(shelf-16,shelf+5,p.x))-4.0*smoothstep(shelf-8,shelf+10,p.x))
	return River.carve(p,h)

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
	var q := road_point(p)
	if q.is_finite():
		h = lerpf(base_height(q), h, smoothstep(6.0, 18.0, p.distance_to(q)))
	return h

static func is_land(p: Vector2) -> bool:
	return base_height(p) > maxf(1.0,River.level(p))

static func tint(h: float) -> Color:
	if h < 0.0: return Color("#295c70")
	if h < 4.0: return Color("#d5c49a")
	if h < 19.0: return Color("#8b9e65")
	if h < 35.0: return Color("#627e52")
	if h < 65: return Color("#425e47")
	return Color("#54734b").lerp(Color("#afa078"),smoothstep(65,220,h))

## Direct pedestrian estimate only when every sampled point remains on land.
func walking_route(start: Vector2, finish: Vector2) -> Dictionary:
	var points: Array = []
	var n := maxi(1,ceili(start.distance_to(finish)/12.0))
	for i in range(n+1):
		var p := start.lerp(finish,float(i)/n)
		if i > 0 and absf(base_height(p)-base_height(start.lerp(finish,float(i-1)/n))) > start.distance_to(finish)/n * 0.85:
			return {"points":[],"distance":0.0,"turn_hint":"Steep terrain · follow trail posts","access_distance":0.0}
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
			if River.level(p) > h: color = Color("287a84")
			img.set_pixel(x,z,color)
	return ImageTexture.create_from_image(img)
