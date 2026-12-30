class_name AmbienceTest
extends TestCase
## Verifies spatial localization of environmental audio and asset completeness.


func test_sea_is_heard_at_water_and_silent_inland() -> void:
	# Quay, piers and lighthouse promontory are right next to the sea.
	for spot: Vector2 in [Vector2(0, 90), Vector2(-79, 108), Vector2(-31, 110), Vector2(101, 125)]:
		var d := spot.distance_to(TownAmbience._nearest_sea(spot))
		var gain := TownAmbience._falloff(d, TownAmbience.SEA_INNER, TownAmbience.SEA_OUTER)
		check(gain > 0.7, "expected strong sea waves near water at %s (dist=%.1f, gain=%.2f)" % [spot, d, gain])
	# Plaza, park, stadium and shrine are far inland: sea waves must be completely silent.
	for inland: Vector2 in [Vector2(28, 43), Vector2(38, 43), Vector2(-83, -40), Vector2(84, -33), Vector2(20, -110)]:
		var d := inland.distance_to(TownAmbience._nearest_sea(inland))
		var gain := TownAmbience._falloff(d, TownAmbience.SEA_INNER, TownAmbience.SEA_OUTER)
		equal(gain, 0.0, "sea waves must be silent inland at %s (dist=%.1f)" % [inland, d])
	# Inside the central plaza, canal water must also be completely silent (never mistaken for waves).
	for plaza_spot: Vector2 in [Vector2(28, 43), Vector2(38, 43), Vector2(46, 43)]:
		var cz := clampf(plaza_spot.y, CityLayout.CANAL_START, CityLayout.QUAY_Z - 2.0)
		var canal_d := maxf(plaza_spot.distance_to(Vector2(CityLayout.canal_x(cz), cz)) - CityLayout.CANAL_HALF, 0.0)
		var canal_gain := TownAmbience._falloff(canal_d, TownAmbience.CANAL_INNER, TownAmbience.CANAL_OUTER)
		equal(canal_gain, 0.0, "canal water must be silent inside the plaza at %s (dist=%.1f)" % [plaza_spot, canal_d])


func test_falloff_is_smooth_and_monotonic() -> void:
	var prev := 1.0
	for step in range(0, 41):
		var d := float(step)
		var g := TownAmbience._falloff(d, 5.0, 36.0)
		check(g <= prev + 0.0001, "falloff must never rise as distance grows (at d=%.1f)" % d)
		prev = g
	equal(TownAmbience._falloff(5.0, 5.0, 36.0), 1.0, "full gain at inner radius")
	equal(TownAmbience._falloff(36.0, 5.0, 36.0), 0.0, "zero gain at outer radius")
	equal(TownAmbience._falloff(60.0, 5.0, 36.0), 0.0, "zero gain beyond outer radius")


func test_all_audio_assets_exist() -> void:
	var script := load("res://src/presentation/audio/audio.gd")
	for sound: String in script.SOUNDS:
		check(FileAccess.file_exists("res://assets/audio/sfx_%s.wav" % sound), "missing sfx_%s.wav" % sound)
	for amb: String in script.AMBIENCES:
		check(FileAccess.file_exists("res://assets/audio/amb_%s.wav" % amb), "missing amb_%s.wav" % amb)
	for theme: String in script.THEMES:
		check(FileAccess.file_exists("res://assets/audio/music_%s.wav" % theme), "missing music_%s.wav" % theme)
