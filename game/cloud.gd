class_name Cloud
## Saves that follow a player's Apple account. The iPhone app passes them on: ios/icloud.mm
## takes OUT to iCloud and leaves what comes back in IN. Anywhere else both do nothing.

const OUT := "icloud-out.dat"
const IN := "icloud-in.dat"
const MOST := 4 << 20 ## bytes a save may unpack to

static var folder := "user://" ## the checks use another one
static var on := OS.get_name() == "iOS"
static var _sent := PackedByteArray()


## Leaves a save for iCloud, unless it is the one already there.
static func send(data: Dictionary) -> void:
	var bytes := var_to_bytes(data)
	if on and bytes != _sent and write(folder + OUT, bytes.compress(FileAccess.COMPRESSION_GZIP)):
		_sent = bytes


## What has come from iCloud since the last look, or nothing.
static func receive() -> Dictionary:
	if not on or not FileAccess.file_exists(folder + IN):
		return {}
	var bytes := FileAccess.get_file_as_bytes(folder + IN)
	DirAccess.remove_absolute(folder + IN)
	bytes = bytes.decompress_dynamic(MOST, FileAccess.COMPRESSION_GZIP)
	var data: Variant = bytes_to_var(bytes) if bytes else null
	if not data is Dictionary or not data.get("records") is Dictionary:
		return {}
	_sent = bytes
	return data


## Writes the whole file or none of it, so being closed halfway can't spoil a save.
static func write(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file or not file.store_buffer(bytes):
		return false
	file.close()
	return DirAccess.rename_absolute(path + ".new", path) == OK


## The records of two devices as one. Nothing earned on either is lost.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var all := a.duplicate(true)
	for key: String in ["open", "welded", "found", "heard"]:
		for id: Variant in b.get(key, []):
			if not id in all[key]:
				all[key].append(id)
	for key: String in ["seen", "taught"]:
		all[key] = a[key] or b.get(key, false)
	all.runs = maxi(a.runs, b.get("runs", 0))
	var best: Dictionary = b.get("best", {})
	if best.get("hit", 0) > a.best.hit:
		all.best.hit = best.hit
		all.best.name = best.name
	all.best.chain = maxi(a.best.chain, best.get("chain", 0))
	var today: Dictionary = b.get("today", a.today)
	if today.day > a.today.day:
		all.today = today.duplicate()
	elif today.day == a.today.day:
		all.today.best = maxi(a.today.best, today.best)
		all.today.tries = maxi(a.today.tries, today.tries)
	return all
