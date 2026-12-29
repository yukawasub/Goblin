extends RefCounted
static var cache: Dictionary = {}

static func texture(key: String) -> Texture2D:
	if cache.has(key): return cache[key]
	var path := "res://assets/ui/engraved/%s.svg" % key
	# Exported builds ship the SVG only as an imported texture, so load it
	# through the resource system first; raw decoding is the dev fallback.
	var imported := load(path) as Texture2D
	if imported != null:
		cache[key] = imported
		return imported
	if not FileAccess.file_exists(path): return null
	var image := Image.new()
	if image.load_svg_from_string(FileAccess.get_file_as_string(path)) != OK or image.is_empty(): return null
	var result := ImageTexture.create_from_image(image)
	cache[key] = result
	return result

static func for_caption(copy: String) -> String:
	for pair in [["守", "guard"], ["集中", "focus"], ["攻撃", "attack"], ["セーブ", "save"], ["ロード", "load"], ["再開", "load"], ["依頼", "dispatch"], ["探索", "explore"], ["ターン", "turn"], ["回想", "gallery"], ["CG", "gallery"], ["キャラクター", "event"], ["巣穴", "home"], ["タイトル", "home"], ["ゲーム開始", "attack"]]:
		if copy.contains(pair[0]): return pair[1]
	return ""
