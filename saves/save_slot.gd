extends RefCounted

const PROGRESS := preload("res://saves/progress.gd")
const MAGIC := 0x4D564953
const MAX_BYTES := 8 * 1024 * 1024
var paths: Array[String]
var current := -1
var sequence := 0
var recovered := false
var damaged := false

func _init(base_path := "user://moonveil") -> void:
	paths = [base_path + ".sav", base_path + ".bak"]

# Each write replaces only the older generation. A torn write or a full disk
# leaves the last verified file available, even if the process exits mid-save.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 12 or file.get_length() > MAX_BYTES + 12:
		return {}
	if file.get_32() != MAGIC:
		return {}
	var length := file.get_32()
	var checksum := file.get_32()
	if length != file.get_length() - 12 or length == 0:
		return {}
	var payload := file.get_buffer(length)
	if (hash(payload) & 0xffffffff) != checksum:
		return {}
	# bytes_to_var never instantiates objects from save data.
	var data = bytes_to_var(payload)
	if not PROGRESS.valid(data) or not data.get("sequence") is int or data.sequence <= 0:
		return {}
	return data

func read_latest() -> Dictionary:
	current = -1
	sequence = 0
	damaged = false
	var latest := {}
	for i in range(paths.size()):
		var entry := _read(paths[i])
		if entry.is_empty():
			if FileAccess.file_exists(paths[i]):
				damaged = true
		elif entry.sequence > sequence:
			current = i
			latest = entry
			sequence = entry.sequence
	recovered = damaged and current != -1
	return latest

func write(data: Dictionary) -> Error:
	if not PROGRESS.valid(data):
		return ERR_INVALID_DATA
	if current == -1:
		read_latest()
	var next := 1 if current == 0 else 0
	data.sequence = sequence + 1
	var payload := var_to_bytes(data)
	if payload.is_empty() or payload.size() > MAX_BYTES:
		return ERR_INVALID_DATA
	var file := FileAccess.open(paths[next], FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_32(MAGIC)
	file.store_32(payload.size())
	file.store_32(hash(payload) & 0xffffffff)
	file.store_buffer(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	var check := _read(paths[next])
	if check.get("sequence", -1) != sequence + 1:
		return ERR_FILE_CANT_WRITE
	current = next
	sequence += 1
	damaged = false
	recovered = false
	return OK

