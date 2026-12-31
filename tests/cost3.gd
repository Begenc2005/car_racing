extends RefCounted
func go(main) -> void:
	main.get_tree().paused = true; main.mirror.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in 4: await main.get_tree().process_frame
	var t := Time.get_ticks_msec()
	for i in 4: await main.get_tree().process_frame
	print("TOOK now ", (Time.get_ticks_msec() - t) / 4, " ms  prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); main.get_tree().paused = false
