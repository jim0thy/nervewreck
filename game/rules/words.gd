class_name Words
## Every sentence that is put together from the numbers.

## The rules, for anyone who looks them up. Everyone else meets them one at a time, in COMMANDER.
const ABOUT := """**Panic is damage.** Up to ×5 at 90.
**At {limit} someone breaks,** and their cards go too. It is whoever played the card that did it, or whoever acted last if a threat did.
**Close call.** End a turn at 90 or more, unbroken: +1 oxygen.
**All together.** All three crew in one turn: a bonus hit on every threat.
**Kills** give back 1 oxygen.
**Charged attacks** stop if you deal enough damage in time.
**Runners** escape in three turns. They carry rare prizes.
**Nests** are raids. Break eggs for prizes and leave before the Matron.
**Last breath.** Once a run, a deadly hit gives you one more turn to win.
**Scrap** buys things from Traders."""

## What the mission commander says, each once ever, the first time it matters. The ones that come
## first here go first. Each page is [what it points at, his words]. If those words ask for something
## that can be pressed, point at that too, after a +, so that the player can do it straight away. guide.gd knows when each fits,
## what the names in braces stand for, and where things are on the screen. Keep them short.
const COMMANDER := {
	"last": [["health+hand", "One health left. You get this one turn, with extra oxygen. Win it now or the run is over."]],
	"dying": [["health+hand", "Listen! {damage} damage is coming and you have {health} health. Block it, stop an attack or kill something."]],
	"breaking": [
		["crew", "We’re about to lose the {who}! Panic is {panic}, and what’s coming takes it to {limit}. Then they break."],
		["panic+hand", "Bring panic down, or stop the attack. An attack breaks whoever acted last."]],
	"lost": [["crew", "The {who} is gone, and most of their cards too. Carry on with who’s left. Lose everyone who can panic and it’s over."]],
	"hello": [
		["", "Mission commander here. I’ll be on your radio until you know your way around."],
		["foe", "That’s a {foe}. The tag over it is its next attack: {attack}."],
		["health", "This is your health. The whole crew shares it. If it hits zero, you’re dead."],
		["panic+next", "This is panic. Stress makes your crew hit harder. Right now, every hit counts ×{times}.{go}"]],
	"edge": [["panic+next", "Careful. At {limit}, someone breaks, and you lose them and their cards. This shot takes you to {after}."]],
	"nest": [
		["", "This is a nest. You’re here to steal, not to fight. Break an egg to take the prize inside."],
		["out", "The number on an egg is its turns until it hatches. Get out before the Matron comes back."]],
	"boss": [["rule", "That’s the boss of this deck. It has a rule of its own, up here. Beat it and you move on."]],
	"room": [["rule", "This room makes trouble of its own. {name}: {rule}."]],
	"oxygen": [["air+hand", "Cards cost oxygen. The blue number on a card is its price. You get a new supply every turn."]],
	"end": [["end", "You can’t play anything else. End your turn. They’ll attack, then you draw new cards."]],
	"runner": [["foe+hand", "A runner! It won’t hurt you, but it carries rare prizes. Kill it before it gets away."]],
	"charge": [["foe+hand", "It’s charging up a big attack. Deal {charge} damage to it this turn and the attack stops."]],
	"panics": [["foe", "Not every attack draws blood. This one scares your crew: +{fright} panic."]],
	"block": [["shield", "{damage} damage is coming. {card} blocks some of it, but only until your next turn."]],
	"limit": [["panic", "You’re hitting hard now, but watch it. At {limit} panic, someone breaks and you lose them."]],
	"close": [["end", "Nerves of steel. End your turn up here without breaking, and you get 1 extra oxygen."]],
	"team": [["team", "One light for each of the crew. Use all three in one turn for a bonus hit on everything."]],
	"device": [["panic", "Your machine is running, up here. It works by itself every turn until the fight ends."]],
	"list": [["foe", "Its attacks come in a fixed order. Tap the creature to see them all, and plan ahead."]],
	"shells": [["foe", "It’s about to grow a shell, which soaks up {shell} damage. Hit it hard before that."]],
	"fears": [["foe", "This one feeds on fear. The higher your panic, the harder it hits."]],
	"hits": [["foe", "That’s {hits} hits, one after another. Add them up before you decide you’re safe."]],
	"grows": [["foe", "This one gets stronger every turn. Don’t leave it until last."]],
	"chokes": [["foe", "This attack steals your air. You’d have {choke} less oxygen next turn."]],
	"heals": [["foe", "It heals {heal} with this move. Hit it hard, or you’ll be here all day."]],
	"lays": [["foe", "She’s about to lay an egg. Break it before it hatches."]],
	"read": [["hand", "Tap a card to see what it would do right now. Nothing happens until you play it."]],
	"map": [["exits", "This is the ship. The {boss} waits at the far end. Tap a room to see what’s inside, then go in."]],
	"hazard": [["marked", "See the yellow mark? That room has a hazard. Tap it to find out what kind."]],
	"shop": [["picks", "A Trader. They take the scrap you pick up. If you’re short, you can pay with panic in your next fight."]],
	"weld": [["picks", "A weld turns two of your cards into one stronger card. You lose the two you started with."]],
	"relic": [["picks", "Relics aren’t cards. Take one and it works by itself for the whole run."]],
	"prize": [["picks", "Good work. Pick a new card. It stays in your deck for the rest of this run."]],
}


static func signed(n: int) -> String:
	return "+%d" % n if n > 0 else "−%d" % -n


static func prize(id: String) -> Dictionary:
	if Data.SIGNALS.has(id):
		return {"name": Data.SIGNALS[id].title, "text": "A signal that you may now come across."}
	return Data.CARDS[id] if Data.CARDS.has(id) else Data.UPGRADES[id] if Data.UPGRADES.has(id) else Data.SUITS[id] if Data.SUITS.has(id) else Data.RELICS[id]


## What an unlock is good for, from now on.
static func use(id: String) -> String:
	return "Wear it from the Collection." if Data.SUITS.has(id) else "It can turn up from your next run."


## What each of them does when they break.
const SNAP := {
	"Marine": "The Marine stops hearing orders",
	"Medic": "The Medic has stopped answering",
	"Engineer": "The Engineer says the ship is talking",
}


## How close it was: the first line of a run's report.
static func ending(s: Dictionary) -> String:
	if s.status == "won":
		return "You walked out with %d health left." % s.health
	var left := Rules.living(s)
	var hp: int = left.reduce(func(sum: int, t: Dictionary) -> int: return sum + t.hp, 0)
	var boss: String = Data.THREATS[Data.DECKS[s.floor - 1].boss].name
	var first := "They had %d health left between them." % hp
	if left.size() == 1:
		first = "The %s had %d health left." % [Data.THREATS[left[0].id].name, hp]
	elif left.is_empty():
		first = "So close."
	var rooms: int = s.map.size() - 1 - s.at[0]
	return first if rooms == 0 else "%s The %s was %d room%s away." % [first, boss, rooms, "" if rooms == 1 else "s"]


## What ended it.
static func cause(s: Dictionary) -> String:
	if s.status == "won":
		return "The Captain is down"
	if s.stats.get("killer"):
		return "The %s got you" % Data.THREATS[s.stats.killer].name
	return "Your last breath ran out" if s.health <= 0 else "Only the Android is left" if s.crew else "Nobody is left"


## Where each of the crew broke.
static func broke(s: Dictionary, who: String) -> String:
	var at: int = s.stats.breaks.find(who)
	var where: Array = s.stats.get("where", [])
	return "" if at < 0 else "Broke" if at >= where.size() else "%s, room %d" % [Data.DECKS[where[at][0] - 1].name, where[at][1] + 1]


## What the first fight says while it waits for each card.
const LESSON := {
	"adren": "Swipe Adrenaline up. Your panic rises.",
	"burst": "Panic is damage. Now ×3. Fire!",
	"shotgun": "Finish it. Stay under 100.",
}


## A day in the calendar, from days since 1970.
static func date(day: int) -> String:
	var d := Time.get_date_dict_from_unix_time(day * 86400)
	return "%d %s" % [d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][d.month - 1]]

## "a, b and c"
static func listed(all: Array) -> String:
	return ", ".join(all) if all.size() < 2 else "%s and %s" % [", ".join(all.slice(0, -1)), all[-1]]


const PAID_FOR := {"fight": "Room cleared", "nest": "Nest cleared", "egg": "Eggs", "bridge": "Boss down", "door": "One more door", "runner": "Runner caught", "close": "Close call",
	"break": "Attack broken", "overkill": "Overkill", "magnet": "Magnet", "hazard": "Hazard", "savings": "Savings"}


## What the last fight paid, smallest first: [[what for, scrap], ...].
static func payslip(s: Dictionary) -> Array:
	var lines: Array = s.pot.keys().map(func(what: String) -> Array: return [PAID_FOR[what], s.pot[what]])
	lines.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return lines


## What you took out of a nest.
static func haul(s: Dictionary) -> String:
	if not s.haul:
		return "You come away with nothing."
	var names := {"relic": "a relic", "scrap": "scrap", "heal": "%d health" % Data.NEST.heal, "air": "a breath of oxygen"}
	var kinds := Data.HOLDS.keys().filter(func(id: String) -> bool: return id in s.haul)
	return "You took %s." % listed(kinds.map(func(id: String) -> String: return names[id]))


## What a card or relic does, in full.
static func about(id: String) -> String:
	return sentence(id) if Data.CARDS.has(id) else prize(id).text.trim_suffix(".") + "."


## What a card would do now: big and small go on the card, long is the sentence.
static func effect(s: Dictionary, i: int) -> Dictionary:
	var id: String = s.hand[i]
	var c: Dictionary = Data.CARDS[id]
	var face := {"big": "", "small": _kind(c), "long": "", "fatal": false, "cost": Rules.cost(s, id), "playable": Rules.can_play(s, i)}
	if s.status != "play":
		return face # the room is over
	var w := Rules.worth(s, id)
	if w.breaks:
		face.merge({"big": "Breaks", "small": signed(w.panic - s.panic) + " panic", "long": "%s panic makes %d. Whoever plays it breaks" % [signed(w.panic - s.panic), w.panic], "fatal": true}, true)
		return face
	var bits := [] # [on the card, in the sentence]
	if c.device:
		var d := Rules.device_worth(s, id, w.panic)
		if d.damage: bits.append([str(d.damage), "%d damage%s every turn" % [d.damage, _all(d.all)]])
		if d.panic: bits.append([signed(d.panic), "%d less panic every turn" % -d.panic])
		if d.block: bits.append([str(d.block), "block %d every turn" % d.block])
		if d.air: bits.append(["+%d" % d.air, "%d more oxygen every turn" % d.air])
	if c.damage: bits.append([str(w.damage), "%d damage%s" % [w.damage, _all(c.all)]])
	if c.mark: bits.append(["+%d" % c.mark, "every hit on it does %d more this turn" % c.mark])
	if c.stun: bits.append(["Stun", "every threat loses its next turn" if c.all else "the threat loses its next turn"])
	if c.block: bits.append([str(w.block), "block %d" % w.block])
	if c.heal: bits.append(["+%d" % c.heal, "heal %d" % c.heal])
	if c.setPanic >= 0: bits.append([str(c.setPanic), "set panic to %d" % c.setPanic])
	if c.air: bits.append(["+%d air" % c.air, "gain %d oxygen" % c.air])
	if c.draw:
		var n := Rules.draws(s, id)
		bits.append(["Draw %d" % n if n else "No cards", "draw %d" % n if n else "no cards left to draw"])
	if c.panic < 0: bits.append([signed(c.panic), "calm by %d" % -c.panic])
	if c.fire: bits.append(["", "devices act now"])
	if c.stagger > 1: bits.append(["", "breaks attacks ×%d" % c.stagger])
	if c.pierce: bits.append(["", "goes through shell"])
	if c.pain: bits.append(["", "costs you %d health" % c.pain])
	if c.debt > 0: bits.append(["", "%d less oxygen next turn" % c.debt])
	if c.debt < 0: bits.append(["+%d air" % -c.debt, "%d more oxygen next turn" % -c.debt])
	face.big = bits[0][0]
	face.long = ", ".join(bits.map(func(b: Array) -> String: return b[1]))
	if c.panic > 0 or (c.panic and (c.damage or c.block or c.draw)):
		face.small = signed(c.panic) + " panic"
	return face


static func _kind(c: Dictionary) -> String:
	return "each turn" if c.device else "every hit" if c.mark else ("every attack" if c.all else "one attack") if c.stun else "damage" if c.damage else "block" if c.block else "health" if c.heal else "panic" if c.panic else "next turn" if c.debt < 0 else "once" if c.once else ""


static func _all(all: bool) -> String:
	return " to every threat" if all else ""


## What the threats will do next, and whether that is bad news. cast is the turn's
## forecast, or empty when there is no turn left to end.
static func outlook(s: Dictionary, cast: Dictionary) -> Dictionary:
	var words := ""
	var bad := false
	if s.status in ["cleared", "won"]:
		words = {"left": "You got out", "driven": "She drove you out"}.get(s.out, "That clears the room")
	elif s.status == "lost":
		words = "That ends the run"
		bad = true
	elif cast and cast.clears:
		words = "End turn and your devices clear the room"
	elif cast and cast.driven:
		words = "The Matron is back: %d damage, and you run" % cast.damage
		bad = true
	elif s.last:
		words = "Last breath: get out now" if Rules.can_leave(s) else "Last breath: win this turn"
		bad = true
	elif cast and cast.last:
		words = "Threats next: %d damage, last breath" % cast.damage
		bad = true
	elif cast:
		words = "Threats next: " + ("%d damage" % cast.damage if cast.damage else "no damage")
		bad = cast.dead or cast.breaks
		if cast.dead:
			words += ". That kills you."
		elif cast.breaks:
			words += ", %s breaks" % " and ".join(cast.breaks)
		else:
			words += ", panic to %d" % cast.panic
	return {"words": words, "bad": bad}


## What is about to go badly wrong, if anything: { kind, title, words }. then is the run once
## the picked card is played, and cast is what ending the turn after that would do.
static func peril(s: Dictionary, then: Dictionary, cast: Dictionary) -> Dictionary:
	var top := Rules.limit(s)
	if then.stats.breaks.size() > s.stats.breaks.size():
		if then.status == "lost":
			return {"kind": "dead", "title": "This ends the run", "words": "Panic hits %d and nobody is left" % top}
		return {"kind": "break", "title": "This breaks the " + then.stats.breaks[-1], "words": "Panic hits %d. You lose their cards" % top}
	if cast.is_empty() or cast.clears:
		return {}
	var stuck := Rules.stuck(then) # then there is no use in saying what would help
	if s.last:
		return {"kind": "last", "title": "Last breath", "words": "Nothing left to play" if stuck else "Get out now, or the run ends" if Rules.can_leave(then) else "Win this turn, or the run ends"}
	if cast.dead or cast.last:
		var raw := then.duplicate()
		raw.merge({"health": 999, "max": 999}, true)
		var short: int = Rules.forecast(raw).damage - then.health + 1
		var way := "Get out, or block %d more" % short if Rules.can_leave(then) else "Block %d more, or stop an attack" % short
		if cast.last:
			return {"kind": "last", "title": "You’re about to die", "words": "But you get one last turn to win" if stuck else way + ". One last breath left"}
		return {"kind": "dead", "title": "You die this turn", "words": "Nothing left to play" if stuck else way}
	if cast.breaks:
		if cast.breaks.size() >= Rules.humans(then).size():
			return {"kind": "dead", "title": "The run ends this turn", "words": "Panic hits %d and nobody is left" % top}
		var more := 0
		for t: Dictionary in Rules.living(then):
			more += 0 if t.stunned else Rules.move(t).panic
		return {"kind": "break", "title": "The %s is about to break" % " and ".join(cast.breaks), "words": "Panic %d, and +%d is coming. They acted last" % [then.panic, more]}
	return {}


## Why someone broke: what pushed panic over, and why it was them. own is whether it was a card
## of theirs.
static func strain(who: String, limit: int, cause: String, more: int, own: bool) -> Array:
	return ["Panic hit %d. %s added %d." % [limit, cause, more] if cause and more > 0 else "Panic hit %d." % limit,
		("The %s played it, so they broke." if own else "The %s acted last, so they broke.") % who]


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
	if m.lay: list.append(["egg", ""])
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
	if m.lay: list.append("lays an egg")
	if m.charge: list.append("stopped by %d damage" % m.charge)
	return ", ".join(list) if list else "gone, and its prizes with it" if m.flee else "a Hatchling comes out" if m.hatch else "no attack yet"


## What is left when someone breaks.
static func gone(s: Dictionary) -> String:
	var who: String = s.stats.breaks[-1]
	if s.status == "lost":
		return "The %s is gone, and so is the run." % who
	return "Their cards are gone. You pick up their %s." % [listed(Data.CREW[who].leaves.map(func(id: String) -> String: return Data.CARDS[id].name))]


## What a card does, away from a fight: the main thing in big and small, and the rest in notes.
static func gist(id: String) -> Dictionary:
	var c: Dictionary = Data.CARDS[id]
	var d: Dictionary = c.device
	var to_all := " to all" if c.all else ""
	var bits := [] # [big, small]
	if d:
		if d.damage: bits.append([str(d.damage), "damage a turn" + (" to all" if d.all else "")])
		if d.panic: bits.append([signed(d.panic), "panic a turn"])
		if d.block: bits.append([str(d.block), "block a turn"])
		if d.air: bits.append(["+%d" % d.air, "oxygen a turn"])
	if c.damage: bits.append([str(c.damage), "damage" + to_all])
	if c.mark: bits.append(["+%d" % c.mark, "to every hit on it"])
	if c.stun: bits.append(["Stun", "every threat" if c.all else "one threat"])
	if c.block: bits.append([str(c.block), "block"])
	if c.heal: bits.append(["+%d" % c.heal, "health"])
	if c.setPanic >= 0: bits.append(["Set %d" % c.setPanic, "panic"])
	if c.air: bits.append(["+%d" % c.air, "oxygen"])
	if c.debt < 0: bits.append(["+%d" % -c.debt, "oxygen next turn"])
	if c.draw: bits.append(["Draw %d" % c.draw, "card" if c.draw == 1 else "cards"])
	if c.fire and not bits: bits.append(["Fire", "all your devices"])
	elif c.fire: bits.append(["", "all devices fire"])
	if c.panic: bits.append([signed(c.panic), "panic"])
	var notes: Array = bits.slice(1).map(func(b: Array) -> String: return ("%s %s" % b).strip_edges())
	if c.calm or (d and d.calm): notes.append("×2 below 40 panic")
	if d and d.hot: notes.append("grows with panic")
	if c.flat and c.crew != "Android": notes.append("ignores panic")
	if c.per.has("chain"): notes.append("+%d per card played" % c.per.chain)
	if c.per.has("device"): notes.append("+%d per device" % c.per.device)
	if c.per.has("hurt"): notes.append("more when hurt")
	if c.finish: notes.append("×2 at half health")
	if c.stagger > 1: notes.append("×%d to stop attacks" % c.stagger)
	if c.pierce: notes.append("goes through shell")
	if c.numb: notes.append("more with panic")
	if c.pain: notes.append("−%d health" % c.pain)
	if c.debt > 0: notes.append("then −%d oxygen" % c.debt)
	if c.once: notes.append("once a fight")
	return {"big": bits[0][0], "small": bits[0][1], "notes": notes}


## The same in one line.
static func sentence(id: String) -> String:
	var g := gist(id)
	return "%s. Costs %d." % [", ".join(["%s %s" % [g.big, g.small]] + g.notes), Data.CARDS[id].cost]


## How one offer looks and reads. notes is what the card itself says, line by line.
static func dress(s: Dictionary, offer: Dictionary) -> Dictionary:
	var look := {"icon": offer.id, "crew": "", "rare": false, "name": "", "from": [], "big": "", "small": "", "notes": [], "cost": -1, "verb": "Choose it"}
	match offer.kind:
		"relic":
			look.merge({"name": Data.RELICS[offer.id].name, "notes": [Data.RELICS[offer.id].text], "verb": "Take it"}, true)
		"rest":
			look.merge({"name": Data.RESTS[offer.id].name, "notes": [Data.RESTS[offer.id].text]}, true)
		"choice":
			var c: Dictionary = Data.SIGNALS[Rules.room(s).signal].choices[offer.id]
			look.merge({"icon": "sleep" if c.heal > 0 else "settle", "name": c.name, "notes": Array(c.text.split(". "))}, true)
			if offer.has("relic"):
				look.icon = offer.relic
				look.notes.append("Get %s: %s" % [Data.RELICS[offer.relic].name, Data.RELICS[offer.relic].text])
		"upgrade":
			look.merge({"name": Data.UPGRADES[offer.id].name, "notes": [Data.UPGRADES[offer.id].text], "verb": "Take it"}, true)
		"heal":
			look.merge({"icon": "bandage", "name": "Bandages", "big": "+%d" % Data.PRICES.bandage, "small": "health"}, true)
		"weld", "card":
			var c: Dictionary = Data.CARDS[offer.id]
			look.merge({"crew": c.crew, "rare": c.rare, "name": c.name, "cost": c.cost, "from": c.from if offer.kind == "weld" else [], "verb": "Weld it" if offer.kind == "weld" else "Take it"}, true)
			look.merge(gist(offer.id), true)
	return look
