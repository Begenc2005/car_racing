extends SceneTree
func _init() -> void:
	var b := FileAccess.get_file_as_bytes("res://build_src/grass.bin"); var im := Image.create_from_data(1680, 1680, false, Image.FORMAT_RF, b); im.convert(Image.FORMAT_RH)
	var t := PortableCompressedTexture2D.new(); var it := ImageTexture.create_from_image(im); print(it, im.get_pixel(800, 100)); print(ResourceSaver.save(im, "res://world/grass_h.res", ResourceSaver.FLAG_COMPRESS)); quit()
