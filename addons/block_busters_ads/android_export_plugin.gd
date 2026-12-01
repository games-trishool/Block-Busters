@tool
extends EditorExportPlugin
const Config = preload("res://scripts/admob_config.gd")
const SDK_PATH:= "res://addons/block_busters_ads/bin/"
func _get_name() -> String:
    return "BlockBustersAdMobAndroid"
func _supports_platform(platform: EditorExportPlatform) -> bool:
    return platform is EditorExportPlatformAndroid and Config.enabled()
func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
    var variant:= "debug" if debug else "release"
    return PackedStringArray([SDK_PATH + "poing-godot-admob-core-%s.aar" % variant, SDK_PATH + "poing-godot-admob-ads-%s.aar" % variant])
func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
    return PackedStringArray(["com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0", "androidx.constraintlayout:constraintlayout:2.2.0"])
func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
    return "<meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"%s\" />" % Config.manifest_app_id()
func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
    if not features.has("android") or not Config.enabled():
        return
    var error:= Config.configuration_error()
    if not error.is_empty():
        push_error("Android ads: " + error)
    if not get_option("gradle_build/use_gradle_build"):
        push_error("Android ads require Use Gradle Build in the export preset.")

    var gradle_path:= "res://android/build/build.gradle"
    if not FileAccess.file_exists(gradle_path):
        return
    var content:= FileAccess.get_file_as_string(gradle_path)
    if content.contains("// Block Busters AdMob Next-Gen SDK"):
        return
    content += "\n// Block Busters AdMob Next-Gen SDK\nconfigurations.configureEach {\n    exclude group: \"com.google.android.gms\", module: \"play-services-ads\"\n    exclude group: \"com.google.android.gms\", module: \"play-services-ads-lite\"\n    resolutionStrategy.force \"androidx.browser:browser:1.8.0\"\n}\n"
    var file:= FileAccess.open(gradle_path, FileAccess.WRITE)
    if file:
        file.store_string(content)
