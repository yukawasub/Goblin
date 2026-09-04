class_name DataStore
extends RefCounted

const GIF_LOADER = preload("res://scripts/gif_loader.gd")

const DEFAULT_PATH := "res://content/game_data.json"

var data: Dictionary = {}
var errors: Array[String] = []
var _maps: Dictionary = {}


func load_from_path(path: String = DEFAULT_PATH) -> bool:
	errors.clear()
	_maps.clear()
	if not FileAccess.file_exists(path):
		errors.append("Data file not found: %s" % path)
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("Unable to open data file: %s" % path)
		return false
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	if parse_error != OK:
		errors.append("JSON parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return false
	if not json.data is Dictionary:
		errors.append("Game data root must be a Dictionary")
		return false
	data = json.data
	_normalize_character_schema()
	_validate()
	return errors.is_empty()


func get_entity(collection: String, entity_id: String) -> Dictionary:
	return _maps.get(collection, {}).get(entity_id, {})


func asset_path(asset_id: String) -> String:
	var asset := get_entity("assets", asset_id)
	if asset.is_empty():
		return ""
	return "res://%s" % String(asset.get("path", ""))


func load_texture(asset_id: String) -> Texture2D:
	var path := asset_path(asset_id)
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	# Read source images directly so a freshly copied prototype can run before
	# Godot has created its project-local .godot import cache.
	var image := Image.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	var extension := path.get_extension().to_lower()
	var error := ERR_FILE_UNRECOGNIZED
	match extension:
		"png": error = image.load_png_from_buffer(bytes)
		"jpg", "jpeg": error = image.load_jpg_from_buffer(bytes)
		"webp": error = image.load_webp_from_buffer(bytes)
		"gif":
			image = GIF_LOADER.load_first_frame(bytes)
			error = OK if image != null else ERR_FILE_CORRUPT
	if error != OK:
		return null
	return ImageTexture.create_from_image(image)


func character_asset_id(character: Dictionary, role: String, fallback := "character_01") -> String:
	var presentation: Dictionary = character.get("presentation", {})
	var nested_key: String = String({
		"imageId": "standingImageId",
		"battleImageId": "battleImageId",
		"damagedBattleImageId": "halfHpImageId",
		"cutinImageId": "cutinImageId",
	}.get(role, role))
	return String(presentation.get(nested_key, character.get(role, fallback)))


func _normalize_character_schema() -> void:
	for index in range(data.get("characters", []).size()):
		var character: Dictionary = data.characters[index]
		var presentation: Dictionary = character.get("presentation", {})
		if presentation.is_empty():
			presentation = {
				"standingImageId": character.get("imageId", "character_01"),
				"battleImageId": character.get("battleImageId", character.get("imageId", "character_01")),
				"halfHpImageId": character.get("damagedBattleImageId", character.get("battleImageId", "")),
				"cutinImageId": character.get("cutinImageId", "cutin_01"),
			}
			character["presentation"] = presentation
		character["imageId"] = presentation.get("standingImageId", "character_01")
		character["battleImageId"] = presentation.get("battleImageId", character.imageId)
		character["damagedBattleImageId"] = presentation.get("halfHpImageId", "")
		character["cutinImageId"] = presentation.get("cutinImageId", "cutin_01")
		if not character.has("eventScenes"):
			character["eventScenes"] = []
		if not character.has("encounter"):
			character["encounter"] = {"enabled": false, "stageId": "", "condition": {}, "eventId": "", "battleId": ""}
		data.characters[index] = character


func _validate() -> void:
	var required := ["meta", "settings", "assets", "characters", "events", "stages", "items", "abilities", "goblinUnits", "battles", "rooms", "unitGenerationEvents"]
	for key in required:
		if not data.has(key):
			errors.append("Missing required key: %s" % key)
	for collection in ["assets", "characters", "events", "stages", "items", "abilities", "goblinUnits", "battles", "rooms", "unitGenerationEvents"]:
		var values = data.get(collection, [])
		if not values is Array:
			errors.append("Collection must be an Array: %s" % collection)
			continue
		var map: Dictionary = {}
		for item in values:
			if not item is Dictionary:
				errors.append("%s contains a non-Dictionary item" % collection)
				continue
			var entity_id := String(item.get("id", ""))
			if entity_id.is_empty():
				errors.append("%s contains an item without id" % collection)
			elif map.has(entity_id):
				errors.append("Duplicate id in %s: %s" % [collection, entity_id])
			else:
				map[entity_id] = item
		_maps[collection] = map
	_validate_references()


func _validate_references() -> void:
	for character in data.get("characters", []):
		for field in ["imageId", "battleImageId", "damagedBattleImageId", "cutinImageId"]:
			_validate_ref("assets", character_asset_id(character, field, ""), "characters.%s.presentation.%s" % [character.get("id", "?"), field], true)
		for scene in character.get("eventScenes", []):
			_validate_ref("assets", String(scene.get("eventImageId", "")), "characters.%s.eventScenes.eventImageId" % character.get("id", "?"), true)
			for line in scene.get("lines", []):
				_validate_ref("assets", String(line.get("speakerImageId", "")), "characters.%s.eventScenes.lines.speakerImageId" % character.get("id", "?"), true)
		for ability_id in character.get("abilityIds", []):
			_validate_ref("abilities", String(ability_id), "characters.%s.abilityIds" % character.get("id", "?"), false)
		var hara_generation: Dictionary = character.get("haraGeneration", {})
		if not hara_generation.is_empty():
			_validate_ref("events", String(hara_generation.get("maxEventId", "")), "characters.%s.haraGeneration.maxEventId" % character.get("id", "?"), false)
	for event_item in data.get("events", []):
		for node in event_item.get("nodes", []):
			_validate_ref("assets", String(node.get("eventCgId", "")), "events.%s.eventCgId" % event_item.get("id", "?"), true)
			_validate_ref("assets", String(node.get("speakerImageId", "")), "events.%s.speakerImageId" % event_item.get("id", "?"), true)
	_validate_ref("assets", String(data.get("settings", {}).get("worldMapImageId", "")), "settings.worldMapImageId", true)
	_validate_ref("assets", String(data.get("settings", {}).get("hideoutBackgroundImageId", "")), "settings.hideoutBackgroundImageId", true)
	_validate_ref("characters", String(data.get("settings", {}).get("clearCharacterId", "")), "settings.clearCharacterId", false)
	_validate_ref("events", String(data.get("settings", {}).get("endingEventId", "")), "settings.endingEventId", false)
	_validate_ref("events", String(data.get("settings", {}).get("allHaraMaxEndingEventId", "")), "settings.allHaraMaxEndingEventId", false)
	for stage in data.get("stages", []):
		_validate_ref("assets", String(stage.get("mapImageId", "")), "stages.%s.mapImageId" % stage.get("id", "?"), false)
		for image_id in stage.get("progressImageIds", []):
			_validate_ref("assets", String(image_id), "stages.%s.progressImageIds" % stage.get("id", "?"), false)
		_validate_ref("events", String(stage.get("endingEventId", "")), "stages.%s.endingEventId" % stage.get("id", "?"), true)
		_validate_ref("events", String(stage.get("allHaraMaxEndingEventId", "")), "stages.%s.allHaraMaxEndingEventId" % stage.get("id", "?"), true)
	for unit in data.get("goblinUnits", []):
		if float(unit.get("hpPerGoblin", 0)) <= 0.0:
			errors.append("hpPerGoblin must be greater than zero: %s" % unit.get("id", "?"))
		if float(unit.get("attackPerGoblin", 0)) <= 0.0:
			errors.append("attackPerGoblin must be greater than zero: %s" % unit.get("id", "?"))
		for ability_id in unit.get("abilityIds", []):
			_validate_ref("abilities", String(ability_id), "goblinUnits.%s.abilityIds" % unit.get("id", "?"), false)
	for battle in data.get("battles", []):
		_validate_ref("characters", String(battle.get("enemyCharacterId", "")), "battles.%s.enemyCharacterId" % battle.get("id", "?"), false)
		_validate_ref("assets", String(battle.get("backgroundImageId", "")), "battles.%s.backgroundImageId" % battle.get("id", "?"), true)
	for generation in data.get("unitGenerationEvents", []):
		_validate_ref("characters", String(generation.get("sourceCharacterId", "")), "unitGenerationEvents.%s.sourceCharacterId" % generation.get("id", "?"), false)
		_validate_ref("goblinUnits", String(generation.get("unitId", "")), "unitGenerationEvents.%s.unitId" % generation.get("id", "?"), false)


func _validate_ref(collection: String, entity_id: String, path: String, optional: bool) -> void:
	if entity_id.is_empty() and optional:
		return
	if not _maps.get(collection, {}).has(entity_id):
		errors.append("Unresolved reference at %s: %s" % [path, entity_id])
