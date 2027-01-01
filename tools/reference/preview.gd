extends SceneTree
## Pack portable previews from the project's existing --stills captures.
func _initialize() -> void:
    var path := ProjectSettings.globalize_path("res://tools/reference/")
    var guide: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "guide.json"))
    for site_id in guide.sites:
        var site:Dictionary=guide.sites[site_id]
        var names:=[]
        for shot in site.shots:
            names.append_array(shot.stills.keys())
        for extra in site.get("exteriors",{}):names.append(site_id+"_"+extra)
        for key in names:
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
