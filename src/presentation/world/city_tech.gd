class_name CityTech
extends RefCounted
## Robot-age street furniture: chargers, service bots, holograms, spare parts, repair arms.

const INK := Color("262d4a")
const STEEL := Color("8b97ad")
const SHELL := Color("eef2f5")
const GLOW := Color("7ff0f0")


static func charger() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.box(t, 0, 0, 0, 0.7, 0.12, 0.6, INK)
	k.box(t, 0, 0.12, 0.05, 0.46, 1.5, 0.3, SHELL)
	k.beam(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 1.68, 0.02)), Vector3(0.5, 0.36, 0.26), Color("2f8f98"))
	k.box(t, 0, 0.95, -0.12, 0.34, 0.42, 0.04, INK)
	for i in 4:
		k.box(t, 0, 1.0 + i * 0.09, -0.15, 0.24, 0.05, 0.02, GLOW if i < 3 else STEEL)
	k.box(t, 0.29, 0.75, 0, 0.12, 0.26, 0.16, Color("f28a3c"))
	var last := Vector3(0.32, 0.75, 0)
	for i in range(1, 7):
		var u := i / 6.0
		var p := Vector3(0.32 + sin(u * PI) * 0.16, 0.75 - sin(u * PI) * 0.5 + u * 0.35, -0.05)
		k.strut(last, p, 0.04, 0.04, INK)
		last = p
	# Floor pad where a robot stands to recharge.
	k.cylinder(t.translated(Vector3(0, 0, -0.95)), 0.62, 0.56, 0.07, 6, INK)
	k.cylinder(t.translated(Vector3(0, 0.07, -0.95)), 0.44, 0.44, 0.02, 6, GLOW)
	k.cylinder(t.translated(Vector3(0, 0.09, -0.95)), 0.34, 0.34, 0.015, 6, STEEL)
	return k


## Knee-high sweeper unit: tracked base, optic bar and folded brush arm.
static func service_bot() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 0.33, 0.04, 0, 0.16, 0.24, 0.8, INK)
		k.box(t, s * 0.33, 0.1, 0, 0.19, 0.1, 0.5, STEEL)
	k.box(t, 0, 0.2, 0, 0.56, 0.4, 0.7, SHELL)
	k.beam(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.62, -0.24)), Vector3(0.5, 0.16, 0.36), Color("f28a3c"))
	k.box(t, 0, 0.6, 0.12, 0.5, 0.24, 0.42, SHELL)
	k.box(t, 0, 0.44, -0.36, 0.42, 0.09, 0.03, GLOW)
	k.box(t, 0, 0.84, 0.18, 0.2, 0.1, 0.2, STEEL)
	k.strut(Vector3(0.3, 0.5, 0.2), Vector3(0.48, 0.72, -0.1), 0.08, 0.08, STEEL)
	k.strut(Vector3(0.48, 0.72, -0.1), Vector3(0.44, 0.2, -0.5), 0.07, 0.07, STEEL)
	k.box(t, 0.44, 0.04, -0.52, 0.24, 0.16, 0.16, Color("f2b33d"))
	return k


## Slim LED pendant that replaces festival lamps.
static func pendant() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.cylinder(t.translated(Vector3(0, 0.1, 0)), 0.2, 0.07, 0.16, 6, INK)
	k.cylinder(t.translated(Vector3(0, 0.02, 0)), 0.17, 0.2, 0.08, 6, Color("f4ffff"))
	k.box(t, 0, 0.2, 0, 0.025, 0.42, 0.025, INK)
	return k


static func emitter() -> CityMesh:
	var k := CityMesh.new()
	k.cylinder(Transform3D.IDENTITY, 0.36, 0.28, 0.2, 6, INK)
	k.cylinder(Transform3D(Basis(), Vector3(0, 0.2, 0)), 0.2, 0.2, 0.03, 6, GLOW)
	k.box(Transform3D.IDENTITY, 0, 0.05, -0.32, 0.2, 0.08, 0.06, Color("f28a3c"))
	return k


## Icons are ours: core, wrench, bolt, steps. Facing both ways, floating above an emitter.
static func hologram(icon: int) -> CityMesh:
	var k := CityMesh.new()
	var c := Vector3(0, 1.75, 0)
	for i in 6:
		var a := TAU * i / 6
		var b := TAU * (i + 1) / 6
		var pa := Vector3(sin(a), cos(a), 0)
		var pb := Vector3(sin(b), cos(b), 0)
		k.quad(c + pa * 0.62, c + pb * 0.62, c + pb * 0.55, c + pa * 0.55, Color.WHITE)
		k.quad2(Vector3(pa.x * 0.1, 0.25, pa.y * 0.1), Vector3(pb.x * 0.1, 0.25, pb.y * 0.1), Vector3(pb.x * 0.5, 1.1, pb.y * 0.2), Vector3(pa.x * 0.5, 1.1, pa.y * 0.2), Color(0.28, 0.28, 0.28), Color.BLACK)
		if icon == 0:
			k.quad(c + pa * 0.34, c + pb * 0.34, c + pb * 0.16, c + pa * 0.16, Color.WHITE)
	match icon:
		1:
			k.beam(Transform3D(Basis(Vector3.BACK, 0.7), c), Vector3(0.13, 0.6, 0.01), Color.WHITE)
			for s: float in [-1.0, 1.0]:
				k.beam(Transform3D(Basis(Vector3.BACK, 0.7), c) * Transform3D(Basis(), Vector3(s * 0.1, 0.32, 0)), Vector3(0.09, 0.2, 0.01), Color.WHITE)
		2:
			k.tri(c + Vector3(0.1, 0.38, 0), c + Vector3(-0.22, -0.06, 0), c + Vector3(0.04, -0.02, 0), Color.WHITE)
			k.tri(c + Vector3(-0.1, -0.38, 0), c + Vector3(0.22, 0.06, 0), c + Vector3(-0.04, 0.02, 0), Color.WHITE)
		3:
			for i in 3:
				k.box(Transform3D(Basis(), c), -0.22 + i * 0.22, -0.28, 0, 0.15, 0.2 + i * 0.17, 0.01, Color.WHITE)
	return k


## Generic armour spares: 0 forearm, 1 visor helm, 2 shin and boot, 3 chest plate.
static func spare(k: CityMesh, t: Transform3D, kind: int, col: Color, s := 1.0) -> void:
	var f := t * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	match kind:
		0:
			k.box(f, 0, 0.42, 0, 0.12, 0.22, 0.12, INK)
			k.box(f, 0, 0.12, 0, 0.26, 0.34, 0.24, col)
			k.box(f, 0, 0.2, -0.14, 0.12, 0.2, 0.05, SHELL)
			for i in 3:
				k.box(f, -0.08 + i * 0.08, 0, 0, 0.06, 0.13, 0.1, STEEL)
		1:
			k.box(f, 0, 0, 0, 0.18, 0.08, 0.18, INK)
			k.box(f, 0, 0.08, 0, 0.36, 0.34, 0.34, col)
			k.box(f, 0, 0.2, -0.18, 0.3, 0.09, 0.03, GLOW)
			k.box(f, 0, 0.08, -0.19, 0.18, 0.08, 0.06, SHELL)
			for q: float in [-1.0, 1.0]:
				k.box(f, q * 0.2, 0.14, 0.02, 0.06, 0.2, 0.18, STEEL)
		2:
			k.box(f, 0, 0, -0.05, 0.26, 0.14, 0.4, col)
			k.box(f, 0, 0.14, 0.03, 0.2, 0.32, 0.2, SHELL)
			k.box(f, 0, 0.46, 0.03, 0.12, 0.12, 0.12, INK)
		3:
			k.box(f, 0, 0, 0, 0.24, 0.14, 0.2, INK)
			k.box(f, 0, 0.12, 0, 0.48, 0.34, 0.3, col)
			k.cylinder(f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.3, -0.14)), 0.12, 0.1, 0.05, 6, GLOW)
			for q: float in [-1.0, 1.0]:
				k.box(f, q * 0.3, 0.3, 0, 0.14, 0.16, 0.24, SHELL)


## Jointed service arm from a base to a target, tool pointing down.
static func repair_arm(k: CityMesh, t: Transform3D, reach: Vector3, col: Color, s := 1.0) -> void:
	k.cylinder(t, 0.4 * s, 0.32 * s, 0.35 * s, 10, INK)
	var elbow := Vector3(reach.x * 0.25, reach.y + 0.9 * s, reach.z * 0.25)
	var from := Vector3(0, 0.35 * s, 0)
	var side := t.basis.x
	k.strut(t * from, t * elbow, 0.3 * s, 0.3 * s, col, side)
	k.strut(t * (from + Vector3(0.2, 0, 0) * s), t * (elbow * 0.7 + Vector3(0.2, 0, 0) * s), 0.09 * s, 0.09 * s, STEEL, side)
	k.strut(t * elbow, t * reach, 0.22 * s, 0.22 * s, SHELL, side)
	for p: Vector3 in [from, elbow, reach]:
		k.ball(t.translated_local(p), Vector3.ONE * 0.24 * s, 8, 6, STEEL)
	k.box(t, reach.x, reach.y - 0.5 * s, reach.z, 0.12 * s, 0.4 * s, 0.12 * s, INK)
	k.box(t, reach.x, reach.y - 0.6 * s, reach.z, 0.07 * s, 0.12 * s, 0.07 * s, GLOW)


static func solar(k: CityMesh, t: Transform3D, w: float, d: float) -> void:
	k.beam(t, Vector3(w, 0.07, d), Color("dfe6ee"))
	var nx := maxi(1, roundi(w / 0.8))
	var nz := maxi(1, roundi(d / 0.8))
	for i in nx:
		for j in nz:
			var x0 := -w / 2 + 0.05 + i * (w - 0.05) / nx
			var x1 := x0 + (w - 0.05) / nx - 0.05
			var z0 := -d / 2 + 0.05 + j * (d - 0.05) / nz
			var z1 := z0 + (d - 0.05) / nz - 0.05
			k.quad2(t * Vector3(x0, 0.045, z1), t * Vector3(x1, 0.045, z1), t * Vector3(x1, 0.045, z0), t * Vector3(x0, 0.045, z0), Color("26407e"), Color("3f74b8"))
