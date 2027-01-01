extends RefCounted
## Río Esperanza. Station s increases west, in metres along the X axis.
## Rows encode station, level, half-width and centre depth in metres.
const SOURCE := 32
const LIP := 64
const POOL := 68
const BRIDGE := 364
const FORD := 480
const MOUTH := 720
const PROFILE := [
	Vector4(32,38,3,.0), Vector4(38,36,4,.65), Vector4(54,28,4,.75),
	Vector4(64,26,3.5,.65), Vector4(68,12,6,3), Vector4(78,12,11,4),
	Vector4(90,12,9,2.1), Vector4(108,6,6,.9), Vector4(128,1.5,6,1.1),
	Vector4(154,.75,9,1.8), Vector4(176,.75,28,3.6), Vector4(212,.75,38,6),
	Vector4(244,.75,26,4), Vector4(272,.75,8,1.6), Vector4(320,.63,9,1.9),
	Vector4(364,.55,7,1.55), Vector4(420,.46,10,2.3), Vector4(466,.38,10,1.25),
	Vector4(476,.36,12,.36), Vector4(484,.34,12,.36), Vector4(500,.31,9,1.5),
	Vector4(560,.22,9,1.8), Vector4(620,.12,11,1.7), Vector4(680,.04,14,2.1),
	Vector4(720,0,18,2.4)
]

static func center(s: float) -> float:
	return -744.0 + smoothstep(92,170,s)*(14.0*sin((s-120)*.032)+6.0*sin(s*.07))-49.0*smoothstep(520,700,s)

static func section(s: float) -> Vector4:
	for i in range(1,PROFILE.size()):
		var b: Vector4 = PROFILE[i]
		if s <= b.x:
			var a: Vector4 = PROFILE[i-1]
			var row := a.lerp(b,clampf((s-a.x)/(b.x-a.x),0,1))
			# Small lobes around the basin, fading out beside the crossings.
			var lobes := smoothstep(70,126,s)*(1.0-smoothstep(286,340,s))
			row.z *= 1.0+lobes*(.115*sin(s*.177)+.052*sin(s*.308))
			return row
	return PROFILE.back()

static func nearby(p: Vector2) -> bool:
	return p.x <= -20 and p.x >= -744 and p.y < -656 and p.y > -860

static func margin(p: Vector2) -> float:
	if not nearby(p): return INF
	return absf(p.y-center(-p.x))-section(-p.x).z

static func carve(p: Vector2, original: float) -> float:
	if not nearby(p): return original
	var s := -p.x
	var row := section(s)
	var lateral := absf(p.y-center(s))
	var bank := lateral-row.z
	if bank >= 24: return original
	var bed := row.y-row.w*(1.0-pow(minf(lateral/row.z,1.0),2.0))
	# A rock step under the airborne nappe, not a sloped swimmable ramp.
	if s > LIP and s < POOL and bank < 0:
		bed = lerpf(bed,11.0,smoothstep(0,2,-bank))
	if bank > 0:
		bed = row.y + minf(bank*.24,1.55)
	# Broken stone shoulders flanking the lip, clear of the channel.
	var scar := smoothstep(40,62,s)*(1.0-smoothstep(75,108,s))
	if bank > 0 and scar > 0:
		bed += scar*smoothstep(0,8,bank)*(3.0+2.1*sin(.64*s+.22*p.y)+1.65*cos(p.y*.73))
	var weight := smoothstep(20,SOURCE,s)*(1.0-smoothstep(MOUTH,744,s))
	return lerpf(original,bed,weight*(1.0-smoothstep(4,24,bank)))

static func level(p: Vector2) -> float:
	var s := -p.x
	if s < SOURCE or s > MOUTH or not nearby(p): return -INF
	var row := section(s)
	if absf(p.y-center(s)) >= row.z: return -INF
	if s > LIP and s < POOL: return 12.0
	return row.y

static func current(p: Vector2) -> Vector3:
	if not is_finite(level(p)): return Vector3.ZERO
	var s := -p.x
	var row := section(s)
	var side := absf(p.y-center(s))/row.z
	var direction := Vector3(-1,0,(center(s+1)-center(s-1))*.5).normalized()
	var speed := clampf(10.0/maxf(1,row.z*row.w),.07,2.37)
	if s >= POOL and s < 86: speed += 1.35*(1.0-smoothstep(POOL,86,s))
	return direction*speed*(1.0-side*side)*(1.0-smoothstep(680,MOUTH,s))
