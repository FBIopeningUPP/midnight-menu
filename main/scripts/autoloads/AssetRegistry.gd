extends Node

const MANIFEST_PATH := "res://content_manifest.csv"

var manifest: Dictionary = {}

func _ready() -> void:
	_load_manifest()
	if OS.is_debug_build():
		var pending := get_pending()
		print("AssetRegistry: %d tracked (%d placeholder/missing)" % [manifest.size(), pending.size()])

func _load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return
	var _header := file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 6:
			continue
		manifest[row[0]] = {
			"id": row[0],
			"type": row[1],
			"used_path": row[2],
			"intended_asset": row[3],
			"wave": row[4],
			"status": row[5],
		}

func get_pending() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in manifest.values():
		if item["status"] != "final":
			out.append(item)
	return out
