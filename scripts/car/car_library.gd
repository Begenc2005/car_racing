class_name CarLibrary
extends RefCounted
## Technical data for every playable car. Fictional brands, physically plausible numbers.
const ORDER := ["kestrel", "vulcan", "sovereign", "nocturne", "falcone", "vesper", "basilisk", "solaris"]
## front = share of drive torque sent to the front axle; tq = [rpm, Nm] curve
const CARS := {
	"kestrel": {"name": "Kestrel RS", "maker": "NORDEN", "cls": "D", "price": 0, "mass": 1240.0, "front": 1.0, "wd": 0.60, "cg": 0.46, "idle": 850.0, "red": 7200.0, "tq": [[1000, 190], [2000, 330], [3000, 400], [5000, 400], [6500, 340], [7200, 290]], "turbo": 0.55, "gears": [3.35, 2.10, 1.48, 1.14, 0.92, 0.76], "final": 4.05, "shift": 0.12, "mu": 1.12, "cda": 0.68, "df": 0.35, "brake": 1.0, "lock": 34.0, "vmax": 262.0, "snd": "i4", "paint": Color(0.010, 0.115, 0.43), "finish": 0, "stats": [0.42, 0.40, 0.66, 0.45]},
	"vulcan": {"name": "Vulcan 71", "maker": "IRONSIDE", "cls": "C", "price": 28000, "mass": 1640.0, "front": 0.0, "wd": 0.55, "cg": 0.50, "idle": 700.0, "red": 6400.0, "tq": [[1000, 480], [2500, 640], [4000, 690], [5200, 640], [6400, 510]], "turbo": 0.0, "gears": [2.66, 1.78, 1.30, 1.0, 0.80], "final": 3.55, "shift": 0.20, "mu": 1.05, "cda": 0.86, "df": 0.15, "brake": 0.92, "lock": 38.0, "vmax": 278.0, "snd": "v8", "paint": Color(0.02, 0.07, 0.26), "finish": 0, "stats": [0.52, 0.58, 0.40, 0.55]},
	"sovereign": {"name": "Sovereign", "maker": "GOURAMI", "cls": "C", "price": 46000, "mass": 2180.0, "front": 0.42, "wd": 0.53, "cg": 0.48, "idle": 620.0, "red": 6300.0, "tq": [[1000, 620], [1800, 900], [4500, 900], [5500, 800], [6300, 640]], "turbo": 0.35, "gears": [4.71, 3.14, 2.11, 1.67, 1.29, 1.0, 0.84, 0.67], "final": 2.95, "shift": 0.13, "mu": 1.10, "cda": 0.72, "df": 0.2, "brake": 1.05, "lock": 34.0, "vmax": 306.0, "snd": "v12", "paint": Color(0.33, 0.35, 0.38), "finish": 0, "stats": [0.62, 0.62, 0.46, 0.50]},
	"nocturne": {"name": "Nocturne E", "maker": "UMBRA", "cls": "B", "price": 88000, "mass": 1880.0, "front": 0.45, "wd": 0.50, "cg": 0.38, "idle": 0.0, "red": 15500.0, "tq": [[0, 1150], [5200, 1150], [8000, 760], [12000, 500], [15500, 370]], "turbo": 0.0, "gears": [1.0], "final": 8.6, "shift": 0.05, "mu": 1.18, "cda": 0.60, "df": 0.45, "brake": 1.08, "lock": 34.0, "vmax": 312.0, "snd": "ev", "paint": Color(0.012, 0.013, 0.016), "finish": 0, "stats": [0.66, 0.84, 0.60, 0.58]},
	"falcone": {"name": "Falcone V10", "maker": "SCUDERI", "cls": "B", "price": 120000, "mass": 1430.0, "front": 0.0, "wd": 0.42, "cg": 0.42, "idle": 950.0, "red": 8600.0, "tq": [[1000, 330], [3000, 480], [5000, 550], [6800, 580], [8000, 540], [8600, 470]], "turbo": 0.0, "gears": [3.13, 2.18, 1.65, 1.29, 1.03, 0.84], "final": 3.72, "shift": 0.09, "mu": 1.20, "cda": 0.70, "df": 0.75, "brake": 1.12, "lock": 35.0, "vmax": 328.0, "snd": "v10", "paint": Color(0.86, 0.60, 0.01), "finish": 1, "stats": [0.74, 0.72, 0.72, 0.62]},
	"vesper": {"name": "Vesper GT", "maker": "HELIX", "cls": "A", "price": 210000, "mass": 1490.0, "front": 0.30, "wd": 0.44, "cg": 0.40, "idle": 900.0, "red": 8200.0, "tq": [[1000, 420], [2500, 720], [6000, 770], [7200, 700], [8200, 570]], "turbo": 0.30, "gears": [3.40, 2.42, 1.82, 1.41, 1.12, 0.91, 0.75], "final": 3.60, "shift": 0.07, "mu": 1.25, "cda": 0.66, "df": 0.95, "brake": 1.18, "lock": 35.0, "vmax": 346.0, "snd": "v6t", "paint": Color(0.50, 0.012, 0.012), "finish": 0, "stats": [0.84, 0.82, 0.80, 0.72]},
	"basilisk": {"name": "Basilisk V12", "maker": "ATHERIS", "cls": "A", "price": 340000, "mass": 1540.0, "front": 0.25, "wd": 0.43, "cg": 0.40, "idle": 950.0, "red": 8900.0, "tq": [[1000, 480], [3000, 660], [5500, 760], [7000, 790], [8200, 730], [8900, 640]], "turbo": 0.0, "gears": [3.20, 2.27, 1.72, 1.37, 1.12, 0.92, 0.77], "final": 3.50, "shift": 0.06, "mu": 1.28, "cda": 0.70, "df": 1.2, "brake": 1.22, "lock": 35.0, "vmax": 358.0, "snd": "v12", "paint": Color(0.05, 0.32, 0.05), "finish": 3, "stats": [0.90, 0.86, 0.84, 0.78]},
	"solaris": {"name": "Solaris X", "maker": "AETHER", "cls": "S", "price": 620000, "mass": 1360.0, "front": 0.38, "wd": 0.45, "cg": 0.36, "idle": 1000.0, "red": 9200.0, "tq": [[1000, 820], [3000, 1060], [6500, 1100], [8200, 960], [9200, 800]], "turbo": 0.15, "gears": [3.05, 2.18, 1.66, 1.31, 1.07, 0.89, 0.74], "final": 3.30, "shift": 0.04, "mu": 1.36, "cda": 0.62, "df": 1.6, "brake": 1.3, "lock": 35.0, "vmax": 392.0, "snd": "v8t", "paint": Color(0.60, 0.61, 0.64), "finish": 4, "stats": [1.0, 0.97, 0.93, 0.90]},
}
## Upgrades: engine, tyres, nitro, brakes. Levels 0..5
static func tuned(id: String, up: Array) -> Dictionary:
	var c: Dictionary = CARS[id].duplicate(true)
	var e: int = up[0] if up.size() > 0 else 0; var t: int = up[1] if up.size() > 1 else 0; var n: int = up[2] if up.size() > 2 else 0; var b: int = up[3] if up.size() > 3 else 0
	for p in c.tq: p[1] *= 1.0 + 0.045 * e
	c.vmax *= 1.0 + 0.014 * e; c.mu *= 1.0 + 0.022 * t; c.nitro = 1.0 + 0.09 * n; c.brake *= 1.0 + 0.05 * b
	return c
static func rating(id: String, up: Array) -> int:
	var s: Array = CARS[id].stats; var k := 0
	for u in up: k += int(u)
	return int((s[0] * 0.35 + s[1] * 0.3 + s[2] * 0.2 + s[3] * 0.15) * 1000.0) + k * 14
