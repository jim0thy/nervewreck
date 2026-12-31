extends Node
## Plays a card's or a turn's steps on the fight's screen, one after another.

const NOTES := [0, 0, 3, 5, 7, 10, 12, 15, 17, 19] ## each link of a chain sounds higher
const RELIC_NOTES := [0, 3, 5, 7, 10, 12]
const PAUSES := {"close": 1.2, "last": 1.3, "fled": 1.1, "stunned": 0.5, "hit": 0.42, "card": 0.42, "relic": 0.42, "team": 0.42} ## after a step, in seconds
const PAUSE := 0.8
const BIG := 40 ## damage that makes the room burst

var busy := false
var hurry := false ## the player has tapped to move things along
var said := "" ## what the current step says
var card := "" ## the card these steps came from, if it was one
var _attack := [] # the last threat to act this turn, and its move
var landing := {} ## the true state while a hit is still counting up on screen

var gone: Control ## the black screen for a break

@onready var fight: Control = get_parent()


func run(steps: Array, played := "") -> void:
	busy = true
	card = played
	hurry = false
	_attack = []
	if not played:
		fight.tally.clear()
	for step: Dictionary in steps:
		var before: Dictionary = fight.state
		if step.hit:
			await _strike(step, before)
		said = step.text
		var mood := Rules.curve(fight.state.panic)
		fight.state = step.state
		if step.kind == "break":
			await _break(step, before)
			continue
		fight.render(_thrown(step, before) if step.kind in ["hit", "card"] else Vector2.INF)
		if step.by >= 0:
			_attack = [step.state.threats[step.by].id, step.move]
		_show(step, before)
		_surge(mood)
		fight.moved.emit()
		await _fire_relics(step.fired)
		if not is_same(step, steps[-1]):
			await _hold(PAUSES.get(step.kind, PAUSE))
		hurry = false
	busy = false
	fight.moved.emit()
	fight.render()
	if fight.state.status != "play":
		await get_tree().create_timer(1.2).timeout
		fight.over.emit()


## Where the card that made this step flies: to a threat, or to whatever it changes.
func _thrown(step: Dictionary, before: Dictionary) -> Vector2:
	var now: Dictionary = step.state
	if step.kind == "card" and not _still_there(now, before).any(func(i: int) -> bool: return now.threats[i] != before.threats[i]):
		if now.block > before.block or now.health > before.health:
			return fight.vitals.global_position + fight.vitals.size * Vector2(0.4, 0.5)
		return fight.gauge.middle()
	return fight.threats[before.target].heart()


## Waits, unless the player taps to hurry things along.
func _hold(seconds: float) -> void:
	while seconds > 0 and not hurry:
		await get_tree().process_frame
		seconds -= get_process_delta_time()


## Dead air: no picture, no sound, no heartbeat. Then a whole page of that person snapping.
func _break(step: Dictionary, before: Dictionary) -> void:
	var s: Dictionary = step.state
	var who: String = s.stats.breaks[-1]
	var top := Rules.limit(before)
	# First the meter goes over the top, with a word on what did it. Panic falls as they break, so
	# without this nobody would see it get there.
	var cause := _culprit(s, before)
	landing = s
	fight.state = before.duplicate()
	fight.state.panic = top
	fight.render()
	fight.crew.show_state(fight.state, [who])
	fight.gauge.burst()
	if cause:
		fight.effects.pop(cause[2], "+%d panic" % cause[1], 40, Look.WARN, 0.4)
	fight.effects.banner(_in_scene(0, 0.62).y, "Panic hits %d" % top, "The %s can’t take any more" % who, Look.RED)
	fight.effects.flash(_scene_box(), Look.RED, 0.8)
	fight.shake(1)
	Sounds.play("fear")
	Sounds.play("surge5")
	Sounds.feel("warn")
	hurry = false
	await _hold(1.25)
	landing = {}
	fight.state = s
	fight.gauge.flat = true
	Sounds.dead_air(1.0)
	Sounds.feel("crush")
	gone.black()
	fight.moved.emit()
	fight.render()
	await get_tree().create_timer(1.1).timeout
	await gone.page(who, Words.strain(who, top, cause[0] if cause else "", cause[1] if cause else 0, card != "") + [Words.gone(s)])
	fight.gauge.flat = false
	if s.status == "play":
		fight.effects.pop(fight.gauge.middle() + Vector2(130, -70), "Panic falls to %d" % s.panic, 30, Look.CREAM, 0.8)


## What pushed panic over: [its name, how much it added, where it is], or nothing.
func _culprit(now: Dictionary, before: Dictionary) -> Array:
	if card:
		var c: Dictionary = Data.CARDS[card]
		return [c.name, maxi(c.panic, c.setPanic - before.panic), fight.gauge.middle() + Vector2(110, 0)]
	for i: int in before.threats.size(): # its attack is only on record once it is over
		var t: Dictionary = before.threats[i]
		if t.hp > 0 and now.threats[i].id == t.id and now.threats[i].step != t.step and Rules.move(t).panic:
			return ["The " + Data.THREATS[t.id].name, Rules.move(t).panic, fight.threats[i].heart()]
	if _attack and _attack[1].get("panic", 0):
		var at: int = before.threats.find_custom(func(t: Dictionary) -> bool: return t.id == _attack[0])
		return ["The " + Data.THREATS[_attack[0]].name, _attack[1].panic, fight.threats[maxi(0, at)].heart()]
	return []


## A hit before it lands: panic moves, the base number appears, the multiplier slams into it, and it counts up.
func _strike(step: Dictionary, before: Dictionary) -> void:
	var now: Dictionary = step.state
	var hit: Dictionary = step.hit
	var mood := Rules.curve(before.panic)
	landing = now
	said = step.text.get_slice(" hits for", 0) # the number is still a surprise
	var thrown_to: Vector2 = fight.threats[before.target].heart()
	if step.kind == "team":
		await _gather()
	fight.state = now.duplicate()
	for key: String in ["threats", "oxygen", "target", "health", "block"]:
		fight.state[key] = before[key]
	fight.state.status = "play"
	fight.render(thrown_to)
	if _surge(mood):
		await _hold(0.2)
	if step.kind == "hit" and hit.times >= 3 and now.chain > before.chain:
		var pile: String = "played" if now.played.size() > before.played.size() else "spent"
		_panels([Data.CARDS[now[pile][-1]].crew])
		await _hold(0.12)
	var struck := _still_there(now, before).filter(func(i: int) -> bool:
		return now.threats[i].hp < before.threats[i].hp or now.threats[i].shell < before.threats[i].shell)
	var aimed := struck.filter(func(i: int) -> bool: return hit.at in [Turn.EVERYONE, i])
	if hit.times > 1 and aimed and not hurry:
		await _count_up(hit, aimed, step.kind == "team")
	# Everything stops for a moment on a killing blow, and for longer on the last one.
	var dead := struck.filter(func(i: int) -> bool: return now.threats[i].hp <= 0)
	if struck and (dead or hit.damage >= BIG) and not Look.still:
		for i: int in struck:
			fight.threats[i].freeze()
		var time := 0.07 + (0.05 if dead else 0.0) + (0.1 if now.status != "play" else 0.0)
		fight.impact(fight.threats[struck[0]].heart(), Look.GOLD if hit.damage >= BIG * 2 else Look.TEXT, time)
		await get_tree().create_timer(time).timeout
	landing = {}
	fight.state = before


func _panels(crew: Array) -> void:
	Sounds.play("panel")
	var box := _scene_box()
	fight.effects.cut_in(crew, Rect2(box.position + box.size * Vector2(0, 0.62), box.size * Vector2(1, 0.32)), fight.state.panic)


## The threats that are in both states. One that hatched or turned up in between is new.
func _still_there(now: Dictionary, before: Dictionary) -> Array:
	return range(before.threats.size()).filter(func(i: int) -> bool: return now.threats[i].id == before.threats[i].id)


func _count_up(hit: Dictionary, aimed: Array, team: bool) -> void:
	var effects: Control = fight.effects
	var counts: Array = aimed.map(func(i: int) -> Label: return effects.write(fight.threats[i].heart(), str(hit.base), 56, Look.CREAM))
	Sounds.note("tick", 0)
	await _hold(0.11)
	if not Look.still and not hurry:
		for i: int in aimed:
			effects.fly(fight.air.team_spot() if team else fight.gauge.middle(), fight.threats[i].heart(), "×%d" % hit.times, Look.MOOD[Rules.curve(fight.state.panic)][0])
		await _hold(0.14)
	Sounds.play("slam%d" % (5 if hit.times >= 5 else 3 if hit.times >= 3 else 2))
	fight.shake(0.05 * hit.times)
	var time: float = 0.13 + 0.05 * hit.times
	var grow: float = minf(48, hit.damage * 0.6) / 56
	var k := 0.0
	var heard := 0.0
	while k < 1 and not hurry:
		await get_tree().process_frame
		k = minf(1, k + get_process_delta_time() / time)
		for label: Label in counts:
			label.text = str(roundi(lerpf(hit.base, hit.damage, k)))
			label.scale = Vector2.ONE * (1 + grow * k)
			label.add_theme_color_override("font_color", Look.WARN if hit.times >= 5 and k > 0.5 else Look.GOLD if k > 0.3 else Look.CREAM)
		if k * 10 >= heard:
			Sounds.note("tick", k * 19)
			heard += 1.6
	await _hold(0.08)
	for label: Label in counts:
		label.queue_free()


## The crew lunge as one before the finisher lands.
func _gather() -> void:
	Sounds.play("team")
	fight.effects.pop(_in_scene(0.5, 0.74), "All together", 42, Color.WHITE)
	_panels(fight.state.crew)
	await _hold(0.38)


## Relics fire one after another, each a note higher than the last.
func _fire_relics(fired: Array) -> void:
	for n in fired.size():
		var at: int = fight.state.relics.find(fired[n].id)
		if at < 0 or hurry:
			continue
		var icon: Control = fight.relics.get_child(at)
		var label: Control = fight.effects.say(icon.global_position + Vector2(4, 36), Data.RELICS[fired[n].id].name, fired[n].text)
		if not Look.still:
			_flare(icon)
		Sounds.note("relic", RELIC_NOTES[mini(n, 5)])
		fight.shake(0.05 + n * 0.06)
		await _hold(0.3)
		if n < fired.size() - 1 and is_instance_valid(label):
			label.hide()


func _flare(icon: Control) -> void:
	icon.pivot_offset = icon.size / 2
	var t := icon.create_tween()
	t.tween_property(icon, "scale", Vector2(2, 2), 0.12)
	t.parallel().tween_property(icon, "rotation", -0.17, 0.12)
	t.parallel().tween_property(icon, "modulate", Color(2, 2, 2), 0.06)
	t.tween_property(icon, "scale", Vector2.ONE, 0.3)
	t.parallel().tween_property(icon, "rotation", 0.0, 0.3)
	t.parallel().tween_property(icon, "modulate", Color.WHITE, 0.3)


## If the multiplier has stepped up from this, the meter bursts and the cards jump. Returns whether it did.
func _surge(from: int) -> bool:
	var n := Rules.curve(fight.state.panic)
	if n <= from:
		return false
	Sounds.play("surge%d" % n)
	Music.duck(0.6)
	if n == 5:
		Sounds.feel("warn")
	if not Look.still:
		fight.gauge.burst()
		fight.hand.jump()
		fight.effects.sparks(fight.gauge.middle(), Look.MOOD[n][0], 8 + n * 4, 40.0 * n)
		fight.fire.flare = 1.0
	return true


## What changed in one step, in numbers, sounds and movement.
func _show(step: Dictionary, before: Dictionary) -> void:
	var now: Dictionary = step.state
	var effects: Control = fight.effects
	var tank: Vector2 = fight.air.global_position + Vector2(40, -18)
	var hit := _show_wounds(step, before)
	if step.by < 0 and now.turn == before.turn and step.kind != "turn":
		var done := 0
		for i: int in _still_there(now, before):
			done += maxi(0, before.threats[i].hp - now.threats[i].hp) + maxi(0, before.threats[i].shell - now.threats[i].shell)
		if card and (done or now.chain > before.chain):
			fight.tally.add(done, now.chain)
	if hit:
		var p := minf(1, hit / 70.0)
		Sounds.shot(p)
		if step.kind == "hit":
			Sounds.card(card)
		elif step.kind == "device":
			Sounds.play("turret")
		effects.flash(_scene_box(), Color("fff6dc"), 0.2 + p * 0.35)
		fight.shake(p)
	elif step.kind == "card":
		if not Sounds.card(card):
			Sounds.play("build" if now.devices.size() > before.devices.size() else "guard" if now.block > before.block else "fear" if now.panic > before.panic else "calm")
		Sounds.feel("tap")
	_show_charges(step, before)
	if step.kind == "last":
		effects.banner(_in_scene(0, 0.62).y, "Last breath", "+%d oxygen. Win this turn" % Data.RULES.lastOxygen, Look.RED)
		effects.flash(_scene_box(), Color.WHITE, 0.9)
		fight.shake(1)
		Sounds.play("last")
		Sounds.feel("crush")
	if step.kind in ["device", "relic"]:
		Sounds.play("device")
		fight.gauge.work()
	if step.kind == "close":
		effects.banner(_in_scene(0, 0.62).y, "Close call", "+1 oxygen")
		Sounds.play("close")
		Sounds.feel("gain")
	if now.haul.size() > before.haul.size():
		var egg: int = range(before.threats.size()).find_custom(func(i: int) -> bool: return before.threats[i].hp > 0 and now.threats[i].hp <= 0)
		effects.fetch(fight.threats[maxi(0, egg)].heart(), fight.haul_spot(), Look.picture("mark-haul-" + now.haul[-1]))
		Sounds.play("relic")
	if step.kind == "left":
		effects.banner(_in_scene(0, 0.62).y, "You got out", "%d prize%s" % [now.haul.size(), "" if now.haul.size() == 1 else "s"])
		Sounds.play("door")
	if step.kind == "driven" and now.out == "driven":
		fight.stage.shade = 1.0
		fight.impact(_in_scene(0.5, 0.4), Look.RED, 0.12)
		effects.slash(_scene_box(), false)
		effects.banner(_in_scene(0, 0.62).y, "She is back", "The Matron drives you out", Look.RED)
		effects.pop(fight.vitals.global_position + Vector2(fight.vitals.size.x * 0.5, 0), "−%d" % (before.health - now.health), 46)
		fight.vitals.hurt()
		fight.shake(1)
		Sounds.play("matron")
		Sounds.feel("crush")
	if step.kind == "leak":
		Sounds.play("choke")
		effects.flash(_scene_box(), Look.AIR_LIGHT, 0.6)
		effects.pop(fight.vitals.global_position + Vector2(fight.vitals.size.x * 0.5, 0), "−%d" % (before.health - now.health), 46)
		fight.vitals.hurt()
	if before.last and now.status in ["cleared", "won"]:
		effects.banner(_in_scene(0, 0.62).y, "Back from the edge", "You live")
		Sounds.play("close")
	if step.kind != "turn":
		if now.oxygen > before.oxygen:
			effects.pop(tank, "+%d" % (now.oxygen - before.oxygen), 34)
			Sounds.play("air")
		if now.chain > 1 and now.chain > before.chain:
			Sounds.note("link", NOTES[mini(now.chain, 9)])
	if step.by >= 0:
		_show_attack(step, before, tank)


## Attacks that were broken, the Runner caught, and attacks that have begun to charge.
func _show_charges(step: Dictionary, before: Dictionary) -> void:
	var effects: Control = fight.effects
	var stunned := _still_there(step.state, before).filter(func(i: int) -> bool: return step.state.threats[i].stunned and not before.threats[i].stunned)
	for i: int in _still_there(step.state, before):
		var t: Dictionary = step.state.threats[i]
		var was: Dictionary = before.threats[i]
		if t.id == "runner" and t.hp <= 0 and was.hp > 0 and not t.fled:
			Sounds.play("caught")
			effects.banner(_in_scene(0, 0.62).y, "Runner caught", "Rare prizes when you clear the room", Look.ORANGE)
		if t.phase > was.phase:
			var second: Dictionary = Data.THREATS[t.id].second
			Sounds.play("form")
			Music.duck(2.0) # over 1, so that it stays down for longer
			Sounds.feel("crush")
			effects.flash(_scene_box(), Look.RED, 0.9)
			effects.sparks(fight.threats[i].heart(), Look.HOT, 40, 260)
			fight.shake(1)
			effects.banner(_in_scene(0, 0.62).y, second.title, "It loses a turn, then fights a new way", Look.RED)
		elif t.stunned and not was.stunned:
			var at: Vector2 = fight.threats[i].heart()
			Sounds.play("broke")
			Sounds.feel("thud")
			effects.flash(_scene_box(), Look.GOLD, 0.6)
			effects.sparks(at + Vector2(0, 40), Look.GOLD, 26, 170)
			fight.threats[i].flinch(1)
			fight.shake(0.8)
			if stunned.size() == 1:
				effects.banner(_in_scene(0, 0.62).y, Rules.move(was).name + " broken", "The %s loses its turn" % Data.THREATS[t.id].name, Look.ORANGE)
			elif i == stunned[0]: # one for all of them
				effects.banner(_in_scene(0, 0.62).y, "%d threats stunned" % stunned.size(), "They lose their next turn", Look.ORANGE)
		elif t.charge > 0 and not was.charge and t.hp > 0:
			Sounds.play("charge")


## The threats that were hurt. Returns the biggest hit.
func _show_wounds(step: Dictionary, before: Dictionary) -> int:
	var now: Dictionary = step.state
	var effects: Control = fight.effects
	var biggest := 0
	for i: int in _still_there(now, before):
		var t: Dictionary = now.threats[i]
		var lost: int = before.threats[i].hp - t.hp
		var soaked: int = maxi(0, before.threats[i].shell - t.shell) if step.by < 0 else 0
		if t.fled or (lost <= 0 and not soaked):
			continue
		var threat: Threat = fight.threats[i]
		var at := threat.heart()
		if soaked:
			effects.pop(at - Vector2(0, 60), "Shell −%d" % soaked, 27, Look.SOFT)
			Sounds.play("guard")
		var full: int = maxi(step.hit.damage, lost) if step.hit and step.hit.at in [Turn.EVERYONE, i] else lost + soaked
		biggest = maxi(biggest, full)
		effects.ring(at, Look.GOLD if full >= 60 else Look.ORANGE if full >= 25 else Look.TEXT, 54 + minf(110, full * 1.2))
		effects.pop(at, str(full), 40 + mini(64, int(full * 0.8)), Look.GOLD if full >= 60 else Look.CREAM)
		if t.hp > 0:
			threat.flinch(minf(1, full / 50.0))
			continue
		Sounds.play("die")
		Sounds.play(t.id, 0.8, 0.7) # its own voice, falling
		Sounds.play("shatter")
		Sounds.feel("kill")
		effects.shatter(threat)
		if full > lost + soaked:
			effects.pop(at + Vector2(0, 58), "Overkill +%d" % (full - lost - soaked), 27, Look.WARN)
	return biggest


func _show_attack(step: Dictionary, before: Dictionary, tank: Vector2) -> void:
	var effects: Control = fight.effects
	var t: Threat = fight.threats[step.by]
	var foe: Dictionary = step.state.threats[step.by]
	var was: Dictionary = before.threats[step.by]
	var m: Dictionary = step.move
	if step.kind == "fled":
		Sounds.play("fled")
		t.leave()
		effects.banner(_in_scene(0, 0.62).y, "It got away", "And took its prizes with it", Look.LINE)
		return
	if step.kind == "hatch":
		Sounds.play("hatch")
		effects.sparks(t.heart(), Look.HEAL, 20, 150)
		effects.pop(t.heart(), "It hatches", 32, Look.HEAL, 0.3)
		return
	if step.kind == "stunned":
		effects.pop(t.heart(), "Stunned", 30, Look.GOLD, 0.2)
		return
	if was.step != foe.step: # the first step of this attack
		Sounds.play(foe.id)
		effects.pop(t.heart(), m.name, 30, Color.WHITE, 0.2)
		if m.shell:
			Sounds.play("guard")
			t.flare()
		if m.heal and foe.hp > was.hp:
			effects.pop(t.heart() + Vector2(0, 40), "+%d" % (foe.hp - was.hp), 34, Look.HEAL)
		if m.choke:
			Sounds.play("choke")
			effects.pop(tank + Vector2(30, 0), "−%d next turn" % m.choke, 26)
	if not step.kind in ["hurt", "last"]:
		t.lunge(0.12, 0.52)
		return
	# Each hit of the attack lands on its own.
	var hurt: int = before.health - step.state.health
	var share := ceili(hurt / float(m.hits))
	for k: int in m.hits:
		get_tree().create_timer(k * 0.2).timeout.connect(_land.bind(t, mini(share, hurt - share * k), k, m.hits > 1))


## One hit on the crew. nth counts from 0 within its attack.
func _land(t: Threat, damage: int, nth: int, several: bool) -> void:
	if not is_instance_valid(t):
		return
	var effects: Control = fight.effects
	t.lunge(0.25 if several else 0.6, 0.24 if several else 0.52)
	effects.slash(_scene_box(), nth % 2 == 1)
	var at: Vector2 = fight.vitals.global_position + Vector2(fight.vitals.size.x * 0.5, 0)
	if damage <= 0:
		if nth == 0:
			effects.pop(at, "Blocked", 34)
			Sounds.play("guard")
		return
	Sounds.play("hurt", 0.5 + minf(0.5, damage / 24.0))
	Music.duck(0.5)
	effects.flash(_scene_box(), Look.RED, 0.4 if several else 0.7)
	fight.shake(minf(1, damage / 20.0))
	Sounds.feel("thud" if damage >= 12 else "knock")
	effects.pop(at, "−%d" % damage, 46)
	fight.vitals.hurt()


func _scene_box() -> Rect2:
	return Rect2(fight.scene.global_position, fight.scene.size)


## A place in the scene, as parts of its width and height.
func _in_scene(x: float, y: float) -> Vector2:
	return fight.scene.global_position + fight.scene.size * Vector2(x, y)
