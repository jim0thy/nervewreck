extends Control
## The whole game: which screen a run is on, records, unlocks and saving.

const SAVE := "run.dat"
const VERSION := 3 ## of a saved run
const SAVED := ["runs", "playtime", "level", "best", "open", "carry", "seen", "over", "welded", "found", "near", "taught", "today", "fast", "suits", "heard", "guided", "when"] ## kept between runs
const RECORDS := ["runs", "best", "open", "seen", "welded", "found", "taught", "today", "heard"] ## of all of a player's devices together
const RUN := ["playtime", "level", "carry", "over", "near", "suits", "when"] ## go with the run, from whichever device played last

var state: Dictionary:
	get: return fight.true_state()
var started := false
var runs := 0
var playtime := 0.0
var level := 1
var best := {"hit": 0, "name": "", "chain": 0}
var open: Array = [] ## the prizes earned so far, which stay earned between runs
var carry := "" ## what the last run left for the next one
var seen := false ## the opening has played
var over := false ## the run is finished with, so there is nothing to go back to
var welded: Array = [] ## every kind of weld made so far, in any run
var fresh: Array = [] ## earned in this run
var found: Array = [] ## every card, relic, upgrade and threat met so far, in any run
var near := {} ## how close this run has come to each goal
var taught := false ## the first fight is done
var today := {"day": 0, "best": 0, "tries": 0} ## how the shared ship went
var fast: bool:
	get: return Look.fast
	set(to): Look.fast = to
var suits: Array:
	get: return Look.worn
	set(to): Look.worn = to
var heard: Array: ## what the mission commander has taught already, each of it once
	get: return guide.heard
	set(to): guide.heard = to
var guided: bool: ## he may speak up
	get: return guide.on
	set(to): guide.on = to
var when := 0.0 ## the run last changed, in seconds since 1970
var _was := 0 # the run as it was then
var _loaded := false
var _news := {} # from iCloud, for when nothing is in the way
var _told := false # one notice for a new record is enough
var _last_touch := 0.0
var _safe := Rect2()

@onready var fight: Control = $Fight
@onready var map: Control = $Map
@onready var sheet: Control = $Sheet
@onready var prizes: Control = $Prizes
@onready var title: Control = $Title
@onready var guide: Control = $Guide
@onready var toast: Control = $Toast
@onready var moment: Control = $Moment
@onready var wipe: Control = $Wipe
@onready var panels: Node = $Panels


func _ready() -> void:
	theme = Look.theme()
	Look.still = DisplayServer.accessibility_should_reduce_animation() == 1
	fight.playback.gone = $Gone
	# In a fight the strip sits over the crew, clear of the threats' next attacks.
	toast.place = func() -> float: return fight.gauge.global_position.y if state.status == "play" else 0.0
	fight.moved.connect(func() -> void:
		_progress()
		save())
	fight.over.connect(_go)
	fight.menu_pressed.connect(panels.menu)
	fight.deck_pressed.connect(func() -> void: panels.deck("Keep playing", func() -> void: pass))
	map.menu_pressed.connect(panels.menu)
	map.entered.connect(func(lane: int) -> void:
		var s := Rules.enter(state, lane)
		Sounds.play("signal" if s.status == "signal" else "scrap" if s.status == "shop" else "door")
		Sounds.feel("gain")
		await wipe.cross(show_run.bind(s))
		if s.status == "play" and is_same(state, s):
			fight.announce()
			if Rules.room(s).type == "bridge":
				Sounds.play(s.threats[0].id))
	get_viewport().size_changed.connect(_fit_phone)
	resized.connect(_fit_phone)
	_fit_phone()

	await get_tree().process_frame # the containers lay themselves out first
	var saved := _load()
	if saved:
		for key: String in SAVED:
			set(key, saved.get(key, get(key)))
		Sounds.muted = saved.muted
		Sounds.vibrate = saved.vibrate
		Music.muted = saved.get("quiet", false)
	if saved.get("v") == VERSION: # a run from an older version can't go on, but its records stay
		started = true
		fight.show_run(_filled(saved.state))
	else:
		fight.show_run(Rules.new_run(1, ["Marine", "Medic", "Engineer"])) # there is always a run to ask about, even before the first
	_was = _run_now()
	_loaded = true
	title.ready_to_play.connect(func() -> void:
		seen = true
		save())
	title.start(seen)
	_listen()
	home()
	_beat()


## The part of the screen that nothing covers: no notch, home bar or side bar. A foldable
## phone changes it, and the size of the screen, while the game runs.
func _safe_area() -> Rect2:
	var all := Rect2(Vector2.ZERO, size)
	if not OS.has_feature("mobile"):
		return all
	var scale_down := size.y / DisplayServer.window_get_size().y
	var safe := Rect2(DisplayServer.get_display_safe_area())
	return Rect2(safe.position * scale_down, safe.size * scale_down).intersection(all)


func _fit_phone() -> void:
	fit(_safe_area())


## Pictures and panels run to every edge. Words, cards and buttons stay inside the safe area.
func fit(safe: Rect2) -> void:
	_safe = safe
	for part: Control in [fight, map, title, prizes, sheet, guide, moment, toast, wipe, $Gone]:
		part.fit(safe)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_last_touch = Time.get_ticks_msec()


# The run

func begin(crew: Array, title_ := "") -> void:
	var with := carry
	carry = ""
	_start(Rules.new_run(randi(), crew, level, open, with), title_)


## The ship that everyone gets today. What you would carry into your own next run stays put.
func begin_daily() -> void:
	if today.day != day():
		today = {"day": day(), "best": 0, "tries": 0}
	today.tries += 1
	_start(Rules.daily(day()))


## Days since 1970, the same number everywhere at once.
func day() -> int:
	return int(Time.get_unix_time_from_system()) / 86400


func _start(s: Dictionary, title_ := "") -> void:
	runs += 1
	playtime = 0
	fresh = []
	near = {}
	_told = false
	started = true
	over = false
	travel(s, title_ if title_ else Data.DECKS[0].name, "Deck 1 of %d" % Data.DECKS.size())


## The first fight, before there is a crew to pick or a map to read.
func learn() -> void:
	travel(Rules.lesson(), "Hold on", "Your first fight")


## The same as show_run, by way of a wipe across the screen. A title stops it halfway.
func travel(s: Dictionary, title_ := "", words := "") -> void:
	wipe.cross(show_run.bind(s), title_, words)


## Moves to a new state of the run, and the screen it is waiting on.
func show_run(s: Dictionary) -> void:
	fight.show_run(s)
	_go()


## The title screen. The run stays as it is until it is picked up again.
func home() -> void:
	if title.visible:
		_at_home()
	else:
		wipe.cross(_at_home)


func _at_home() -> void:
	fight.hide()
	map.hide()
	prizes.close()
	title.crew = state.crew if can_resume() else ["Marine", "Medic", "Engineer"]
	panels.home()


func can_resume() -> bool:
	return started and not over


func _go() -> void:
	title.hide()
	if not started or state.status in ["map", "play", "won", "lost"]:
		prizes.close()
	_progress()
	save()
	share()
	map.visible = state.status == "map"
	fight.visible = not map.visible
	if state.lesson and state.status != "play":
		taught = true
		save()
		panels.taught()
		return
	match state.status:
		"map": map.open(state)
		"play": pass
		"won", "lost":
			Sounds.play(state.status)
			if state.daily and state.daily == today.day:
				today.best = maxi(today.best, Rules.total(state))
				save()
			panels.finish()
		"shop": panels.trader()
		_: panels.choose()


## Records and unlocks.
func _progress() -> void:
	if not started or state.lesson:
		return
	_meet(state.cards.map(Data.plain) + state.relics + state.upgrades + state.threats.map(func(t: Dictionary) -> String: return t.id))
	var st: Dictionary = state.stats
	if st.best > best.hit:
		if best.hit and not _told:
			_told = true
			toast.add("", "New biggest hit", "%d with %s" % [st.best, st.bestName])
		best.hit = st.best
		best.name = st.bestName
	best.chain = maxi(best.chain, st.chain)
	for u: Dictionary in Data.UNLOCKS:
		near[u.id] = maxi(near.get(u.id, 0), Rules.count(state, u.stat))
		if not u.id in open and near[u.id] >= u.need:
			open.append(u.id)
			fresh.append(u.id)
			if not state.status in ["won", "lost"]: # the report of the run says it as well
				toast.add(u.id, "Unlocked: " + Words.prize(u.id).name, Words.use(u.id))


func _meet(ids: Array) -> void:
	for id: String in ids:
		if not id in found:
			found.append(id)


## The goals on show: not reached yet, and not waiting for another one. The nearest come first.
func goals() -> Array:
	var left := Data.UNLOCKS.filter(func(u: Dictionary) -> bool: return not u.id in open and (not u.has("after") or u.after in open))
	var how := func(u: Dictionary) -> float: return near.get(u.id, 0) / float(u.need) + (0.001 if u.need > 1 else 0.0)
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return how.call(a) > how.call(b))
	return left


## The heart runs on its own clock; the picture, sound and vibration all follow it.
func _beat() -> void:
	while is_inside_tree():
		if OS.has_feature("mobile") and _safe_area() != _safe: # the side bar can move without the size changing
			_fit_phone()
		_listen()
		var panic: int = title.fear if title.visible else state.panic
		var gap := Music.to_beat(60.0 / minf(155, 50 + panic))
		if guide.up: # everything waits, the heart as well
			pass
		elif title.visible:
			title.beat()
			Sounds.beat(panic, gap)
		elif not fight.gauge.flat:
			fight.beat()
			Sounds.beat(panic, gap)
			if Time.get_ticks_msec() - _last_touch < 30000: # idle time is not counted
				playtime += gap
		await get_tree().create_timer(gap, true, false, true).timeout


## The music for where the run is. In a fight it builds with panic, as the room does.
func _score() -> void:
	if title.visible:
		Music.play("map")
		return
	if not (started or state.get("lesson", false)) or map.visible or not state.at or state.status in ["won", "lost"]:
		Music.play("map")
		if started:
			Music.warm(["bed%d" % state.floor, "pulse%d" % state.floor, "chase", "dread", Data.DECKS[state.floor - 1].boss])
	elif state.status == "shop":
		Music.play("radio")
	else:
		var boss: bool = Rules.room(state).type == "bridge"
		var fighting: bool = state.status == "play" and not state.last # the last breath is all but silent
		var times := Rules.curve(state.panic) if fighting else 1
		Music.play(Data.DECKS[state.floor - 1].boss if boss and fighting else "bed%d" % state.floor, "pulse%d" % state.floor, maxi(times, 2) if boss and fighting else times)


func _process(_delta: float) -> void:
	if not _loaded:
		return
	_score()
	# Fast is only for watching things happen, never for a break, a weld or the title.
	var watching: bool = fight.playback.busy or sheet.up or prizes.up or (fight.visible and state.status != "play")
	Engine.time_scale = 1.8 if Look.fast and watching and not (title.visible or moment.visible or $Gone.visible) else 1.0
	fight.locked = sheet.up or prizes.up or title.visible or guide.up
	title.covered = sheet.up
	$Swirl.visible = not title.visible
	if fight.state:
		$Swirl.mood = 1 if map.visible else Rules.curve(fight.state.panic)


# Saving. The run is saved after every move, so it can be left at any time.

func save() -> void:
	if not state.lesson and _run_now() != _was:
		_was = _run_now()
		when = Time.get_unix_time_from_system()
	var data := {"muted": Sounds.muted, "vibrate": Sounds.vibrate, "quiet": Music.muted}
	if started and not state.lesson:
		data.merge({"v": VERSION, "state": state})
	for key: String in SAVED:
		data[key] = get(key)
	Cloud.write(Cloud.folder + SAVE, _packed(data))


## As FileAccess.store_var() writes it: the length, then the bytes.
func _packed(data: Dictionary) -> PackedByteArray:
	var bytes := PackedByteArray([0, 0, 0, 0])
	bytes.append_array(var_to_bytes(data))
	bytes.encode_u32(0, bytes.size() - 4)
	return bytes


func _load() -> Dictionary:
	var path := Cloud.folder + SAVE
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = FileAccess.open(path, FileAccess.READ).get_var()
	if not data is Dictionary:
		return {}
	data.merge({"when": float(FileAccess.get_modified_time(path))}) # saved before runs kept their time
	return data


## Fills in what runs saved by an older game don't have.
func _filled(s: Dictionary) -> Dictionary:
	s.merge({"daily": 0, "lesson": false})
	s.stats.merge({"edge": 0, "doors": 0, "where": [], "killer": ""})
	return s


func _run_now() -> int:
	return hash([over, carry, state if started else {}])


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and _loaded:
		save()
		share()


# iCloud. Records from every device add up, and the run is the one played last.

func share() -> void:
	if not (runs or taught) or state.lesson or _news.get("v", 0) > VERSION: # nothing to keep yet, or a newer game's save
		return
	var data := {"v": VERSION, "records": {}, "run": {}}
	for key: String in RECORDS:
		data.records[key] = get(key)
	if started:
		data.run.state = state
		for key: String in RUN:
			data.run[key] = get(key)
	Cloud.send(data)


## Records come in at any time. A run only does on the menu, never in the middle of another.
func _listen() -> void:
	var got := Cloud.receive()
	if got:
		_news = got
		if got.get("v", 0) <= VERSION:
			var mine := {}
			for key: String in RECORDS:
				mine[key] = get(key)
			var all := Cloud.merge(mine, got.records)
			for key: String in RECORDS:
				set(key, all[key])
			save()
			if title.visible and not sheet.up and not wipe.busy:
				panels.home()
	var run: Dictionary = _news.get("run", {})
	if _news.get("v", 0) != VERSION or not run.has("state") or not title.visible or sheet.up or wipe.busy:
		return
	_news = {}
	if run.when > when:
		for key: String in RUN:
			set(key, run[key])
		started = true
		fight.show_run(_filled(run.state))
		_was = _run_now()
		save()
		_at_home()
	share()
