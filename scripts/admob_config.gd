extends RefCounted

const PREFIX:= "block_busters_ads/"
const TEST_APP_ID:= "ca-app-pub-3940256099942544~3347511713"
const TEST_INTERSTITIAL_ID:= "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID:= "ca-app-pub-3940256099942544/5224354917"

static func enabled() -> bool:
    return bool(ProjectSettings.get_setting(PREFIX + "enabled", true))

static func test_mode() -> bool:
    return bool(ProjectSettings.get_setting(PREFIX + "test_mode", true))

static func app_id() -> String:
    return TEST_APP_ID if test_mode() else str(ProjectSettings.get_setting(PREFIX + "android_app_id", "")).strip_edges()

static func unit_id(kind: String) -> String:
    if kind not in ["interstitial", "rewarded"]:
        return ""
    if test_mode():
        return TEST_INTERSTITIAL_ID if kind == "interstitial" else TEST_REWARDED_ID
    return str(ProjectSettings.get_setting(PREFIX + kind + "_unit_id", "")).strip_edges()

static func configuration_error() -> String:
    var app_pattern:= RegEx.create_from_string("^ca-app-pub-[0-9]{16}~[0-9]{10}$")
    var unit_pattern:= RegEx.create_from_string("^ca-app-pub-[0-9]{16}/[0-9]{10}$")
    if not app_pattern.search(app_id()):
        return "Set the Android AdMob App ID in project.godot."
    for kind in ["interstitial", "rewarded"]:
        if not unit_pattern.search(unit_id(kind)):
            return "Set the Android %s ad-unit ID in project.godot." % kind
        if not test_mode() and unit_id(kind).begins_with("ca-app-pub-3940256099942544/"):
            return "Production mode requires your own ad-unit IDs."
    if not test_mode() and app_id() == TEST_APP_ID:
        return "Production mode requires your own AdMob App ID."
    return ""

static func manifest_app_id() -> String:

    return app_id() if configuration_error().is_empty() else TEST_APP_ID
