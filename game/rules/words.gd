class_name Words
## Every sentence that is put together from the numbers.

const ABOUT := """**Panic multiplies your damage**, up to ×5 at 90. A card's panic lands before its hit.
**At {limit} someone breaks.** It is whoever acted last, and their cards are gone for the rest of the run. The others pick up two of the basic ones. The Android can’t break.
**Close call:** once a fight, end a turn at 90 or more and get through it unbroken for +1 oxygen.
**All together:** when all three crew act in one turn, every threat takes 3 damage for each card played so far. Lose someone and you lose this too.
**Break the attack:** a threat’s strongest attack charges for a turn. Deal the damage shown before you end the turn and it is stopped.
**Last breath:** once a run, a hit that would kill you leaves you on 1 health with one turn to win the fight.
**The Runner** never attacks, but it escapes in three turns with rare prizes.
**Hazards:** some corridors change the fight. The map shows which before you go in.
**Nests** are raids. Break an egg to take the prize inside it before it hatches. Get out on any turn with what you have. After five turns a Matron comes back.
**Bosses** each have a rule of their own, and at half health they change form.
**Scrap** is your pay for a fight. Close calls, broken attacks and big overkills pay extra. Spend it at a Trader.
A kill gives back 1 oxygen. Tap a threat to see every attack it has.
Hold a card to see what it does. Swipe it up to play it, or tap it twice. The tag over a threat is what it does when you end your turn. The ship has three decks, and something waits at the top of each.
When a run ends, you choose one thing you were carrying and start the next one with it."""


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
	"shotgun": "At 100, someone breaks. Go to 96.",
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
	return sentence(Data.CARDS[id]) if Data.CARDS.has(id) else prize(id).text


## What a card would do now: big and small go on the card, long is the sentence.
static func effect(s: Dictionary, i: int) -> Dictionary:
	var id: String = s.hand[i]
	var c: Dictionary = Data.CARDS[id]
	var face := {"big": "", "small": _kind(c), "long": "", "fatal": false, "cost": Rules.cost(s, id), "playable": Rules.can_play(s, i)}
	if s.status != "play":
		return face # the room is over
	var w := Rules.worth(s, id)
	if w.breaks:
		face.merge({"big": "Breaks", "small": "the " + c.crew, "long": "breaks the %s, no effect" % c.crew, "fatal": true}, true)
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
	return "Their cards go too. You pick up their %s." % [listed(Data.CREW[who].leaves.map(func(id: String) -> String: return Data.CARDS[id].name))]


## A card's full rules, away from a fight.
static func sentence(c: Dictionary) -> String:
	var d: Dictionary = c.device
	var twice := ", doubled below 40 panic" if c.calm or (d and d.calm) else ""
	var bits := PackedStringArray()
	if d:
		var each := PackedStringArray()
		if d.damage: each.append("%d damage%s%s%s" % [d.damage, _all(d.all), ", times your multiplier" if d.hot else "", twice])
		if d.panic: each.append(signed(d.panic) + " panic")
		if d.block: each.append("block %d" % d.block)
		if d.air: each.append("%d more oxygen" % d.air)
		bits.append("every turn this fight: " + ", ".join(each))
	if c.damage: bits.append("%d damage%s%s" % [c.damage, _all(c.all), " at any panic" if c.flat else twice if c.calm else ", times your multiplier"])
	if c.per.has("chain"): bits.append("%d more damage for each card already played this turn" % c.per.chain)
	if c.per.has("device"): bits.append("%d more damage for each device running" % c.per.device)
	if c.per.has("hurt"): bits.append("%d more damage for every 4 health you are missing" % c.per.hurt)
	if c.finish: bits.append("double damage to a threat at half health or less")
	if c.stagger > 1: bits.append("counts ×%d towards breaking an attack" % c.stagger)
	if c.pierce: bits.append("goes straight through a shell")
	if c.mark: bits.append("everything that hits one threat this turn does %d more" % c.mark)
	if c.stun: bits.append("%s threat loses its next turn" % ("every" if c.all else "one"))
	if c.block: bits.append("block %d%s%s" % [c.block, twice, ", and 1 more for every 10 panic" if c.numb else ""])
	if c.heal: bits.append("heal %d" % c.heal)
	if c.setPanic >= 0: bits.append("set panic to %d" % c.setPanic)
	if c.panic: bits.append(signed(c.panic) + " panic")
	if c.fire: bits.append("all your devices act at once")
	if c.air: bits.append("gain %d oxygen" % c.air)
	if c.draw: bits.append("draw %d" % c.draw)
	if c.pain: bits.append("costs you %d health, but never your last" % c.pain)
	if c.debt: bits.append("%d %s oxygen next turn" % [absi(c.debt), "less" if c.debt > 0 else "more"])
	if c.once: bits.append("works once a fight")
	var words := "; ".join(bits)
	return "%s%s. Costs %d oxygen." % [words[0].to_upper(), words.substr(1), c.cost]


## How one offer looks and reads.
static func dress(s: Dictionary, offer: Dictionary) -> Dictionary:
	var look := {"icon": offer.id, "crew": "", "rare": false, "name": "", "tag": "", "from": [], "why": "", "verb": "Choose"}
	match offer.kind:
		"relic":
			look.merge({"name": Data.RELICS[offer.id].name, "tag": "Relic", "why": about(offer.id), "verb": "Take"}, true)
		"rest":
			look.merge({"name": Data.RESTS[offer.id].name, "why": Data.RESTS[offer.id].text}, true)
		"choice":
			var c: Dictionary = Data.SIGNALS[Rules.room(s).signal].choices[offer.id]
			look.merge({"icon": "sleep" if c.heal > 0 else "settle", "name": c.name, "why": c.text}, true)
			if offer.has("relic"):
				var relic: String = Data.RELICS[offer.relic].name
				look.merge({"icon": offer.relic, "tag": relic, "why": "%s You gain %s: %s" % [c.text, relic, about(offer.relic)]}, true)
		"upgrade":
			look.merge({"name": Data.UPGRADES[offer.id].name, "tag": "Upgrade", "why": Data.UPGRADES[offer.id].text + " Lasts the whole run."}, true)
		"heal":
			look.merge({"icon": "bandage", "name": "Bandages", "why": "Recover %d health." % Data.PRICES.bandage}, true)
		"weld":
			var c: Dictionary = Data.CARDS[offer.id]
			var parts: Array = c.from.map(func(id: String) -> String: return Data.CARDS[id].name)
			look.merge({"crew": c.crew, "name": c.name, "from": c.from, "why": "Replaces %s. %s" % [" and ".join(parts), sentence(c)], "verb": "Weld"}, true)
		"card":
			var c: Dictionary = Data.CARDS[offer.id]
			var usual: String = offer.id.trim_suffix("+")
			var have: int = s.cards.count(usual) + s.cards.count(usual + "+")
			look.merge({"crew": c.crew, "rare": c.rare, "name": c.name, "tag": "Rare " + c.crew if c.rare else c.crew, "verb": "Take",
				"why": ("Stronger than the usual one. " if c.rare else "") + sentence(c) + (" You have %d already." % have if have else "")}, true)
	return look
