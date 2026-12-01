extends Control


const DESIGN_SIZE:= Vector2(1024, 1536)
const MIN_SCREEN_HEIGHT:= 1800.0
const TITLE_FONT = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
const TEXT_FONT = preload("res://assets/fonts/DejaVuSans.ttf")
const CYAN:= Color("a1f1ff")
const CrystalSurface = preload("res://scripts/crystal_surface.gd")
var _app: Node
var crystal_grid: GridContainer
var _last_viewport:= Vector2.ZERO
var _header: Control
var _tagline: Label

func configure(app: Node) -> void:
    _app = app
    name = "HomeScreen"
    size = DESIGN_SIZE
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    _build_header()
    _build_title()
    _build_board()
    _build_statistics()
    _build_actions()
    fit_viewport(_app.get_viewport_rect().size, _app.position)

func fit_viewport(viewport: Vector2, app_position: Vector2) -> void:
    var factor:= minf(viewport.x / DESIGN_SIZE.x, viewport.y / MIN_SCREEN_HEIGHT)
    scale = Vector2.ONE * factor
    size = Vector2(DESIGN_SIZE.x, viewport.y / factor)


    position = Vector2((viewport.x - size.x * factor) * 0.5, 0) - app_position
    if viewport != _last_viewport:
        _layout_sections(viewport, factor)
    _last_viewport = viewport

func _layout_sections(viewport: Vector2, factor: float) -> void:
    var stats_y:= size.y - 660.0
    get_node("PersonalBestCard").position.y = stats_y
    get_node("RunsPlayedCard").position.y = stats_y
    get_node("LetsPlayButton").position.y = size.y - 419.65
    get_node("HelpOrnament").position.y = size.y - 148.0
    get_node("HowToPlayLink").position.y = size.y - 176.0
    var board:= get_node("ShowcaseBoard") as Control
    var tagline_end:= _tagline.position.y + _tagline.size.y
    var bounds:= CrystalSurface.visual_bounds(board.rotation)
    var board_height:= minf(660.0, stats_y - tagline_end - 92.0)
    var board_scale:= minf(board_height / bounds.size.y, 880.0 / bounds.size.x)
    board.scale = Vector2(board_scale, board_scale * CrystalSurface.VERTICAL_RATIO)
    var visual_height:= bounds.size.y * board_scale


    var background_scale:= maxf(viewport.x / DESIGN_SIZE.x, viewport.y / DESIGN_SIZE.y)
    var pedestal_y:= ((viewport.y - DESIGN_SIZE.y * background_scale) * 0.5 + 966.0 * background_scale) / factor
    var board_bottom:= clampf(pedestal_y, tagline_end + 46.0 + visual_height, stats_y - 46.0)
    board.position = Vector2(512.0 - bounds.get_center().x * board_scale, board_bottom - bounds.end.y * board_scale) - board.pivot_offset
    queue_redraw()

func uses_loading_title() -> bool:
    var title:= get_node_or_null("CrystalTitle") as TextureRect
    return title != null and title.texture != null and title.texture == _app._load_ui_art("neon-title.png")

func _art(node_name: String, filename: String, rect: Rect2, parent: Node = null) -> TextureRect:
    var image:= TextureRect.new()
    image.name = node_name
    image.texture = _app._load_ui_art(filename)
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_SCALE
    image.position = rect.position
    image.size = rect.size
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent else self).add_child(image)
    return image

func _text(node_name: String, text: String, rect: Rect2, font_size: int, color: Color, centered: bool = false, parent: Node = null) -> Label:
    var label:= Label.new()
    label.name = node_name
    label.text = text
    label.position = rect.position
    label.size = rect.size
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
    label.add_theme_font_override("font", TITLE_FONT)
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_shadow_color", Color("052047"))
    label.add_theme_constant_override("shadow_offset_y", 1)
    label.add_theme_constant_override("shadow_offset_x", 0)
    label.set_meta("layout_width", rect.size.x)
    label.set_meta("base_font_size", font_size)
    _app._fit_numeric_label(label)
    (parent if parent else self).add_child(label)
    return label

func _icon(kind: String, rect: Rect2, color: Color, parent: Node = null) -> void:
    var image:= TextureRect.new()
    image.name = kind.capitalize() + "Icon"
    image.texture = _app._ui_icon(kind, color)
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    image.position = rect.position
    image.size = rect.size
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent else self).add_child(image)

func _action(node_name: String, text: String, rect: Rect2, action: Callable, font_size: int = 24, color: Color = CYAN, left_margin: float = 0.0, right_margin: float = 0.0) -> Button:
    var button:= Button.new()
    button.name = node_name
    button.text = text
    button.position = rect.position
    button.size = rect.size
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_font_override("font", TITLE_FONT)
    button.add_theme_font_size_override("font_size", font_size)
    for state in ["normal", "hover", "pressed", "disabled"]:
        var empty:= StyleBoxEmpty.new()
        empty.content_margin_left = left_margin
        empty.content_margin_right = right_margin
        button.add_theme_stylebox_override(state, empty)
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(state, color)
    var focus:= StyleBoxFlat.new()
    focus.bg_color = Color.TRANSPARENT
    focus.border_color = Color("bcfbff")
    focus.set_border_width_all(2)
    focus.set_corner_radius_all(12)
    button.add_theme_stylebox_override("focus", focus)
    button.button_down.connect(func(): _app.sounds.unlock_audio())
    button.pressed.connect(func():
        _app.sounds.play("click")
        action.call_deferred()
    )
    add_child(button)
    return button

func _build_header() -> void:
    _header = Control.new()
    _header.name = "HomeHeader"
    _header.size = Vector2(1024, 140)
    _header.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_header)
    _art("SettingsBorder", "home-settings.svg.png", Rect2(878, 28, 100, 96), _header)

    var settings:= _action("SettingsButton", "", Rect2(866, 16, 124, 120), func(): _app._show_settings("home"))
    settings.reparent(_header, false)
    settings.tooltip_text = "Settings"
    _art("GearIcon", "home-settings-gear.svg.png", Rect2(36, 35, 52, 52), settings)

func _build_title() -> void:


    var title:= _art("CrystalTitle", "neon-title.png", Rect2(62, 160, 900, 450))
    title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _tagline = _text("Tagline", "FIND YOUR FLOW. MAKE A LITTLE SPACE.", Rect2(222, 650, 580, 34), 23, CYAN, true)

func _build_board() -> void:
    var board:= Control.new()
    board.name = "ShowcaseBoard"
    board.position = Vector2(264, 511)
    board.size = Vector2(496, 472)
    board.pivot_offset = board.size * 0.5
    board.rotation = -0.065
    board.scale = Vector2(1, CrystalSurface.VERTICAL_RATIO)
    board.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(board)
    var depth:= Node2D.new()
    depth.name = "CurvedBoardDepth"
    depth.draw.connect(func(): CrystalSurface.draw_depth(depth))
    board.add_child(depth)
    _art("CrystalFrame", "home-board-frame.svg.png", Rect2(0, 0, 496, 472), board)
    crystal_grid = GridContainer.new()
    crystal_grid.name = "CrystalGrid"
    crystal_grid.columns = 8
    crystal_grid.position = Vector2(20, 20)
    crystal_grid.size = Vector2(456, 432)
    crystal_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    crystal_grid.add_theme_constant_override("h_separation", 2)
    crystal_grid.add_theme_constant_override("v_separation", 2)
    board.add_child(crystal_grid)
    for index in range(64):
        var color_index: int = _app.HOME_SHOWCASE[index]
        var tile:= TextureRect.new()
        tile.name = "Cell_%d_%d" % [index / 8, index % 8]
        tile.set_meta("row", index / 8)
        tile.set_meta("column", index % 8)
        tile.set_meta("color_index", color_index)
        tile.custom_minimum_size = Vector2(55.25, 52.25)
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
        tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tile.stretch_mode = TextureRect.STRETCH_SCALE
        tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var atlas:= AtlasTexture.new()
        atlas.atlas = _app.game.get_tile_atlas()
        atlas.region = _app.game.get_tile_region(color_index)
        atlas.filter_clip = true
        tile.texture = atlas if color_index else _app._load_ui_art("home-empty-cell.svg.png")
        crystal_grid.add_child(tile)
    _curve_board.call_deferred()

func _curve_board() -> void:


    if not is_inside_tree():
        return
    var board:= get_node("ShowcaseBoard") as Control
    CrystalSurface.apply(board.get_node("CrystalFrame"), Vector2.ZERO, Vector2i(28, 24))
    for cell: TextureRect in crystal_grid.get_children():
        CrystalSurface.apply(cell, crystal_grid.position + cell.position, Vector2i(3, 3))

func _build_statistics() -> void:
    _stat("PersonalBest", Vector2(90, 1014), true, "PERSONAL BEST", _app._format_score(_app.progress.best_score))
    _stat("RunsPlayed", Vector2(526, 1014), false, "RUNS PLAYED", _app._format_score(_app.progress.runs))

func _stat(node_name: String, origin: Vector2, gold: bool, caption: String, value: String) -> void:
    var card:= Control.new()
    card.name = node_name + "Card"
    card.position = origin - Vector2(4.05, 0)
    card.size = Vector2(413.1, 156.06)
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(card)
    _art("OrnamentalBorder", "home-gold-stat.svg.png" if gold else "home-blue-stat.svg.png", Rect2(0, 0, 413.1, 156.06), card)
    _icon("trophy" if gold else "chart", Rect2(35, 35, 80, 80), Color("ffe580") if gold else CYAN, card)
    _text(node_name + "Caption", caption, Rect2(160, 23, 231, 31), 20, CYAN, false, card)
    _text(node_name + "Value", value, Rect2(159, 55, 229, 74), 64, Color("ffed91") if gold else Color("9af5ff"), false, card)

func _build_actions() -> void:
    var play: Button = _app._build_home_play_button()
    play.reparent(self, false)
    play.scale = Vector2.ONE * (770.0 / play.size.x)
    play.size.x *= 0.9996
    play.get_node("GoldButtonCaption").size.x = play.size.x - 180.0
    play.position.x = (DESIGN_SIZE.x - play.size.x * play.scale.x) * 0.5
    _art("HelpOrnament", "home-help-ornament.svg.png", Rect2(262, 1396, 500, 64))
    var help:= _action("HowToPlayLink", "How to play", Rect2(388, 1368, 270, 120), func(): _app._show_help("home"), 24, CYAN, 75, 25)
    _text("HelpQuestion", "?", Rect2(4, 38, 42, 44), 31, CYAN, true, help)
    play.focus_next = help.get_path()
    help.focus_previous = play.get_path()

func _draw() -> void:
    if not is_instance_valid(_tagline):
        return
    var y:= _tagline.position.y + _tagline.size.y * 0.5
    for ends in [Vector2(130, 205), Vector2(819, 894)]:
        draw_line(Vector2(ends.x, y), Vector2(ends.y, y), Color("7be9ff"), 2.4, true)
        var x: float = ends.x if ends.x < 500 else ends.y
        draw_colored_polygon(PackedVector2Array([Vector2(x - 4, y), Vector2(x, y - 4), Vector2(x + 4, y), Vector2(x, y + 4)]), Color("a4edff"))
