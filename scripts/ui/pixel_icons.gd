extends RefCounted
## Pixel icons for the V2 interface (docs/UI_UX_COMPONENTS_AND_ASSETS.md "Icon and asset production
## list": 24 x 24 source grid, 2 px strokes, compact silhouettes). Placeholder art drawn in code:
## each icon is the docs/v2_screens_mockup.html symbol path, rasterised onto the 24 x 24 grid with a
## 2 px stroke (or filled), white on transparent, so a Button tints it (icon_*_color) and the
## nearest filter keeps it crisp at any whole-number scale. Cached per name.
## Paths take M/m, L/l, H/h, V/v and Z (straight segments only, as the mockup's icons).

const PATHS := {
	"locker": ["M5 3h14v18H5zM5 16h14M8 7h8m-8 3h8M15 12h1", false],
	"practice": ["M3 20l6-6m-3-1 6 6m-1-6 4-8h5v5l-7 5zM5 6h2m-1-1v2", false],
	"today": ["M4 5h16v15H4zM4 9h16M8 3v4m8-4v4m-8 7 3 3 5-5", false],
	"board": ["M4 4h16v13H4zM8 17v5m8-5v5M7 11h10M8 7h2m2 0h2m2 0h1m-9 7h2m2 0h2", false],
	"court": ["M3 5h18v14H3zM12 5v14M7 5v14M17 5v14M3 12h4m10 0h4", false],
	"paddle": ["M10 3h8l3 3v6l-3 3h-6l-6 6-3-3 6-6V6z", true],
	"play": ["M7 4l13 8-13 8z", true],
	"level": ["M4 20h16M6 20V14h3v6M11 20V9h3v11M16 20V4h3v16", false],
	"settings": ["M10 2h4v3h-4zM10 19h4v3h-4zM2 10h3v4H2zM19 10h3v4h-3zM7 7h10v10H7zM10 10h4v4h-4z", false],
}
const GRID := 24

static var _cache: Dictionary = {}

## The icon as a 24 x 24 white-on-transparent texture (nearest-filter it where it is drawn).
static func texture(name: String) -> Texture2D:
	if _cache.has(name): return _cache[name]
	var img := image(name)
	if img == null: return null
	var tex := ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex

static func image(name: String) -> Image:
	if not PATHS.has(name): return null
	var img := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var polys := _parse(str(PATHS[name][0]))
	if bool(PATHS[name][1]):
		for poly in polys: _fill(img, poly)
	else:
		for poly in polys:
			for i in range(poly.size() - 1): _stroke(img, poly[i], poly[i + 1])
	return img

## Polylines from the path (a closed subpath repeats its first point at the end).
static func _parse(d: String) -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	var pen := Vector2.ZERO
	var start := Vector2.ZERO
	var cmd := ""
	var nums: Array[float] = []
	var tokens := _tokens(d)
	var i := 0
	while i < tokens.size():
		var t: String = tokens[i]
		if t.length() == 1 and "MmLlHhVvZz".contains(t):
			cmd = t
			i += 1
			if cmd == "Z" or cmd == "z":
				if cur.size() > 0:
					cur.append(start)
					out.append(cur)
				cur = PackedVector2Array()
				pen = start
			continue
		var take := 2 if cmd in ["M", "m", "L", "l"] else 1
		nums.clear()
		for k in take: nums.append(float(tokens[i + k]))
		i += take
		match cmd:
			"M", "m":
				if cur.size() > 1: out.append(cur)
				pen = Vector2(nums[0], nums[1]) + (pen if cmd == "m" else Vector2.ZERO)
				start = pen
				cur = PackedVector2Array([pen])
				cmd = "L" if cmd == "M" else "l"   # further pairs are line-tos
			"L": pen = Vector2(nums[0], nums[1]); cur.append(pen)
			"l": pen += Vector2(nums[0], nums[1]); cur.append(pen)
			"H": pen.x = nums[0]; cur.append(pen)
			"h": pen.x += nums[0]; cur.append(pen)
			"V": pen.y = nums[0]; cur.append(pen)
			"v": pen.y += nums[0]; cur.append(pen)
	if cur.size() > 1: out.append(cur)
	return out

static func _tokens(d: String) -> Array[String]:
	var out: Array[String] = []
	var num := ""
	for ch in d:
		if "MmLlHhVvZz".contains(ch):
			if num != "": out.append(num); num = ""
			out.append(ch)
		elif ch == " " or ch == ",":
			if num != "": out.append(num); num = ""
		elif ch == "-" and num != "":
			out.append(num); num = "-"
		else:
			num += ch
	if num != "": out.append(num)
	return out

## A 2 px stroke centred on the segment (the SVG's stroke-width 2 on the 24 grid).
static func _stroke(img: Image, a: Vector2, b: Vector2) -> void:
	var steps := maxi(1, ceili(a.distance_to(b) * 4.0))
	for s in steps + 1:
		var p := a.lerp(b, float(s) / steps)
		for dx in [-1, 0]:
			for dy in [-1, 0]:
				var x: int = roundi(p.x) + dx
				var y: int = roundi(p.y) + dy
				if x >= 0 and y >= 0 and x < GRID and y < GRID: img.set_pixel(x, y, Color.WHITE)

static func _fill(img: Image, poly: PackedVector2Array) -> void:
	for y in GRID:
		for x in GRID:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly): img.set_pixel(x, y, Color.WHITE)
