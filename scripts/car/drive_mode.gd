class_name DriveMode
extends RefCounted
## Drive modes, changed with one key while driving. Every number here changes the physics:
## front  share of the torque that goes to the front axle      lock   couples both axles and both wheels of an axle
## ratio  low range        vmax  speed limit of the low range  rate   how fast the throttle opens      power  engine output
## tcs    how much wheelspin is allowed   shift  shift time     hold   keeps the revs up   stiff  springs and dampers
## steer  speed of the steering           yaw    how willingly the car turns in            slide  power slides
const M := {
	"awd": {"auto": true},
	"rwd": {"front": 0.0, "eff": 1.04, "tcs": 1.25, "slide": true},
	"fwd": {"front": 1.0, "eff": 1.04, "yaw": 0.93},
	"lock": {"front": 0.5, "lock": 1.0, "tcs": 1.15, "yaw": 0.90},
	"low": {"front": 0.5, "lock": 1.0, "tcs": 0.95, "ratio": 2.3, "vmax": 60.0, "rate": 5.0, "hill": true, "stiff": 0.88},
	"normal": {},
	"sport": {"rate": 16.0, "shift": 0.70, "hold": true, "stiff": 1.16, "steer": 1.18, "yaw": 1.05, "tcs": 1.2},
	"rain": {"rate": 2.4, "power": 0.84, "tcs": 0.62, "mix": 0.5, "early": true, "stiff": 0.90, "yaw": 0.95},
	"drift": {"rate": 14.0, "cut": 0.25, "tcs": 4.0, "hold": true, "slide": true, "lock2": true, "steer": 1.15}}
static func list(spec: Dictionary) -> Array:
	if float(spec.get("trv", 0.0)) > 0.15: return ["awd", "rwd", "fwd", "lock", "low"]
	return ["normal", "sport", "rain", "drift"]
static func front(m: Dictionary, base: float) -> float:
	if m.has("front"): return float(m.front)
	if base > 0.05 and base < 0.95:
		if m.has("cut"): return base * float(m.cut)
		if m.has("mix"): return lerpf(base, 0.5, float(m.mix))
	return base
