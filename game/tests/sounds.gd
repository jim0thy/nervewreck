extends SceneTree
## Plays the music and sounds far harder than a fight does, to check that the game stays open:
##   godot --headless --fixed-fps 60 --path game -s tests/sounds.gd -- 20
## The number is how many seconds to go on for. A crash here is a matter of luck, so run several
## at once. See the top of music.gd for what used to go wrong.

var failed := 0
var frames := 0
var music: Node
var sounds: Node
var ids: Array


func _initialize() -> void:
	music = root.get_node("Music")
	sounds = root.get_node("Sounds")
	ids = sounds.VARIED
	_check.call_deferred()


func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failed += 1
		printerr("%s:\n  got    %s\n  wanted %s" % [what, got, want])


## In hundredths.
func _level(bus: String) -> int:
	return roundi(100 * AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus)))


func _check() -> void:
	await process_frame
	# At rest, a fight's layers are at the levels in MIX, and all of them are playing in step.
	for i in 600:
		music.play("bed1", "pulse1", 5)
		await process_frame
	same(["bed1", "pulse1", "chase", "dread", "bed2"].map(_level), [60, 70, 70, 85, 0], "The layers at x5")
	same(["bed1", "pulse1", "chase", "dread", "bed2"].map(func(id: String) -> bool: return music._players[id].playing), [true, true, true, true, false], "What is playing")
	for i in 600:
		music.play("map")
		await process_frame
	same(["bed1", "dread", "map"].map(_level), [0, 0, 100], "Fades to the map")
	same(music._players.bed1.playing, false, "A faded piece stops")

	for i in 9:
		sounds.play("won", 0.5)
	same(sounds._voices.won.size(), sounds.VOICES, "Voices of one sound")
	sounds.dead_air(0.1)
	same(sounds._voices.won.any(func(p: AudioStreamPlayer) -> bool: return p.playing), false, "Dead air")
	same(sounds._voices.ship[0].playing, true, "The ship hums on")

	var args := OS.get_cmdline_user_args()
	var until := Time.get_ticks_msec() + 1000 * int(args[0] if args else "20")
	while Time.get_ticks_msec() < until:
		_hammer()
		await process_frame
	print("%d frames. " % frames + ("All sound checks passed." if failed == 0 else "%d checks failed." % failed))
	quit(1 if failed else 0)


func _hammer() -> void:
	frames += 1
	var beds := ["bed1", "bed2", "bed3", "matron", "choir", "captain"]
	music.play(beds[frames / 400 % beds.size()], "pulse%d" % (1 + frames / 700 % 3), [1, 2, 3, 5][frames / 90 % 4])
	if frames % 8 == 0:
		sounds.play(ids.pick_random(), randf_range(0.2, 1.0))
	if frames % 30 == 0:
		sounds.beat(randi_range(60, 100), 0.5)
	if frames % 50 == 0:
		sounds.shot(randf())
	if frames % 3000 == 0:
		sounds.dead_air(0.2)
