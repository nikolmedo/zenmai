class_name Progression
extends RefCounted
## Level curves shared by parts, kokoros and the trainer.

const CAPS := {"part": 10, "kokoro": 15, "trainer": 30}
const BASE := {"part": 45, "kokoro": 60, "trainer": 80}
const GROWTH := 0.05 ## share of its first value a part or a kokoro gains per level


static func needed(kind: String, level: int) -> int:
	return int(BASE[kind]) * level


## Adds xp to a {level, xp} dictionary in place. Returns levels gained.
static func gain(target: Dictionary, kind: String, amount: int) -> int:
	var gained := 0
	target.xp += maxi(amount, 0)
	while target.level < CAPS[kind] and target.xp >= needed(kind, target.level):
		target.xp -= needed(kind, target.level)
		target.level += 1
		gained += 1
	if target.level >= CAPS[kind]:
		target.xp = 0
	return gained


## How much better a part is than when new. Found parts name their own `growth`: see `Catalog.factor`.
static func part_factor(level: int, growth := GROWTH) -> float:
	return 1.0 + growth * (level - 1)
