extends Node
var main
func _process(_d: float) -> void:
	var v: Vehicle = main.race.player; var c: Camera3D = main.cam; var a := v.global_position; var k := v.vis.global_position; print("BD frame %d car %s vis %s cam %s dist %.2f mode %d vis.visible %s body %s far %s  others %s" % [Engine.get_process_frames(), a.snappedf(0.01), k.snappedf(0.01), c.global_position.snappedf(0.01), a.distance_to(c.global_position), main.race.rec.mode, v.vis.is_visible_in_tree(), v.vis.body.is_visible_in_tree(), v.vis.body.get_node("body").visible, c._hid])
