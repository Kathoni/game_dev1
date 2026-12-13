class_name PixelFont
extends RefCounted
## Builds a chunky 5x7 pixel font at runtime, with no font file on disk.
##
## The glyphs are baked once into a tiny white atlas, then registered as
## caches for every font size from 4 to 96 px. Each size snaps to an integer
## pixel scale, so text always lands on whole pixels and stays crisp.

const CELL := 8
const GLYPH_WIDTH := 5
const GLYPH_HEIGHT := 7
const COLUMNS := 12
const MIN_SIZE := 4
const MAX_SIZE := 96

static var _font: FontFile

const GLYPHS := {
	" ": "...../...../...../...../...../...../.....",
	"A": ".###./#...#/#...#/#####/#...#/#...#/#...#",
	"B": "####./#...#/#...#/####./#...#/#...#/####.",
	"C": ".###./#...#/#..../#..../#..../#...#/.###.",
	"D": "####./#...#/#...#/#...#/#...#/#...#/####.",
	"E": "#####/#..../#..../####./#..../#..../#####",
	"F": "#####/#..../#..../####./#..../#..../#....",
	"G": ".###./#...#/#..../#.###/#...#/#...#/.###.",
	"H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
	"I": "#####/..#../..#../..#../..#../..#../#####",
	"J": "..###/...#./...#./...#./...#./#..#./.##..",
	"K": "#...#/#..#./#.#../##.../#.#../#..#./#...#",
	"L": "#..../#..../#..../#..../#..../#..../#####",
	"M": "#...#/##.##/#.#.#/#...#/#...#/#...#/#...#",
	"N": "#...#/##..#/#.#.#/#..##/#...#/#...#/#...#",
	"O": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
	"P": "####./#...#/#...#/####./#..../#..../#....",
	"Q": ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
	"R": "####./#...#/#...#/####./#.#../#..#./#...#",
	"S": ".####/#..../#..../.###./....#/....#/####.",
	"T": "#####/..#../..#../..#../..#../..#../..#..",
	"U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
	"V": "#...#/#...#/#...#/#...#/#...#/.#.#./..#..",
	"W": "#...#/#...#/#...#/#...#/#.#.#/##.##/#...#",
	"X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#",
	"Y": "#...#/#...#/.#.#./..#../..#../..#../..#..",
	"Z": "#####/....#/...#./..#../.#.../#..../#####",
	"0": ".###./#...#/#..##/#.#.#/##..#/#...#/.###.",
	"1": "..#../.##../..#../..#../..#../..#../.###.",
	"2": ".###./#...#/....#/...#./..#../.#.../#####",
	"3": "####./....#/....#/.###./....#/....#/####.",
	"4": "...#./..##./.#.#./#..#./#####/...#./...#.",
	"5": "#####/#..../####./....#/....#/#...#/.###.",
	"6": "..##./.#.../#..../####./#...#/#...#/.###.",
	"7": "#####/....#/...#./..#../.#.../.#.../.#...",
	"8": ".###./#...#/#...#/.###./#...#/#...#/.###.",
	"9": ".###./#...#/#...#/.####/....#/...#./.##..",
	"!": "..#../..#../..#../..#../..#../...../..#..",
	"\"": ".#.#./.#.#./...../...../...../...../.....",
	"#": ".#.#./.#.#./#####/.#.#./#####/.#.#./.#.#.",
	"$": "..#../.####/#.#../.###./..#.#/####./..#..",
	"%": "##..#/##.#./...#./..#../.#.../.#.##/#..##",
	"&": ".##../#..#./#.#../.#.../#.#.#/#..#./.##.#",
	"'": "..#../..#../...../...../...../...../.....",
	"(": "...#./..#../.#.../.#.../.#.../..#../...#.",
	")": ".#.../..#../...#./...#./...#./..#../.#...",
	"*": "...../#.#.#/.###./#####/.###./#.#.#/.....",
	"+": "...../..#../..#../#####/..#../..#../.....",
	",": "...../...../...../...../.##../.##../.#...",
	"-": "...../...../...../#####/...../...../.....",
	".": "...../...../...../...../...../.##../.##..",
	"/": "....#/...#./...#./..#../.#.../.#.../#....",
	":": "...../.##../.##../...../.##../.##../.....",
	";": "...../.##../.##../...../.##../.#.../.#...",
	"<": "...../...#./..#../.#.../..#../...#./.....",
	"=": "...../...../#####/...../#####/...../.....",
	">": "...../.#.../..#../...#./..#../.#.../.....",
	"?": ".###./#...#/....#/...#./..#../...../..#..",
	"@": ".###./#...#/#.###/#.#.#/#.###/#..../.###.",
	"[": "..###/..#../..#../..#../..#../..#../..###",
	"\\": "#..../.#.../.#.../..#../...#./...#./....#",
	"]": "###../..#../..#../..#../..#../..#../###..",
	"^": "..#../.#.#./#...#/...../...../...../.....",
	"_": "...../...../...../...../...../...../#####",
	"`": ".#.../..#../...../...../...../...../.....",
	"{": "...#./..#../..#../.#.../..#../..#../...#.",
	"|": "..#../..#../..#../..#../..#../..#../..#..",
	"}": ".#.../..#../..#../...#./..#../..#../.#...",
	"~": "...../...../.#..#/#.#.#/#..#./...../.....",
}


## Returns the shared pixel font, building it on first use.
static func get_font() -> FontFile:
	if _font == null:
		_font = _build()
	return _font


## Installs the pixel font as the fallback used by every Control in the game.
static func install() -> void:
	var font := get_font()
	ThemeDB.fallback_font = font
	var default_theme := ThemeDB.get_default_theme()
	if default_theme != null:
		default_theme.default_font = font


static func _build() -> FontFile:
	var font := FontFile.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	var keys: Array = GLYPHS.keys()
	var row_count := ceili(float(keys.size()) / float(COLUMNS))
	var image := Image.create(COLUMNS * CELL, row_count * CELL, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var uv_rects := {}
	for i in keys.size():
		var character: String = keys[i]
		var pattern: String = GLYPHS[character]
		var lines := pattern.split("/")
		var cell_x := (i % COLUMNS) * CELL
		var cell_y := (i / COLUMNS) * CELL
		for y in GLYPH_HEIGHT:
			var line: String = lines[y]
			for x in GLYPH_WIDTH:
				if line[x] == "#":
					image.set_pixel(cell_x + 1 + x, cell_y + 1 + y, Color.WHITE)
		uv_rects[character] = Rect2(cell_x + 1, cell_y + 1, GLYPH_WIDTH, GLYPH_HEIGHT)

	var lowercase: Array[String] = []
	for i in 26:
		lowercase.append(String.chr(97 + i))

	for size in range(MIN_SIZE, MAX_SIZE + 1):
		var scale := clampi(roundi(float(size) / 7.0), 1, 14)
		var size_key := Vector2i(size, 0)
		font.set_texture_image(0, size_key, 0, image)
		font.set_cache_ascent(0, size, GLYPH_HEIGHT * scale)
		font.set_cache_descent(0, size, scale)

		for character in uv_rects:
			_write_glyph(font, size, size_key, String(character).unicode_at(0),
				uv_rects[character], scale)

		# Lowercase shares the uppercase shapes: the UI reads as all caps,
		# which is exactly the arcade look this font is for.
		for i in lowercase.size():
			var upper := String.chr(65 + i)
			_write_glyph(font, size, size_key, lowercase[i].unicode_at(0),
				uv_rects[upper], scale)

	return font


static func _write_glyph(font: FontFile, size: int, size_key: Vector2i, code: int,
		uv: Rect2, scale: int) -> void:
	font.set_glyph_texture_idx(0, size_key, code, 0)
	font.set_glyph_uv_rect(0, size_key, code, uv)
	font.set_glyph_size(0, size_key, code,
		Vector2(GLYPH_WIDTH * scale, GLYPH_HEIGHT * scale))
	font.set_glyph_offset(0, size_key, code, Vector2(0.0, -GLYPH_HEIGHT * scale))
	font.set_glyph_advance(0, size, code, Vector2(6 * scale, 0.0))
