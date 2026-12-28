extends SceneTree
## Plays whole runs to see how hard the game is, and what wins.
##   godot --headless --path . -s tests/bots.gd -- [runs] [level] [first seed] [stack]
## Styles: "free" just plays well, "hot" wants to end its turns at 60 to 99, "calm" wants under 40.
## With "stack", every part goes on the same card if it can, to see if one huge card beats everything.
## Doors, prizes and welds are picked with a little sense and a lot of luck, so people should do better.

const STYLES := ["free", "hot", "calm"]
var stack := false
var luck := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 40
	var level := int(args[1]) if args.size() > 1 else 0
	var from := int(args[2]) if args.size() > 2 else 1
	stack = args.size() > 3 and args[3] == "stack"
	var teams := [["Marine", "Medic", "Engineer"], ["Marine", "Medic", "Android"], ["Marine", "Engineer", "Android"], ["Medic", "Engineer", "Android"]]
	for style: String in STYLES:
		for team: Array in teams:
			for i in runs:
				luck.seed = from + i
				print(JSON.stringify(_run(style, team, level, from + i)))
	quit()


func _run(style: String, team: Array, level: int, from: int) -> Dictionary:
	var r := Run.begin(team, level, from)
	var turns := 0
	var taps := 0
	var hot := 0
	var base := 0
	var dealt := 0
	var fights := []
	while r.stage != Run.WON and r.stage != Run.LOST:
		match r.stage:
			Run.DOORS:
				# Rest when frightened, otherwise go where luck says.
				var rest := r.doors.find_custom(func(d: Dictionary) -> bool: return d.prize == "rest")
				var pick := rest if rest >= 0 and r.panic >= 60 else luck.randi() % r.doors.size()
				r.enter(pick)
				fights.append(0)
			Run.PRIZE:
				if r.prize.is_empty() or (r.panic >= 80 and luck.randf() < 0.5):
					r.breathe()
				elif Book.RELICS.has(r.prize[0]):
					r.take(r.prize[luck.randi() % r.prize.size()])
				else:
					var part: String = r.prize[luck.randi() % r.prize.size()]
					var place := luck.randi() % 4
					if stack: # keep to one crew member, and to one of their cards
						for id: String in r.prize:
							if r.cards[Book.PARTS[id].crew].any(func(c: Array) -> bool: return c.size() > 1):
								part = id
						place = r.cards[Book.PARTS[part].crew].find_custom(func(c: Array) -> bool: return c.size() > 1)
					r.weld(part, maxi(0, place))
			Run.FIGHT:
				taps += _turn(r, style)
				if r.stage == Run.FIGHT:
					hot += int(r.panic >= 60)
					r.end_turn()
				turns += 1
				fights[-1] += 1
				if fights[-1] > 40:
					break
		for e: Dictionary in r.events:
			if e.kind == "hit" and e.times > 0:
				base += e.base
				dealt += e.amount
		r.events.clear()
	return {"style": style, "team": "".join(team.map(func(w: String) -> String: return w.left(2))), "won": r.stage == Run.WON, "room": r.room, "turns": turns, "taps": taps, "hot": hot, "lost": r.lost.size(), "best": r.best, "mult": dealt / maxf(1, base), "relics": r.relics, "stuck": r.stage == Run.FIGHT, "fights": fights}


## Plays the card that leaves things best once the threats have moved, until stopping is better.
func _turn(r: Run, style: String) -> int:
	var plays := 0
	while r.stage == Run.FIGHT:
		var best := _value(r, style)
		var act := []
		for who: String in r.cards:
			for slot in r.hand[who].size():
				if r.hand[who][slot] < 0:
					continue
				var w := Book.sum(r.card(who, slot))
				for t in r.threats.size():
					if r.threats[t].hp <= 0 or ((not w.hit or w.all or Book.CREW[who].has("stays")) and t != r.first()):
						continue
					var next := r.copy()
					next.play(who, slot, t)
					# Look one more card ahead only for cards that just raise panic.
					var v := _value(next, style) + 0.01
					if not w.hit and w.fear and next.stage == Run.FIGHT and not Book.CREW[who].has("stays"):
						v = maxf(v, _follow(next, style))
					if v > best:
						best = v
						act = [who, slot, t]
		if act.is_empty():
			break
		r.play(act[0], act[1], act[2])
		plays += 1
	return plays


func _follow(r: Run, style: String) -> float:
	var best := -INF
	for who: String in r.cards:
		for slot in r.hand[who].size():
			if r.hand[who][slot] >= 0 and Book.sum(r.card(who, slot)).hit:
				var next := r.copy()
				next.play(who, slot, r.first())
				best = maxf(best, _value(next, style))
	return best


func _value(now: Run, style: String) -> float:
	var r := now.ahead() if now.stage == Run.FIGHT else now
	if r.stage == Run.WON:
		return 10000.0
	if r.stage == Run.LOST:
		return -10000.0
	var v := -120.0 * r.lost.size()
	var left := 0.0
	if r.stage == Run.FIGHT:
		for t: Dictionary in r.threats:
			if t.hp > 0:
				left += t.hp + t.shell * 0.5 + 12
		for parts: Array in r.working:
			var w := Book.sum(parts)
			v += minf(3, left / 25) * (w.hit * (1.5 if w.all else 1.0) + w.guard * 0.6 + w.calm * 0.7)
	v -= left
	var p := r.panic
	v -= maxf(0, p - 55) * 0.35 + maxf(0, p - 80) * 1.0
	if style == "hot":
		v -= maxf(0, 60 - now.panic) * 1.0
	elif style == "calm":
		v -= maxf(0, now.panic - 40) * 1.2
	return v
