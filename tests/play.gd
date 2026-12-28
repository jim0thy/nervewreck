extends SceneTree
## Plays the real screen with real taps, to catch anything that errors, sticks or can't be reached.
##   godot --path . --fixed-fps 60 -s tests/play.gd -- [runs] [folder for pictures] [seed]
## It taps what a careful bot would, waits for each thing to land, and fails if nothing changes for a while.

var main: Control
var folder := ""
var shots := {}
var luck := RandomNumberGenerator.new()


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 1
	folder = args[1] if args.size() > 1 and args[1] != "-" else ""
	luck.seed = int(args[2]) if args.size() > 2 else 1
	seed(luck.seed)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://nervewreck.dat"))
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	RenderingServer.render_loop_enabled = false
	await _wait(0.5)
	await _shot("title")
	for i in runs:
		main.home = Book.CREW.keys()[(luck.seed + i) % 4]
		main.level = 0
		main._title()
		await _wait(0.1)
		await _tap(_button())
		await _wait(0.3)
		if i == 0:
			main._pause()
			await _shot("paused")
			main.paused.hide()
		var r: Run = main.run
		if i == 0:
			await _gestures(r)
		var stuck := 0
		var taps := 0
		while main.run and r.stage != Run.WON and r.stage != Run.LOST:
			var before := var_to_str(r.save())
			await _step(r)
			taps += 1
			await _settle()
			if var_to_str(r.save()) == before:
				stuck += 1
				if stuck > 6:
					printerr("STUCK at stage %d, room %d" % [r.stage, r.room])
					await _shot("stuck")
					quit(1)
					return
			else:
				stuck = 0
		await _wait(0.4)
		await _shot("won" if r.stage == Run.WON else "lost")
		print("run %d: %s, room %d, %d taps, biggest hit %d" % [i, "won" if r.stage == Run.WON else "lost", r.room, taps, r.best])
		await _tap(_button())
		await _wait(0.2)
	quit()


func _step(r: Run) -> void:
	match r.stage:
		Run.DOORS:
			await _shot("doors%d" % r.room)
			var doors: Array = main.panel.get_children().filter(func(c: Node) -> bool: return c is Tap and not c.is_queued_for_deletion())
			await _tap(doors[luck.randi() % doors.size()])
		Run.PRIZE:
			var kind: String = r.doors[0].prize
			await _wait(0.4)
			await _shot("prize-" + kind)
			if kind == "part":
				await _tap(_cards()[luck.randi() % 3])
				await _wait(0.4)
				await _shot("weld")
				await _tap(_cards()[luck.randi() % 4])
				await _wait(0.6)
			elif kind == "relic":
				await _tap(main.panel.get_children().filter(func(c: Node) -> bool: return c is Tap and not c.is_queued_for_deletion())[luck.randi() % 3])
			else:
				await _tap(_button())
		Run.FIGHT:
			await _wait(0.3)
			await _shot("fight%d-%d" % [r.room, r.turn])
			var best: Card = null
			var most := _score(r)
			for card: Card in _cards():
				var next := r.copy()
				next.play(card.who, card.slot, main.target)
				if _score(next) > most:
					most = _score(next)
					best = card
			if best:
				await _tap(best, "hold%d-%d" % [r.room, r.turn])
			else:
				await _tap(_button())
				if folder and r.room < 2:
					await _wait(0.35)
					await _shot("landing%d-%d" % [r.room, r.turn])
				if folder and main.gone.visible:
					await _wait(0.8)
					await _shot("gone")


## Sliding off a card must not play it, and throwing it at a threat must hit that one.
func _gestures(r: Run) -> void:
	r.doors[0].threats = ["crawler", "crawler"]
	await _tap(main.panel.get_children().filter(func(c: Node) -> bool: return c is Tap and not c.is_queued_for_deletion())[0])
	await _wait(0.4)
	var from: Vector2 = _cards()[0].get_global_rect().get_center()
	await _drag(from, from + Vector2(90, 20))
	if r.played != 0:
		printerr("WRONG: sliding off a card played it")
		quit(1)
	r.cards[r.started[0]][r.hand[r.started[0]][0]] = ["servo"] # anything that hits
	main._show_run()
	await _wait(0.4)
	if not Book.CREW[r.started[0]].has("stays"):
		await _drag(from, Vector2(main.stage.global_position.x + main.stage.size.x * 0.8, 250))
		await _settle()
		if r.threats[1].hp == r.threats[1].max or r.threats[0].hp != r.threats[0].max:
			printerr("WRONG: throwing a card at the second threat didn't hit it")
			quit(1)


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	for i in range(1, 7):
		await _wait(0.03)
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = root.get_final_transform() * from.lerp(to, i / 6.0)
		e.global_position = e.position
		Input.parse_input_event(e)
	await _wait(0.05)
	_touch(to, false)
	await _wait(0.1)


func _score(now: Run) -> float:
	var r := now.ahead() if now.stage == Run.FIGHT else now
	var v := -100.0 * r.lost.size() - maxf(0, r.panic - 60) * 0.5 - now.played * 0.01 + r.working.size() * 6
	for t: Dictionary in r.threats:
		v -= t.hp + (10 if t.hp > 0 else 0)
	return v if r.stage != Run.LOST else -9999.0


func _cards() -> Array:
	return main.panel.get_children().filter(func(c: Node) -> bool: return c is Card and not c.is_queued_for_deletion() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE)


## The wide button at the bottom.
func _button() -> Control:
	return main.panel.get_children().filter(func(c: Node) -> bool: return c is Tap and not c.is_queued_for_deletion()).back()


func _tap(on: Control, picture := "") -> void:
	var at := on.get_global_rect().get_center()
	_touch(at, true)
	await _wait(0.06)
	if picture:
		await _shot(picture)
	_touch(at, false)
	await _wait(0.05)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)


func _settle() -> void:
	var waited := 0.0
	while main.busy and waited < 20:
		await process_frame
		waited += root.get_process_delta_time()
	if main.busy:
		printerr("STUCK while something was landing")
		quit(1)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(id: String) -> void:
	if folder == "" or shots.has(id):
		return
	shots[id] = true
	# Frames are only drawn for pictures, which makes a run many times quicker. This needs --fixed-fps.
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(id + ".png"))
	RenderingServer.render_loop_enabled = false
