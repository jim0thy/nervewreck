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
var _fired: Array = [] # relics that did something since the last step


## Looking ahead only needs the end result, so it can leave out the steps.
func _init(run: Dictionary, recording := true) -> void:
	s = Rules.copy(run)
	_recording = recording


## Sets up the threats in this run and deals the first hand. extra makes them tougher.
static func start_fight(run: Dictionary, ids: Array, extra := 1.0) -> Dictionary:
	var row: Dictionary = Data.ROWS[run.at[0]]
	var deck: Dictionary = Data.DECKS[run.floor - 1]
	var level: Dictionary = Data.LEVELS[run.level - 1]
	if Rules.room(run).type == "fight" and extra == 1.0 and ids.size() < 3 and Rules.chance(run, Data.RULES.runner):
		ids = ids + ["runner"]
	run.threats = range(ids.size()).map(func(i: int) -> Dictionary:
		var hp := roundi(Data.THREATS[ids[i]].hp * (row.tough * deck.tough * level.hp * extra))
		return {"id": ids[i], "hp": hp, "max": hp, "shell": 0, "power": row.power * deck.power * level.damage, "fright": level.panic,
			"charge": 0, "guard": float(hp) / Data.THREATS[ids[i]].hp * (0.75 if "drill" in run.upgrades else 1.0), "stunned": false, "fled": false,
			"step": 1 if ids[i] != "bloom" and ids.find(ids[i]) < i else 0}) # two of a kind start on different moves; a Bloom always starts small
	run.fights += 1
	run.deck = Rules.shuffle(run, run.cards.duplicate())
	run.merge({"hand": [], "discard": [], "played": [], "spent": [], "devices": ["drone"] if Rules.has(run, "battery") else [], "pot": {},
		"turn": 0, "target": 0, "debt": 0, "bonus": run.rush + (1 if "tank" in run.upgrades else 0), "called": false, "status": "play"}, true)
	run.panic = clampi(run.next if run.next >= 0 else run.base, 0, 95)
	run.next = -1
	if not run.edge in Rules.humans(run):
		run.edge = Rules.humans(run)[0]
	var first := Turn.new(run, false)
	first._begin()
	return first.s


func play(i: int) -> Turn:
	if not Rules.can_play(s, i):
		return self
	var id: String = s.hand.pop_at(i)
	var c: Dictionary = Data.CARDS[id]
	var w := Rules.worth(s, id)
	var before: int = s.panic
	s.oxygen -= c.cost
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
	if c.device:
		s.devices.append(id)
	# A card that has been played can't come back this turn.
	(s.spent if c.device or c.once else s.played).append(id)
	var hit := {}
	if c.damage:
		# The parts of the hit, so the screen can count it up.
		hit = {"base": c.damage, "times": w.damage / c.damage, "damage": w.damage, "at": EVERYONE if c.all else s.target}
		_attack(c, w.damage)
	s.block += w.block
	if c.heal:
		Rules.heal(s, c.heal)
	if c.fire and s.status == "play":
		_run_devices()
	_draw(c.draw)
	s.chain += 1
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
	s.discard += s.hand + s.played
	s.hand = []
	s.played = []
	if s.devices:
		_run_devices()
		_log("Your devices act.", "device")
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
	if close and s.stats.breaks.size() == broken:
		s.called = true
		s.bonus += 1
		s.stats.close += 1
		_earn("close")
		_log("Close call. One extra oxygen.", "close")
	_begin()
	_log("Your turn.", "turn")
	return self


# What happens inside a turn

func _begin() -> void:
	s.turn += 1
	s.turns += 1
	s.oxygen = Data.RULES.oxygen - s.debt + s.bonus
	s.merge({"debt": 0, "bonus": 0, "block": 0, "winded": false, "ending": false, "chain": 0, "acted": [], "teamed": false, "felled": 0}, true)
	for t: Dictionary in Rules.living(s):
		t.charge = Rules.move(t).charge
	_draw(Data.RULES.hand + (1 if "hand" in s.upgrades else 0))


func _threat_acts(i: int) -> void:
	var t: Dictionary = s.threats[i]
	var m := Rules.move(t)
	var act := {"by": i, "move": m}
	var said := "%s: %s, " % [Data.THREATS[t.id].name, m.name]
	t.step += 1
	t.charge = 0
	if t.stunned:
		t.stunned = false
		t.shell = 0
		_log("%s: stunned." % Data.THREATS[t.id].name, "stunned", act)
		return
	if m.flee:
		t.hp = 0
		t.fled = true
		_clear()
		_log("The Runner escapes.", "fled", act)
		return
	t.shell = m.shell
	t.hp = mini(t.max, t.hp + m.heal)
	s.debt += m.choke
	# Damage lands before the same move's panic, so the shown number holds.
	if m.damage:
		var raw: int = m.damage * m.hits * (Rules.mult(s) if m.fear else 1)
		var soaked := mini(s.block, raw)
		s.block -= soaked
		s.health = maxi(0, s.health - (raw - soaked))
		# Once a run, a killing hit leaves you on 1 health with one turn to win the fight.
		var saved: bool = s.health <= 0 and not s.saved
		if saved:
			s.merge({"health": 1, "saved": true, "last": true}, true)
		elif s.health <= 0:
			s.status = "lost"
		_log(said + "%d damage%s." % [raw - soaked, " (%d blocked)" % soaked if soaked else ""], "hurt", act)
		if saved:
			s.bonus += Data.RULES.lastOxygen
			_begin()
			_log("Last breath. Win this turn or it is over.", "last")
			return
	if m.panic and s.status == "play" and not _set_panic(s.panic + m.panic):
		_log(said + "+%d panic." % m.panic, "fear", act)


func _attack(c: Dictionary, damage: int) -> void:
	var alive := Rules.living(s).size()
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
	_settle(alive)


func _hit_all(damage: int, by: String) -> void:
	var alive := Rules.living(s)
	for t: Dictionary in alive:
		_hit(t, damage, by)
	_settle(alive.size())


## Returns the damage left over once the threat is dead.
func _hit(t: Dictionary, amount: int, by: String) -> int:
	var through := maxi(0, amount - t.shell)
	var over: int = through - t.hp
	t.shell = maxi(0, t.shell - amount)
	if t.hp > 0 and over >= Data.SCRAP.over:
		_earn("overkill")
	t.hp = maxi(0, t.hp - through)
	if t.charge > 0:
		t.charge = maxi(0, t.charge - through)
		if not t.charge and t.hp > 0:
			t.stunned = true
			s.stats.broken += 1
			_earn("break")
	if amount > s.stats.best:
		s.stats.best = amount
		s.stats.bestName = by
	return over


## Runs after anything that can kill. alive is how many threats there were before it.
func _settle(alive: int) -> void:
	var left := Rules.living(s).size()
	var kills := alive - left
	if kills:
		s.felled += kills
		s.stats.multi = maxi(s.stats.multi, s.felled)
		if not s.caught and s.threats.any(func(t: Dictionary) -> bool: return t.id == "runner" and t.hp <= 0 and not t.fled):
			s.caught = true
			_earn("runner")
		# Every kill gives back 1 oxygen, next turn if this one is over.
		s["bonus" if s.ending else "oxygen"] += kills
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
		s.last = false
		s.status = "won" if here == "bridge" and s.floor == Data.DECKS.size() else "cleared"
		Rules.heal(s, Data.RULES.healAfterFight)
		var savings := mini(Data.SCRAP.vault if "vault" in s.upgrades else Data.SCRAP.most, s.scrap / Data.SCRAP.per)
		_earn("door" if s.pushed else here)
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
	var alive := Rules.living(s).size()
	var panic := 0
	for id: String in s.devices:
		var w := Rules.device_worth(s, id, s.panic)
		s.block += w.block
		panic += w.panic
		if w.damage:
			var targets := Rules.living(s)
			if not w.all:
				targets = [s.threats[s.target]] if s.threats[s.target].hp > 0 else targets.slice(0, 1)
			for t: Dictionary in targets:
				_hit(t, w.damage, Data.CARDS[id].name)
	s.panic = maxi(0, s.panic + panic)
	_settle(alive)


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
			return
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
