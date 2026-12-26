class_name KarakuriParts
extends RefCounted
## Meshes of every family and slot, built once and shared by all actors.
## Sockets are common, so any mix fits: neck, elbow, hip, knee and ankle pivots sit at each mesh origin.

const FAMILIES: PackedStringArray = ["tsubame", "kamado", "hanabi", "shirasagi", "komainu", "kitsune", "namazu", "silent", "zenith", "nora"]
const SLOTS: PackedStringArray = ["head", "torso", "arm_r", "arm_l", "legs"]

## Main, secondary and accent colour of each family.
const PAINT := {
	"tsubame": [Color("2b5fd0"), Color("dfe5f1"), Color("7fd0f2")],
	"kamado": [Color("d43c34"), Color("4a5064"), Color("ddd6ca")],
	"hanabi": [Color("1f9d99"), Color("f28a34"), Color("d9e3e2")],
	"shirasagi": [Color("e0e6f2"), Color("6db8ec"), Color("3f6fae")],
	"komainu": [Color("7f8f4a"), Color("98a2b3"), Color("e07b32")],
	"kitsune": [Color("6a4ab8"), Color("c3c7d8"), Color("e05aa8")],
	"namazu": [Color("1d6177"), Color("b4e04c"), Color("d98a4e")],
	"silent": [Color("30323f"), Color("dcdfe9"), Color("8a90a4")],
	"zenith": [Color("f4efe4"), Color("e4b552"), Color("2b3764")],
	"nora": [Color("ab705a"), Color("6d879c"), Color("cfc5b0")],
}

## Girth of upper arm, forearm, thigh, shin and foot: limbs swell towards their ends.
const HEAVY: Array[float] = [1.0, 1.1, 0.96, 1.1, 1.14]
const MEDIUM: Array[float] = [1.02, 1.24, 1.0, 1.24, 1.3]
const LIGHT: Array[float] = [1.08, 1.36, 1.08, 1.4, 1.42]
const GIRTH := {"kamado": HEAVY, "komainu": HEAVY, "shirasagi": LIGHT, "kitsune": LIGHT, "silent": LIGHT}
## Overall size of heads and forearms where a family leaves the norm: [head, right forearm, left forearm].
const BUILD := {"kamado": [0.88, 1.2, 1.08], "komainu": [0.94, 1.18, 1.14], "hanabi": [1.0, 1.14, 1.1], "kitsune": [0.9, 1.1, 1.0], "shirasagi": [0.92, 1.0, 1.0], "zenith": [0.94, 1.06, 1.04]}
## Body plan of each family. Lengths and girths multiply the common skeleton, so any mix still joins:
## legs: thigh, shin, girth, hip spread, foot size; stance: thigh pitch, spread, knee, toe-out, stagger;
## trunk: width, height, depth; hang: arms away from the body; arm: upper length and girth, forearm length and girth.
const PLAN := {
	"tsubame": {"legs": [1.15, 1.25, 0.95, 1.0, 1.0], "stance": [16, 9, -28, 6, 1.2], "trunk": Vector3(0.96, 1.04, 0.96), "lean": -6, "neck": Vector3.ZERO, "hang": 20, "arm": [1.1, 1.0, 1.08, 1.0], "head": 1.0},
	"kamado": {"legs": [0.8, 0.85, 1.28, 1.3, 1.22], "stance": [10, 14, -18, 14, 0.5], "trunk": Vector3(1.22, 1.0, 1.18), "lean": -3, "neck": Vector3(0, -0.02, -0.02), "hang": 26, "arm": [1.0, 1.15, 1.1, 1.15], "head": 0.98},
	"hanabi": {"legs": [0.95, 1.0, 1.12, 1.08, 1.1], "stance": [6, 12, -14, 12, 1.0], "trunk": Vector3(1.02, 1.14, 1.05), "lean": 1, "neck": Vector3.ZERO, "hang": 18, "arm": [1.0, 1.0, 1.05, 1.05], "head": 1.0},
	"shirasagi": {"legs": [1.35, 1.4, 0.9, 0.9, 0.95], "stance": [10, 6, -16, 4, 1.3], "trunk": Vector3(0.9, 1.14, 0.92), "lean": 0, "neck": Vector3.ZERO, "hang": 18, "arm": [1.15, 0.95, 1.12, 0.95], "head": 0.95},
	"komainu": {"legs": [0.62, 0.72, 1.25, 1.25, 1.2], "stance": [16, 16, -28, 16, 0.4], "trunk": Vector3(1.3, 1.22, 1.25), "lean": -16, "neck": Vector3(0, -0.05, -0.05), "hang": 30, "arm": [1.3, 1.2, 1.3, 1.2], "head": 0.95},
	"kitsune": {"legs": [1.25, 1.3, 0.82, 0.95, 0.95], "stance": [40, 8, -72, 6, 1.5], "trunk": Vector3(0.84, 1.0, 0.86), "lean": -20, "neck": Vector3(0, 0, -0.02), "hang": 26, "arm": [1.25, 0.85, 1.25, 0.9], "head": 0.95},
	"namazu": {"legs": [0.85, 1.0, 1.15, 1.15, 1.05], "stance": [8, 13, -16, 12, 0.8], "trunk": Vector3(1.12, 1.1, 1.16), "lean": 2, "neck": Vector3.ZERO, "hang": 24, "arm": [1.05, 1.05, 1.0, 1.05], "head": 0.92},
	"silent": {"legs": [1.5, 1.6, 0.82, 0.8, 0.9], "stance": [3, 2, -5, 3, 0.3], "trunk": Vector3(0.86, 1.2, 0.85), "lean": 0, "neck": Vector3.ZERO, "hang": 10, "arm": [1.3, 0.85, 1.3, 0.85], "head": 0.9},
	"zenith": {"legs": [1.3, 1.36, 1.0, 1.0, 1.02], "stance": [10, 8, -17, 7, 1.0], "trunk": Vector3(1.02, 1.12, 1.0), "lean": -1, "neck": Vector3.ZERO, "hang": 21, "arm": [1.14, 1.04, 1.12, 1.04], "head": 0.95},
	"nora": {"legs": [1.0, 1.06, 0.96, 1.02, 1.04], "stance": [26, 11, -46, 9, 1.4], "trunk": Vector3(0.94, 1.0, 0.95), "lean": -11, "neck": Vector3(0, 0, -0.01), "hang": 24, "arm": [1.06, 0.98, 1.08, 1.0], "head": 1.04},
}
const ANKLE := 0.21
const SOLE := 0.08

static var _cache := {}
static var _lock := Mutex.new() ## parts are also built ahead of time on worker threads


## `plain` gives the bare version used by display figures.
static func part(family: String, slot: String, plain := false) -> Dictionary:
	if family not in FAMILIES:
		family = "tsubame"
	var key := family + "/" + slot + ("/plain" if plain else "")
	_lock.lock()
	var known: Dictionary = _cache.get(key, {})
	_lock.unlock()
	if not known.is_empty():
		return known
	var built := _build(family, slot, plain)
	_lock.lock()
	_cache[key] = built
	_lock.unlock()
	return built


## Hexagonal power core, unit radius, facing -Z. Facets differ in brightness like cut glass.
static func kokoro(plain := false) -> ArrayMesh:
	if plain:
		if not _cache.has("kokoro/plain"):
			var gem := ArmorKit.new()
			gem.hexagon(Vector3.ZERO, Vector3.FORWARD, 0.9, 0.5, Color(0.85, 0.85, 0.88))
			_cache["kokoro/plain"] = gem.to_mesh(false)
		return _cache["kokoro/plain"]
	if not _cache.has("kokoro"):
		var k := ArmorKit.new()
		k.hexagon(Vector3.ZERO, Vector3.FORWARD, 1.0, 0.5, Color(0.55, 0.55, 0.62), 0.32)
		var face := ArmorKit.Face.new()
		face.xf = Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0, 0, -0.26))
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var tone: float = [0.95, 0.75, 0.6, 0.65, 0.85, 1.0][i]
			k.patch(face, [Vector2.ZERO, Vector2(cos(a), sin(a)) * 0.6, Vector2(cos(b), sin(b)) * 0.6], Color(tone, tone, tone))
		k.patch(face, [Vector2(-0.34, 0.16), Vector2(-0.16, 0.42), Vector2(0.02, 0.42), Vector2(-0.22, 0.1)], Color.WHITE, 0.03)
		_cache.kokoro = k.to_mesh(false)
	return _cache.kokoro


## Small machined winding key; the shaft runs along +Z.
static func key(plain := false) -> ArrayMesh:
	if plain:
		if not _cache.has("key/plain"):
			var bow := _kit(true)
			for s: float in [-1.0, 1.0]:
				bow.armor(Vector3(s * 0.054, 0, 0.078), Vector3(0.078, 0.07, 0.02), ArmorKit.BRASS)
			_cache["key/plain"] = bow.to_mesh(false)
		return _cache["key/plain"]
	if not _cache.has("key"):
		var k := ArmorKit.new()
		var z := Vector3(0, 0, 1)
		k.turn([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.018), Vector2(0.013, 0.024), Vector2(0.013, 0.075), Vector2(0, 0.075)], ArmorKit.BRASS, ArmorKit.along(Vector3.ZERO, z), 8)
		k.hexagon(Vector3(0, 0, 0.078), z, 0.022, 0.022, ArmorKit.STEEL, 0.004)
		for s: float in [-1.0, 1.0]:
			# Angular bow: four bars around an opening.
			k.armor(Vector3(s * 0.034, 0, 0.078), Vector3(0.016, 0.04, 0.016), ArmorKit.BRASS)
			k.armor(Vector3(s * 0.088, 0, 0.078), Vector3(0.018, 0.05, 0.018), ArmorKit.BRASS)
			for v: float in [-1.0, 1.0]:
				k.armor(Vector3(s * 0.062, v * 0.028, 0.078), Vector3(0.062, 0.016, 0.018), ArmorKit.BRASS, {"deg": Vector3(0, 0, s * v * 12)})
		_cache.key = k.to_mesh(false)
	return _cache.key


static func _widen(kits: Array[ArmorKit], family: String, from: int) -> void:
	var girth: Array[float] = GIRTH.get(family, MEDIUM)
	for i in kits.size():
		var g := girth[from + i]
		kits[i].base = kits[i].base * Transform3D(Basis.from_scale(Vector3(g, 1, g)), Vector3.ZERO)


static func _kit(plain: bool, left := false) -> ArmorKit:
	var kit := ArmorKit.left_side() if left else ArmorKit.new()
	kit.plain = plain
	return kit


static func _build(family: String, slot: String, plain := false) -> Dictionary:
	match slot:
		"head":
			var k := _kit(plain)
			var glow := _kit(plain)
			glow.least = 0.0
			var size: float = BUILD.get(family, [1.0])[0]
			k.base = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
			glow.base = k.base
			KarakuriHeads.build(family, k, glow, PAINT[family])
			return {"head": k.to_mesh(false), "eyes": glow.to_mesh(false)}
		"torso":
			return KarakuriTorsos.build(family, PAINT[family], _kit(plain))
		"legs":
			var out := {}
			var pelvis := _kit(plain)
			out.hip = KarakuriLegs.pelvis(family, pelvis, PAINT[family])
			out.pelvis = pelvis.to_mesh(false)
			for side: String in ["r", "l"]:
				var kits: Array[ArmorKit] = []
				for i in 3:
					kits.append(_kit(plain, side == "l"))
				_widen(kits, family, 2)
				KarakuriLegs.leg(family, kits[0], kits[1], kits[2], PAINT[family], side == "l")
				kits[0].swell([[0.0, 1.0, 1.0], [-0.17, 0.84, 0.88]])
				kits[1].swell([[0.02, 0.86, 0.9], [-0.06, 1.0, 1.02], [-0.19, 1.24, 1.26]])
				for i in 3:
					out[["thigh_", "shin_", "foot_"][i] + side] = kits[i].to_mesh(false)
			return out
	var left := slot == "arm_l"
	var upper := _kit(plain, left)
	var fore := _kit(plain, left)
	_widen([upper, fore], family, 0)
	fore.base = fore.base * Transform3D(Basis.from_scale(Vector3.ONE * float(BUILD.get(family, [1.0, 1.0, 1.0])[2 if left else 1])), Vector3.ZERO)
	KarakuriArms.build(family, left, upper, fore, PAINT[family])
	upper.swell([[-0.03, 1.0, 1.0], [-0.1, 0.86, 0.9]])
	fore.swell([[0.0, 0.86, 0.9], [-0.05, 1.0, 1.0], [-0.16, 1.14, 1.12], [-0.185, 1.0, 1.0]])
	return {"upper": upper.to_mesh(false), "fore": fore.to_mesh(false)}
