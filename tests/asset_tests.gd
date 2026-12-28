extends RefCounted
## Checks that the imported art, audio, font and theme load.

const FONT := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"
const THEME := "res://assets/art/ui/theme.tres"

var runner: SceneTree


func _init(r: SceneTree) -> void:
	runner = r


func run() -> bool:
	var counts := {}
	var broken: Array[String] = []
	for path in _files("res://assets"):
		var ext := path.get_extension()
		if ext not in ["png", "wav", "ogg", "ttf", "tres", "tscn"]:
			continue
		counts[ext] = int(counts.get(ext, 0)) + 1
		if load(path) == null:
			broken.append(path)
	print("Assets loaded: ", counts)
	runner.assert_eq(broken, [] as Array[String], "all assets load")
	runner.assert_eq(int(counts.get("png", 0)) > 0, true, "art present")
	runner.assert_eq(int(counts.get("wav", 0)) > 0 and int(counts.get("ogg", 0)) > 0, true, "audio present")

	runner.assert_eq(ProjectSettings.get_setting("gui/theme/custom"), THEME, "project theme")
	runner.assert_eq(ProjectSettings.get_setting("gui/theme/custom_font"), FONT, "project font")
	var theme := load(THEME) as Theme
	var font := theme.default_font as FontFile
	runner.assert_eq(font.resource_path, FONT, "theme uses pixel font")
	runner.assert_eq(font.antialiasing, TextServer.FONT_ANTIALIASING_NONE, "font antialiasing off")
	runner.assert_eq(font.hinting, TextServer.HINTING_NONE, "font hinting off")
	runner.assert_eq(font.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED, "font subpixel off")
	runner.assert_eq(font.has_char("灯".unicode_at(0)), true, "font has Chinese glyphs")

	for bus: String in ["Master", "Music", "MusicDuck", "SFX", "Ambience", "UI"]:
		runner.assert_eq(AudioServer.get_bus_index(bus) >= 0, true, "audio bus " + bus)
	for path in _files("res://assets/audio"):
		if path.get_extension() == "ogg":
			runner.assert_eq((load(path) as AudioStreamOggVorbis).loop, true, "loops " + path.get_file())

	runner.assert_eq(FileAccess.file_exists("res://licenses/fusion-pixel-OFL.txt"), true, "font license present")
	runner.assert_eq(FileAccess.file_exists("res://licenses/ORIGINAL-ASSETS.txt"), true, "asset license present")
	return true


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub)))
	return out
