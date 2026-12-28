class_name Bar
extends Control
## Panic: your energy, your power and your life, on one bar in five parts.
## Solid is now. Pale is what the card under your finger would do. Stripes are what the threats will add.

var panic := 30
var limit := Book.LIMIT
var then := 30 ## after the card being held
var next := 30 ## after the threats have moved
var guard := 0
var doomed := "" ## who would break
var by_card := false ## and whether the held card is what does it
var tags := 0 ## how much higher Dog Tags make every part
var ice := false
var flat := false
var _shown := 30.0
var _burst := 0.0
var _beat := 1.0


func _process(delta: float) -> void:
	_shown = lerpf(_shown, panic, 1 - exp(-delta * 14))
	_burst = move_toward(_burst, 0, delta * 2.4)
	_beat += delta
	queue_redraw()


func beat() -> void:
	_beat = 0


func burst() -> void:
	_burst = 1.0


## Where on the screen the multiplier you are at is written.
func spot() -> Vector2:
	return global_position + _cell(mini(panic / Book.PART, 4)).get_center()


func _cell(i: int) -> Rect2:
	var k := (size.x - 20) / limit
	return Rect2(10 + i * Book.PART * k, 27, (Book.PART if i < 4 else limit - 80) * k, 40)


func _draw() -> void:
	var hot: Color = Look.mood(panic)[0]
	draw_rect(Rect2(Vector2.ZERO, size), Look.PANEL.lerp(hot, 0.0 if Look.still else _burst * 0.7))
	draw_rect(Rect2(0, 0, size.x, 3), hot)
	Look.text(self, Vector2(12, 14), "Panic", 22, Look.SOFT, Look.LEFT)
	Look.text(self, Vector2(60, 14), str(panic), 28, Color.WHITE, Look.LEFT)
	var blink := Time.get_ticks_msec() % 500 < 300 or Look.still
	if doomed:
		var words := ("This breaks the %s" if by_card else "Next: the %s breaks") % doomed
		var w := Look.measure(words, 22) + 16
		Look.box(self, Rect2(size.x - 10 - w, 4, w, 21), Look.TEXT if blink else Look.RED)
		Look.text(self, Vector2(size.x - 10 - w / 2, 14), words, 22, Look.INK, Look.MIDDLE, 0)
	elif next != then:
		Look.text(self, Vector2(size.x - 12, 14), "Next %s%d" % ["+" if next > then else "−", absi(next - then)], 22, Look.TEXT, Look.RIGHT)
	if guard:
		Look.icon(self, "mark-shell", Vector2(size.x * 0.33, 3), 2.0)
		Look.text(self, Vector2(size.x * 0.33 + 26, 14), "Guard %d" % guard, 22, Look.STEEL, Look.LEFT)

	var k := (size.x - 20) / limit
	var now := minf(_shown, limit)
	for i in 5:
		var cell := _cell(i).grow_individual(-1, 0, -1, 0)
		var shades: Array = Look.MOOD[i]
		draw_rect(cell, Look.INK)
		_fill(cell, 0, now, k, shades[0], shades[0].lightened(0.4), shades[0].darkened(0.3))
		if then > panic:
			_fill(cell, now, then, k, Color(1, 1, 1, 0.75), Color.WHITE, Color(1, 1, 1, 0.6))
		elif then < panic:
			_fill(cell, then, now, k, Color(Look.INK, 0.6), Color(Look.INK, 0.6), Color(Look.INK, 0.6))
		var from := minf(now if then == panic else then, then)
		if next > then or doomed and not by_card:
			_stripes(cell, from, limit if doomed else next, k)
		elif next < then:
			_fill(cell, next, from, k, Color(Look.INK, 0.45), Color(Look.INK, 0.45), Color(Look.INK, 0.45))
		var mine := mini(panic / Book.PART, 4) == i
		var n := (5 if ice and i == 0 else i + 1) + tags
		var big := 22.0
		if mine:
			big = 40 + 26 * sin(_burst * PI) + (0.0 if flat or Look.still else (3 + panic * 0.07) * maxf(0, 1 - _beat / 0.25))
		Look.text(self, cell.get_center(), "×%d" % n, int(big), Color.WHITE if mine else Color(Look.TEXT, 0.55), Look.MIDDLE, 3 if mine else 2)


func _span(cell: Rect2, from: float, to: float, k: float) -> Rect2:
	var a := clampf(10 + from * k, cell.position.x, cell.end.x)
	var b := clampf(10 + to * k, cell.position.x, cell.end.x)
	return Rect2(a, cell.position.y, b - a, cell.size.y)


func _fill(cell: Rect2, from: float, to: float, k: float, colour: Color, top: Color, bottom: Color) -> void:
	var r := _span(cell, from, to, k)
	if r.size.x > 0:
		draw_rect(r, colour)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), top)
		draw_rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 4), bottom)


func _stripes(cell: Rect2, from: float, to: float, k: float) -> void:
	var r := _span(cell, from, to, k)
	if r.size.x <= 0:
		return
	draw_rect(r, Color(Look.RED, 0.35))
	var shift := 0 if Look.still else int(Time.get_ticks_msec() / 90) % 10
	for y in range(0, int(r.size.y), 4):
		var x := r.position.x - fposmod(r.position.x + y - shift, 10)
		while x < r.end.x:
			var a := maxf(x, r.position.x)
			var b := minf(x + 5, r.end.x)
			if b > a:
				draw_rect(Rect2(a, r.position.y + y, b - a, 4), Look.TEXT if doomed else Color("ffc78f"))
			x += 10
