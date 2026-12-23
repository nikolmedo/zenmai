extends SceneTree
## Prints the win rate per rival and vigor, to pick values for data/rivals.json.
func _initialize() -> void:
	var test: TestCase = load("res://tests/integration/balance_test.gd").new()
	test.catalog = ContentLoader.load_catalog()
	var only := OS.get_cmdline_user_args()
	for rival in test.GATES:
		if rival not in only:
			continue
		for vigor in [0.45, 0.55, 0.65, 0.75, 0.85, 1.0, 1.15]:
			var row := "%s v=%.2f" % [rival, vigor]
			for family in test.SHOP_SETS[Catalog.shop_tier(test.GATES[rival])]:
				row += "  %s=%.2f" % [family, test.rate(rival, test.GATES[rival], family, 15, vigor)]
			print(row)
	quit()
