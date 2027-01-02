extends Node
func _ready() -> void:
	var t := Tracks.new().setup(2); add_child(t); t.follow(Vector3(300, 0, 200))
	for i in 60: var p := Vector3(290 + i * 0.5, 0, 200 + sin(i * 0.1) * 3.0); t.mark(0, p, 0.3, 0.5); t.mark(1, p + Vector3(0, 0, 1.6), 0.3, 1.0)
	for i in 20: t.follow(Vector3(300 + i * 0.1, 0, 200)); await get_tree().process_frame
	t.get_texture().get_image().save_png("/tmp/ruts.png"); print("STORE ", t.store.size(), " tread ", t.tread); get_tree().quit()
