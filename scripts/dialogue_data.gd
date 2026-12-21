class_name DialogueData
extends RefCounted
# Dialogue for the Act 1 slice, adapted from Act 1 Story v34. Edit freely.
# Each line: {"s": speaker, "t": text, "choices": [{"t": text, "goto": line index (-1 ends)}], "run": Callable}

static func shela_intro(on_bat: Callable) -> Array:
	return [
		{"s": "You", "t": "(You wake on a cot. Your head is pounding.)"},
		{"s": "Shela", "t": "Easy. You've been out cold for two days. Your transport came down hard north of here."},
		{"s": "You", "t": "Where is my team?", "choices": [
			{"t": "What happened? I remember alarms, then nothing.", "goto": 3},
			{"t": "Where is my team?", "goto": 3}]},
		{"s": "Shela", "t": "I'm sorry. You're the only one who made it out. I went back for the others, but the fire was too hot."},
		{"s": "Shela", "t": "I think the Dustborn shot you down. You flew right over their territory. Who was flying that thing?", "choices": [
			{"t": "I operate equipment. I wasn't flying.", "goto": 5},
			{"t": "We were told the route was clear.", "goto": 5},
			{"t": "Where are we, exactly?", "goto": 5}]},
		{"s": "Shela", "t": "Clear? By who? Nobody has come from E1 in over a month. Never mind. You're in Vespera Basin. This is my farm."},
		{"s": "Shela", "t": "The wreck is north, past the old fence line. Whatever survived is still out there. Take this bat. Scavengers pick that site over.", "run": on_bat},
		{"s": "Shela", "t": "Follow the road north. The air gets thin around the wreck, so don't linger. I'll stay and keep the farm. Come back when you have what you need."},
	]

static func shela_waiting() -> Array:
	return [{"s": "Shela", "t": "The wreck is north along the road, past the old fence. Be careful, and watch the air near the ship."}]

static func shela_return(on_done: Callable) -> Array:
	return [
		{"s": "Shela", "t": "You made it back. Let me see what you found."},
		{"s": "You", "t": "A first aid kit, a radio, and this damaged mining device. One vial is cracked."},
		{"s": "Shela", "t": "Keep that device out of sight. People here would take it from you. We'll fix it, one thing at a time."},
		{"s": "Shela", "t": "Quest complete. Next comes making do: a workbench, seeds, and a goat. We'll start tomorrow.", "run": on_done},
	]

static func rook_talk(on_leave: Callable, on_fight: Callable) -> Array:
	return [
		{"s": "Rook", "t": "Easy, friend. Just picking through the scrap. Nobody is using it.", "choices": [
			{"t": "Back off. This was my team's ship.", "goto": 1},
			{"t": "What are you taking?", "goto": 2},
			{"t": "(Attack)", "goto": 3}]},
		{"s": "Rook", "t": "...Fine. Take what's left. I'm gone.", "run": on_leave, "end": true},
		{"s": "Rook", "t": "Wire, plating, anything that holds weight. Take whatever you like from the cockpit, I have no use for it.", "choices": [
			{"t": "Back off. This was my team's ship.", "goto": 1},
			{"t": "(Attack)", "goto": 3}]},
		{"s": "Rook", "t": "Then we do it the hard way.", "run": on_fight, "end": true},
	]

static func rook_alert(on_fight: Callable) -> Array:
	return [{"s": "Rook", "t": "Hey! That's mine. Get away from there!", "run": on_fight}]

static func survivor(n: String) -> Array:
	var d := {
		"Hollis": "Seeds don't keep forever. If you find any, tell Shela before the next frost.",
		"Brenna": "Roofs, walls, gates. I fix what I can with scrap. There is always more scrap than time.",
		"Tobias": "The pond is low and the pump squeaks. Water first, everything else after.",
		"Wren": "I was a medic once. Now I count bandages and run out of patience. If you find a kit, you know where I am.",
		"Cade": "I watch the rim at night. Lately the dark has been quieter than I like."}
	return [{"s": n, "t": d.get(n, "Hello.")}]
