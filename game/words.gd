class_name Words
## Every sentence that is put together from the numbers.

const ABOUT := """**Panic multiplies your damage**, up to ×5 at 90. A card's panic lands before its hit.
**At {limit} someone breaks.** It is whoever acted last, and all their cards are gone for the rest of the run. The Android can’t break.
**Close call:** once a fight, end a turn at 90 or more and get through it unbroken for +1 oxygen.
**All together:** when all three crew act in one turn, every threat takes 3 damage for each card played so far. Lose someone and you lose this too.
A kill gives back 1 oxygen. Tap a threat to see every attack it has.
Hold a card to see what it does. Swipe it up to play it, or tap it twice. Pick your way up through the ship to the bridge."""


static func signed(n: int) -> String:
	return "+%d" % n if n > 0 else "−%d" % -n


static func prize(id: String) -> Dictionary:
	return Rules.CARDS[id] if Rules.CARDS.has(id) else Rules.RELICS[id]


## What a card would do now: big and small go on the card, long is the sentence.
static func effect(s: Dictionary, i: int) -> Dictionary:
	var id: String = s.hand[i]
	var c: Dictionary = Rules.CARDS[id]
	var face := {"big": "", "small": _kind(c), "long": "", "fatal": false, "playable": Rules.can_play(s, i)}
	if s.status != "play":
		return face # the room is over
	var w := Rules.worth(s, id)
	if w.breaks:
		face.merge({"big": "Breaks", "small": "the " + c.crew, "long": "breaks the %s, no effect" % c.crew, "fatal": true}, true)
		return face
	var bits := []
	if c.has("device"):
		var d := Rules.device_worth(s, id, w.panic)
		if d.damage: bits.append([str(d.damage), "%d damage%s every turn" % [d.damage, _all(d.all)]])
		if d.panic: bits.append([signed(d.panic), "%d less panic every turn" % -d.panic])
		if d.block: bits.append([str(d.block), "block %d every turn" % d.block])
	if c.has("damage"): bits.append([str(w.damage), "%d damage%s" % [w.damage, _all(c.has("all"))]])
	if c.has("block"): bits.append([str(w.block), "block %d" % w.block])
	if c.has("heal"): bits.append(["+%d" % c.heal, "heal %d" % c.heal])
	if c.has("setPanic"): bits.append([str(c.setPanic), "set panic to %d" % c.setPanic])
	if c.has("draw"): bits.append(["Draw %d" % c.draw, "draw %d" % c.draw])
	var panic: int = c.get("panic", 0)
	if panic < 0: bits.append([signed(panic), "calm by %d" % -panic])
	if c.has("fire"): bits.append(["", "devices act now"])
	if c.has("debt"): bits.append(["", "%d less oxygen next turn" % c.debt])
	face.big = bits[0][0]
	face.long = ", ".join(bits.map(func(b: Array) -> String: return b[1]))
	if panic > 0 or (panic and (c.has("damage") or c.has("block"))):
		face.small = signed(panic) + " panic"
	return face


static func _kind(c: Dictionary) -> String:
	return "each turn" if c.has("device") else "damage" if c.has("damage") else "block" if c.has("block") \
		else "health" if c.has("heal") else "panic" if c.has("panic") else ""


static func _all(all: bool) -> String:
	return " to every threat" if all else ""


## [what the threats will do next, whether that is bad news, whether it earns a close call]
static func outlook(s: Dictionary) -> Array:
	match s.status:
		"cleared", "won": return ["That clears the room", false, false]
		"lost": return ["That ends the run", true, false]
		"play": pass
		_: return ["", false, false] # a room with nothing to fight
	var f := Rules.forecast(s)
	if f.clears:
		return ["End turn and your devices clear the room", false, false]
	var hurt := "%d damage" % f.damage if f.damage else "no damage"
	if f.dead:
		return ["Threats next: %s. That kills you." % hurt, true, false]
	if f.breaks:
		return ["Threats next: %s, and the %s breaks" % [hurt, " and ".join(f.breaks)], true, false]
	return ["Threats next: %s, panic to %d" % [hurt, f.panic], false, f.close]


## An attack in symbols, for over a threat's head: [[picture, text], ...].
static func marks(m: Dictionary, times: int) -> Array:
	var n: int = m.damage * (times if m.fear else 1)
	var list := []
	if n: list.append(["hit", "%d×%d" % [n, m.hits] if m.hits > 1 else str(n)])
	if m.grow: list.append(["grow", ""])
	if m.panic: list.append(["panic", "+%d" % m.panic])
	if m.shell: list.append(["shell", str(m.shell)])
	if m.choke: list.append(["choke", "−%d" % m.choke])
	if m.heal: list.append(["heal", str(m.heal)])
	return list


## The same attack in words, for the threat's full list.
static func attack(m: Dictionary, times: int) -> String:
	var n: int = m.damage * (times if m.fear else 1)
	var list := PackedStringArray()
	if n: list.append(("%d hits of %d" % [m.hits, n] if m.hits > 1 else "%d damage" % n) + (" (more as panic rises)" if m.fear else " (more each time)" if m.grow else ""))
	if m.panic: list.append("+%d panic" % m.panic)
	if m.shell: list.append("shell soaks up %d" % m.shell)
	if m.choke: list.append("you lose %d oxygen next turn" % m.choke)
	if m.heal: list.append("heals %d" % m.heal)
	return ", ".join(list)


## A card's full rules, away from a fight.
static func sentence(c: Dictionary) -> String:
	var d: Dictionary = c.get("device", {})
	var twice := ", doubled below 40 panic" if c.has("calm") or d.has("calm") else ""
	var bits := PackedStringArray()
	if d:
		var each := PackedStringArray()
		if d.has("damage"): each.append("%d damage%s%s%s" % [d.damage, _all(d.has("all")), ", times your multiplier" if d.has("hot") else "", twice])
		if d.has("panic"): each.append(signed(d.panic) + " panic")
		if d.has("block"): each.append("block %d" % d.block)
		bits.append("every turn this fight: " + ", ".join(each))
	if c.has("damage"): bits.append("%d damage%s%s" % [c.damage, _all(c.has("all")), " at any panic" if c.has("ignore") or c.has("flat") else twice if c.has("calm") else ", times your multiplier"])
	if c.has("block"): bits.append("block %d%s" % [c.block, twice])
	if c.has("heal"): bits.append("heal %d" % c.heal)
	if c.has("setPanic"): bits.append("set panic to %d" % c.setPanic)
	if c.has("panic"): bits.append(signed(c.panic) + " panic")
	if c.has("fire"): bits.append("all your devices act at once")
	if c.has("draw"): bits.append("draw %d" % c.draw)
	if c.has("debt"): bits.append("%d less oxygen next turn" % c.debt)
	if c.has("once"): bits.append("works once a fight")
	var words := "; ".join(bits)
	return "%s%s. Costs %d oxygen." % [words[0].to_upper(), words.substr(1), c.cost]


## How one offer looks and reads.
static func dress(s: Dictionary, offer: Dictionary) -> Dictionary:
	var look := {"icon": "", "crew": "", "rare": false, "name": "", "tag": "", "from": [], "why": "", "verb": "Choose"}
	match offer.kind:
		"relic":
			var r: Dictionary = Rules.RELICS[offer.id]
			look.merge({"icon": offer.id, "name": r.name, "tag": "Relic", "why": r.text, "verb": "Take"}, true)
		"rest":
			var r: Dictionary = Rules.RESTS[offer.id]
			look.merge({"icon": offer.id, "name": r.name, "why": r.text}, true)
		"choice":
			var c: Dictionary = Rules.SIGNALS[Rules.room(s).signal].choices[offer.id]
			look.merge({"icon": "sleep" if c.get("heal", 0) > 0 else "settle", "name": c.name, "why": c.text}, true)
			if offer.has("relic"):
				var r: Dictionary = Rules.RELICS[offer.relic]
				look.merge({"icon": offer.relic, "tag": r.name, "why": "%s You gain %s: %s" % [c.text, r.name, r.text]}, true)
		"weld":
			var c: Dictionary = Rules.CARDS[offer.id]
			var parts: Array = c.from.map(func(x: String) -> String: return Rules.CARDS[x].name)
			look.merge({"icon": offer.id, "crew": c.crew, "name": c.name, "from": c.from, "why": "Replaces %s. %s" % [" and ".join(parts), sentence(c)], "verb": "Weld"}, true)
		"card":
			var c: Dictionary = Rules.CARDS[offer.id]
			var rare := c.has("rare")
			var have: int = s.cards.filter(func(x: String) -> bool: return x.trim_suffix("+") == offer.id.trim_suffix("+")).size()
			look.merge({"icon": offer.id, "crew": c.crew, "rare": rare, "name": c.name, "tag": "Rare " + c.crew if rare else c.crew, "verb": "Take",
				"why": ("Stronger than the usual one. " if rare else "") + sentence(c) + (" You have %d already." % have if have else "")}, true)
	return look
