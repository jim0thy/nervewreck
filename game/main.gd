extends Control
## The whole game: which screen a run is on, records, unlocks and saving.

const SAVE := "user://run.dat"
const VERSION := 3 ## of a saved run
const SAVED := ["runs", "playtime", "level", "best", "open", "carry", "seen", "over", "welded"] ## kept between runs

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
var _told := false # one notice for a new record is enough
var _last_touch := 0.0
var _safe := Rect2()

@onready var fight: Control = $Fight
@onready var map: Control = $Map
@onready var sheet: Control = $Sheet
@onready var title: Control = $Title
@onready var toast: Control = $Toast
@onready var moment: Control = $Moment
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
		Sounds.buzz(60, 0.4)
		show_run(s)
		if s.status == "play":
			await get_tree().process_frame # the fight lays itself out first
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
		fight.show_run(saved.state)
	else:
		fight.show_run(Rules.new_run(1, ["Marine", "Medic", "Engineer"])) # there is always a run to ask about, even before the first
	title.ready_to_play.connect(func() -> void:
		seen = true
		save())
	title.start(seen)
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
	for part: Control in [fight, map, title, sheet, moment, toast]:
		part.fit(safe)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_last_touch = Time.get_ticks_msec()


# The run

func begin(crew: Array) -> void:
	runs += 1
	playtime = 0
	fresh = []
	_told = false
	started = true
	over = false
	var s := Rules.new_run(randi(), crew, level, open, carry)
	carry = ""
	show_run(s)


## Moves to a new state of the run, and the screen it is waiting on.
func show_run(s: Dictionary) -> void:
	fight.show_run(s)
	_go()


## The title screen. The run stays as it is until it is picked up again.
func home() -> void:
	fight.hide()
	map.hide()
	title.crew = state.crew if can_resume() else ["Marine", "Medic", "Engineer"]
	panels.home()


func can_resume() -> bool:
	return started and not over


func _go() -> void:
	title.hide()
	_progress()
	save()
	map.visible = state.status == "map"
	fight.visible = not map.visible
	match state.status:
		"map": map.open(state)
		"play": pass
		"won", "lost":
			Sounds.play(state.status)
			panels.finish()
		"shop": panels.trader()
		_: panels.choose()


## Records and unlocks.
func _progress() -> void:
	if not started:
		return
	var st: Dictionary = state.stats
	if st.best > best.hit:
		if best.hit and not _told:
			_told = true
			toast.add("", "New biggest hit", "%d with %s" % [st.best, st.bestName])
		best.hit = st.best
		best.name = st.bestName
	best.chain = maxi(best.chain, st.chain)
	for u: Dictionary in Data.UNLOCKS:
		if not u.id in open and Rules.earned(state, u.id):
			open.append(u.id)
			fresh.append(u.id)
			toast.add(u.id, "Unlocked: " + Words.prize(u.id).name, "It can turn up from your next run.")


## The heart runs on its own clock; the picture, sound and vibration all follow it.
func _beat() -> void:
	while is_inside_tree():
		if OS.has_feature("mobile") and _safe_area() != _safe: # the side bar can move without the size changing
			_fit_phone()
		var panic: int = title.fear if title.visible else state.panic
		var gap := Music.to_beat(60.0 / minf(155, 50 + panic))
		if title.visible:
			title.beat()
			Sounds.beat(panic, gap)
		elif not fight.gauge.flat:
			fight.beat()
			Sounds.beat(panic, gap)
			if Time.get_ticks_msec() - _last_touch < 30000: # idle time is not counted
				playtime += gap
		await get_tree().create_timer(gap).timeout


## The music for where the run is. In a fight it builds with panic, as the room does.
func _score() -> void:
	if title.visible:
		Music.play("map")
		return
	if not started or map.visible or state.status in ["won", "lost"]:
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
	_score()
	fight.locked = sheet.visible or title.visible
	title.covered = sheet.visible
	$Swirl.visible = not title.visible
	if fight.state:
		$Swirl.mood = 1 if map.visible else Rules.curve(fight.state.panic)


# Saving. The run is saved after every move, so it can be left at any time.

func save() -> void:
	var data := {"muted": Sounds.muted, "vibrate": Sounds.vibrate, "quiet": Music.muted}
	if started:
		data.merge({"v": VERSION, "state": state})
	for key: String in SAVED:
		data[key] = get(key)
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_var(data)


func _load() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var data: Variant = FileAccess.open(SAVE, FileAccess.READ).get_var()
	return data if data is Dictionary else {}
