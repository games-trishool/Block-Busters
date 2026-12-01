@tool
extends EditorPlugin
const Exporter = preload("res://addons/block_busters_ads/android_export_plugin.gd")
var _exporter: EditorExportPlugin
func _enter_tree() -> void:
    _exporter = Exporter.new()
    add_export_plugin(_exporter)
func _exit_tree() -> void:
    remove_export_plugin(_exporter)
