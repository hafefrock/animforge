extends RefCounted
class_name AnimForgeProject

const CURRENT_FORMAT_VERSION := 1
const AUTOSAVE_PATH := "user://animforge_autosave.json"

func new_document() -> Dictionary:
	return {
		"format_version": CURRENT_FORMAT_VERSION,
		"project": {
			"name": "untitled",
			"width": 1280,
			"height": 720,
			"fps": 30,
			"duration": 12.0
		},
		"assets": [],
		"tracks": [
			_track("camera", "camera"),
			_track("object", "object / walk"),
			_track("background", "background"),
			_track("dialog", "dialog")
		],
		"markers": []
	}

func _track(track_id: String, track_name: String) -> Dictionary:
	return {
		"id": track_id,
		"name": track_name,
		"type": track_id,
		"locked": false,
		"hidden": false,
		"keyframes": []
	}

func validate_document(document: Dictionary) -> Dictionary:
	if not document.has("format_version") or int(document["format_version"]) != CURRENT_FORMAT_VERSION:
		return {"ok": false, "error": "Unsupported format_version"}
	if not document.has("project") or not document["project"] is Dictionary:
		return {"ok": false, "error": "Missing project metadata"}
	var metadata: Dictionary = document["project"]
	for key in ["name", "width", "height", "fps", "duration"]:
		if not metadata.has(key):
			return {"ok": false, "error": "Missing project.%s" % key}
	if int(metadata["width"]) <= 0 or int(metadata["height"]) <= 0:
		return {"ok": false, "error": "Canvas dimensions must be positive"}
	if int(metadata["fps"]) <= 0 or float(metadata["duration"]) <= 0.0:
		return {"ok": false, "error": "FPS and duration must be positive"}
	for collection_name in ["assets", "tracks", "markers"]:
		if not document.has(collection_name) or not document[collection_name] is Array:
			return {"ok": false, "error": "%s must be an array" % collection_name}
	for asset_variant in document["assets"]:
		if not asset_variant is Dictionary:
			return {"ok": false, "error": "Each asset must be an object"}
		var asset: Dictionary = asset_variant
		if asset.has("path") and str(asset["path"]).begins_with("/"):
			return {"ok": false, "error": "Asset paths must be relative"}
	for track_variant in document["tracks"]:
		if not track_variant is Dictionary:
			return {"ok": false, "error": "Each track must be an object"}
		var track: Dictionary = track_variant
		for key in ["id", "name", "type", "keyframes"]:
			if not track.has(key):
				return {"ok": false, "error": "Track missing %s" % key}
		if not track["keyframes"] is Array:
			return {"ok": false, "error": "Track keyframes must be an array"}
	return {"ok": true, "error": ""}

func migrate_document(document: Dictionary) -> Dictionary:
	var migrated := document.duplicate(true)
	if not migrated.has("format_version"):
		migrated["format_version"] = CURRENT_FORMAT_VERSION
	if not migrated.has("assets"):
		migrated["assets"] = []
	if not migrated.has("tracks"):
		migrated["tracks"] = []
	if not migrated.has("markers"):
		migrated["markers"] = []
	return migrated

func save_document(path: String, document: Dictionary) -> Dictionary:
	var validation := validate_document(document)
	if not bool(validation["ok"]):
		return validation
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "Cannot open project path for writing"}
	file.store_string(JSON.stringify(document, "\t"))
	file.close()
	return {"ok": true, "error": "", "path": path}

func load_document(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Project file does not exist"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Cannot open project file"}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "error": "Project JSON root must be an object"}
	var migrated := migrate_document(parsed)
	var validation := validate_document(migrated)
	if not bool(validation["ok"]):
		return validation
	return {"ok": true, "error": "", "document": migrated, "path": path}

func autosave(document: Dictionary) -> Dictionary:
	return save_document(AUTOSAVE_PATH, document)
