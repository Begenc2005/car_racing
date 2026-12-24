extends RefCounted
static func go(main: Node) -> void:
	var s = main.world.sunmap; var rd: RenderingDevice = s.rd; var b := rd.texture_get_data(s.tex, 0); var f := FileAccess.open("/tmp/sm.raw", FileAccess.WRITE); f.store_buffer(b); f.close(); print("SM res ", s.res, " bytes ", b.size())
