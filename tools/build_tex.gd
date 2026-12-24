extends SceneTree
# Packs PNG layers into GPU compressed Texture2DArrays.
const S := "res://build_src/arr/"
func arr(pref: String, n: int, mode: int, src: int, out: String, size := 0) -> void:
	var imgs: Array[Image] = []
	for i in n:
		var im := Image.load_from_file(ProjectSettings.globalize_path(S + pref + "%02d.png" % i))
		im.convert(Image.FORMAT_RGB8)
		if size > 0 and im.get_width() != size: im.resize(size, size * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
		im.generate_mipmaps(src == Image.COMPRESS_SOURCE_NORMAL)
		im.compress_from_channels(mode, Image.USED_CHANNELS_RG if src == Image.COMPRESS_SOURCE_NORMAL else Image.USED_CHANNELS_RGB)
		imgs.append(im)
	var t := Texture2DArray.new(); var e := t.create_from_images(imgs)
	ResourceSaver.save(t, out, ResourceSaver.FLAG_COMPRESS)
	print(out, " err ", e, " fmt ", imgs[0].get_format(), " ", imgs[0].get_size())
func _init() -> void:
	arr("arch_alb_", 28, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB, "res://world/arch_alb.res")
	arr("arch_nrm_", 28, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL, "res://world/arch_nrm.res", 1024)
	arr("arch_orm_", 28, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC, "res://world/arch_orm.res", 512)
	arr("fac_alb_", 8, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB, "res://world/fac_alb.res")
	arr("fac_nrm_", 8, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL, "res://world/fac_nrm.res", 1024)
	arr("fac_orm_", 8, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC, "res://world/fac_orm.res", 1024)
	arr("fac_emi_", 8, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB, "res://world/fac_emi.res")
	arr("room_", 16, Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB, "res://world/rooms.res")
	quit()
