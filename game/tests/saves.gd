extends SceneTree
## Checks of saving, the menu and iCloud, played on the real game in a folder of its own:
##   godot --headless --path game -s tests/saves.gd
## Two devices share a pretend iCloud, which is a file passed between their folders.

const CREW := ["Marine", "Medic", "Engineer"]
var failed := 0
var Mail: GDScript # Cloud, loaded late because this script comes before the game's classes


func _init() -> void:
	_check.call_deferred()


func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failed += 1
		printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


func _use(device: String) -> void:
	Mail.folder = "user://check-%s/" % device
	Mail._sent = PackedByteArray()
	DirAccess.make_dir_recursive_absolute(Mail.folder)


func _open(device: String) -> Control:
	_use(device)
	var game: Control = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game._loaded:
		await process_frame
	return game


func _close(game: Control) -> void:
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.queue_free()
	await process_frame


## What ios/icloud.mm does.
func _carry(from: String, to: String) -> void:
	var out: String = "user://check-%s/%s" % [from, Mail.OUT]
	DirAccess.make_dir_recursive_absolute("user://check-%s" % to)
	if FileAccess.file_exists(out):
		DirAccess.rename_absolute(out, "user://check-%s/%s" % [to, Mail.IN])


func _menu(game: Control) -> Array:
	return game.title._list.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _clear() -> void:
	for device in ["a", "b", "c"]:
		var folder := "user://check-%s" % device
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + "/" + file)
		DirAccess.remove_absolute(folder)


func _check() -> void:
	Mail = load("res://cloud.gd")
	Mail.on = true
	_clear()

	var a := await _open("a")
	same(_menu(a)[0], "New game", "A new player's menu")
	same("Continue" in _menu(a), false, "Nothing to continue yet")
	a.save()
	a.share()
	same(FileAccess.file_exists("user://check-a/" + Mail.OUT), false, "A new player has nothing to send")
	a.seen = true
	a.taught = true
	a.runs = 1
	a.started = true
	a.open.append("one")
	a.fight.show_run(Rules.enter(Rules.new_run(7, CREW), 0))
	a.save()
	var health: int = a.state.health
	await _close(a)

	a = await _open("a")
	same(a.title.visible, true, "Opens on the title")
	same(a.title._list.visible, false, "The splash comes before the menu")
	same(_menu(a).slice(0, 2), ["Continue", "New game"], "The menu with a run to go back to")
	var before: float = a.when
	a.fast = not a.fast
	a.save()
	same(a.when, before, "A setting is not a move in the run")
	a.fast = not a.fast
	a.share()
	var size := FileAccess.get_file_as_bytes("user://check-a/" + Mail.OUT).size()
	print("A save for iCloud is %d bytes." % size)
	same(size < 30000, true, "Small enough for iCloud")
	await _close(a)

	# A second phone with nothing on it gets the run and the records.
	_carry("a", "b")
	var b := await _open("b")
	same(_menu(b).slice(0, 2), ["Continue", "New game"], "A new phone can go on with the run")
	same([b.state.health, b.state.crew, b.open, b.runs], [health, CREW, ["one"], 1], "The run and records came across")
	b.state.health -= 1
	b.open.append("two")
	await _close(b)

	# The first phone earned something else meanwhile, then hears from the second.
	a = await _open("a")
	a.open.append("three")
	a.save()
	_carry("b", "a")
	a._listen()
	same(a.state.health, health - 1, "The run played last wins")
	same(a.open, ["one", "three", "two"], "Records add up")

	# News during a run changes the records, not the run.
	a._go()
	a.state.health -= 5
	a.save()
	b = null
	var late := {"v": a.VERSION, "records": {"open": ["four"]}, "run": {"when": a.when + 99, "state": Rules.new_run(9, CREW), "playtime": 0.0, "level": 1, "carry": "", "over": false, "near": {}, "suits": []}}
	Mail.write(Mail.folder + Mail.IN, var_to_bytes(late).compress(FileAccess.COMPRESSION_GZIP))
	a._listen()
	same([a.state.health, "four" in a.open], [health - 6, true], "A run is never swapped while it is played")

	# A newer game's save is left alone, and not written over.
	DirAccess.remove_absolute(Mail.folder + Mail.OUT)
	late.v = a.VERSION + 1
	late.records.open = ["five"]
	Mail.write(Mail.folder + Mail.IN, var_to_bytes(late).compress(FileAccess.COMPRESSION_GZIP))
	a._listen()
	a.open.append("six")
	a.share()
	same(["five" in a.open, FileAccess.file_exists(Mail.folder + Mail.OUT)], [false, false], "A newer save is left alone")
	Mail.write(Mail.folder + Mail.IN, PackedByteArray([1, 2, 3]))
	a._listen()
	await _close(a)

	# A save from before this version, which had no time in it.
	_use("c")
	var old := FileAccess.open(Mail.folder + "run.dat", FileAccess.WRITE)
	old.store_var({"v": 3, "state": Rules.new_run(3, CREW), "muted": false, "vibrate": true, "seen": true, "runs": 4})
	old.close()
	var c := await _open("c")
	same([c.can_resume(), c.runs, c.when > 1e9], [true, 4, true], "An older save still opens")
	await _close(c)

	_clear()
	print("All save checks passed." if failed == 0 else "%d checks failed." % failed)
	quit(1 if failed else 0)
