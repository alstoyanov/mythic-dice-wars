class_name ObstacleArt
extends RefCounted
## How the obstacles of a designed realm look on the map (docs/CAMPAIGNS.md §4.2): every kind in its
## realm's style, drawn in code into a MeshBuilder in flat colours like the rest of the map: a cell's top
## (water, rock, sand…) with its marks (ripples, reeds, cracks), and for the raised kinds the pieces
## standing on it (peaks, trees). Painted pieces (assets/obstacles/<style>/1.png … 4.png, see
## docs/art_prompts/09_obstacles.md) replace the drawn peaks and trees where they exist (RealmView).
## Obstacles are never tinted by an owner: they look the same all war.

## Each kind's ground height against the land's lowest level (world units; a step of elevation is 5).
## The raised kinds stand as high as the highest land, so nothing in front of them is ever higher (they
## are drawn over the land); the others lie at or below the lowest land (drawn under it).
const HEIGHT := {"mountains": 10.0, "forest": 10.0, "river": -2.5, "swamp": -1.5, "canyon": -7.0, "lava": -1.0, "dunes": 0.0}
const RAISED := ["mountains", "forest"]

const DEFAULT_STYLE := {"mountains": "rock", "forest": "broadleaf", "river": "river", "swamp": "swamp",
	"canyon": "rock", "lava": "lava", "dunes": "dunes"}
## The realms whose obstacles look different from DEFAULT_STYLE.
const STYLES := {
	"norse": {"mountains": "snow", "forest": "pine", "canyon": "ice"},
	"indian": {"mountains": "snow", "forest": "jungle"},
	"chinese": {"mountains": "karst", "forest": "bamboo"},
	"mayan": {"forest": "jungle", "canyon": "cenote"},
	"yoruba": {"mountains": "granite", "forest": "jungle"},
	"polynesian": {"mountains": "volcanic", "forest": "jungle", "river": "lagoon"},
}

## The style of a kind in a realm, as "<kind>_<style>" (the name of its folder of pictures).
static func style(realm: String, kind: String) -> String:
	return "%s_%s" % [kind, STYLES.get(realm, {}).get(kind, DEFAULT_STYLE[kind])]


static func is_raised(kind: String) -> bool:
	return RAISED.has(kind)


## The colour of a kind's ground (`terrain`: the realm's colours, Looks.TERRAIN).
static func ground(kind: String, st: String, terrain: Dictionary) -> Color:
	var top: Color = terrain["top"]
	var cliff: Color = terrain["cliff"]
	match st:
		"mountains_snow":
			return Color("8d98a6")
		"mountains_karst":
			return Color("6f7d62")
		"mountains_volcanic":
			return Color("3d3633")
		"mountains_granite":
			return cliff.lerp(Color("8a7f74"), 0.6)
		"canyon_ice":
			return Color("9cc2d8")
		"canyon_cenote":
			return Color("1f5c5a")
		"river_lagoon":
			return Color("3dbab2")
	match kind:
		"mountains":
			return cliff.lerp(Color("9a8f80"), 0.45)
		"forest":
			return Color("2c4429")
		"river":
			return (terrain["sea"] as Color).lightened(0.3).lerp(Color("4a96cc"), 0.4)
		"swamp":
			return top.lerp(Color("4a5634"), 0.72)
		"canyon":
			return cliff.darkened(0.3)
		"lava":
			return Color("2a2220")
		"dunes":
			return top.lerp(Color("ead2a0"), 0.65)
	return top


## The colour of a kind's cliffs (the sides facing the camera).
static func cliff_color(kind: String, st: String, terrain: Dictionary) -> Color:
	match kind:
		"river":
			return ground(kind, st, terrain).darkened(0.1)  # a waterfall where it leaves the island
		"lava":
			return Color("3a2a24")
		"canyon":
			return (terrain["cliff"] as Color).darkened(0.3)
		"mountains":
			return ground(kind, st, terrain).darkened(0.25)
	return terrain["cliff"]


## A cell's top in its kind's colour, with its flat marks. `pts`: the top's outline; `centre`: its middle.
static func add_top(mb: MeshBuilder, kind: String, st: String, pts: PackedVector2Array, centre: Vector2,
		terrain: Dictionary, rng: RandomNumberGenerator) -> void:
	var g := ground(kind, st, terrain)
	var j := rng.randf_range(-0.03, 0.03)
	mb.polygon(pts, Color(g.r + j, g.g + j, g.b + j))
	var w := _width(pts)
	match kind:
		"river":
			var light := g.lightened(0.35)
			for i in rng.randi_range(1, 2):
				var at := _inside(pts, centre, rng, 0.6)
				var len := w * rng.randf_range(0.12, 0.22)
				mb.line(at - Vector2(len, 0.0), at + Vector2(len, len * 0.15), Color(light, 0.75), 1.1)
		"swamp":
			var pool := _inside(pts, centre, rng, 0.45)
			_ellipse(mb, pool, Vector2(w * 0.17, w * 0.08), Color("2c4a46"))
			_ellipse(mb, pool - Vector2(w * 0.03, w * 0.015), Vector2(w * 0.07, w * 0.025), Color("4f7470"))
			for i in rng.randi_range(2, 4):
				var foot := _inside(pts, centre, rng, 0.7)
				var tall := rng.randf_range(4.0, 7.0)
				mb.line(foot, foot + Vector2(rng.randf_range(-1.0, 1.0), -tall), Color("5d6b30"), 0.9)
				mb.line(foot + Vector2(0.0, -tall), foot + Vector2(0.0, -tall - 2.2), Color("8a6a3a"), 1.5)
		"canyon":
			if st == "canyon_cenote":
				_ellipse(mb, centre, Vector2(w * 0.22, w * 0.1), Color("2f8a84"))
			else:
				for i in 3:
					mb.circle(_inside(pts, centre, rng, 0.7), rng.randf_range(0.7, 1.3), g.lightened(0.18), 6)
		"lava":
			var glow := Color("ff6a1a")
			var a := _inside(pts, centre, rng, 0.8)
			var b := _inside(pts, centre, rng, 0.8)
			var mid := (a + b) / 2.0 + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 1.0))
			mb.polyline(PackedVector2Array([a, mid, b]), Color(glow, 0.55), 2.4)
			mb.polyline(PackedVector2Array([a, mid, b]), Color("ffc04a"), 0.9)
			if rng.randf() < 0.45:
				var pool := _inside(pts, centre, rng, 0.5)
				_ellipse(mb, pool, Vector2(w * 0.11, w * 0.05), glow)
				_ellipse(mb, pool, Vector2(w * 0.05, w * 0.022), Color("ffd27a"))
		"dunes":
			var at := _inside(pts, centre, rng, 0.4)
			var span := w * rng.randf_range(0.3, 0.42)
			var crest := PackedVector2Array()
			for i in 7:
				var t := i / 6.0
				crest.append(at + Vector2((t - 0.5) * 2.0 * span, -sin(t * PI) * span * 0.35))
			var shade := PackedVector2Array()
			for p in crest:
				shade.append(p + Vector2(0.0, 1.6))
			mb.polyline(shade, g.darkened(0.2), 1.6)
			mb.polyline(crest, g.lightened(0.28), 1.0)


## What stands on a raised cell, drawn: a peak (or a pillar, a dome, a volcano) or a few trees.
static func add_props(mb: MeshBuilder, kind: String, st: String, pts: PackedVector2Array, centre: Vector2,
		terrain: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := _width(pts)
	if kind == "mountains":
		var rock := ground(kind, st, terrain).lightened(0.08)
		match st:
			"mountains_karst":
				for i in 2:
					var foot := _inside(pts, centre, rng, 0.45) + Vector2(0.0, 2.0)
					_pillar(mb, foot, w * rng.randf_range(0.16, 0.22), rng.randf_range(20.0, 32.0), Color("8e9a86"))
			"mountains_granite":
				_dome(mb, centre + Vector2(rng.randf_range(-2.0, 2.0), 3.0), w * 0.48, rng.randf_range(11.0, 17.0), rock)
			"mountains_volcanic":
				_peak(mb, pts, centre, rng.randf_range(15.0, 21.0), rock, false, rng, true)
			_:
				if rng.randf() < 0.6:  # a smaller peak behind
					var back := PackedVector2Array()
					for p in pts:
						back.append(centre + (p - centre) * 0.7 + Vector2(rng.randf_range(-5.0, 5.0), -3.0))
					_peak(mb, back, centre + Vector2(0.0, -3.0), rng.randf_range(12.0, 17.0), rock.darkened(0.05),
						st == "mountains_snow", rng, false)
				_peak(mb, pts, centre, rng.randf_range(17.0, 26.0), rock, st == "mountains_snow", rng, false)
		return
	# forest: three to five trees, back to front
	var feet: Array[Vector2] = []
	for i in rng.randi_range(3, 5):
		feet.append(_inside(pts, centre, rng, 0.75))
	feet.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for foot in feet:
		var s := rng.randf_range(0.85, 1.2)
		match st:
			"forest_pine":
				mb.line(foot, foot + Vector2(0.0, -3.0 * s), Color("4a3524"), 1.6)
				for k in 3:
					var base := foot + Vector2(0.0, -2.0 * s - k * 4.2 * s)
					var half := (6.0 - k * 1.5) * s
					var tip := base + Vector2(0.0, -7.0 * s)
					mb.polygon(PackedVector2Array([base + Vector2(-half, 0.0), tip, base]), Color("356e48"))
					mb.polygon(PackedVector2Array([base, tip, base + Vector2(half, 0.0)]), Color("234d33"))
			"forest_bamboo":
				for k in 4:
					var x := (k - 1.5) * 2.2 * s
					var top := foot + Vector2(x + rng.randf_range(-1.0, 1.0), -rng.randf_range(13.0, 19.0) * s)
					mb.line(foot + Vector2(x, 0.0), top, Color("8bb35a"), 1.1)
					mb.line(top, top + Vector2(3.5, 1.5), Color("5f9a3e"), 1.4)
					mb.line(top + Vector2(0.0, 4.0), top + Vector2(-3.5, 5.0), Color("5f9a3e"), 1.4)
			"forest_jungle":
				mb.line(foot, foot + Vector2(0.0, -6.0 * s), Color("4a3524"), 1.8)
				var c := foot + Vector2(0.0, -9.0 * s)
				mb.circle(c + Vector2(-2.5, 1.0) * s, 5.0 * s, Color("245a30"), 10)
				mb.circle(c + Vector2(2.8, 0.5) * s, 4.6 * s, Color("2f6b3a"), 10)
				mb.circle(c + Vector2(0.0, -2.5) * s, 4.4 * s, Color("3e8a44"), 10)
				mb.circle(c + Vector2(-1.2, -3.6) * s, 1.8 * s, Color("5fa85a"), 8)
			_:
				mb.line(foot, foot + Vector2(0.0, -5.0 * s), Color("4a3524"), 1.6)
				var c := foot + Vector2(0.0, -9.0 * s)
				mb.circle(c, 5.5 * s, Color("3f6b35"), 12)
				mb.circle(c + Vector2(-1.6, -1.8) * s, 3.0 * s, Color("5d8a45"), 10)


## A pyramid of rock on a cell: its two faces towards the camera, the left lit, the right in shade; a cap
## of snow, or (`crater`) a flat top with a glowing mouth.
static func _peak(mb: MeshBuilder, pts: PackedVector2Array, centre: Vector2, height: float, rock: Color,
		snow: bool, rng: RandomNumberGenerator, crater: bool) -> void:
	var left := pts[0]
	var right := pts[0]
	var front := pts[0]
	for p in pts:
		if p.x < left.x:
			left = p
		if p.x > right.x:
			right = p
		if p.y > front.y:
			front = p
	front = Vector2(centre.x + (front.x - centre.x) * 0.3, front.y)
	var apex := centre + Vector2(rng.randf_range(-3.0, 3.0), -height)
	var lit := rock.lightened(0.14)
	var dark := rock.darkened(0.24)
	if crater:
		var k := 0.22
		var tl := apex.lerp(left, k)
		var tr := apex.lerp(right, k)
		var tf := apex.lerp(front, k)
		mb.polygon(PackedVector2Array([left, front, tf, tl]), lit)
		mb.polygon(PackedVector2Array([front, right, tr, tf]), dark)
		# green slopes at the foot
		mb.polygon(PackedVector2Array([left, front, front.lerp(apex, 0.35), left.lerp(apex, 0.35)]), Color("4c6b3a"))
		mb.polygon(PackedVector2Array([front, right, right.lerp(apex, 0.35), front.lerp(apex, 0.35)]), Color("3a5530"))
		_ellipse(mb, (tl + tr) / 2.0 + Vector2(0.0, 0.5), Vector2(tl.distance_to(tr) * 0.45, 1.6), Color("ff7a2a"))
		return
	mb.polygon(PackedVector2Array([left, front, apex]), lit)
	mb.polygon(PackedVector2Array([front, right, apex]), dark)
	if snow:
		var k := rng.randf_range(0.36, 0.46)
		var a := apex.lerp(left, k)
		var b := apex.lerp(front, k * 0.9)
		var c := apex.lerp(right, k)
		var ab := a.lerp(b, 0.5) + Vector2(0.0, -2.0)
		var bc := b.lerp(c, 0.5) + Vector2(0.0, -2.5)
		mb.polygon(PackedVector2Array([a, ab, b, apex]), Color("f3f6fa"))
		mb.polygon(PackedVector2Array([b, bc, c, apex]), Color("c4d2e0"))


## A karst pillar: a tall block of rock with green on top.
static func _pillar(mb: MeshBuilder, foot: Vector2, half: float, height: float, rock: Color) -> void:
	var top := foot + Vector2(0.0, -height)
	mb.polygon(PackedVector2Array([foot + Vector2(-half, 0.0), foot + Vector2(0.0, half * 0.5), top + Vector2(0.0, half * 0.5), top + Vector2(-half, 0.0)]), rock.lightened(0.1))
	mb.polygon(PackedVector2Array([foot + Vector2(0.0, half * 0.5), foot + Vector2(half, 0.0), top + Vector2(half, 0.0), top + Vector2(0.0, half * 0.5)]), rock.darkened(0.22))
	mb.circle(top + Vector2(0.0, -1.0), half * 1.15, Color("4f8a45"), 10)
	mb.circle(top + Vector2(-half * 0.35, -half * 0.5), half * 0.6, Color("6aa65a"), 8)


## A smooth dome of rock (an inselberg), lit from the left.
static func _dome(mb: MeshBuilder, base: Vector2, half: float, height: float, rock: Color) -> void:
	var lit := PackedVector2Array([base])
	var dark := PackedVector2Array([base])
	for i in 9:
		var t := i / 8.0
		var ang := PI * (1.0 - 0.5 * t)  # the left quarter, from the ground to the top
		lit.append(base + Vector2(cos(ang) * half, -sin(ang) * height))
		ang = PI * 0.5 * (1.0 - t)  # the right quarter
		dark.append(base + Vector2(cos(ang) * half, -sin(ang) * height))
	mb.polygon(lit, rock.lightened(0.12))
	mb.polygon(dark, rock.darkened(0.2))


static func _ellipse(mb: MeshBuilder, c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	mb.polygon(pts, color)


static func _width(pts: PackedVector2Array) -> float:
	var lo := INF
	var hi := -INF
	for p in pts:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	return hi - lo


## A random point inside the outline, at most `reach` of the way from the centre to its edge.
static func _inside(pts: PackedVector2Array, centre: Vector2, rng: RandomNumberGenerator, reach: float) -> Vector2:
	var i := rng.randi_range(0, pts.size() - 1)
	var a := pts[i]
	var b := pts[(i + 1) % pts.size()]
	var edge := a.lerp(b, rng.randf())
	return centre.lerp(edge, rng.randf() * reach)
