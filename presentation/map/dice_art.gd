class_name DiceArt
extends RefCounted
## Draws dice as small isometric cubes from the flat face pictures (assets/dice/<skin>/face_N.png):
## each visible side of the cube is a face picture mapped onto a parallelogram, shaded by which way it
## faces. No 3D, no prepared sprites: any new dice skin works as soon as its six faces exist.

const SIDE_SHADE := [1.0, 0.8, 0.62]  ## top, left, right
const HEIGHT := 0.62  ## the cube's vertical edge, as a fraction of its width

static var _faces: Dictionary = {}  ## skin -> Array[Texture2D] (index 0 = value 1)

## The plain dice of a Classic war (no gods): drawn in code, one skin per player colour (classic_skin).
const CLASSIC := "classic:"


static func classic_skin(color_index: int) -> String:
	return CLASSIC + str(color_index)


## The dice a player rolls in `state`: plain dice in their colour in a Classic war, else their pantheon's.
static func skin_of(state: MatchState, player: MatchState.PlayerState) -> String:
	if not state.has_gods():
		return classic_skin(player.color_index)
	return GodCatalog.pantheon(player.pantheon)["dice"]


static func faces(skin: String) -> Array:
	if not _faces.has(skin):
		var list: Array = []
		for v in range(1, 7):
			if skin.begins_with(CLASSIC):
				list.append(ImageTexture.create_from_image(_classic_face(int(skin.substr(CLASSIC.length())), v)))
				continue
			var path := GodCatalog.dice_face_path(skin, v)
			list.append(load(path) if ResourceLoader.exists(path) else null)
		_faces[skin] = list
	return _faces[skin]


## A plain die's face: a rounded square in the player's colour, lit from the top, with a dark rim and
## white pips. Drawn at twice the size and scaled down, for smooth edges.
static func _classic_face(color_index: int, value: int) -> Image:
	const N := 256
	const RADIUS := 44.0
	const RIM := 9.0
	var base := Looks.player_color(color_index)
	var rim := base.darkened(0.55)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var pips: Array = {1: [[0.5, 0.5]], 2: [[0.28, 0.28], [0.72, 0.72]], 3: [[0.27, 0.27], [0.5, 0.5], [0.73, 0.73]],
		4: [[0.28, 0.28], [0.72, 0.28], [0.28, 0.72], [0.72, 0.72]],
		5: [[0.27, 0.27], [0.73, 0.27], [0.5, 0.5], [0.27, 0.73], [0.73, 0.73]],
		6: [[0.29, 0.25], [0.71, 0.25], [0.29, 0.5], [0.71, 0.5], [0.29, 0.75], [0.71, 0.75]]}[value]
	var pip_r := N * (0.1 if value == 1 else 0.085)
	for y in N:
		for x in N:
			# Distance inside the rounded square (negative outside).
			var dx := maxf(absf(x + 0.5 - N / 2.0) - (N / 2.0 - RADIUS), 0.0)
			var dy := maxf(absf(y + 0.5 - N / 2.0) - (N / 2.0 - RADIUS), 0.0)
			var inside := RADIUS - sqrt(dx * dx + dy * dy)
			if inside <= 0.0:
				continue
			var light := 1.12 - 0.3 * (float(y) / N) - 0.08 * (float(x) / N)
			var c := Color(base.r * light, base.g * light, base.b * light)
			if inside < RIM:
				c = rim.lerp(c, clampf((inside - RIM + 2.0) / 2.0, 0.0, 1.0))
			for p: Array in pips:
				var d := Vector2(x + 0.5 - p[0] * N, y + 0.5 - p[1] * N).length()
				if d < pip_r + 3.0:
					var pip := Color(0.97, 0.96, 0.92) if d < pip_r - 2.0 else rim
					c = c.lerp(pip, clampf(pip_r + 3.0 - d, 0.0, 1.0))
			c.a = clampf(inside, 0.0, 1.0)
			img.set_pixel(x, y, c)
	img.resize(N / 2, N / 2, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return img


static func face(skin: String, value: int) -> Texture2D:
	return faces(skin)[clampi(value, 1, 6) - 1]


## The vertical step between stacked cubes of width `w`.
static func step(w: float) -> float:
	return w * HEIGHT


## Adds one cube standing with its footprint centred on `base` (the middle of its bottom diamond) to a
## mesh drawn with atlas(). `values`: [top, left, right] face values shown; `tint` multiplies the picture
## (owner tint, fades). A whole map of stacks is then one draw call.
static func add_cube(mb: MeshBuilder, base: Vector2, w: float, skin: String, values: Array, tint: Color) -> void:
	atlas()
	var h := w * HEIGHT
	var c := base - Vector2(0.0, h)
	var n := c + Vector2(0.0, -w * 0.25)
	var e := c + Vector2(w * 0.5, 0.0)
	var s := c + Vector2(0.0, w * 0.25)
	var wv := c + Vector2(-w * 0.5, 0.0)
	var down := Vector2(0.0, h)
	var row: int = _atlas_rows.get(skin, -1)
	# A dark body behind the pictures fills the rounded corners, so the cube looks solid.
	mb.uv = _white_uv
	mb.polygon(PackedVector2Array([n, e, e + down, s + down, wv + down, wv]), Color(tint.r * 0.22, tint.g * 0.2, tint.b * 0.18, tint.a))
	var quads := [
		PackedVector2Array([n, e, s, wv]),
		PackedVector2Array([wv, s, s + down, wv + down]),
		PackedVector2Array([s, e, e + down, s + down]),
	]
	for i in 3:
		var k: float = SIDE_SHADE[i]
		var col := Color(tint.r * k, tint.g * k, tint.b * k, tint.a)
		if row < 0:  # a skin without its pictures: plain faces
			mb.polygon(quads[i], col)
			continue
		var r := _face_rect(row, clampi(values[i], 1, 6) - 1)
		mb.textured_quad(quads[i], PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]), col)


## The spot of the atlas that is plain white (for flat shapes in the same mesh as the dice).
static func white_uv() -> Vector2:
	atlas()
	return _white_uv


# --- One picture for every die on the map --------------------------------------------------------

const ATLAS_FACE := 96  ## pixels per face in the atlas (the map draws dice at 10 to 70 px)
const ATLAS_PAD := 8  ## room around each face, so the small mipmaps do not bleed into the next one
static var _atlas: Texture2D
static var _atlas_rows: Dictionary = {}  ## dice skin -> row in the atlas
static var _atlas_size := Vector2.ONE
static var _white_uv := Vector2.ZERO  ## a white spot for the dark body (tinted by the vertex colour)


## The skin of a pantheon's hero die: its hero's portrait on a gold face (a row of the atlas).
static func hero_skin(pantheon: String) -> String:
	return "hero:" + pantheon


## Every pantheon's six faces in one texture (a row per skin, with mipmaps), built once; then a row per
## pantheon's hero die (hero_skin).
static func atlas() -> Texture2D:
	if _atlas != null:
		return _atlas
	var skins: Array[String] = []
	for p in GodCatalog.PANTHEONS:
		if not skins.has(p["dice"]):
			skins.append(p["dice"])
	for i in Looks.PLAYER_COLORS.size():  # the plain dice of a Classic war
		skins.append(classic_skin(i))
	var heroes: Array[String] = []
	for p in GodCatalog.PANTHEONS:
		heroes.append(p["id"])
	var cell := ATLAS_FACE + 2 * ATLAS_PAD
	var img := Image.create(cell * 7, cell * (skins.size() + heroes.size()), false, Image.FORMAT_RGBA8)
	for r in skins.size():
		var ok := true
		for v in 6:
			var t := face(skins[r], v + 1)
			if t == null:
				ok = false
				break
			var f := t.get_image()
			if f.is_compressed():
				f.decompress()
			f.convert(Image.FORMAT_RGBA8)
			f.resize(ATLAS_FACE, ATLAS_FACE, Image.INTERPOLATE_LANCZOS)
			img.blit_rect(f, Rect2i(0, 0, ATLAS_FACE, ATLAS_FACE), Vector2i(v * cell + ATLAS_PAD, r * cell + ATLAS_PAD))
		if ok:
			_atlas_rows[skins[r]] = r
	for i in heroes.size():
		var f := _hero_face(heroes[i])
		if f == null:
			continue
		var r := skins.size() + i
		for v in 6:
			img.blit_rect(f, Rect2i(0, 0, ATLAS_FACE, ATLAS_FACE), Vector2i(v * cell + ATLAS_PAD, r * cell + ATLAS_PAD))
		_atlas_rows[hero_skin(heroes[i])] = r
	# The 7th column of the first row: white, for the dice bodies.
	img.fill_rect(Rect2i(6 * cell, 0, cell, cell), Color.WHITE)
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)
	_atlas_size = Vector2(img.get_width(), img.get_height())
	_white_uv = Vector2((6 * cell + cell / 2.0) / _atlas_size.x, (cell / 2.0) / _atlas_size.y)
	return _atlas


## A hero die's face: a gold plate with a darker rim, the hero's portrait in a disc in the middle.
static func _hero_face(pantheon: String) -> Image:
	var token := RealmView.hero_token(pantheon)
	if token == null:
		return null
	var n := ATLAS_FACE
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var gold := Color(0.95, 0.76, 0.3)
	for y in n:
		for x in n:
			var edge := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
			var shade := 1.0 - 0.25 * float(y) / n
			var c := gold * shade
			if edge < 5:
				c = gold.darkened(0.45)
			c.a = 1.0
			img.set_pixel(x, y, c)
	var face_img := token.get_image()
	face_img.resize(n - 16, n - 16, Image.INTERPOLATE_LANCZOS)
	face_img.convert(Image.FORMAT_RGBA8)
	img.blend_rect(face_img, Rect2i(0, 0, n - 16, n - 16), Vector2i(8, 8))
	return img


## A face's place in the atlas, in UV (0..1) coordinates.
static func _face_rect(row: int, index: int) -> Rect2:
	var cell := ATLAS_FACE + 2 * ATLAS_PAD
	return Rect2(Vector2(index * cell + ATLAS_PAD, row * cell + ATLAS_PAD) / _atlas_size, Vector2(ATLAS_FACE, ATLAS_FACE) / _atlas_size)


## Where the columns of a stack stand, relative to the stack's centre, for a cube width `w`
## (front column first; drawn back to front).
static func column_offsets(w: float) -> Array[Vector2]:
	return [Vector2(w * 0.3, w * 0.16), Vector2(-w * 0.3, -w * 0.16), Vector2(w * 0.32, -w * 0.33)]


## Adds a stack of `count` dice (columns of up to four) centred on `base`. `seed_value` picks which
## faces show, so a stack keeps its look between frames. `champion_skin`: the top die of the front
## column is a champion die of this skin and `champion_tint` (a hero's portrait die, a plain forged die).
static func add_stack(mb: MeshBuilder, base: Vector2, w: float, count: int, skin: String, tint: Color, seed_value: int,
		champion_skin: String = "", champion_tint: Color = Color.WHITE) -> void:
	if count <= 0:
		return
	var columns: Array = []
	if count <= 4:
		columns = [[Vector2.ZERO, count]]
	else:
		var offs := column_offsets(w)
		var n_cols := ceili(count / 4.0)
		var per := ceili(float(count) / n_cols)
		var left := count
		for i in n_cols:
			var k := mini(per, left)
			columns.append([offs[i], k])
			left -= k
	# back to front: the column with the smallest y first
	columns.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	var step_h := step(w)
	for ci in columns.size():
		var col: Array = columns[ci]
		for k in col[1]:
			var hash_v := absi(hash(seed_value * 31 + k * 7 + int(col[0].x * 10.0)))
			var values := [1 + hash_v % 6, 1 + (hash_v / 6) % 6, 1 + (hash_v / 36) % 6]
			var champion: bool = champion_skin != "" and ci == columns.size() - 1 and k == int(col[1]) - 1
			add_cube(mb, base + col[0] - Vector2(0.0, step_h * k), w, champion_skin if champion else skin, values,
				Color(champion_tint, tint.a) if champion else tint)
