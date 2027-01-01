extends SceneTree
## Pack portable previews from the project's existing --stills captures.
func _initialize() -> void:
    var path := ProjectSettings.globalize_path("res://tools/reference/")
    var guide: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "guide.json"))
    for site in guide.sites.values():
        for shot in site.shots:
            for key in shot.stills:
                var image := Image.load_from_file(ProjectSettings.globalize_path("res://views/%s.png" % key))
                if image == null or image.is_empty():
                    push_error("Missing capture: " + key)
                    quit(1)
                    return
                if image.get_width() > 1600:
                    image.resize(1600, roundi(1600.0 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
                if image.save_jpg(path + "stills/" + key + ".jpg", 0.90) != OK:
                    quit(1)
                    return
    quit()
