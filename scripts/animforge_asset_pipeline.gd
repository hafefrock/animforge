extends RefCounted
class_name AnimForgeAssetPipeline

const SUPPORTED_EXTENSIONS := ["png", "jpg", "jpeg", "webp", "svg"]
const IMPORT_DIR := "user://animforge_assets"

func is_supported(path: String) -> bool:
	return path.get_extension().to_lower() in SUPPORTED_EXTENSIONS

func asset_id_for(path: String) -> String:
	var base := path.get_file().get_basename().to_lower().replace(" ", "_")
	return base + "_" + str(abs(path.hash()) % 10000)

func create_asset(path: String, kind: String = "image") -> Dictionary:
	var file_name := path.get_file()
	return {
		"id": asset_id_for(path),
		"name": file_name.get_basename(),
		"kind": kind,
		"path": "assets/" + file_name,
		"source_name": file_name,
		"license": "user-provided / verify license",
		"width": 0,
		"height": 0,
		"filter": "linear",
		"pivot": {"x": 0.5, "y": 0.5},
		"anchor": {"x": 0.5, "y": 0.5},
		"scale": 1.0,
		"clips": []
	}

func import_asset(path: String) -> Dictionary:
	var asset := create_asset(path)
	if not is_supported(path):
		return {"ok": false, "error": "Unsupported asset format"}
	var file_name := path.get_file()
	var target := IMPORT_DIR + "/" + file_name
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return {"ok": false, "error": "Asset could not be read"}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMPORT_DIR))
	var output := FileAccess.open(target, FileAccess.WRITE)
	if output == null:
		return {"ok": false, "error": "Asset storage is not writable"}
	output.store_buffer(bytes)
	output.close()
	asset["storage_uri"] = target
	asset["source_name"] = file_name
	return {"ok": true, "asset": asset}

func slice_sprite_sheet(asset: Dictionary, columns: int, rows: int, clip_name: String = "custom", fps: int = 12) -> Dictionary:
	var result := asset.duplicate(true)
	columns = maxi(columns, 1)
	rows = maxi(rows, 1)
	var frame_count := columns * rows
	var frame_width := int(result.get("width", 0)) / columns if int(result.get("width", 0)) > 0 else 0
	var frame_height := int(result.get("height", 0)) / rows if int(result.get("height", 0)) > 0 else 0
	var frames: Array = []
	for index in frame_count:
		frames.append({
			"index": index,
			"region": {"x": (index % columns) * frame_width, "y": (index / columns) * frame_height, "width": frame_width, "height": frame_height},
			"duration": 1.0 / float(maxi(fps, 1))
		})
	var clip := {"name": clip_name, "fps": maxi(fps, 1), "frames": frames}
	var clips: Array = result.get("clips", []).duplicate(true)
	clips.append(clip)
	result["clips"] = clips
	result["sprite_sheet"] = {"columns": columns, "rows": rows, "frame_count": frame_count}
	return result

func make_procedural_sheet(name: String, columns: int, rows: int, fps: int = 12) -> Dictionary:
	var asset := create_asset(name + ".svg", "procedural_sprite_sheet")
	asset["name"] = name
	asset["source_name"] = "generated grid • code-only"
	asset["license"] = "original procedural code"
	asset["width"] = columns * 64
	asset["height"] = rows * 64
	return slice_sprite_sheet(asset, columns, rows, "custom", fps)

func relink_asset(asset: Dictionary, new_path: String) -> Dictionary:
	var relinked := asset.duplicate(true)
	var file_name := new_path.get_file()
	relinked["path"] = "assets/" + file_name
	relinked["source_name"] = file_name
	return relinked

func find_asset(document: Dictionary, asset_id: String) -> Dictionary:
	for candidate in document.get("assets", []):
		if str(candidate.get("id", "")) == asset_id:
			return candidate
	return {}
