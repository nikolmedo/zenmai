class_name Cast
extends RefCounted
## Who stands where in Shiokaze, and what they say when there is no quest for them.

const SHOPS := {"bazaar": "Gearwork Bazaar", "boutique": "Thread & Steam", "clinic": "Winding Clinic", "workshop": "Three Chimes",
	"tinker": "Second Wind Spares", "tailor": "Needle & Tide", "drydock": "Slipway Fitters", "pit": "The Pit Stop",
	"teahouse": "The Stopped Kettle", "salvage": "Lost & Wound", "dyer": "Blue Vat"}
## What the shops away from the plaza do: each plies the trade of one of the four around it, under its own roof.
const TRADES := {"tinker": "bazaar", "tailor": "boutique", "drydock": "clinic", "pit": "workshop",
	"teahouse": "clinic", "salvage": "bazaar", "dyer": "boutique"}
## What is said under the name of each of them, on its screen.
const MOTTOS := {"tinker": "Nothing new. Everything works.", "tailor": "Hemmed while the tide turns.",
	"drydock": "Fitter Nagisa: \"Salt gets in everywhere. So do I.\"",
	"teahouse": "Granny Sencha: \"Sit. Whatever broke can wait for the water.\"", "salvage": "If you lost it, I found it.",
	"dyer": "Blue takes its time. We have plenty."}

const HOSTS := {
	"workshop": {"name": "Grandma Hisa", "rival": "tutorial"},
	"bazaar": {"name": "Don Baltasar", "look": {"skin": "d9a377", "hair": "buzz", "hair_color": "2a2a30", "top_color": "c9984a", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "apron", "hat": "cap", "accessory": "glasses", "build": "sturdy"}},
	"boutique": {"name": "Orie the Dressmaker", "look": {"skin": "f0c8a0", "hair": "bun", "hair_color": "7a1f2e", "top_color": "f58f6c", "bottom_color": "1f2440", "shoes_color": "3a3a48", "top": "haori", "hat": "none", "accessory": "scarf", "build": "adult"}},
	"clinic": {"name": "Doctor Mori", "look": {"skin": "b57b50", "hair": "ponytail", "hair_color": "1f1f26", "top_color": "f6ead2", "bottom_color": "2f9fa8", "shoes_color": "3a3a48", "top": "haori", "hat": "none", "accessory": "glasses", "build": "adult"}},
	"tinker": {"name": "Sabu the Tinker", "look": {"skin": "d9a377", "hair": "buzz", "hair_color": "a9a6b4", "top_color": "2f9fa8", "bottom_color": "5a4a3c", "shoes_color": "3a3a48", "top": "apron", "hat": "none", "accessory": "glasses", "build": "elder"}},
	"tailor": {"name": "Mako the Tailor", "look": {"skin": "f0c8a0", "hair": "bun", "hair_color": "1f1f26", "top_color": "34508c", "bottom_color": "e8dcc0", "shoes_color": "3a3a48", "top": "haori", "hat": "none", "accessory": "scarf", "build": "adult"}},
	"drydock": {"name": "Fitter Nagisa", "look": {"skin": "b57b50", "hair": "ponytail", "hair_color": "2a2a30", "top_color": "34508c", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "uniform", "hat": "headband", "accessory": "none", "build": "sturdy"}},
	"pit": {"name": "Pit Chief Oto", "look": {"skin": "f0c8a0", "hair": "spiky", "hair_color": "2a2a30", "top_color": "e2543b", "bottom_color": "3a3a48", "shoes_color": "f6ead2", "top": "uniform", "hat": "cap", "accessory": "none", "build": "adult"}},
	"teahouse": {"name": "Granny Sencha", "look": {"skin": "e8b88f", "hair": "bun", "hair_color": "d8d5da", "top_color": "6f8f5a", "bottom_color": "4a3f4c", "shoes_color": "5a4a3c", "top": "haori", "hat": "none", "accessory": "scarf", "build": "elder"},
		"lines": ["The kettle came off the boil at 11:11 and hasn't sung since. The water is still warm. I don't ask.", "Late? Nobody's been late in this town for ten years, dear. Sit down.", "A karakuri in a hurry unwinds twice as fast. People too, but nobody sells keys for that."]},
	"salvage": {"name": "Bolt Maru", "look": {"skin": "8d5a3b", "hair": "curls", "hair_color": "b0713a", "top_color": "f2a23a", "bottom_color": "3f5a4c", "shoes_color": "2a2a30", "top": "apron", "hat": "headband", "accessory": "backpack", "build": "sturdy"},
		"lines": ["Forty-one clocks in the back, all stuck at 11:11. I sell them as very punctual, twice a day.", "One person's scrap is another person's left knee!", "Perpetua hearts never need winding, they say. Then why do I always find them next to one that ran flat?"]},
	"dyer": {"name": "Aoi the Dyer", "look": {"skin": "f0c8a0", "hair": "braid", "hair_color": "2b3a78", "top_color": "2f55a4", "bottom_color": "dfe6ee", "shoes_color": "2b2f52", "top": "tshirt", "hat": "none", "accessory": "none", "build": "adult"},
		"lines": ["Eleven dips for sky, twelve for the hour before dawn. I always stop at eleven. Habit of the town.", "Don't shake my hand. Well, you can. Blue suits everybody.", "Aya the clockmaker brought me her ribbons once. Blue, she said, is the only colour that keeps time."]},
	"ramen": {"name": "Tobi Hamada", "ally": "tobi", "lines": ["My mom says a rushed broth is just sad water.", "If you're about to fight hungry, tell me. That's an emergency."]},
	"plaza": {"name": "Rin Kurose", "ally": "rin", "lines": ["I know every shortcut. Some are even legal.", "There are people on the street itching for a duel. Ask them."]},
	"stadium": {"name": "Announcer Banzo", "look": {"skin": "f0c8a0", "hair": "spiky", "hair_color": "d9a55c", "top_color": "e2543b", "bottom_color": "1f2440", "shoes_color": "f6ead2", "top": "haori", "hat": "headband", "accessory": "none", "build": "sturdy"}, "lines": ["The High Tide Cup! You win it one duel at a time."]},
	"shrine": {"name": "Sister Seiran", "rival": "cup_2", "lines": ["Listen. Something happens between two chimes, too."]},
	"cable_car": {"name": "Operator Chiro", "look": {"skin": "f0c8a0", "hair": "short", "hair_color": "8a5a3c", "top_color": "34508c", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "uniform", "hat": "cap", "accessory": "none", "build": "adult"}, "lines": ["From up there the canal looks like a coiled spring."]},
	# The outer quarters, at CityLayout.POSTS.
	"printer": {"name": "Ichiro the Printer", "look": {"skin": "d9a377", "hair": "short", "hair_color": "5a3424", "top_color": "2b3550", "bottom_color": "5a4636", "shoes_color": "3a3a48", "top": "apron", "hat": "none", "accessory": "glasses", "build": "adult"}, "lines": ["Read the walls. They are the only newspaper that waits for you."]},
	"warden": {"name": "Timekeeper Nozomi", "look": {"skin": "b57b50", "hair": "bun", "hair_color": "1f1f26", "top_color": "34508c", "bottom_color": "1f2440", "shoes_color": "3a3a48", "top": "uniform", "hat": "cap", "accessory": "none", "build": "adult"}, "lines": ["It is exactly now. I'm never wrong about that."]},
	"captain": {"name": "Captain Umi", "look": {"skin": "d9a377", "hair": "ponytail", "hair_color": "a9a6b4", "top_color": "1f2440", "bottom_color": "e8dcc0", "shoes_color": "3a3a48", "top": "jacket", "hat": "cap", "accessory": "scarf", "build": "sturdy"}, "lines": ["The sea is calm. It's up to something."]},
	"gardener": {"name": "Gardener Hachi", "look": {"skin": "b57b50", "hair": "buzz", "hair_color": "2a2a30", "top_color": "6fae58", "bottom_color": "5a4636", "shoes_color": "5a4636", "top": "apron", "hat": "straw_hat", "accessory": "none", "build": "elder"}, "lines": ["Plants don't need winding. They need you to stop asking how they are."]},
	"courtyard": {"name": "Momo", "look": {"skin": "f0c8a0", "hair": "ponytail", "hair_color": "5a3424", "top_color": "f0a8b8", "bottom_color": "6b7a4a", "shoes_color": "e2543b", "top": "jacket", "hat": "none", "accessory": "none", "build": "child"}, "lines": ["If you see something with a key in its back, it's mine."]},
	"stagehand": {"name": "Stagehand Jiro", "look": {"skin": "f0c8a0", "hair": "buzz", "hair_color": "2a2a30", "top_color": "3a3a48", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "uniform", "hat": "headband", "accessory": "none", "build": "sturdy"}, "lines": ["The ring is round so nobody can sulk in a corner."]},
	# `after` holds what they say once something was decided about Knot, by `Chronicle.choice()`, on top of the rest.
	"luna": {"name": "Luna", "rival": "luna_true", "lines": ["The tide turns in the middle of sentences. Watch people: they finish slower.", "The baker opens four minutes before the sign says. The sign has never noticed.",
			"People ask who winds me. I ask who wound their clock this morning. We both change the subject.", "I don't fix voices. I remember what they were busy saying.",
			"That gull lands on the same post at four. Today it was late. I'm waiting to hear why.", "You're the ninth to ask how long I've been doing this. Page one got wet. Conveniently."],
		"after": {
			"hand": {"lines": ["Knot hummed today. Two notes. Nobu says three. I've written two and a half.", "Nobu was late on Tuesday. Knot waited. That's in the Register too, under good news."]},
			"heart": {"lines": ["Knot tied up four boats before breakfast. Nobu slept through all four. I wrote down both.", "No hum yet. Knot isn't unhappy. It's punctual. I've left the column open."]}}},
	"mooring": {"name": "Dockhand Nobu", "look": {"skin": "b57b50", "hair": "short", "hair_color": "2a2a30", "top_color": "c9984a", "bottom_color": "34405c", "shoes_color": "5a4636", "shoes": "boots", "top": "tshirt", "hat": "headband", "accessory": "none", "build": "sturdy"}, "robot": "namazu",
		"lines": ["Mind the rope. No, the other one. Everything here is rope.", "That's Knot, beside me. Knot does the work. I do the talking."],
		"after": {
			"hand": {"lines": ["First boat, eleven turns, coffee. If I swap them, Knot looks at me until I start over."]},
			"heart": {"lines": ["My first morning off in eleven years. I came down to the quay anyway. Habit."]}}},
}

## The heart in Knot's chest while it has no voice, and after each of the two ways it can go.
const KNOT_HEARTS := {"": "3d4a58", "hand": "ffb45a", "heart": "dfeaf5"}


## What a host may say when there is no story for them. `choice` is what was decided about Knot, "" while it is open.
static func lines_of(host: Dictionary, choice := "") -> Array:
	return host.get("lines", []) + host.get("after", {}).get(choice, {}).get("lines", [])


## The trade plied at a shop: its own, or that of the plaza shop it is a branch of.
static func trade(point: String) -> String:
	return TRADES.get(point, point)


const NEIGHBOURS := [
	["npc_13", "Kid with a Kite", "short", "6fae58", ["Have you seen the lighthouse? It's said 11:11 since before I was born."], {"build": "child"}],
	["npc_14", "Neighbor Tomoe", "bun", "f58f6c", ["Strike breaks shot, shot stops slash, slash splits strike. I know it as a song."], {"build": "sturdy"}],
	["npc_15", "Retired Mail Carrier", "buzz", "2f9fa8", ["Break a karakuri's legs and it loses half its turns."], {"build": "elder", "hair_color": "a9a6b4", "hold": "none"}],
	["npc_16", "Clockmaking Student", "long", "6b5a9a", ["Run out of winding and you're stuck. Watch the six coils."], {"build": "young"}],
]
## Who flies a kite, and where the wind blows it, in degrees: over open street, clear of fronts, wires and trees.
const KITE_FLYER := "npc_13"
const KITE_WIND := 215.0


## People who keep the quieter streets company: where, which way they face in degrees, pose, what they hold
## ("" leaves it to chance), whether a karakuri stands to their right and, if need be, what they wear.
## On the ground the height is 0, that of the floor: Npc.lift shows them on the paving. Each spot is clear of props,
## doors, the points of the story and the lines strollers follow.
const COMPANY: Array = [
	# The lane, east and west of the canal.
	[Vector3(39.55, 0.0, -30.42), 102, "talk", "", false], [Vector3(38.45, 0.0, -30.18), 282, "idle", "bag", true],
	[Vector3(-31.45, 0.0, -30.42), 102, "talk", "cup", false], [Vector3(-32.55, 0.0, -30.18), 282, "talk", "", true],
	# Middle road: before the bridge and its west half.
	[Vector3(-12.55, 0.0, 6.68), 258, "idle", "phone", false], [Vector3(-11.45, 0.0, 6.92), 78, "idle", "", true],
	[Vector3(-38.95, 0.0, 5.28), 102, "talk", "", false], [Vector3(-40.05, 0.0, 5.52), 282, "idle", "cup", true],
	[Vector3(-79.55, 0.0, 5.68), 258, "talk", "", false], [Vector3(-78.45, 0.0, 5.92), 18, "idle", "phone", true],
	# The avenue, south and north.
	[Vector3(-54.52, 0.0, -10.55), 192, "idle", "bag", false], [Vector3(-54.28, 0.0, -9.45), 12, "talk", "", true],
	[Vector3(-54.92, 0.0, 37.55), 348, "talk", "", false], [Vector3(-54.68, 0.0, 36.45), 198, "idle", "none", true],
	[Vector3(-54.52, 0.0, -28.05), 192, "idle", "phone", false], [Vector3(-54.28, 0.0, -26.95), 342, "idle", "", true],
	# North road.
	[Vector3(-1.55, 0.0, -61.12), 258, "talk", "", false], [Vector3(-0.45, 0.0, -60.88), 78, "idle", "cup", true],
	[Vector3(34.1, 0.0, -60.72), 102, "talk", "bag", false], [Vector3(33.0, 0.0, -60.48), 282, "talk", "", true],
	[Vector3(-41.45, 0.0, -71.98), 60, "idle", "phone", true], [Vector3(-42.55, 0.0, -72.21), 258, "talk", "", false],
	# West road.
	[Vector3(-107.12, 0.0, 37.55), 348, "talk", "none", false], [Vector3(-106.88, 0.0, 36.45), 198, "idle", "", true],
	[Vector3(-117.72, 0.0, -32.55), 192, "idle", "cup", false], [Vector3(-117.48, 0.0, -31.45), 12, "idle", "none", true],
	[Vector3(-105.0 - HumanModel.LEAN, 0.05, 48.5), 90, "lean", "none", false],
	# East quay.
	[Vector3(21.45, 0.0, 81.82), 282, "idle", "cup", true], [Vector3(22.56, 0.0, 81.98), 82, "talk", "", false],
	# On the bridge at the mouth of the canal, and where the promenade leaves the square.
	[Vector3(0.0, 0.678, 85.5), 180, "talk", "none", false], [Vector3(0.0, 0.759, 86.62), 0, "idle", "bag", false],
	[Vector3(-7.75, 0.0, 30.5), 180, "idle", "cup", true], [Vector3(-7.75, 0.0, 31.62), 0, "talk", "", false],
	# On the kerb by the long sides of the stadium, waiting for the gates.
	[Vector3(107.75, 0.0, -36.5), 0, "talk", "", false], [Vector3(107.75, 0.0, -37.62), 180, "idle", "bag", true],
	[Vector3(60.25, 0.0, -30.75), 0, "idle", "phone", true], [Vector3(60.25, 0.0, -31.87), 180, "talk", "none", false],
	# Before the shrine, the lighthouse and the window of the bazaar.
	[Vector3(14.95, 12.0, -108.12), 258, "talk", "", false], [Vector3(16.05, 12.0, -107.88), 78, "idle", "none", true],
	[Vector3(105.5, 0.0, 101.08), 258, "talk", "none", false], [Vector3(106.6, 0.0, 101.32), 78, "idle", "phone", true],
	[Vector3(107.62, 0.0, 97.55), 12, "wave", "", true],
	[Vector3(92.0, 0.0, 104.0), 180, "talk", "", false], [Vector3(92.0, 0.0, 105.12), 0, "idle", "phone", true],
	[Vector3(31.8, 0.0, 27.88), 102, "talk", "", false], [Vector3(30.7, 0.0, 28.12), 312, "idle", "bag", true],
	# Yards behind the houses: the washing by the canal, a flower bed, a crate and the back lot. Somebody has
	# dropped by at each.
	[Vector3(-14.7, 0.0, 53.9), 320, "talk", "none", false], [Vector3(-14.7, 0.0, 52.78), 180, "idle", "", true],
	[Vector3(-41.85, 0.0, 51.9), 150, "talk", "none", false], [Vector3(-41.85, 0.0, 53.02), 0, "idle", "cup", true],
	[Vector3(-77.3, 0.0, 52.4), 110, "idle", "none", false], [Vector3(-78.4, 0.0, 52.59), 280, "talk", "", true],
	[Vector3(-83.5, 0.0, 43.0), 270, "talk", "cup", false], [Vector3(-82.38, 0.0, 43.0), 90, "idle", "", true],
	# On the way up to the shrine (no karakuri on the steps: it would stand a tread too high or too low), on the
	# deck of the cable car behind its barrier and on the west pier.
	[Vector3(21.9, 3.2, -82.2), 120, "idle", "none", false], [Vector3(20.78, 3.2, -82.2), 240, "talk", "none", false],
	[Vector3(18.3, 8.2, -92.0), 270, "talk", "", false], [Vector3(19.42, 8.2, -92.0), 90, "idle", "bag", false],
	[Vector3(92.6, 5.85, 70.7), 300, "idle", "none", false, {"top": "uniform", "hat": "cap"}],
	[Vector3(-77.2, 0.06, 104.5), 320, "idle", "none", false], [Vector3(-77.2, 0.06, 103.38), 180, "talk", "", true],
	# Outer roads: north, west, beside the stadium and before the station.
	[Vector3(-34.0, 0.0, -59.95), 60, "idle", "cup", true], [Vector3(-81.0, 0.0, -59.25), 210, "talk", "", true],
	[Vector3(75.5, 0.0, -57.5), 330, "talk", "", true], [Vector3(-117.4, 0.0, -19.0), 270, "idle", "phone", true],
	[Vector3(-106.2, 0.0, 54.6), 30, "wave", "none", false], [Vector3(104.95, 0.0, -42.5), 300, "talk", "", true],
	[Vector3(63.0, 0.0, -54.0), 100, "idle", "bag", false], [Vector3(79.6, 0.0, 51.3), 150, "idle", "bag", false],
	# Both long sides of the stadium, south of the duellists' doors, and the end of the east pier.
	[Vector3(61.5, 0.0, -27.2), 192, "talk", "", false], [Vector3(61.7, 0.0, -26.1), 12, "idle", "cup", true],
	[Vector3(106.5, 0.0, -27.2), 192, "idle", "phone", true], [Vector3(106.3, 0.0, -26.1), 12, "talk", "", false],
	[Vector3(-29.4, 0.06, 108.0), 270, "idle", "none", true],
	# One at a time between the groups, so that no stretch of a street is empty.
	# Along the quay.
	[Vector3(-85.5, 0.0, 90.5), 176, "idle", "none", true], [Vector3(-44.5, 0.0, 86.0), 190, "idle", "cup", false],
	[Vector3(53.0, 0.0, 80.0), 164, "talk", "", true], [Vector3(108.5, 0.0, 86.0), 82, "idle", "none", true],
	[Vector3(-32.4, 0.06, 111.0), 172, "idle", "none", false],
	[Vector3(-109.0, 0.0, 86.0), 285, "idle", "phone", false], [Vector3(-98.5, 0.0, 90.5), 172, "talk", "phone", true],
	[Vector3(-61.0, 0.0, 77.0), 203, "talk", "phone", true], [Vector3(-34.0, 0.0, 77.0), 163, "idle", "phone", false],
	[Vector3(-23.5, 0.0, 86.0), 352, "talk", "cup", true], [Vector3(27.5, 0.0, 78.5), 211, "idle", "bag", false],
	[Vector3(69.5, 0.0, 78.5), 200, "idle", "phone", false],
	# West road.
	[Vector3(-118.51, 0.05, -43.0), 270, "lean", "none", false], [Vector3(-118.0, 0.0, -7.0), 247, "idle", "bag", false],
	[Vector3(-118.0, 0.0, 26.0), 260, "idle", "bag", false], [Vector3(-118.0, 0.0, 41.0), 300, "idle", "", false],
	[Vector3(-118.0, 0.0, 56.0), 239, "idle", "none", false], [Vector3(-106.0, 0.0, 6.5), 61, "idle", "bag", true],
	# North road, a few steps between one and the next.
	[Vector3(-38.5, 0.05, -57.81), 0, "lean", "none", false], [Vector3(14.0, 0.0, -71.5), 186, "idle", "phone", false],
	[Vector3(-118.0, 0.0, -58.0), 299, "idle", "", true], [Vector3(-116.5, 0.0, -71.5), 207, "idle", "bag", false],
	[Vector3(-89.5, 0.05, -72.51), 180, "lean", "none", false], [Vector3(-77.0, 0.0, -71.5), 208, "idle", "none", true],
	[Vector3(-68.5, 0.0, -56.5), 272, "idle", "cup", false], [Vector3(-53.5, 0.0, -59.5), 62, "idle", "phone", false],
	[Vector3(-11.5, 0.0, -71.5), 194, "talk", "", true], [Vector3(2.0, 0.0, -61.0), 21, "idle", "bag", false],
	[Vector3(50.0, 0.0, -59.5), 278, "talk", "phone", true], [Vector3(69.5, 0.0, -71.5), 198, "idle", "cup", false],
	[Vector3(89.0, 0.0, -58.0), 8, "talk", "cup", true], [Vector3(117.5, 0.0, -65.5), 15, "talk", "", true],
	# The lane and the main road by the canal.
	[Vector3(24.5, 0.0, -31.0), 40, "idle", "bag", false], [Vector3(-6.0, 1.32, 3.5), 170, "idle", "none", false],
	[Vector3(-4.0, 0.0, -34.0), 23, "idle", "cup", true], [Vector3(20.0, 0.0, -31.0), 154, "idle", "", false],
	[Vector3(39.5, 0.0, 5.0), 357, "idle", "", false],
	# The streets east of the lane and down to the station.
	[Vector3(63.5, 0.0, -43.0), 75, "idle", "", true],
	[Vector3(50.0, 0.0, -46.0), 300, "idle", "bag", false], [Vector3(50.0, 0.0, -8.5), 295, "idle", "cup", false],
	[Vector3(65.84, 0.05, 30.5), 270, "lean", "none", false], [Vector3(66.21, 0.05, 62.0), 270, "lean", "none", false],
	[Vector3(66.5, 0.0, 42.5), 301, "talk", "none", true],
	# The avenue and the streets by the park.
	[Vector3(-88.0, 0.0, 27.4), 12, "idle", "bag", false],
	[Vector3(-52.0, 0.0, -5.5), 200, "idle", "phone", false],
	[Vector3(-92.5, 0.0, 5.0), 335, "talk", "cup", true], [Vector3(-70.0, 0.0, 6.5), 24, "idle", "bag", false],
	[Vector3(-68.5, 0.0, -44.5), 240, "idle", "cup", false], [Vector3(-67.0, 0.0, 41.0), 266, "talk", "phone", false],
	[Vector3(-55.0, 0.0, -40.0), 74, "idle", "cup", false], [Vector3(-54.22, 0.05, 24.5), 90, "lean", "none", false],
	[Vector3(-53.5, 0.0, 6.5), 337, "idle", "", false], [Vector3(-52.0, 0.05, 61.66), 0, "lean", "none", false],
	# East road.
	[Vector3(104.0, 0.05, 51.77), 180, "lean", "none", false], [Vector3(104.0, 0.0, 60.5), 270, "talk", "phone", true],
	[Vector3(117.5, 0.0, 47.0), 116, "idle", "", false],
]

## Loop along the lane for a couple of strollers, on the side the groups leave free.
const LANE_WALK: PackedVector3Array = [Vector3(3, 0.0, -32.3), Vector3(26, 0.0, -32.3), Vector3(49, 0.0, -32.3), Vector3(49, 0.0, -33.3), Vector3(26, 0.0, -33.3), Vector3(3, 0.0, -33.3)]


static func look_for(host: Dictionary, catalog: Catalog) -> Dictionary:
	var look: Dictionary = catalog.rivals[host.rival].look if host.has("rival") else (catalog.allies[host.ally].look if host.has("ally") else host.look)
	if host.has("rival") or host.has("ally") or host.has("robot"):
		return look.merged({"watch": true}, true)
	return look


static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	return HumanModel.townsperson(rng.randi())


## A mixed build for someone in the street: one family with a couple of parts from another.
static func random_robot(rng: RandomNumberGenerator, catalog: Catalog) -> Dictionary:
	var known := {}
	for part in catalog.parts.values():
		# Neither a Silent nor the only Zenith there is walks about as somebody's pet, and what is found is the player's.
		if part.tier < 4 and not part.get("found", false):
			known[part.family] = true
	var names := known.keys()
	var main: String = names[rng.randi() % names.size()]
	var other: String = names[rng.randi() % names.size()]
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = other if slot in ["arm_l", "head"] and rng.randf() < 0.5 else main
	return families
