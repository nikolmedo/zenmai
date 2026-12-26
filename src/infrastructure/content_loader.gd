class_name ContentLoader
extends RefCounted


static func load_catalog() -> Catalog:
	var raw := {}
	for file in ["parts", "kokoros", "clothes", "gadgets", "shops", "rivals", "allies", "quests"]:
		raw[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
		assert(raw[file] != null, "Invalid content: %s.json" % file)
	return Catalog.new(GameState._integers(raw))
