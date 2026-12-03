class_name Terrain
extends RefCounted
const MapData = preload("res://map/scripts/map_data.gd")
## Membaca terrain_mask.png untuk tahu posisi mobil sedang di mana:
##   biru  = AIR          (tidak bisa dilewati)
##   merah = JALAN ASPAL  (kecepatan penuh)
##   hijau = RUMPUT/TANAH (kecepatan melambat)

enum Kind { ROAD, GRASS, WATER }

var img: Image

func setup(tex: Texture2D) -> void:
	img = tex.get_image()
	if img.is_compressed():
		img.decompress()

func kind_at(p: Vector2) -> int:
	if img == null:
		return Kind.ROAD
	var x := int(floor(p.x / MapData.MASK_SCALE))
	var y := int(floor(p.y / MapData.MASK_SCALE))
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return Kind.WATER
	var c := img.get_pixel(x, y)
	if c.b > 0.8 and c.g < 0.3:
		return Kind.WATER
	if c.r > 0.35:
		return Kind.ROAD
	return Kind.GRASS
