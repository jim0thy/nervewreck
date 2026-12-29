class_name Turn
extends RefCounted
## One card played, or one turn ended: works on its own copy of a run and records what
## happens, in order, as steps:
##   { text, kind, state, by, hit, move, fired }
## by is the threat that acted, or -1. hit is what a blow is made of, move is a threat's
## attack, and fired lists the relics that did something.

const EVERYONE := -1 ## hit.at for a blow that lands on every threat

var s: Dictionary
var steps: Array = []
var _recording: bool
var _kills := 0 # since the last _settle
var _stagger := 1 # how the card being played breaks attacks and shells
var _pierce := false
var _card := "" # the one being played
var _fired: Array = [] # relics that did something since the last step


## Looking ahead only needs the end result, so it can leave out the steps.
func _init(run: Dictionary, recording := true) -> void:
	s = Rules.copy(run)
	_recording = recording


## Sets up the threats in this run and deals the first hand. extra makes them tougher.
static func start_fight(run: Dictionary, ids: Array, extra := 1.0) -> Dictionary:
	if Rules.room(run).type == "fight" and extra == 1.0 and ids.size() < 3 and Rules.chance(run, Data.RULES.runner):
		ids = ids + ["runner"]
	run.threats = range(ids.size()).map(func(i: int) -> Dictionary:
		var t := _threat(run, ids[i], extra)
		if ids[i] != "bloom" and ids.find(ids[i]) < i:
			t.step = 1 # two of a kind start on different moves; a Bloom always starts small
		return t) if Rules.room(run).type != "nest" else _clutch(run)
	run.fights += 1
	run.deck = Rules.shuffle(run, run.cards.duplicate())
	run.merge({"hand": [], "discard": [], "played": [], "spent": [], "devices": ["drone"] if Rules.has(run, "battery") else [], "pot": {},
		"turn": 0, "target": 0, "debt": 0, "bonus": run.rush + (1 if "tank" in run.upgrades else 0), "called": false, "barred": "", "haul": [], "out": "", "status": "play"}, true)
	run.panic = clampi(run.next if run.next >= 0 else run.base, 0, 95)
	run.next = -1
	if not run.edge in Rules.humans(run):
		run.edge = Rules.humans(run)[0]
	var first := Turn.new(run, false)
	first._begin()
	return first.s


## The eggs of a nest, each with its prize and its own time to hatch.
static func _clutch(run: Dictionary) -> Array:
	var turns := Rules.shuffle(run, Data.NEST.rest.duplicate())
	var last_move: int = Data.THREATS.egg.moves.size()
	return Rules.shuffle(run, Data.NEST.eggs.duplicate()).map(func(e: Dictionary) -> Dictionary:
		var t := _threat(run, "egg", e.size)
		t.holds = e.holds
		t.step = last_move - (Data.NEST.relic if e.holds == "relic" else turns.pop_back())
		return t)


static func _threat(run: Dictionary, id: String, extra := 1.0) -> Dictionary:
	var row: Dictionary = Data.ROWS[run.at[0]]
	var deck: Dictionary = Data.DECKS[run.floor - 1]
	var level: Dictionary = Data.LEVELS[run.level - 1]
	var tough: float = deck.tough * level.hp * (row.tough if id == Data.DECKS[run.floor - 1].boss or not row.rooms.has("bridge") else 1.0) * extra
	var hp := roundi(Data.THREATS[id].hp * tough)
	return {"id": id, "hp": hp, "max": hp, "shell": 0, "power": row.power * deck.power * level.damage, "fright": level.panic, "holds": "",
		"step": Data.THREATS.egg.moves.size() - 2 if id == "egg" else 0, "phase": 1, "heard": 0,
		"charge": 0, "guard": tough * (0.75 if "drill" in run.upgrades else 1.0), "stunned": false, "turned": false, "fled": false, "mark": 0}


func play(i: int) -> Turn:
	if not Rules.can_play(s, i):
		return self
	var id: String = s.hand.pop_at(i)
	_card = id
	var c: Dictionary = Data.CARDS[id]
	var w := Rules.worth(s, id)
	var before: int = s.panic
	s.oxygen -= Rules.cost(s, id)
	var paid := Rules.cost(s, id)
	if c.cost > paid:
		_fire("primer", "No oxygen spent")
	var base := Rules.base_damage(s, c)
	if not Data.CREW[c.crew].immune:
		s.edge = c.crew # the Android never takes the strain
	if _set_panic(w.panic):
		return self # the card is lost with its owner
	if before < 90 and s.panic >= 90 and not s.winded and _has("wind"):
		s.winded = true
		s.oxygen += 1
		_fire("wind", "+1 oxygen")
	if s.panic >= Data.RULES.limit and _has("redline"):
		_fire("redline", "Holding")
	if c.block and s.panic >= 65 and _has("skin"):
		_fire("skin", "+3 block")
	s.debt += c.debt
	s.oxygen += c.air
	s.health = maxi(mini(s.health, 1), s.health - c.pain)
	if c.device:
		s.devices.append(id)
	# A card that has been played can't come back this turn, unless there is nothing else to draw.
	(s.spent if c.device or c.once else s.played).append(id)
	var hit := {}
	if c.damage:
		# The parts of the hit, so the screen can count it up.
		hit = {"base": base, "times": w.damage / base, "damage": w.damage, "at": EVERYONE if c.all else s.target}
		_stagger = c.stagger
		_pierce = c.pierce
		_attack(c, w.damage)
		_stagger = 1
		_pierce = false
	var aimed: Dictionary = s.threats[s.target]
	if aimed.hp > 0 and s.status == "play":
		aimed.mark = aimed.get("mark", 0) + c.mark
		if c.stun:
			for t: Dictionary in Rules.living(s) if c.all else [aimed]:
				t.stunned = true
				t.charge = 0
	s.block += w.block
	if c.heal:
		Rules.heal(s, c.heal)
	if c.fire and s.status == "play":
		_run_devices()
	_draw(c.draw)
	if paid >= 2 and not s.get("echoed", false) and s.status == "play" and _has("echo"):
		s.echoed = true
		_draw(1)
		_fire("echo", "Draw 1")
	s.chain += 1
	for t: Dictionary in Rules.living(s):
		if Data.THREATS[t.id].listens:
			t.heard += 1
	s.stats.chain = maxi(s.stats.chain, s.chain)
	if not c.crew in s.acted:
		s.acted.append(c.crew)
	if hit:
		_log("%s hits for %d%s." % [c.name, w.damage, " each" if c.all else ""], "hit", {"hit": hit})
	else:
		_log(c.name + (" is running." if c.device else "."), "card")
	if s.chain % 3 == 0 and s.status == "play" and _has("fuse"):
		_hit_all(4, "Short Fuse")
		_fire("fuse", "4 damage each")
		_log("Short Fuse hits for 4 each.", "relic", {"hit": {"base": 4, "times": 1, "damage": 4, "at": EVERYONE}})
	# Once a turn, if nobody has been lost and all three crew have acted.
	if s.acted.size() == Data.RULES.crewSize and s.crew.size() == Data.RULES.crewSize and not s.teamed and s.status == "play":
		_all_together(Data.RULES.team, s.chain)
		if s.status == "play" and _has("chorus"):
			_fire("chorus", "Once more")
			_all_together(ceili(Data.RULES.team * s.chain * 0.4), 1)
	return self


func end() -> Turn:
	if s.status != "play":
		return self
	s.ending = true
	# Once a fight, ending a turn at 90 or more and getting through it unbroken gives one extra oxygen.
	var close: bool = s.panic >= 90 and not s.called
	var broken: int = s.stats.breaks.size()
	if s.panic >= 90:
		s.stats.turnsHigh += 1
	if s.panic < Data.RULES.calm:
		s.stats.turnsLow += 1
		if _has("quiet"):
			s.bonus += 1
			_fire("quiet", "+1 oxygen next turn")
	if s.hand and _has("held"):
		s.block += 2 * s.hand.size()
		_fire("held", "+%d block" % (2 * s.hand.size()))
	s.discard += s.hand + s.played
	s.hand = []
	s.played = []
	if s.devices:
		_run_devices()
		_log("Your devices act.", "device")
	if s.status == "play" and s.panic >= 20 and _has("slowburn"):
		var burn: int = s.panic / 20
		_hit_all(burn, "Slow Burn")
		_fire("slowburn", "%d damage each" % burn)
		_log("Slow Burn hits for %d each." % burn, "relic", {"hit": {"base": burn, "times": 1, "damage": burn, "at": EVERYONE}})
	if s.last and s.status == "play": # the last breath was the last turn
		s.merge({"health": 0, "status": "lost", "last": false}, true)
		_log("Your last breath runs out.", "end")
	for i: int in s.threats.size():
		if s.status != "play" or s.last:
			return self
		if s.threats[i].hp > 0:
			_threat_acts(i)
	if s.status != "play" or s.last:
		return self
	if Rules.hazard(s) == "breach" and s.turn >= 4:
		var saved := _hurt(4)
		_log("Air screams out of the hull. 4 damage.", "leak")
		if saved:
			_gasp()
		if s.status != "play" or s.last:
			return self
	if Rules.matron_in(s) == 1:
		_driven_out()
		return self
	if close and s.stats.breaks.size() == broken:
		s.called = true
		s.bonus += 1
		s.stats.close += 1
		_earn("close")
		if _has("flask"):
			Rules.heal(s, 6)
			_fire("flask", "+6 health")
		_log("Close call. One extra oxygen.", "close")
	_begin()
	_log("Your turn.", "turn")
	return self


## Gets out of a nest, which ends the room.
func leave() -> Turn:
	if Rules.can_leave(s):
		_get_out("left")
		_log("You get out.", "left")
	return self


# What happens inside a turn

## The Matron is back. She lands one blow, and what you have taken goes out with you.
func _driven_out() -> void:
	var blow := maxi(0, roundi(Data.NEST.blow * s.threats[0].power) - s.block)
	_hurt(blow)
	if s.status == "play":
		_get_out("driven")
	_log("The Matron is back, %d damage. You run." % blow, "driven")


func _get_out(how: String) -> void:
	s.merge({"out": how, "status": "cleared", "last": false}, true)
	if s.haul:
		_pay()


func _begin() -> void:
	s.turn += 1
	s.turns += 1
	var place := Rules.hazard(s)
	s.oxygen = Data.RULES.oxygen - s.debt + s.bonus - (1 if place == "thin" else 0)
	if place == "steam":
		s.panic = maxi(s.panic, mini(s.panic + 8, 95)) # it never breaks anyone by itself
	elif place == "cold":
		s.panic = maxi(0, s.panic - 12)
	s.merge({"debt": 0, "bonus": 0, "block": 0, "again": false, "winded": false, "ending": false, "chain": 0, "acted": [], "teamed": false, "echoed": false, "felled": 0}, true)
	for t: Dictionary in Rules.living(s):
		t.heard = 0
		t.mark = 0
		t.charge = Rules.move(t).charge
		if t.id == "captain":
			s.barred = s.crew[(s.turn - 1) % s.crew.size()]
	_draw(Data.RULES.hand + (1 if "hand" in s.upgrades else 0) + (2 if s.turn == 1 and _has("lamp") else 0))
	if s.turn == 1 and _has("plating"):
		s.block = 8


func _threat_acts(i: int) -> void:
	var t: Dictionary = s.threats[i]
	var m := Rules.move(t)
	var act := {"by": i, "move": m}
	var said := "%s: %s, " % [Data.THREATS[t.id].name, m.name]
	if not t.turned: # a new form starts from its first move
		t.step += 1
	t.turned = false
	t.charge = 0
	if t.stunned:
		t.stunned = false
		t.shell = 0
		if t.id in ["egg", "runner"]: # these wait a turn instead
			t.step -= 1
		_log("%s: stunned." % Data.THREATS[t.id].name, "stunned", act)
		return
	if m.flee:
		t.hp = 0
		t.fled = true
		_clear()
		_log("The Runner escapes.", "fled", act)
		return
	if m.hatch:
		s.threats[i] = _threat(s, "hatchling")
		_log("The Egg hatches.", "hatch", act)
		return
	if t.id in ["egg", "runner"]:
		return # nothing to see yet
	if m.lay:
		_join("egg")
	t.shell = m.shell
	t.hp = mini(t.max, t.hp + m.heal)
	s.debt += m.choke
	# Damage lands before the same move's panic, so the shown number holds.
	if m.damage:
		var raw: int = m.damage * m.hits * (Rules.mult(s) if m.fear else 1)
		var soaked := mini(s.block, raw)
		s.block -= soaked
		var saved := _hurt(raw - soaked)
		_log(said + "%d damage%s." % [raw - soaked, " (%d blocked)" % soaked if soaked else ""], "hurt", act)
		if saved:
			_gasp()
			return
		if s.status == "lost":
			s.stats.killer = t.id
		elif raw == soaked and _has("barbs"):
			_hit(t, 8, "Barbed Plate")
			_fire("barbs", "8 damage")
			_settle()
			_log("Barbed Plate hits for 8.", "relic")
	if m.panic and s.status == "play" and not _set_panic(s.panic + m.panic):
		_log(said + "+%d panic." % m.panic, "fear", act)


## Takes health. Once a run, a killing hit leaves you on 1 health with one turn to win the
## fight. Returns whether this was that hit.
func _hurt(n: int) -> bool:
	s.health = maxi(0, s.health - n)
	if s.health > 0:
		return false
	if s.saved:
		s.status = "lost"
		return false
	s.merge({"health": 1, "saved": true, "last": true}, true)
	return true


func _gasp() -> void:
	s.bonus += Data.RULES.lastOxygen
	_begin()
	_log("Last breath. Win this turn or it is over.", "last")


## Another threat turns up, in a dead one's place if there is one.
func _join(id: String) -> void:
	var gap: int = s.threats.find_custom(func(t: Dictionary) -> bool: return t.hp <= 0)
	if gap >= 0:
		s.threats[gap] = _threat(s, id)
	elif s.threats.size() < 3:
		s.threats.append(_threat(s, id))


func _attack(c: Dictionary, damage: int) -> void:
	if damage > c.damage and s.panic < Data.RULES.calm and _has("ice"):
		_fire("ice", "×4")
	if c.all:
		for t: Dictionary in Rules.living(s):
			_hit(t, damage, c.name)
	else:
		var over := _hit(s.threats[s.target], damage, c.name)
		while over > 0 and _has("spill") and Rules.living(s):
			_fire("spill", "%d more" % over)
			over = _hit(Rules.living(s)[0], over, "Spillover")
		_burn(s.target, damage)
	_settle()


## A big enough hit sets the fuel alight.
func _burn(from: int, damage: int) -> void:
	if damage < 20 or Rules.hazard(s) != "fuel":
		return
	for i: int in s.threats.size():
		if i != from and s.threats[i].hp > 0:
			_hit(s.threats[i], 6, "The fire")


func _hit_all(damage: int, by: String) -> void:
	for t: Dictionary in Rules.living(s):
		_hit(t, damage, by)
	_settle()


## Returns the damage left over once the threat is dead.
func _hit(t: Dictionary, amount: int, by: String) -> int:
	if t.hp > 0:
		amount += t.get("mark", 0)
		if t.id == "egg" and _has("crowbar"):
			amount *= 2
	var through := amount if _pierce else maxi(0, amount - t.shell)
	var over: int = through - t.hp
	if not _pierce:
		t.shell = maxi(0, t.shell - amount)
	if t.hp > 0 and over >= Data.SCRAP.over and not t.holds:
		_earn("overkill")
	if t.hp > 0 and through >= t.hp:
		if t.holds:
			_grab(t.holds)
		else:
			_kills += 1
	t.hp = maxi(0, t.hp - through)
	var second: Dictionary = Data.THREATS[t.id].second
	if second and t.phase == 1 and t.hp > 0 and t.hp <= t.max / 2:
		t.merge({"phase": 2, "step": 0, "charge": 0, "stunned": true, "turned": true}, true)
		for id: String in second.calls:
			_join(id)
	if t.charge > 0:
		t.charge = maxi(0, t.charge - through * _stagger)
		if not t.charge and t.hp > 0:
			t.stunned = true
			s.stats.broken += 1
			_earn("break")
			if _has("scav"):
				Rules.heal(s, 3)
				_fire("scav", "+3 health")
			if _has("wedge"):
				s["bonus" if s.ending else "oxygen"] += 1
				if not s.ending:
					_draw(1)
				_fire("wedge", "+1 oxygen")
	if amount > s.stats.best:
		s.stats.best = amount
		s.stats.bestName = by
	return over


## Takes the prize out of a broken egg.
func _grab(prize: String) -> void:
	s.haul.append(prize)
	match prize:
		"scrap": _earn("egg")
		"heal": Rules.heal(s, Data.NEST.heal)
		"air": s["bonus" if s.ending else "oxygen"] += Data.NEST.air


## Runs after anything that can kill.
func _settle() -> void:
	var kills := _kills
	_kills = 0
	if kills:
		s.felled += kills
		s.kills += kills
		s.stats.multi = maxi(s.stats.multi, s.felled)
		if not s.caught and s.threats.any(func(t: Dictionary) -> bool: return t.id == "runner" and t.hp <= 0 and not t.fled):
			s.caught = true
			_earn("runner")
		# Every kill gives back 1 oxygen, next turn if this one is over.
		s["bonus" if s.ending else "oxygen"] += kills * (2 if Rules.hazard(s) == "thin" else 1)
		if not s.ending and _has("airline"):
			_draw(kills)
			_fire("airline", "Draw %d" % kills)
		if _has("exhale"):
			_fire("exhale", "−%d panic" % (20 * kills))
			s.panic = maxi(0, s.panic - 20 * kills)
			Rules.heal(s, 3 * kills)
	_clear()


## Moves the aim off a dead threat, and ends the fight if that was the last one.
func _clear() -> void:
	if s.threats[s.target].hp <= 0:
		s.target = maxi(0, s.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0))
	if not Rules.living(s) and s.status == "play":
		var here: String = Rules.room(s).type
		s.stats.edge += int(s.last)
		s.stats.doors += int(s.pushed)
		s.last = false
		s.status = "won" if here == "bridge" and s.floor == Data.DECKS.size() else "cleared"
		Rules.heal(s, Data.RULES.healAfterFight)
		_earn("door" if s.pushed else here)
		if Rules.hazard(s):
			_earn("hazard")
		_pay()


## Pays what this room has earned, and a little more for what you have saved.
func _pay() -> void:
	var savings := mini(Data.SCRAP.vault if "vault" in s.upgrades else Data.SCRAP.most, s.scrap / Data.SCRAP.per)
	if _has("magnet"):
		_earn("magnet")
	if savings:
		s.pot.savings = savings
	for what: String in s.pot:
		s.scrap += s.pot[what]


## Adds scrap to what this fight will pay.
func _earn(what: String) -> void:
	s.pot[what] = s.pot.get(what, 0) + Data.SCRAP[what]


## Returns true if someone broke.
func _set_panic(value: int) -> bool:
	if value < Rules.limit(s):
		s.panic = maxi(0, value)
		s.stats.peak = maxi(s.stats.peak, s.panic)
		return false
	var who: String = s.edge
	s.crew.erase(who)
	for pile: String in ["hand", "deck", "discard", "played", "cards", "devices", "spent"]:
		s[pile] = s[pile].filter(func(id: String) -> bool: return Data.CARDS[id].crew != who)
	s.panic = Data.RULES.breakReset
	s.stats.peak = Rules.limit(s)
	s.stats.breaks.append(who)
	s.stats.where.append([s.floor, s.at[0]])
	var gear := Rules.left_behind(s)
	s.cards += gear
	s.deck += gear # on top, so they are drawn next
	var left := Rules.humans(s)
	s.edge = left[0] if left else ""
	if not left:
		s.status = "lost"
	elif _has("tags"):
		_fire("tags", "35 damage each")
		_hit_all(35, "Dog Tags")
	_log("The %s breaks. Their cards are gone." % who, "break")
	return true


func _run_devices() -> void:
	var panic := 0
	for id: String in s.devices:
		var w := Rules.device_worth(s, id, s.panic)
		s.block += w.block
		s["bonus" if s.ending else "oxygen"] += w.air
		panic += w.panic
		if w.damage:
			var targets := Rules.living(s)
			if not w.all:
				targets = [s.threats[s.target]] if s.threats[s.target].hp > 0 else targets.slice(0, 1)
			for t: Dictionary in targets:
				_hit(t, w.damage, Data.CARDS[id].name)
	s.panic = maxi(0, s.panic + panic)
	_settle()


## The finisher.
func _all_together(base: int, times: int) -> void:
	var damage := base * times
	s.teamed = true
	s.stats.team += 1
	_hit_all(damage, "All together")
	_log("All together hits for %d each." % damage, "team", {"hit": {"base": base, "times": times, "damage": damage, "at": EVERYONE}})


func _draw(n: int) -> void:
	for _i in n:
		if not s.deck:
			s.deck = Rules.shuffle(s, s.discard)
			s.discard = []
		if not s.deck:
			s.deck = Rules.shuffle(s, Rules.replayable(s, _card))
			if not s.deck:
				return
			s.again = true
			for id: String in s.deck:
				s.played.erase(id)
		s.hand.append(s.deck.pop_back())


func _has(relic: String) -> bool:
	return relic in s.relics


func _fire(relic: String, text: String) -> void:
	_fired.append({"id": relic, "text": text})


func _log(text: String, kind: String, more := {}) -> void:
	if _recording:
		var step := {"text": text, "kind": kind, "state": Rules.copy(s), "by": -1, "hit": {}, "move": {}, "fired": _fired}
		step.merge(more, true)
		steps.append(step)
		_fired = []
