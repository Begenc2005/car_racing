class_name Tyre
extends RefCounted
## Rubber on every kind of ground, dry, damp and flooded.
## dry grip, wet grip, slip at the peak (1 = asphalt), curve shape (how sharply grip breaks away), rolling drag, long waves (m), short bumps (m), sinking drag
const S := {
	"road": [1.00, 0.79, 1.00, 1.50, 0.012, 0.0085, 0.0016, 0.0], "walk": [0.95, 0.74, 1.05, 1.48, 0.013, 0.0060, 0.0030, 0.0],
	"gravel": [0.72, 0.63, 1.90, 1.27, 0.026, 0.0130, 0.0075, 0.10], "grass": [0.60, 0.37, 1.60, 1.25, 0.040, 0.0300, 0.0130, 0.20],
	"dirt": [0.64, 0.45, 1.80, 1.25, 0.034, 0.0240, 0.0100, 0.18], "scree": [0.62, 0.56, 2.00, 1.22, 0.050, 0.0260, 0.0200, 0.35],
	"sand": [0.52, 0.57, 2.30, 1.14, 0.095, 0.0200, 0.0050, 0.85], "rock": [0.83, 0.58, 1.20, 1.40, 0.016, 0.0300, 0.0180, 0.0], "snow": [0.44, 0.38, 2.10, 1.18, 0.045, 0.0180, 0.0050, 0.45], "pack": [0.64, 0.56, 1.55, 1.28, 0.017, 0.0110, 0.0035, 0.0], "ice": [0.33, 0.24, 1.25, 1.42, 0.010, 0.0050, 0.0010, 0.0]}
const KIND := ["grass", "dirt", "scree", "sand", "rock", "snow"]
static var cold := 0.0      # winter: pressed snow on the roads, bare ice where the road shader paints it
static var ground := Callable()      # the highlands answer here what lies under a point of open ground
static func at(sf: String) -> Array: return S.get(sf, S.road)
static func shape_b(c: float) -> float: return tan(PI / (2.0 * c))
## water on the asphalt in millimetres: a thin film, drying in patches, and puddles where the road is low (the shaders draw the same map)
static func film(p: Vector3, wet: float, puddle: float, n: float) -> float:
	if wet < 0.02: return 0.0
	return wet * smoothstep(-0.25, 0.25, wet * 1.5 - 0.75 + (n - 0.5) * 1.6 * (1.0 - wet)) * 0.5 + puddle * 5.0 * smoothstep(0.15, 0.7, wet)
## share of the grip that is left at a speed: water has to be squeezed out of the contact patch in time
static func aqua(mm: float, v: float) -> float:
	if mm < 0.05: return 1.0
	var va := 24.0 * sqrt(6.0 / (mm + 0.4)); return 1.0 - 0.78 * smoothstep(va * 0.80, va * 1.40, v)
static func mu(sf: String, wet: float, mm: float, v: float, forgiving: float) -> float:
	var s: Array = at(sf)
	if sf != "road" and sf != "walk": return lerpf(s[0], s[1], wet)
	return lerpf(s[0], s[1], smoothstep(0.02, 0.32, mm)) * lerpf(aqua(mm, v), 1.0, 0.45 * forgiving)
