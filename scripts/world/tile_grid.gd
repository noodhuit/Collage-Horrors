class_name TileGrid
extends Node2D
## 16x16 tile world. Builds a TileMapLayer from ASCII rows using the generated tileset PNG.
##
## Row legend:  '.' floor  '#' wall  'D' door  'L' locked door
##              'T' desk   'B' bed   'S' bookshelf  ' ' void

const TILE := 16
enum Zone { SAFE, RESTRICTED, SUPERNATURAL }  # also the tileset row index

const WALKABLE := ".D"
const ATLAS_COL := { ".": 0, "#": 2, "D": 3, "L": 4, "T": 5, "B": 6, "S": 7 }
const TILESET_COLS := 8
const TILESET_ROWS := 3

static var _tileset: TileSet

var width := 0
var height := 0
var theme: int = Zone.SAFE
var layer: TileMapLayer
var _rows: Array[String] = []

func setup(rows: PackedStringArray, p_theme: int) -> void:
	theme = p_theme
	height = rows.size()
	for r in rows:
		width = maxi(width, r.length())
	_rows.clear()
	for r in rows:
		_rows.append(r.rpad(width, " "))
	layer = TileMapLayer.new()
	layer.tile_set = _get_tileset()
	add_child(layer)
	for y in height:
		for x in width:
			var ch := _rows[y][x]
			if ch == " " or not ATLAS_COL.has(ch):
				continue
			var col: int = ATLAS_COL[ch]
			if ch == "." and (x + y) % 2 == 1:
				col = 1  # alternate floor tile
			layer.set_cell(Vector2i(x, y), 0, Vector2i(col, theme))

static func _get_tileset() -> TileSet:
	if _tileset:
		return _tileset
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/tileset.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	for y in TILESET_ROWS:
		for x in TILESET_COLS:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_tileset = ts
	return ts

# --- Coordinate helpers -------------------------------------------------------

func pixel_size() -> Vector2i:
	return Vector2i(width * TILE, height * TILE)

func in_bounds(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < width and t.y < height

func char_at(t: Vector2i) -> String:
	return _rows[t.y][t.x] if in_bounds(t) else " "

func is_walkable(t: Vector2i) -> bool:
	var ch := char_at(t)
	return ch != " " and WALKABLE.contains(ch)

## Top-left corner of a tile in world pixels.
static func tile_to_world(t: Vector2i) -> Vector2:
	return Vector2(t * TILE)

static func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t * TILE) + Vector2(TILE, TILE) * 0.5

static func world_to_tile(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))
