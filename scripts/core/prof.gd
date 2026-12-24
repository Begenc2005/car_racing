class_name Prof
extends RefCounted
## Tiny frame profiler used by the self test: sums the time of named sections per frame.
static var on := false; static var d := {}; static var ev := []
static func add(k: String, t0: int) -> void: if on: d[k] = int(d.get(k, 0)) + Time.get_ticks_usec() - t0
static func mark(s: String) -> void: if on: ev.append(s)
