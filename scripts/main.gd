extends Node2D


const BG:= Color("050923")
const PANEL:= Color("10285f")
const MINT:= Color("20dfff")
const INK:= Color("f1f6fc")
const MUTED:= Color("b8dcf5")
const PURPLE:= Color("a9c1ff")
const PEACH:= Color("ffbf65")
const SaveStore = preload("res://scripts/save_store.gd")
const SoundBank = preload("res://scripts/audio.gd")
const GameEngine = preload("res://scripts/gameplay.gd")
const RESULTS_DIGIT_COLOR:= Color("b6f4ff")
const ScoreRewards = preload("res://scripts/score_rewards.gd")
const RecordCelebration = preload("res://scripts/record_celebration.gd")
const HomeScreen = preload("res://scripts/home_screen.gd")
const AdService = preload("res://scripts/ad_service.gd")
const SYMBOL_FONT = preload("res://assets/fonts/DejaVuSans.ttf")
const TITLE_FONT = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
const GAME_UI_OFFSET:= Vector2(0, 28)
const HOME_BOARD:= Rect2(-148, -148, 296, 296)
const HOME_BOARD_CENTER:= Vector2(240, 434)
const HOME_SHOWCASE:= [
    5, 5, 5, 2, 2, 0, 0, 0,
    0, 0, 0, 0, 2, 0, 0, 0,
    6, 0, 5, 0, 2, 0, 5, 5,
    6, 6, 5, 0, 0, 0, 5, 5,
    6, 2, 5, 5, 0, 0, 5, 5,
    5, 5, 0, 0, 0, 4, 7, 2,
    5, 5, 0, 0, 4, 4, 4, 0,
    1, 1, 1, 1, 0, 0, 3, 2,
]

var progress = SaveStore.new()
var game: Node2D
var sounds: Node
var ads: Node
var _run_completion_counted:= false
var _ad_action:= ""
var _ad_return_screen:= "home"
var _reward_ad_button: Button
var _reward_ad_caption: Label
var _reward_ad_note: Label
var _revive_ads_earned:= 0
var screen:= "home"
var return_screen:= "home"
var ui: Control
var hud: Control
var score_label: Label
var lines_label: Label
var combo_label: Label
var hint_label: Label
var _time:= 0.0
var _save_timer:= -1.0
var _run_best_before:= 0
var _capture_screen:= ""
var _capture_path:= ""
var _captured:= false
var _capture_frames:= 0
var _background_texture: Texture2D
var _home_background_texture: Texture2D
var _home_screen: Control
var _background_sprite: Sprite2D
var _ambient_layer: Node2D
var _home_static_layer: Node2D
var _background_viewport:= Vector2.ZERO
var _retained_screen:= ""
var _home_static_redraws:= 0
var _ambient_redraws:= 0
var _draw_styles: Dictionary = {}
var _last_viewport:= Vector2.ZERO
var _score_pop:= 0.0
var _hero_materials: Dictionary = {}
var _glass_styles: Dictionary = {}
var _ui_art_cache: Dictionary = {}
var _ui_art_loads:= 0
var _ui_art_fallback_bakes:= 0
var _background_baked:= false
var _results_card_baked:= false
var _feedback_timer:= 0.0
var _switch_icons: Dictionary = {}
const LOSS_NOTICE_SECONDS:= 2.0
const SCREEN_SHAKE_SECONDS:= 0.52
const LOSS_QUOTES:= [
    "Don't worry, every attempt makes you stronger.",
    "Every setback is a setup for a greater comeback.",
    "You didn't fail. You just got one step closer to winning.",
    "Great things take practice. Keep going!",
    "Every ending is a new chance to beat your best.",
    "Every try is progress, even when you don't win.",
    "A small setback today, a bigger victory tomorrow.",
    "Champions aren't made in one try. Keep going!",
    "Your next attempt could be your best one yet.",
    "Don't let one fall stop your rise to the top!"
]
var _loss_quote_rng:= RandomNumberGenerator.new()
var _current_loss_quote:= ""
var _results_score_label: Label
var _results_elapsed:= 0.0
var _results_revealed_score:= -1
var _ending_timer:= -1.0
var _ending_score:= 0
var _web_preview_ads: Node
var _preview_count_label: Label
var _android_ads: Node
var _ad_privacy_open:= false
var _focus_active:= true
var _screen_shake_remaining:= 0.0
var _screen_shake_strength:= 0.0
var _icon_textures: Dictionary = {}
var _text_shader: Shader
var _play_shader: Shader
const RESULTS_BUTTON_ICON_X:= 87.0
var _revive_video_icon: TextureRect
var _play_arrow: Control
var _control_glints: Node2D
var _reset_overlay: Control
var _reset_error: Label
const RESULTS_DIAMOND_PATH:= "res://assets/rewards/results-diamond.png"
var _results_diamond_texture: Texture2D
var _steel_card_style: StyleBoxTexture
var _royal_styles: Dictionary = {}
var _royal_background:= false
var _crystal_title: Texture2D
var _play_arrow_base_x:= 337.0
var _score_rewards: Node2D
var _displayed_score:= 0
var _score_target:= 0
const RECORD_CELEBRATION_SECONDS:= 3.2
var _record_overlay: Node2D
var _record_celebrations_enabled:= true
var _record_pending:= false
var _record_celebrated:= false
var _record_achieved:= false
var _record_phase:= ""
var _record_return_screen:= "game"
var _record_trigger_score:= 0
var _record_announcements:= 0
var _home_preview_board: Array[int] = []
var _home_stage_texture: Texture2D
var _game_over_title: Texture2D
var _neon_title:= false
var _reduced_motion:= false

func _ready() -> void:


    _loss_quote_rng.randomize()
    ThemeDB.fallback_font.fallbacks = [SYMBOL_FONT]
    Engine.max_fps = 60
    if OS.has_feature("web"):
        _reduced_motion = bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches"))
    _build_background()
    get_tree().auto_accept_quit = false
    progress.load_data()
    sounds = SoundBank.new()
    add_child(sounds)
    sounds.enabled = progress.sound_enabled
    sounds.set_music_enabled(progress.music_enabled)
    ads = AdService.new()
    ads.name = "Ads"
    add_child(ads)
    ads.finished.connect(_on_ad_finished)
    ads.availability_changed.connect(_refresh_reward_ad_button)
    game = GameEngine.new()
    add_child(game)
    game.score_changed.connect(_on_score)
    game.score_rewarded.connect(_on_score_rewarded)
    game.lines_changed.connect(_on_lines)
    game.combo_changed.connect(_on_combo)
    game.state_changed.connect(_on_state)
    game.run_finished.connect(_on_finished)
    game.feedback.connect(_on_feedback)
    game.sound_enabled = progress.sound_enabled
    game.haptics_enabled = progress.haptics_enabled
    _build_retained_layers()
    ui = Control.new()
    ui.size = Vector2(480, 900)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ui)
    hud = Control.new()
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.size = Vector2(480, 900)
    add_child(hud)
    _score_rewards = ScoreRewards.new()
    _score_rewards.z_index = 30
    add_child(_score_rewards)
    _score_rewards.configure(Rect2(24, 78, 210, 62), Vector2(109, 116), TITLE_FONT)
    _score_rewards.position = GAME_UI_OFFSET
    _score_rewards.reward_merged.connect(_on_reward_merged)
    _score_rewards.all_settled.connect(_on_score_rewards_settled)
    _score_rewards.visible = false
    _record_overlay = RecordCelebration.new()
    _record_overlay.z_index = 60
    add_child(_record_overlay)
    _record_overlay.configure(TITLE_FONT)
    _record_overlay.position = GAME_UI_OFFSET
    _record_overlay.visible = false
    _show_home()
    if OS.has_feature("web"):
        RenderingServer.frame_post_draw.connect(func():
            JavaScriptBridge.eval("window.dispatchEvent(new Event('block-busters-ready'))")
        , CONNECT_ONE_SHOT)
    _setup_android_ads.call_deferred()
    _setup_web_preview_ads.call_deferred()
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--capture="):
            _capture_screen = argument.trim_prefix("--capture=")
        if argument.begins_with("--capture-path="):
            _capture_path = argument.trim_prefix("--capture-path=")
    if not _capture_screen.is_empty():
        _prepare_capture.call_deferred()

func _process(delta: float) -> void:
    if not _reduced_motion:
        _time += delta
    var viewport:= get_viewport_rect().size
    position = (viewport - Vector2(480, 900)) * 0.5
    if _record_pending and (screen == "game" or screen == "ending") and _focus_active:
        _begin_record_hold()
    var record_phase_before:= _record_phase
    var celebration_ended:= false
    if is_instance_valid(_score_rewards) and screen in ["game", "ending", "record"] and _focus_active:
        _score_rewards.advance(delta)
        _score_rewards.visible = _score_rewards.is_active()
    if screen == "record" and _focus_active:
        if _record_phase == "settling" and _score_rewards.pending_points() == 0:
            _start_record_reveal()
        elif record_phase_before == "celebrating" and _record_phase == "celebrating":
            _record_overlay.advance(delta)
            if not _record_overlay.is_active():
                _finish_record_celebration()
                celebration_ended = true
    if _screen_shake_remaining > 0.0:
        _screen_shake_remaining = maxf(0.0, _screen_shake_remaining - delta)
        if screen == "game" and not _reduced_motion:
            var fade:= _screen_shake_remaining / SCREEN_SHAKE_SECONDS
            position += Vector2(sin(_time * 57.0), cos(_time * 43.0) * 0.65) * _screen_shake_strength * fade * fade
            queue_redraw()
    if screen == "ending" and _ending_timer >= 0.0 and _focus_active and not celebration_ended:
        _ending_timer = maxf(0.0, _ending_timer - delta)
        if _ending_timer == 0.0:
            _show_results()
    if screen == "over":
        _results_elapsed += delta
        if is_instance_valid(_results_score_label) and _results_revealed_score != _ending_score:
            var reveal:= 1.0 - pow(1.0 - minf(1.0, _results_elapsed / 0.7), 3.0)
            var revealed_score:= roundi(_ending_score * reveal)
            if revealed_score != _results_revealed_score:
                _results_revealed_score = revealed_score
                _results_score_label.text = _format_score(revealed_score)
                _fit_numeric_label(_results_score_label)
        queue_redraw()
    if viewport != _last_viewport:
        _last_viewport = viewport
        queue_redraw()
    _sync_retained_layers(viewport)
    if _save_timer >= 0.0:
        _save_timer -= delta
        if _save_timer <= 0.0:
            _save_progress()
    if _feedback_timer > 0.0:
        _feedback_timer = maxf(0.0, _feedback_timer - delta)
        if _feedback_timer == 0.0 and is_instance_valid(hint_label):
            hint_label.text = ""
            hint_label.modulate = Color.WHITE
    if not _reduced_motion and (screen == "home" or screen == "over") and is_instance_valid(_play_arrow):
        _play_arrow.position.x = _play_arrow_base_x + sin(_time * 3.2) * 4.0
        if screen == "over" and is_instance_valid(_revive_video_icon):
            _revive_video_icon.position.x = _play_arrow.position.x
    if not _reduced_motion and screen in ["home", "over"] and is_instance_valid(_control_glints):
        _control_glints.queue_redraw()
    if screen == "home" and is_instance_valid(_home_screen):
        _home_screen.fit_viewport(viewport, position)
    if screen == "over" and is_instance_valid(_ambient_layer):
        _ambient_layer.queue_redraw()
    if _score_pop > 0.0:
        _score_pop = maxf(0.0, _score_pop - delta)
        if is_instance_valid(score_label):
            var amount:= sin(_score_pop / 0.24 * PI) * 0.065
            score_label.scale = Vector2.ONE * (1.0 + amount)
    if not _capture_screen.is_empty() and not _captured:
        _capture_frames += 1
        if _capture_frames == 45:
            _capture.call_deferred()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
        _focus_active = true
        if is_instance_valid(sounds):
            sounds.set_focus_active(screen != "ad" and not _ad_privacy_open)
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _focus_active = false
        if is_instance_valid(sounds):
            sounds.set_focus_active(false)
        if is_instance_valid(game) and screen == "game":
            _pause()
        if is_instance_valid(progress):
            _save_progress()
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        _go_back()
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        _save_progress()
        get_tree().quit()

func _input(event: InputEvent) -> void:
    if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
        if is_instance_valid(sounds):
            sounds.unlock_audio()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
            _go_back()
            get_viewport().set_input_as_handled()

func _go_back() -> void:
    match screen:
        "reset_confirm": _cancel_reset()
        "ending": return
        "game": _pause()
        "record": _pause()
        "pause": _resume()
        "settings", "help", "privacy", "licenses": _return_from_panel()
        "over": _show_home()
        "home":
            _save_progress()
            get_tree().quit()

func _build_background() -> void:
    _background_texture = _load_ui_art("neon-crystal-cave.jpg.png")
    if not _background_texture:
        _background_texture = _load_ui_art("royal-crystal-background.jpg.png")
    _royal_background = _background_texture != null
    if not _background_texture:
        _background_texture = _load_ui_art("background.png")
    _background_baked = _background_texture != null
    if _background_baked:
        return
    _ui_art_fallback_bakes += 1
    var image:= Image.create(240, 450, false, Image.FORMAT_RGB8)
    for y in range(450):
        for x in range(240):
            var uv:= Vector2(float(x) / 240.0, float(y) / 450.0)
            var base:= Color("101b38").lerp(Color("0a1026"), uv.y)
            var violet:= exp(- pow((uv.x - 0.05) / 0.65, 2.0) - pow((uv.y - 0.15) / 0.32, 2.0))
            var teal:= exp(- pow((uv.x - 0.95) / 0.65, 2.0) - pow((uv.y - 0.55) / 0.42, 2.0))
            base = base.lerp(Color("3b235d"), violet * 0.54)
            base = base.lerp(Color("12445a"), teal * 0.34)
            image.set_pixel(x, y, base)
    _background_texture = ImageTexture.create_from_image(image)

func _load_ui_art(filename: String) -> Texture2D:
    if _ui_art_cache.has(filename):
        return _ui_art_cache[filename]
    var path:= "res://assets/ui/" + filename
    var texture: Texture2D


    if FileAccess.file_exists(path):
        var image:= Image.new()
        var bytes:= FileAccess.get_file_as_bytes(path)
        var error: Error
        if filename.ends_with(".svg"):
            error = image.load_svg_from_buffer(bytes)
        elif filename.ends_with(".jpg"):
            error = image.load_jpg_from_buffer(bytes)
        else:
            error = image.load_png_from_buffer(bytes)
        if error == OK:
            texture = ImageTexture.create_from_image(image)
    if texture == null and ResourceLoader.exists(path):
        texture = load(path) as Texture2D
    _ui_art_cache[filename] = texture
    if texture != null:
        _ui_art_loads += 1
    return texture

func get_startup_art_state() -> Dictionary:
    return {
        "home_component_ready": is_instance_valid(_home_screen),
        "home_source_background": _home_background_texture != null,
        "home_title_loading_logo": is_instance_valid(_home_screen) and _home_screen.uses_loading_title(),
        "home_title_svg": _ui_art_cache.get("home-title-letters.svg.png") != null and _ui_art_cache.get("home-title-ornaments.svg.png") != null,
        "background_baked": _background_baked,
        "results_card_baked": _results_card_baked,
        "baked_texture_loads": _ui_art_loads,
        "fallback_bakes": _ui_art_fallback_bakes,
        "cached_glass_styles": _glass_styles.size(),
        "royal_background": _royal_background,
        "royal_styles": _royal_styles.size(),
        "crystal_title_baked": _crystal_title != null,
        "crystal_score_baked": false,
        "crystal_reward_baked": _ui_art_cache.get("royal-results-diamond.png") != null,
        "retained_ui_layers": is_instance_valid(_background_sprite) and is_instance_valid(_home_static_layer),
        "home_static_redraws": _home_static_redraws,
        "ambient_redraws": _ambient_redraws,
    }

func _build_retained_layers() -> void:


    _background_sprite = Sprite2D.new()
    _background_sprite.centered = false
    _background_sprite.texture = _background_texture
    _background_sprite.z_index = -3
    add_child(_background_sprite)
    _ambient_layer = Node2D.new()
    _ambient_layer.z_index = -2
    _ambient_layer.draw.connect(_draw_ambient)
    add_child(_ambient_layer)
    _home_static_layer = Node2D.new()
    _home_static_layer.z_index = -1
    _home_static_layer.draw.connect(_draw_static_hero)
    add_child(_home_static_layer)
    _sync_retained_layers(get_viewport_rect().size)

func _sync_retained_layers(viewport: Vector2) -> void:
    if not is_instance_valid(_background_sprite):
        return

    var is_home:= screen in ["home", "help", "settings", "reset_confirm"] and _home_background_texture != null
    var desired_background: Texture2D = _home_background_texture if is_home else _background_texture
    if viewport != _background_viewport or _background_sprite.texture != desired_background:
        _background_viewport = viewport
        _background_sprite.texture = desired_background
        if desired_background:
            if is_home:

                var cover:= maxf(viewport.x / desired_background.get_width(), viewport.y / desired_background.get_height())
                _background_sprite.scale = Vector2.ONE * cover
            else:
                _background_sprite.scale = viewport / desired_background.get_size()
    _background_sprite.position = - position
    if is_home:
        _background_sprite.position += (viewport - desired_background.get_size() * _background_sprite.scale) * 0.5
    if _retained_screen != screen:
        _retained_screen = screen
        _background_sprite.modulate = Color(0.76, 0.80, 0.88) if screen in ["help", "settings", "reset_confirm"] else Color.WHITE
        _home_static_layer.visible = false
        _ambient_layer.visible = screen != "home"
        _ambient_layer.queue_redraw()

func _draw_ambient() -> void:
    _ambient_redraws += 1
    if screen == "home" or screen == "over":
        for layer in range(5, 0, -1):
            var radius:= float(layer) * 17.0
            _ambient_layer.draw_circle(Vector2(105 + sin(_time * 0.35) * 18, 365), radius, Color(0.55, 0.25, 1.0, 0.009))
            _ambient_layer.draw_circle(Vector2(376, 510 + cos(_time * 0.4) * 16), radius * 0.8, Color(0.16, 0.85, 1.0, 0.009))
    for i in range(22):
        var star:= Vector2(12 + posmod(i * 137, 456), 106 + posmod(i * 193, 730))
        if screen == "home" or screen == "over":
            star += Vector2(sin(_time * 0.4 + i), cos(_time * 0.5 + i)) * 3.0
        _ambient_layer.draw_circle(star, 0.8 if i % 3 else 1.2, Color(0.63, 0.81, 1.0, 0.14 if i % 3 else 0.25))

func _draw() -> void:
    if screen == "over":
        _draw_result_gem()

func _draw_badge_sparks() -> void:
    var centers:= [Vector2(108, 112), Vector2(374, 125), Vector2(329, 98)]
    for index in range(centers.size()):
        var pulse:= 0.5 + 0.5 * sin(_time * 2.4 + index * 2.1)
        var center: Vector2 = centers[index] + Vector2(0, sin(_time * 1.5 + index) * 1.2)
        var radius:= 3.4 + pulse * 2.7
        draw_circle(center, radius * 1.4, Color(0.6, 0.85, 1.0, 0.012 + pulse * 0.025))
        _draw_spark(center, radius, Color(0.88, 0.97, 1.0, 0.6 + pulse * 0.4))

func _draw_result_gem() -> void:
    var center:= Vector2(240, 244 + (0.0 if _reduced_motion else sin(_time * 1.8) * 1.5))
    var tint:= PEACH if _ending_score > _run_best_before else Color("9ce8ff")
    draw_line(center + Vector2(-98, 0), center + Vector2(-42, 0), Color(tint, 0.5), 1.0, true)
    draw_line(center + Vector2(42, 0), center + Vector2(98, 0), Color(tint, 0.5), 1.0, true)
    if _results_diamond_texture:
        draw_texture_rect(_results_diamond_texture, Rect2(center - Vector2(34, 30), Vector2(68, 60)), false)
    var sparkle:= 0.55 + sin(_time * 2.2) * 0.35
    _draw_spark(center + Vector2(-24, -15), 3.2, Color(1, 1, 1, sparkle))
    _draw_spark(center + Vector2(29, -9), 2.6, Color(0.85, 0.96, 1.0, 1.0 - sparkle * 0.5))

func _load_results_diamond() -> void:
    if _results_diamond_texture:
        return
    _results_diamond_texture = _load_ui_art("royal-results-diamond.png")
    if _results_diamond_texture:
        return
    if FileAccess.file_exists(RESULTS_DIAMOND_PATH):
        var image:= Image.new()
        if image.load_png_from_buffer(FileAccess.get_file_as_bytes(RESULTS_DIAMOND_PATH)) == OK:
            _results_diamond_texture = ImageTexture.create_from_image(image)
    elif ResourceLoader.exists(RESULTS_DIAMOND_PATH):
        _results_diamond_texture = load(RESULTS_DIAMOND_PATH) as Texture2D

func _draw_static_hero() -> void:
    _home_static_redraws += 1
    if _home_stage_texture:
        _home_static_layer.draw_texture_rect(_home_stage_texture, Rect2(16, 285, 448, 340), false)
    _home_static_layer.draw_set_transform_matrix(Transform2D(-0.032, Vector2(1.04, 0.84), -0.025, HOME_BOARD_CENTER))
    var origin:= HOME_BOARD.position
    var cell_size:= HOME_BOARD.size.x / 8.0
    var frame:= _royal_style("royal-blue-frame.png")
    if frame:
        _home_static_layer.draw_style_box(frame, HOME_BOARD.grow(12))
    else:
        _rounded_draw(HOME_BOARD.grow(12), Color("101b34"), 22, _home_static_layer)
    var rim:= _style(Color.TRANSPARENT, Color("6eeeff"), 10)
    rim.set_border_width_all(2)
    rim.shadow_color = Color(0.02, 0.45, 1.0, 0.6)
    rim.shadow_size = 8
    _home_static_layer.draw_style_box(rim, HOME_BOARD.grow(10))
    var atlas: Texture2D = game.get_tile_atlas()
    for y in range(8):
        for x in range(8):
            var rect:= Rect2(origin + Vector2(x, y) * cell_size + Vector2(1.5, 1.5), Vector2.ONE * (cell_size - 3.0))
            _home_static_layer.draw_texture_rect_region(atlas, rect, Rect2((7 + (x + y) % 2) * 128, 0, 128, 128), Color("c1e7ff"))
            var index:= y * 8 + x
            if index < _home_preview_board.size() and _home_preview_board[index] > 0:
                _hero_tile(rect, GameEngine.PALETTE[_home_preview_board[index] - 1], _home_static_layer)
    _home_static_layer.draw_set_transform(Vector2.ZERO)

func _draw_hero() -> void:
    var sparkle:= 0.7 if _reduced_motion else 0.6 + sin(_time * 1.7) * 0.3
    _draw_spark(Vector2(81, 308), 5, Color(0.8, 0.98, 1, sparkle))
    _draw_spark(Vector2(401, 558), 5, Color(0.9, 0.78, 1, sparkle))
    _draw_spark(Vector2(40, 707), 5.5, Color("fff0a6"))
    _draw_spark(Vector2(438, 795), 4.5, Color("bceaff"))
    draw_line(Vector2(117, 819), Vector2(219, 819), Color(0.25, 0.87, 1, 0.4), 1.0, true)
    draw_line(Vector2(261, 819), Vector2(363, 819), Color(0.25, 0.87, 1, 0.4), 1.0, true)
    _draw_spark(Vector2(240, 819), 4.0, Color("bceaff"))

func _hero_tile(rect: Rect2, color: Color, canvas: Node2D = null) -> void:
    var target: Node2D = self if canvas == null else canvas
    if is_instance_valid(game) and game.has_method("get_tile_atlas"):
        var atlas: Texture2D = game.get_tile_atlas()
        if atlas:
            var key:= color.to_rgba32()
            if not _hero_materials.has(key):
                var closest:= 1
                var minimum:= INF
                for index in range(GameEngine.PALETTE.size()):
                    var candidate: Color = GameEngine.PALETTE[index]
                    var distance:= Vector3(color.r - candidate.r, color.g - candidate.g, color.b - candidate.b).length_squared()
                    if distance < minimum:
                        minimum = distance
                        closest = index + 1
                _hero_materials[key] = closest
            target.draw_texture_rect_region(atlas, rect.grow(rect.size.x * 0.04), game.get_tile_region(int(_hero_materials[key])))
            return
    _rounded_draw(rect, color.darkened(0.4), 5, target)
    _rounded_draw(rect.grow(-2), color, 3, target)

func _draw_spark(center: Vector2, radius: float, color: Color, canvas: CanvasItem = null) -> void:
    var points:= PackedVector2Array()
    for i in range(8):
        var angle:= float(i) * TAU / 8.0
        points.append(center + Vector2(cos(angle), sin(angle)) * (radius if i % 2 == 0 else radius * 0.25))
    var target: CanvasItem = self if canvas == null else canvas
    target.draw_colored_polygon(points, color)

func _build_control_glints() -> void:
    _control_glints = Node2D.new()
    _control_glints.name = "ControlBorderGlints"
    _control_glints.z_index = 2
    _control_glints.draw.connect(_draw_control_glints)
    ui.add_child(_control_glints)

func _draw_control_glints() -> void:

    var corners:= [Vector2(43, 628), Vector2(437, 687)] if screen == "home" else [Vector2(44, 526), Vector2(433, 590), Vector2(86, 823)]
    for index in range(corners.size()):
        var shimmer:= 0.6 if _reduced_motion else 0.25 + pow(0.5 + sin(_time * 1.5 + index * 1.9) * 0.5, 3.0) * 0.75
        var point: Vector2 = corners[index]
        var tint:= Color("fff1b3") if index % 2 == 0 else Color("baf7ff")
        _control_glints.draw_line(point - Vector2(9, 0), point + Vector2(9, 0), Color(tint, shimmer * 0.3), 1.0, true)
        _draw_spark(point, 3.2 + shimmer * 2.0, Color(tint, shimmer), _control_glints)
        _draw_spark(point, 2.0, Color(1, 1, 1, shimmer), _control_glints)

func _rounded_draw(rect: Rect2, color: Color, radius: int, canvas: Node2D = null) -> void:
    var key:= str(color.to_rgba32()) + ":" + str(radius)
    if not _draw_styles.has(key):
        var box:= StyleBoxFlat.new()
        box.bg_color = color
        box.set_corner_radius_all(radius)
        _draw_styles[key] = box
    var target: Node2D = self if canvas == null else canvas
    target.draw_style_box(_draw_styles[key], rect)

func _clear_ui(clear_hud: bool = true) -> void:
    _home_screen = null
    if clear_hud:
        _cancel_record_celebration()
    if clear_hud and is_instance_valid(_score_rewards):
        _snap_score_display(_score_target)
    for child in ui.get_children():
        ui.remove_child(child)
        child.queue_free()
    if clear_hud:
        for child in hud.get_children():
            hud.remove_child(child)
            child.queue_free()
    ui.move_to_front()
    queue_redraw()

func _label(text: String, rect: Rect2, size: int, color: Color = INK, centered: bool = false, parent: Control = null, bold: bool = false) -> Label:
    var label:= Label.new()
    label.text = text
    if bold:
        label.add_theme_font_override("font", TITLE_FONT)
    label.position = rect.position
    label.size = rect.size
    label.set_meta("layout_width", rect.size.x)
    label.set_meta("base_font_size", size)
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if bold and size >= 40:
        label.add_theme_color_override("font_shadow_color", Color(0.08, 0.14, 0.3, 0.45))
        label.add_theme_constant_override("shadow_offset_y", 3)
        label.add_theme_constant_override("shadow_offset_x", 0)
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    if centered:
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fit_numeric_label(label)
    (parent if parent else ui).add_child(label)
    return label

func _fit_numeric_label(label: Label) -> void:
    if not label.text.replace(",", "").is_valid_int():
        return
    var size:= int(label.get_meta("base_font_size", 25))
    var width:= float(label.get_meta("layout_width", label.size.x)) - 6.0
    while size > 10 and TITLE_FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
        size -= 1
    label.add_theme_font_size_override("font_size", size)

func _style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 16) -> StyleBoxFlat:
    var style:= StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1 if border.a > 0.0 else 0)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 18
    style.content_margin_right = 18
    return style

func _glass_style(color: Color, bright: bool = false, pressed: bool = false) -> StyleBoxTexture:
    var key:= "%s:%s:%s" % [color.to_rgba32(), bright, pressed]
    if _glass_styles.has(key):
        return _glass_styles[key]
    var prepared:= _royal_style("neon-gold-button.png" if bright else "neon-blue-button-compact.png")
    if prepared:
        var cached:= prepared.duplicate() as StyleBoxTexture
        if pressed:
            cached.modulate_color = Color(0.8, 0.88, 1.0)
        elif color.r > color.b and color.r > 0.4:
            cached.modulate_color = Color(1.0, 0.58, 0.7)
        _glass_styles[key] = cached
        return cached
    var texture:= _load_ui_art("glass-%s-%d-%d.png" % [color.to_rgba32(), int(bright), int(pressed)])
    if texture == null:
        _ui_art_fallback_bakes += 1
        var image:= Image.create(256, 96, false, Image.FORMAT_RGBA8)
        for y in range(96):
            for x in range(256):
                var q:= Vector2(absf(x - 127.5) - 107.5, absf(y - 47.5) - 27.5)
                var edge:= Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - 20.0
                var coverage:= clampf(0.5 - edge, 0.0, 1.0)
                var vertical:= float(y) / 96.0
                var value:= color.lightened((1.0 - vertical) * (0.17 if bright else 0.1)).darkened(vertical * (0.13 if bright else 0.07))
                if pressed: value = value.darkened(0.14)
                var sheen:= exp(- pow((vertical - 0.14) / 0.19, 2.0)) * (0.18 if bright else 0.055)
                value = value.lerp(Color.WHITE, sheen)
                if edge > -1.2:
                    value = value.lerp(Color("d6f5ff"), (0.68 if bright else 0.29) * (1.0 - vertical * 0.7))
                value.a = coverage * color.a
                image.set_pixel(x, y, value)
        texture = ImageTexture.create_from_image(image)
    var style:= StyleBoxTexture.new()
    style.texture = texture
    for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        style.set_texture_margin(side, 22)
    style.content_margin_left = 18
    style.content_margin_right = 18
    _glass_styles[key] = style
    return style

func _panel(rect: Rect2, color: Color = PANEL, parent: Control = null) -> Panel:
    var panel:= Panel.new()
    panel.position = rect.position
    panel.size = rect.size
    var gold:= color.to_html(false) in ["493b25", "403725"]
    var compact:= minf(rect.size.x, rect.size.y) < 100.0
    var filename:= ("royal-gold-compact.png" if gold else "royal-blue-compact.png") if compact else ("royal-gold-frame.png" if gold else "royal-blue-frame.png")
    var royal:= _royal_style(filename)
    panel.add_theme_stylebox_override("panel", royal if royal else _glass_style(color))
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent else ui).add_child(panel)
    return panel

func _reference_panel(rect: Rect2, filename: String, parent: Control = null) -> Panel:
    var panel:= Panel.new()
    panel.position = rect.position
    panel.size = rect.size
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var texture:= _load_ui_art(filename)
    var skin:= StyleBoxTexture.new()
    if texture:
        skin.texture = texture
        for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
            skin.set_texture_margin(side, 0)
        panel.add_theme_stylebox_override("panel", skin)
    else:
        panel.add_theme_stylebox_override("panel", _royal_style("royal-gold-compact.png" if "gold" in filename else "royal-blue-compact.png"))
    (parent if parent else ui).add_child(panel)
    return panel

func _royal_style(filename: String) -> StyleBoxTexture:
    if _royal_styles.has(filename):
        return _royal_styles[filename]
    var texture:= _load_ui_art(filename.replace("royal-", "neon-"))
    if not texture:
        texture = _load_ui_art(filename)
    if not texture:
        return null
    var style:= StyleBoxTexture.new()
    style.texture = texture
    var margin:= 16 if "compact" in filename or "badge" in filename else 32
    for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        style.set_texture_margin(side, margin)
    style.content_margin_left = 18
    style.content_margin_right = 18
    _royal_styles[filename] = style
    return style

func _results_card(rect: Rect2) -> Panel:

    _results_card_baked = _load_ui_art("reference-blue-stat.png") != null
    return _reference_panel(rect, "reference-blue-stat.png")

func _button(text: String, rect: Rect2, action: Callable, primary: bool = false, parent: Control = null) -> Button:
    var button:= Button.new()
    button.text = text
    button.position = rect.position
    button.size = rect.size
    button.add_theme_font_size_override("font_size", 17)
    button.add_theme_font_override("font", TITLE_FONT)
    button.add_theme_color_override("font_color", Color("123840") if primary else INK)
    button.add_theme_color_override("font_hover_color", Color("123840") if primary else MINT)
    button.add_theme_color_override("font_pressed_color", Color("123840") if primary else MINT)
    button.add_theme_stylebox_override("normal", _glass_style(MINT if primary else PANEL, primary))
    button.add_theme_stylebox_override("hover", _glass_style(Color("b9fff1") if primary else Color("293a5d"), primary))
    button.add_theme_stylebox_override("pressed", _glass_style(MINT if primary else PANEL, primary, true))
    button.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), PURPLE))
    var filename:= "royal-gold-button.png" if primary else ("royal-blue-button-compact.png" if minf(rect.size.x, rect.size.y) < 64.0 else "royal-blue-button.png")
    var royal:= _royal_style(filename)
    if royal:
        button.add_theme_stylebox_override("normal", royal)
        var hover:= royal.duplicate() as StyleBoxTexture
        hover.modulate_color = Color(1.1, 1.1, 1.1)
        button.add_theme_stylebox_override("hover", hover)
        var pressed:= royal.duplicate() as StyleBoxTexture
        pressed.modulate_color = Color(0.85, 0.9, 1.0)
        button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_font_override("font", TITLE_FONT)
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


    button.button_down.connect(func(): sounds.unlock_audio())
    button.pressed.connect(func():
        sounds.play("click")
        action.call_deferred()
    )
    (parent if parent else ui).add_child(button)
    return button

func _footer(text: String = "MAKE SPACE  /  KEEP YOUR SPARK") -> void:
    _label(text, Rect2(24, 847, 432, 24), 11, MUTED, true)

func _ui_icon(kind: String, color: Color = INK) -> Texture2D:
    var key:= kind + color.to_html()
    if _icon_textures.has(key):
        return _icon_textures[key]
    var art:= ""
    match kind:
        "gear":
            var points:= PackedStringArray()
            for index in range(32):
                var angle:= TAU * index / 32.0 - PI / 2.0
                var radius:= 9.5 if index % 4 == 1 or index % 4 == 2 else 7.6
                points.append("%.2f,%.2f" % [12.0 + cos(angle) * radius, 12.0 + sin(angle) * radius])
            art = "<polygon points=\"%s\"/><circle cx=\"12\" cy=\"12\" r=\"3.2\"/>" % " ".join(points)
        "trophy":
            art = "<defs><linearGradient id=\"gold\" x2=\"0.2\" y2=\"1\"><stop stop-color=\"#fff2bc\"/><stop offset=\"1\" stop-color=\"#dca342\"/></linearGradient></defs><path d=\"M7 3h10v6a5 5 0 0 1-10 0Z\" fill=\"url(#gold)\"/><path d=\"M7 5H4v3a4 4 0 0 0 4 4m9-7h3v3a4 4 0 0 1-4 4M12 14v5m-4 2h8m-7-2h6\"/>"
        "sound":
            art = "<path d=\"M4 9h4l5-4v14l-5-4H4Z\"/><path d=\"M17 8a6 6 0 0 1 0 8m3-11a10 10 0 0 1 0 14\"/>"
        "music":
            art = "<path d=\"M9 17V5l11-2v12M9 8l11-2\"/><ellipse cx=\"6\" cy=\"18\" rx=\"3\" ry=\"2.5\"/><ellipse cx=\"17\" cy=\"16\" rx=\"3\" ry=\"2.5\"/>"
        "book":
            art = "<path d='M12 6C9 3 5 3 2 4v15c3-1 7-1 10 2 3-3 7-3 10-2V4c-3-1-7-1-10 2Zm0 0v15'/>"
        "haptics":
            art = "<rect x=\"8\" y=\"4\" width=\"8\" height=\"16\" rx=\"2\"/><path d=\"m4 7-2 3 2 3-2 3m18-9 2 3-2 3 2 3M11 17h2\"/>"
        "reset":
            art = "<path d=\"M4 9a8 8 0 1 1 0 7M4 3v6h6\"/>"
        "offline":
            art = "<path d='M3 8a15 15 0 0 1 18 0M6 12a10 10 0 0 1 12 0M9 16a5 5 0 0 1 6 0M3 3l18 18'/><circle cx='12' cy='20' r='1'/>"
        "android":
            art = "<path d='m7 3-2-2m12 2 2-2M5 10a7 7 0 0 1 14 0ZM5 12h14v7H5ZM2 12v6m20-6v6M8 19v3m8-3v3'/><path d='M8 7h1m6 0h1'/>"
        "shield":
            art = "<path d='m12 2 9 4v6c0 5-5 8-9 10-4-2-9-5-9-10V6Z'/><path d='m7 12 3 3 7-7'/>"
        "code":
            art = "<path d='m7 6-6 6 6 6m10-12 6 6-6 6M14 3l-4 18'/>"
        "godot":
            art = "<path d='M3 10 1 7l3-3 3 2 2-4h6l2 4 3-2 3 3-2 3v9c-5 4-13 4-18 0Z' fill='#299bcb'/><circle cx='7' cy='12' r='2' fill='white'/><circle cx='17' cy='12' r='2' fill='white'/><path d='M12 12v4M4 18h4v2h3v-2h3v2h3v-2h3'/>"
        "play":
            art = "<path d='M6 3 21 12 6 21Z'/>"
        "video":
            art = "<rect x='2' y='4' width='20' height='16' rx='3' stroke-width='2.6'/><path d='M9 7l8 5-8 5Z' fill='#%s' stroke='none'/>" % color.to_html(false)
        "retry":
            art = "<path d=\"M19 8a8 8 0 1 0 1 7\" stroke-width=\"3.2\"/><path d=\"m21 3-1 9-8-3Z\" fill=\"#%s\" stroke=\"none\"/>" % color.to_html(false)
        "chart":
            art = "<defs><linearGradient id=\"ice\" x2=\"0.2\" y2=\"1\"><stop stop-color=\"#e3fbff\"/><stop offset=\"1\" stop-color=\"#208cf8\"/></linearGradient></defs><path d=\"M4 14h3v7H4Zm6-6h3v13h-3Zm6-5h3v18h-3Z\" fill=\"url(#ice)\" stroke-width=\"0.7\"/>"
        "blocks":
            art = "<defs><linearGradient id=\"ice\" x2=\"0.2\" y2=\"1\"><stop stop-color=\"#e3fbff\"/><stop offset=\"1\" stop-color=\"#208cf8\"/></linearGradient></defs><path d=\"M9 2h7v7H9ZM4 12h7v7H4Zm10 0h7v7h-7Z\" fill=\"url(#ice)\" stroke-width=\"0.7\"/>"
        "line-clear":
            art = "<rect x='3' y='3' width='5' height='5' rx='0.8'/><rect x='10' y='3' width='5' height='5' rx='0.8'/><rect x='17' y='3' width='5' height='5' rx='0.8'/><rect x='3' y='10' width='5' height='5' rx='0.8' fill='#eaffff'/><rect x='10' y='10' width='5' height='5' rx='0.8' fill='#eaffff'/><rect x='17' y='10' width='5' height='5' rx='0.8' fill='#eaffff'/><rect x='3' y='17' width='5' height='5' rx='0.8'/><rect x='10' y='17' width='5' height='5' rx='0.8'/><rect x='17' y='17' width='5' height='5' rx='0.8'/><path d='M1 12.5h22' stroke='#ffffff' stroke-width='1'/>"
        "home":
            art = "<defs><linearGradient id=\"ice\" x2=\"0.2\" y2=\"1\"><stop stop-color=\"#e3fbff\"/><stop offset=\"1\" stop-color=\"#27cfff\"/></linearGradient></defs><path d=\"m2 11 10-9 10 9h-3v10h-5v-7h-4v7H5V11Z\" fill=\"url(#ice)\" stroke-width=\"0.7\"/>"
        "diamond":
            art = "<path d=\"m12 1 8 11-8 11-8-11Z\" fill=\"#%s\" stroke-width=\"0.8\"/><path d=\"M12 1 4 12h8Z\" fill=\"#f1ffff\" stroke=\"none\"/><path d=\"M12 12h8l-8 11Z\" fill=\"#157bdb\" stroke=\"none\"/>" % color.to_html(false)
    var svg:= "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"#%s\" stroke-width=\"1.6\" stroke-linecap=\"round\" stroke-linejoin=\"round\">%s</svg>" % [color.to_html(false), art]
    var image:= Image.new()
    image.load_svg_from_string(svg)
    var texture:= ImageTexture.create_from_image(image)
    _icon_textures[key] = texture
    return texture

func _place_icon(kind: String, rect: Rect2, color: Color = INK, parent: Control = null) -> TextureRect:
    var icon:= TextureRect.new()
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.texture = _ui_icon(kind, color)
    icon.position = rect.position
    icon.size = rect.size
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent else ui).add_child(icon)
    icon.set_deferred("size", rect.size)
    return icon

func _crystal_lettering(label: Label, gold: bool, ink: bool = false) -> void:
    if _reduced_motion:
        return
    if not _text_shader:
        _text_shader = Shader.new()
        _text_shader.code = "shader_type canvas_item;\nuniform bool gold = false;\nuniform bool ink = false;\nuniform bool red_shimmer = false;\nuniform vec2 extent = vec2(430.0, 77.0);\nvarying vec2 local_pos;\nvoid vertex() { local_pos = VERTEX; }\nvoid fragment() {\n    vec4 glyph = texture(TEXTURE, UV);\n    vec4 vertex_color = COLOR;\n    float y = clamp(local_pos.y / extent.y, 0.0, 1.0);\n    vec3 light = gold ? vec3(1.0, 0.97, 0.78) : vec3(0.97, 1.0, 1.0);\n    vec3 body = gold ? vec3(1.0, 0.74, 0.29) : vec3(0.25, 0.72, 1.0);\n    vec3 deep = gold ? vec3(0.67, 0.38, 0.10) : vec3(0.04, 0.28, 0.70);\n    vec3 crystal = mix(light, body, smoothstep(0.12, 0.52, y));\n    crystal = mix(crystal, deep, smoothstep(0.55, 0.81, y) * 0.7);\n    crystal = mix(crystal, light, smoothstep(0.83, 0.99, y) * 0.65);\n    vec2 cell = local_pos / vec2(27.0, 30.0);\n    vec2 tile = fract(cell);\n    float diagonal = step(tile.x, tile.y);\n    float facet = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);\n    crystal = mix(crystal, diagonal > 0.5 ? light : deep, (0.10 + facet * 0.24) * (gold ? 0.3 : 1.0));\n    float edge = 1.0 - smoothstep(0.0, 0.035, abs(tile.x - tile.y));\n    crystal = mix(crystal, light, edge * 0.24);\n    float sweep = mod(TIME * 80.0, extent.x + 240.0) - 120.0;\n    float shine = pow(max(0.0, 1.0 - abs(local_pos.x + local_pos.y * 0.7 - sweep) / 23.0), 2.0);\n    crystal = mix(crystal, vec3(1.0), shine * 0.65);\n    if (red_shimmer) {\n        float ruby_band = pow(max(0.0, 1.0 - abs(local_pos.x + local_pos.y * 0.7 - sweep) / 45.0), 1.7);\n        crystal = mix(crystal, vec3(1.0, 0.16, 0.12), ruby_band * 0.48);\n    }\n    if (ink) crystal = mix(vec3(0.055, 0.105, 0.17), vec3(0.34, 0.25, 0.10), shine * 0.85);\n    float face = ink ? 1.0 : step(0.6, max(vertex_color.r, max(vertex_color.g, vertex_color.b)));\n    COLOR = vec4(mix(vertex_color.rgb, crystal, face), glyph.a * vertex_color.a);\n}"


    var material:= ShaderMaterial.new()
    material.shader = _text_shader
    material.set_shader_parameter("gold", gold)
    material.set_shader_parameter("ink", ink)
    material.set_shader_parameter("extent", label.size)
    label.material = material

func _gem_heading(text: String, rect: Rect2, size: int, parent: Control = null) -> Label:
    var depth:= _label(text, Rect2(rect.position + Vector2(0, 4), rect.size), size, Color("1258ab"), true, parent, true)
    depth.add_theme_constant_override("outline_size", 2)
    depth.add_theme_color_override("font_outline_color", Color("081635"))
    var face:= _label(text, rect, size, INK, true, parent, true)
    face.add_theme_constant_override("outline_size", 1)
    face.add_theme_color_override("font_outline_color", Color("b8e7ff"))
    _crystal_lettering(face, false)
    face.set_meta("crystal_depth", depth)
    return face

func _title_image(texture: Texture2D, rect: Rect2, parent: Control = null) -> void:
    var image:= TextureRect.new()
    image.name = "CrystalTitle"
    image.texture = texture
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    image.position = rect.position
    image.size = rect.size
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    (parent if parent else ui).add_child(image)
    image.set_deferred("size", rect.size)

func _build_crystal_title(compact: bool = false, parent: Control = null) -> void:
    if not _crystal_title:
        _crystal_title = _load_ui_art("neon-title.png")
        _neon_title = _crystal_title != null
        if not _crystal_title:
            _crystal_title = _load_ui_art("royal-crystal-title.png")
    if _crystal_title:
        if _neon_title:
            _title_image(_crystal_title, Rect2(64, 8, 352, 100) if compact else Rect2(28, 60, 424, 212), parent)
        elif not compact:
            _title_image(_crystal_title, Rect2(40, 132, 400, 174), parent)
        else:
            var block:= AtlasTexture.new()
            block.atlas = _crystal_title
            block.region = Rect2(140, 42, 635, 150)
            block.filter_clip = true
            var busters:= AtlasTexture.new()
            busters.atlas = _crystal_title
            busters.region = Rect2(0, 192, 900, 176)
            busters.filter_clip = true
            _title_image(block, Rect2(73, 48, 132, 35), parent)
            _title_image(busters, Rect2(209, 48, 170, 35), parent)
    elif compact:
        _gem_heading("BLOCK BUSTERS", Rect2(61, 48, 320, 40), 25, parent)
    else:
        _gem_heading("BLOCK", Rect2(25, 147, 430, 73), 65, parent)
        _gem_heading("BUSTERS", Rect2(25, 211, 430, 77), 65, parent)

func _gold_badge(text: String, rect: Rect2, size: int = 12, parent: Control = null) -> void:
    var badge:= _panel(rect, Color("403725"), parent)
    var style:= _royal_style("royal-gold-badge.png")
    if style:
        badge.add_theme_stylebox_override("panel", style)
    var caption:= _label("✦  " + text + "  ✦", rect, size, Color("ffe6a0"), true, parent, true)
    _crystal_lettering(caption, true)

func _stat_icon(kind: String, rect: Rect2, gold: bool = false, parent: Control = null) -> void:
    var card:= _reference_panel(rect, "reference-gold-icon.png" if gold else "reference-blue-icon.png", parent)
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place_icon(kind, Rect2(rect.position + Vector2(10, 10), rect.size - Vector2(20, 20)), Color("ffdc87") if gold else Color("b3e5ff"), parent)

func _build_home_play_button() -> Button:
    return _build_gold_play_button("LET'S PLAY", Rect2(24, 705, 432, 96.38), "LetsPlayButton")

func _apply_gem_button_skin(button: Button, filename: String) -> void:
    var texture:= _load_ui_art(filename)
    if not texture:
        return
    if filename == "reference-blue-home-art.png":
        var face:= AtlasTexture.new()
        face.atlas = texture
        face.region = Rect2(0, 32, 1000, 276)
        texture = face


    var skin:= StyleBoxTexture.new()
    skin.texture = texture
    for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        skin.set_texture_margin(side, 0)
    skin.content_margin_left = 22
    skin.content_margin_right = 22
    button.add_theme_stylebox_override("normal", skin)
    var hover:= skin.duplicate() as StyleBoxTexture
    hover.modulate_color = Color(1.08, 1.08, 1.08)
    button.add_theme_stylebox_override("hover", hover)
    var pressed:= skin.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(0.82, 0.88, 1.0)
    button.add_theme_stylebox_override("pressed", pressed)

func _build_gold_play_button(caption: String, rect: Rect2, button_name: String, action: Callable = Callable()) -> Button:
    var play:= _button("", rect, action if action.is_valid() else _request_start_run, true)
    play.name = button_name
    play.tooltip_text = "Start a fresh crystal puzzle"
    _apply_gem_button_skin(play, "reference-gold-cta.png")
    if not _play_shader:
        _play_shader = Shader.new()
        _play_shader.code = "shader_type canvas_item;\nvarying vec2 local_pos;\nvarying vec4 vertex_tint;\nvoid vertex() { local_pos = VERTEX; vertex_tint = COLOR; }\nvoid fragment() {\n    vec4 base = texture(TEXTURE, UV) * vertex_tint;\n    float y = clamp(local_pos.y / 88.0, 0.0, 1.0);\n    vec3 diamond = mix(vec3(0.96, 0.99, 1.0), vec3(0.52, 0.76, 0.91), smoothstep(0.08, 1.0, y));\n    float sweep = mod(TIME * 90.0, 760.0) - 170.0;\n    float distance_to_light = abs(local_pos.x + local_pos.y * 0.65 - sweep);\n    float diamond_wave = pow(max(0.0, 1.0 - distance_to_light / 85.0), 1.3);\n    vec3 polished = mix(base.rgb, diamond, diamond_wave * 0.22);\n    float shine = max(0.0, 1.0 - distance_to_light / 27.0);\n    polished = mix(polished, vec3(1.0), shine * 0.23);\n    COLOR = vec4(polished, base.a);\n}"


    var material:= ShaderMaterial.new()
    material.shader = _play_shader
    if not _reduced_motion:
        play.material = material
    var rewarded:= button_name == "WatchAdContinueButton"
    var text:= _label(caption, Rect2(104 if rewarded else 114, 0, rect.size.x - (166 if rewarded else 180), rect.size.y), 18 if rewarded else 27, Color("29006b"), true, play, true)
    text.name = "GoldButtonCaption"
    text.add_theme_constant_override("outline_size", 1)
    text.add_theme_color_override("font_outline_color", Color("fff4bd"))
    if rewarded:
        text.position.x = 114
        text.size.x = rect.size.x - 180
        text.add_theme_font_size_override("font_size", 27)
        play.add_theme_stylebox_override("disabled", play.get_theme_stylebox("normal"))
        _revive_video_icon = _place_icon("video", Rect2(RESULTS_BUTTON_ICON_X, (rect.size.y - 38) * 0.5, 38, 38), Color("301076"), play)
        return play
    if button_name == "TryAgainButton":
        _play_arrow_base_x = RESULTS_BUTTON_ICON_X
        _play_arrow = _place_icon("retry", Rect2(_play_arrow_base_x, (rect.size.y - 38) * 0.5, 38, 38), Color("301076"), play)
    else:
        _play_arrow_base_x = 79
        var arrow:= _label("▶", Rect2(_play_arrow_base_x, -1, 44, rect.size.y), 39, Color("301076"), true, play)
        arrow.add_theme_font_override("font", SYMBOL_FONT)
        arrow.add_theme_constant_override("outline_size", 1)
        arrow.add_theme_color_override("font_outline_color", Color("d8f7ff"))
        _play_arrow = arrow
    return play

func _home_help_link() -> void:
    var help:= _button("How to play  ↗", Rect2(24, 826, 432, 52), func(): _show_help("home"))
    help.name = "HowToPlayLink"
    help.add_theme_font_size_override("font_size", 14)
    help.add_theme_color_override("font_color", Color("b6d2ff"))
    help.alignment = HORIZONTAL_ALIGNMENT_CENTER
    for state in ["normal", "hover", "pressed"]:
        help.add_theme_stylebox_override(state, StyleBoxEmpty.new())

func _show_home() -> void:
    _ending_timer = -1.0
    _screen_shake_remaining = 0.0
    screen = "home"
    sounds.stop_game_music()
    _home_preview_board.assign(HOME_SHOWCASE)
    if not _home_background_texture:
        _home_background_texture = _load_ui_art("source-home-background.png")
    game.reset_to_menu()
    game.visible = false
    _clear_ui()
    _home_screen = HomeScreen.new()
    ui.add_child(_home_screen)
    _home_screen.configure(self)
    _sync_retained_layers(get_viewport_rect().size)
    queue_redraw()


func _setup_web_preview_ads() -> void:
    if not OS.has_feature("web"):
        return

    var preview:= bool(JavaScriptBridge.eval("(() => { const u = new URL(location.href); const flag = u.searchParams.get('preview_ads'); if (flag !== null) return flag === '1'; const host = u.hostname; const lan = /^(10[.]|192[.]168[.]|172[.](1[6-9]|2[0-9]|3[01])[.])/.test(host) && /^[0-9.]+$/.test(host); return lan || host.endsWith('.trycloudflare.com') || ['localhost', '127.0.0.1', '[::1]'].includes(host) || (u.hostname.endsWith('.devtunnels.ms') && u.hostname.split('.')[0].endsWith('-5173')); })()"))
    if preview:
        _attach_web_preview_ads(load("res://scripts/web_preview_ads.gd").new())

func _attach_web_preview_ads(provider: Node) -> void:
    _web_preview_ads = provider
    _web_preview_ads.name = "WebPreviewAds"
    add_child(_web_preview_ads)
    _web_preview_ads.countdown_changed.connect(_refresh_preview_countdown)
    ads.set_provider(_web_preview_ads)

func _refresh_preview_countdown(seconds: int) -> void:
    if screen != "ad" or not is_instance_valid(_preview_count_label):
        return
    _preview_count_label.text = str(seconds)
    var depth: Label = _preview_count_label.get_meta("crystal_depth", null)
    if is_instance_valid(depth):
        depth.text = str(seconds)

func _setup_android_ads() -> void:
    if OS.get_name() != "Android":
        return
    _android_ads = load("res://scripts/android_admob_provider.gd").new()
    _android_ads.name = "AndroidAdMob"
    add_child(_android_ads)
    _android_ads.privacy_form_opened.connect(_on_ad_privacy_opened)
    _android_ads.privacy_form_closed.connect(_on_ad_privacy_closed)
    _android_ads.privacy_options_changed.connect(func():
        if screen == "privacy":
            _show_privacy())
    ads.set_provider(_android_ads)
    if not _android_ads.start():
        ads.set_provider(null)
        _android_ads.queue_free()
        _android_ads = null

func _on_ad_privacy_opened() -> void:
    _ad_privacy_open = true
    if screen == "game":
        _pause()
    sounds.set_focus_active(false)

func _on_ad_privacy_closed() -> void:
    _ad_privacy_open = false
    sounds.set_focus_active(_focus_active and screen != "ad")

func _request_start_run() -> void:
    if screen not in ["home", "over"] or ads.is_busy() or _ad_privacy_open:
        return
    _start_run()

func _try_game_over_interstitial() -> bool:

    if progress.completed_games <= 0 or progress.completed_games % 3 != 0:
        return false
    var checkpoint: int = progress.completed_games / 3
    if checkpoint <= progress.interstitial_checkpoint:
        return false
    progress.interstitial_checkpoint = checkpoint
    _save_progress()

    if not ads.is_available("interstitial"):
        return false
    _begin_ad("interstitial", "results")
    return true

func _watch_ad_and_continue() -> void:
    if screen != "over" or ads.is_busy() or not game.can_revive():
        return
    if not ads.is_available("rewarded"):
        _refresh_reward_ad_button()
        return
    _begin_ad("rewarded", "revive")

func _begin_ad(kind: String, action: String) -> void:
    _ad_return_screen = screen
    _ad_action = action
    screen = "ad"
    sounds.stop_game_music()
    sounds.set_focus_active(false)
    game.visible = false
    _clear_ui()

    game.set_input_locked(true)
    if is_instance_valid(_web_preview_ads):
        _gold_badge("WEB PREVIEW - TEST ONLY", Rect2(68, 220, 344, 38), 12)
        _gem_heading("One more chance" if kind == "rewarded" else "A little break", Rect2(28, 288, 424, 64), 34)
        _preview_count_label = _gem_heading("5", Rect2(28, 375, 424, 112), 82)
        _preview_count_label.name = "PreviewCountdown"
        _label("5-second ad-flow test. No real ad is shown.\nYour score stays with you.", Rect2(28, 519, 424, 66), 14, MUTED, true)
        _button("Cancel test", Rect2(76, 648, 328, 62), func(): _web_preview_ads.skip_preview())
    else:
        _gold_badge("ADVERTISEMENT", Rect2(91, 291, 298, 38), 13)
        _gem_heading("A little break.", Rect2(28, 352, 424, 64), 36)
        _label("Your score is safe.\nReturn here when the ad closes.", Rect2(28, 430, 424, 68), 17, MUTED, true)
    queue_redraw()


    if not ads.show_ad(kind):
        _on_ad_finished(kind, false, "unavailable")

func _on_ad_finished(kind: String, earned: bool, _outcome: String) -> void:
    if screen != "ad" or _ad_action.is_empty():
        return
    var action:= _ad_action
    _ad_action = ""
    sounds.set_focus_active(_focus_active)
    if action == "results" and kind == "interstitial":
        screen = "ending"
        _show_results()
        return
    if action == "new_run" and kind == "interstitial":
        _start_run()
        if not _focus_active:
            _pause()
        return
    if action == "revive" and kind == "rewarded" and earned:
        _revive_ads_earned += 1
    if earned and action == "revive" and _revive_ads_earned == game.revives_used + 1 and game.revive_run():
        _ending_timer = -1.0
        _revive_ads_earned = 0
        _snap_score_display(game.score)
        _resume()
        sounds.play_line_clear(1)
        sounds.start_game_music()
        if not _focus_active:
            _pause()
        return


    if _ad_return_screen == "over":
        screen = "ending"
        _show_results()
        _results_elapsed = 1.0
    else:
        _show_home()

func _refresh_reward_ad_button() -> void:
    if screen != "over" or not is_instance_valid(_reward_ad_button):
        return
    var eligible: bool = game.can_revive()
    var available: bool = eligible and ads.is_available("rewarded")
    _reward_ad_button.disabled = not available
    _reward_ad_button.modulate = Color.WHITE if available else Color(0.7, 0.78, 0.88, 0.8)
    _reward_ad_caption.text = "REVIVE" if eligible else "REVIVE USED"
    if not eligible:
        _reward_ad_note.text = "No revives left"
    else:
        var remaining: int = game.revives_used + 1 - _revive_ads_earned
        var qualifier:= " more" if _revive_ads_earned > 0 else ""
        var unit:= "ad" if remaining == 1 else "ads"
        var progress_text:= "Watch %d%s %s" % [remaining, qualifier, unit]
        if not available:
            progress_text += " · Ad unavailable"
        _reward_ad_note.text = progress_text
    _reward_ad_button.tooltip_text = _reward_ad_note.text

func _start_run() -> void:
    _run_completion_counted = false
    _revive_ads_earned = 0
    _cancel_record_celebration()
    _record_celebrated = false
    _record_achieved = false
    _record_trigger_score = 0
    _record_announcements = 0
    _record_return_screen = "game"
    _ending_timer = -1.0
    _screen_shake_remaining = 0.0
    _score_target = 0
    _displayed_score = 0
    sounds.stop_game_effects()
    sounds.start_game_music()
    _run_best_before = progress.best_score
    progress.runs += 1
    screen = "game"
    game.visible = true
    _clear_ui()
    _build_hud()
    game.start_run()
    game.position = GAME_UI_OFFSET
    queue_redraw()
    _save_progress()

func _build_hud() -> void:
    hud.position.y = -8
    _build_crystal_title(true, hud)
    var pause_button:= _button("Ⅱ", Rect2(390, 20, 64, 62), _pause, false, hud)
    pause_button.name = "PauseButton"
    pause_button.add_theme_font_override("font", SYMBOL_FONT)
    pause_button.add_theme_font_size_override("font_size", 28)
    var chrome:= Control.new()
    chrome.name = "GameChrome"
    chrome.position = GAME_UI_OFFSET - hud.position
    chrome.size = Vector2(480, 864)
    chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(chrome)
    _reference_panel(Rect2(24, 78, 210, 62), "reference-blue-hud.png", chrome)
    _reference_panel(Rect2(246, 78, 210, 62), "reference-blue-hud.png", chrome)
    _stat_icon("chart", Rect2(35, 88, 43, 43), false, chrome)
    _label("SCORE", Rect2(86, 85, 150, 14), 12, MUTED, false, chrome, true)
    score_label = _label("0", Rect2(85, 98, 154, 36), 28, Color("c4f2ff"), false, chrome, true)
    score_label.pivot_offset = Vector2(0, 18)
    _stat_icon("line-clear", Rect2(257, 88, 43, 43), false, chrome)
    _label("LINES CLEARED", Rect2(308, 85, 138, 14), 12, MUTED, false, chrome, true)
    lines_label = _label(_format_score(game.lines_cleared), Rect2(307, 98, 138, 36), 28, Color("c4f2ff"), false, chrome, true)
    combo_label = _label("", Rect2(218, 148, 106, 18), 10, Color("c4efff"), true, chrome, true)
    hint_label = _label("", Rect2(84, 636, 312, 24), 12, Color("e0f8ff"), true, chrome, true)
    var tray_title:= _label("YOUR NEXT CRYSTALS", Rect2(132, 701, 216, 26), 15, Color("ffdf7b"), true, chrome, true)
    var tray_font:= FontVariation.new()
    tray_font.base_font = TITLE_FONT
    tray_font.spacing_glyph = 1
    tray_title.add_theme_font_override("font", tray_font)
    tray_title.add_theme_color_override("font_shadow_color", Color("69300c"))
    tray_title.add_theme_constant_override("shadow_offset_x", 0)
    tray_title.add_theme_constant_override("shadow_offset_y", 1)
    _label("DRAG TO FIT  ·  FILL A ROW OR COLUMN TO SHATTER", Rect2(24, 847, 432, 20), 10, Color.WHITE, true, chrome)

func _pause() -> void:
    if screen == "record":
        if _record_return_screen == "ending":
            return
        _cancel_record_celebration()
        screen = "game"
    if screen != "game":
        return
    sounds.stop_game_effects()
    game.set_paused(true)
    screen = "pause"
    game.visible = false
    _save_progress() 
    _clear_ui()
    var back:= _button("", Rect2(20, 17, 50, 49), _resume)
    back.accessibility_name = "Back to game"
    _apply_gem_button_skin(back, "help-badge.svg")
    _label("←", Rect2(0, 0, 50, 49), 23, Color("cbf5ff"), true, back, true)
    _title_image(_load_ui_art("neon-title.png"), Rect2(114, 42, 252, 146))
    _pause_caption("TAKE A BREATHER", 208, 13, 278, Color("69e9ff"))
    _reference_panel(Rect2(37, 241.964, 406, 75.072), "reference-gold-cta.png")
    _reference_panel(Rect2(101, 259, 278, 40), "help-title-inset.svg")
    var title:= _label("PAUSED", Rect2(101, 254.264, 278, 50.472), 21, Color("ffdb75"), true, null, true)
    _crystal_lettering(title, true)
    _label("Your next piece can wait.", Rect2(34, 331, 412, 36), 17, Color("c1efff"), true, null, true)

    var resume:= _build_gold_play_button("RESUME", Rect2(42, 391.2, 396, 73.6), "ResumeButton", _resume)
    resume.accessibility_name = "Resume"
    resume.tooltip_text = "Resume game"
    _pause_menu_button("SETTINGS", "gear", 482, func(): _show_settings("pause"))
    _pause_menu_button("HOW TO PLAY", "book", 565, func(): _show_help("pause"))
    _pause_menu_button("GO HOME", "home", 648, _show_home)
    _pause_caption("YOUR BOARD WAITS WHILE THE APP STAYS OPEN", 772, 10, 356, Color.WHITE)

func _pause_caption(caption: String, center_y: float, font_size: int, width: float, color: Color) -> void:
    var label:= _label(caption, Rect2(0, center_y - 13, 480, 26), font_size, color, true, null, true)
    label.add_theme_color_override("font_outline_color", Color("061535"))
    label.add_theme_constant_override("outline_size", 3)
    var text_width:= label.get_minimum_size().x
    var line_width:= (width - text_width) * 0.5 - 9.0
    for x: float in [(480 - width) * 0.5, (480 + text_width) * 0.5 + 9.0]:
        var line:= ColorRect.new()
        line.color = color
        line.position = Vector2(x, center_y)
        line.size = Vector2(line_width, 1)
        line.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ui.add_child(line)

func _pause_menu_button(caption: String, icon: String, y: float, action: Callable) -> void:
    var button:= _button("", Rect2(61, y, 358, 72), action)
    button.accessibility_name = caption.capitalize()
    _apply_gem_button_skin(button, "pause-menu-frame.svg")
    _place_icon(icon, Rect2(80, 17, 38, 38), Color("aeedff"), button)
    _label(caption, Rect2(145, 0, 195, 72), 21, Color("d9f6ff"), false, button, true)

func _resume() -> void:
    screen = "game"
    game.visible = true
    _clear_ui()
    _build_hud()
    _on_score(game.score)
    _on_lines(game.lines_cleared)
    _on_combo(game.combo)
    game.set_paused(false)
    _on_state(game.get_state())

func _on_score(value: int) -> void:
    if value > progress.best_score:
        progress.best_score = value
        if _save_timer < 0.0:
            _save_timer = 1.0
    if _record_pending:
        _save_progress()
    _score_target = value
    var pending: int = _score_rewards.pending_points() if is_instance_valid(_score_rewards) else 0
    if pending <= 0 or value != _displayed_score + pending:
        _snap_score_display(value)
    else:
        _render_score_display(_displayed_score)

func _on_score_rewarded(placement_points: int, clear_points: int, origin: Vector2, total_score: int) -> void:
    if screen != "game" or not is_instance_valid(_score_rewards):
        return
    var baseline:= total_score - placement_points - clear_points
    if _displayed_score + _score_rewards.pending_points() != baseline:
        _snap_score_display(baseline)
    _score_target = total_score
    if placement_points > 0:
        _score_rewards.spawn_placement(placement_points)
    if clear_points > 0:
        _score_rewards.spawn_clear(clear_points, origin, game.last_clear_count)
    _score_rewards.visible = true
    if _record_celebrations_enabled and not _record_celebrated and not _record_pending and _run_best_before > 0 and total_score > _run_best_before:
        _record_pending = true
        _record_celebrated = true
        _record_achieved = true
        _record_trigger_score = total_score
        game.set_input_locked(true)

func _on_reward_merged(amount: int) -> void:
    _displayed_score = mini(_score_target, _displayed_score + amount)
    _render_score_display(_displayed_score, true)

func _on_score_rewards_settled() -> void:
    _displayed_score = _score_target
    _render_score_display(_displayed_score)

func _begin_record_hold() -> void:
    _record_pending = false
    _record_celebrated = true
    _record_return_screen = screen
    _record_phase = "settling"
    screen = "record"
    _screen_shake_remaining = 0.0
    game.set_input_locked(true)
    _save_progress()

func _start_record_reveal() -> void:
    _record_phase = "celebrating"
    _record_announcements += 1
    _record_overlay.start(_record_trigger_score, _run_best_before)
    _record_overlay.visible = true
    sounds.stop_game_effects()
    sounds.play_record_celebration()
    queue_redraw()

func _finish_record_celebration() -> void:
    var destination:= _record_return_screen
    _cancel_record_celebration()
    screen = destination
    queue_redraw()

func _cancel_record_celebration() -> void:
    _record_pending = false
    _record_phase = ""
    if is_instance_valid(_record_overlay):
        _record_overlay.reset()
        _record_overlay.visible = false
    if is_instance_valid(game):
        game.set_input_locked(false)
    if is_instance_valid(sounds):
        sounds.stop_record_celebration()

func get_record_celebration_state() -> Dictionary:
    var state: Dictionary = _record_overlay.get_state() if is_instance_valid(_record_overlay) else {}
    state["pending"] = _record_pending
    state["phase"] = _record_phase
    state["return_screen"] = _record_return_screen
    state["shown"] = _record_celebrated
    state["achieved"] = _record_achieved
    state["announcements"] = _record_announcements
    state["input_locked"] = game.is_input_locked() if is_instance_valid(game) else false
    state["score"] = _record_trigger_score
    state["previous_best"] = _run_best_before
    state["duration"] = RECORD_CELEBRATION_SECONDS
    return state

func _snap_score_display(value: int) -> void:
    if is_instance_valid(_score_rewards):
        _score_rewards.reset()
        _score_rewards.visible = false
    _score_target = value
    _displayed_score = value
    _score_pop = 0.0
    if is_instance_valid(score_label):
        score_label.scale = Vector2.ONE
    _render_score_display(value)

func get_score_reward_state() -> Dictionary:
    var state: Dictionary = _score_rewards.get_state() if is_instance_valid(_score_rewards) else {}
    state["displayed_score"] = _displayed_score
    state["target_score"] = _score_target
    state["pending_points"] = _score_rewards.pending_points() if is_instance_valid(_score_rewards) else 0
    state["active"] = _score_rewards.is_active() if is_instance_valid(_score_rewards) else false
    return state

func _render_score_display(value: int, pulse: bool = false) -> void:
    if is_instance_valid(score_label):
        score_label.text = _format_score(value)
        var font_size:= 31
        while font_size > 12 and TITLE_FONT.get_string_size(score_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 96.0:
            font_size -= 1
        score_label.add_theme_font_size_override("font_size", font_size)
        if pulse:
            _score_pop = 0.24
    queue_redraw()

func _on_lines(value: int) -> void:
    if is_instance_valid(lines_label):
        lines_label.text = _format_score(value)
        _fit_numeric_label(lines_label)

func _on_combo(value: int) -> void:
    if is_instance_valid(combo_label):
        combo_label.text = "%d× COMBO" % value if value >= 2 else ""

func _on_state(_value: String) -> void:
    if is_instance_valid(hint_label):
        hint_label.text = ""

func _on_feedback(kind: String) -> void:
    if kind == "clear":
        sounds.play_line_clear(game.last_clear_count)
    else:
        sounds.play(kind)
    if kind == "clear" and game.last_clear_count >= 2 and screen == "game":
        sounds.play("firecracker")
        _screen_shake_remaining = SCREEN_SHAKE_SECONDS
        _screen_shake_strength = minf(8.0, 4.0 + game.last_clear_count)
    if kind == "clear" and is_instance_valid(hint_label):
        hint_label.text = "DIAMOND BURST!  %d LINES" % game.last_clear_count if game.last_clear_count >= 3 else ("DOUBLE CLEAR!  GOLD RUSH" if game.last_clear_count == 2 else "C R Y S T A L   C L E A R !")
        hint_label.modulate = Color("ffd36b") if game.last_clear_count == 2 else MINT
        _feedback_timer = 1.4

func _on_finished(value: int) -> void:
    if screen == "ending" or screen == "over":
        return
    if not _run_completion_counted:
        _run_completion_counted = true
        progress.completed_games += 1
    progress.best_score = maxi(progress.best_score, value)
    _save_progress()
    _ending_score = value
    _current_loss_quote = LOSS_QUOTES[_loss_quote_rng.randi_range(0, LOSS_QUOTES.size() - 1)]
    _ending_timer = LOSS_NOTICE_SECONDS
    _feedback_timer = 0.0
    _screen_shake_remaining = 0.0
    screen = "ending"
    game.visible = true
    game.highlight_blocked_pieces()
    _clear_ui(false)
    var blocker:= ColorRect.new()
    blocker.size = Vector2(480, 900)
    blocker.color = Color.TRANSPARENT
    blocker.mouse_filter = Control.MOUSE_FILTER_STOP
    ui.add_child(blocker)
    if is_instance_valid(hint_label):
        hint_label.text = ""
    var notice:= _label("NO SPACE FOR THE REMAINING CRYSTALS", Rect2(GAME_UI_OFFSET + Vector2(52, 642), Vector2(376, 25)), 14, Color("86132a"), true, blocker, true)
    notice.add_theme_stylebox_override("normal", _style(Color("ffe1d8"), Color("9a2138"), 9))
    queue_redraw()

func _show_results() -> void:
    if screen != "ending":
        return
    sounds.stop_game_music()
    _ending_timer = -1.0
    if _try_game_over_interstitial():
        return
    var value:= _ending_score
    screen = "over"
    game.visible = false
    _results_elapsed = 0.0
    _results_revealed_score = -1
    _load_results_diamond()
    _clear_ui()
    if not _game_over_title:
        _game_over_title = _load_ui_art("neon-game-over.png")
    if _game_over_title:
        _title_image(_game_over_title, Rect2(40, 16, 400, 190))
    else:
        _gem_heading("GAME OVER", Rect2(24, 44, 432, 95), 50)
        _gold_badge("BETTER LUCK NEXT TIME!", Rect2(58, 159, 364, 36), 12)
    var score_card:= _results_card(Rect2(28, 292, 424, 132))
    score_card.name = "ResultsScoreCard"
    var score_caption:= _label("YOUR SCORE", Rect2(24, 16, 376, 22), 14, Color("b9f4ff"), true, score_card, true)
    score_caption.name = "ResultsScoreCaption"
    _results_score_label = _label("0", Rect2(24, 47, 376, 64), 48, RESULTS_DIGIT_COLOR, true, score_card, true)
    _results_score_label.name = "ResultsScoreDigits"
    var record_card:= _reference_panel(Rect2(28, 441, 206, 84), "reference-gold-stat.png")
    record_card.name = "ResultsBestCard"
    _stat_icon("trophy", Rect2(42, 458, 48, 48), true)
    _label("NEW BEST!" if value > _run_best_before else "PERSONAL BEST", Rect2(104, 451, 116, 17), 11, Color("c9f1ff"), false, null, true)
    _label(_format_score(progress.best_score), Rect2(103, 471, 117, 37), 30, Color("ffe66e"), false, null, true)
    var line_card:= _reference_panel(Rect2(246, 441, 206, 84), "reference-blue-stat.png")
    line_card.name = "ResultsLinesCard"
    _stat_icon("chart", Rect2(260, 458, 48, 48))
    _label("LINES CLEARED", Rect2(322, 451, 116, 17), 11, MUTED, false, null, true)
    _label(str(game.lines_cleared), Rect2(321, 471, 117, 37), 30, RESULTS_DIGIT_COLOR, false, null, true)
    _label("%s PIECES PLACED" % _format_score(game.moves), Rect2(28, 533, 424, 22), 11, MUTED, true)
    var quote_backing:= Panel.new()
    quote_backing.position = Vector2(40, 569)
    quote_backing.size = Vector2(400, 36)
    quote_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var backing_style:= StyleBoxFlat.new()
    backing_style.bg_color = Color(0.002, 0.006, 0.018, 0.36)
    backing_style.set_corner_radius_all(12)
    quote_backing.add_theme_stylebox_override("panel", backing_style)
    ui.add_child(quote_backing)
    var encouragement:= _label(_current_loss_quote, Rect2(32, 563, 416, 48), 14, Color("eaf7ff"), true, null, true)
    encouragement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    encouragement.add_theme_color_override("font_outline_color", Color("355c91"))
    encouragement.add_theme_constant_override("outline_size", 1)
    encouragement.add_theme_color_override("font_shadow_color", Color(0.0, 0.025, 0.08, 0.72))
    encouragement.add_theme_constant_override("shadow_offset_x", 0)
    encouragement.add_theme_constant_override("shadow_offset_y", 1)
    var quote_shimmer:= Shader.new()
    quote_shimmer.code = "shader_type canvas_item;\nvarying vec2 local_pos;\nvarying vec4 vertex_tint;\nvoid vertex() { local_pos = VERTEX; vertex_tint = COLOR; }\nvoid fragment() {\n    vec4 base = texture(TEXTURE, UV) * vertex_tint;\n    float sweep = mod(TIME * 36.0, 520.0) - 52.0;\n    float distance_to_light = abs(local_pos.x + local_pos.y * 0.55 - sweep);\n    float shimmer = pow(max(0.0, 1.0 - distance_to_light / 20.0), 2.0);\n    vec3 silver = base.rgb;\n    vec3 gold = vec3(1.0, 0.78, 0.32);\n    COLOR = vec4(mix(silver, gold, shimmer * 0.78), base.a);\n}"
    var quote_material:= ShaderMaterial.new()
    quote_material.shader = quote_shimmer
    encouragement.material = quote_material
    _reward_ad_button = _build_gold_play_button("REVIVE", Rect2(24, 620, 432, 80.36), "WatchAdContinueButton", _watch_ad_and_continue)
    _reward_ad_caption = _reward_ad_button.get_node("GoldButtonCaption")
    _reward_ad_caption.position.y = 11
    _reward_ad_caption.size.y = 33
    _reward_ad_note = _label("", Rect2(114, 44, 252, 20), 14, Color("29006b"), true, _reward_ad_button, true)
    _reward_ad_note.name = "RewardAdStatus"
    _refresh_reward_ad_button()
    _build_gold_play_button("TRY AGAIN", Rect2(24, 712.36, 432, 80.36), "TryAgainButton")
    var home_button:= _button("", Rect2(38, 804.72, 404, 62), _show_home)
    home_button.name = "BackToHomeButton"
    home_button.tooltip_text = "Back to home"
    _apply_gem_button_skin(home_button, "reference-blue-home-art.png")
    _place_icon("home", Rect2(85, 16, 30, 30), Color("b4f5ff"), home_button)
    _label("BACK TO HOME", Rect2(113, 0, 227, 62), 18, Color("d3faff"), true, home_button, true)
    _build_control_glints()
    queue_redraw()

func _panel_header(title: String, subtitle: String) -> void:
    _title_image(_load_ui_art("neon-title.png"), Rect2(124, 18, 232, 124))
    var back:= _button("←", Rect2(24, 14, 46, 44), _return_from_panel)
    _apply_gem_button_skin(back, "help-badge.svg")
    back.add_theme_font_size_override("font_size", 20)
    _reference_panel(Rect2(63, 145, 354, 77), "reference-gold-cta.png")
    _reference_panel(Rect2(111, 163, 258, 46), "help-title-inset.svg")
    _label(title, Rect2(109, 161, 262, 49), 25, Color("ffdf83"), true, null, true)
    var text_width:= TITLE_FONT.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
    var right_edge:= (480.0 + text_width) * 0.5 + 14
    for x: float in [62.0, right_edge]:
        var rule:= ColorRect.new()
        rule.color = Color("86e7ff")
        rule.position = Vector2(x, 241)
        rule.size = Vector2(418 - right_edge, 1.5)
        rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ui.add_child(rule)
    _label(subtitle, Rect2(28, 225, 424, 32), 17, Color("cbeeff"), true, null, true)

func _show_settings(from: String) -> void:
    return_screen = from
    screen = "settings"
    game.visible = false
    _clear_ui()
    _reset_overlay = null
    _panel_header("SETTINGS", "Sound, feel, and a fresh start.")
    _settings_row(280, "sound", "Sound effects", "Shatters, taps & sparkling bursts", progress.sound_enabled, _toggle_sound)
    _settings_row(378, "music", "Background music", "Your crystal soundtrack", progress.music_enabled, _toggle_music)
    _settings_row(476, "haptics", "Haptic feedback", "Feel each placement", progress.haptics_enabled, _toggle_haptics)
    var reset:= _button("", Rect2(63, 614.66, 354, 88), _show_reset_confirmation, true)
    reset.name = "ResetGameButton"
    reset.tooltip_text = "Reset game"
    _apply_gem_button_skin(reset, "reset-ruby-crystal.png")
    _place_icon("reset", Rect2(73, 30.5, 27, 27), Color("ffe79a"), reset)
    var reset_divider:= ColorRect.new()
    reset_divider.position = Vector2(112, 30.5)
    reset_divider.size = Vector2(1, 27)
    reset_divider.color = Color("f6ce68")
    reset_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
    reset.add_child(reset_divider)
    _label("RESET GAME", Rect2(119, 0, 173, 88), 23, Color("ffe79a"), true, reset, true)
    var credits:= _button("Privacy & credits ↗", Rect2(120, 715, 240, 49), _show_privacy)
    _apply_gem_button_skin(credits, "help-card.svg")
    credits.add_theme_font_size_override("font_size", 15)
    credits.add_theme_color_override("font_color", RESULTS_DIGIT_COLOR)
    _label("BLOCK BUSTERS   /   VERSION %s" % ProjectSettings.get_setting("application/config/version"), Rect2(80, 786, 320, 30), 11, Color("ffe8b2"), true, null, true)

func _settings_row(y: float, icon: String, title: String, detail: String, on: bool, action: Callable) -> void:
    var card:= _reference_panel(Rect2(32, y, 416, 88), "help-card.svg")
    var badge:= _reference_panel(Rect2(23, 18, 53, 52), "help-badge.svg", card)
    var tint:= Color("ffcf67") if icon == "sound" else (Color("a1efff") if icon == "music" else Color("edc4ff"))
    _place_icon(icon, Rect2(11, 11, 31, 30), tint, badge)
    var divider:= ColorRect.new()
    divider.color = Color("81cbf0")
    divider.position = Vector2(92, 20)
    divider.size = Vector2(1, 48)
    divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(divider)
    _label(title, Rect2(110, 15, 213, 30), 18, Color("ffe8bd"), false, card, true)
    _label(detail, Rect2(110, 47, 215, 23), 13, Color("c3edff"), false, card)
    var toggle:= CheckButton.new()
    toggle.position = Vector2(12, 7)
    toggle.size = Vector2(392, 74)
    toggle.button_pressed = on
    toggle.accessibility_name = title
    var padding:= StyleBoxEmpty.new()
    padding.content_margin_right = 12
    for state in ["normal", "hover", "pressed", "hover_pressed"]:
        toggle.add_theme_stylebox_override(state, padding)
    toggle.add_theme_icon_override("checked", _switch_icon(true))
    toggle.add_theme_icon_override("unchecked", _switch_icon(false))
    toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    toggle.button_down.connect(func(): sounds.unlock_audio())
    toggle.toggled.connect(func(value: bool):
        sounds.play_ui_click()
        if icon == "sound":
            if not value:
                get_tree().create_timer(0.06).timeout.connect(func(): action.call())
            else:
                action.call()
        else:
            action.call())
    card.add_child(toggle)
    toggle.tooltip_text = ("Turn off " if on else "Turn on ") + title.to_lower()

func _show_reset_confirmation() -> void:
    if screen != "settings":
        return
    screen = "reset_confirm"
    _reset_overlay = Control.new()
    _reset_overlay.name = "ResetConfirmation"
    _reset_overlay.size = Vector2(480, 900)
    _reset_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    ui.add_child(_reset_overlay)
    var shade:= ColorRect.new()
    shade.size = Vector2(480, 900)
    shade.color = Color(0.015, 0.025, 0.065, 0.82)
    _reset_overlay.add_child(shade)
    _reference_panel(Rect2(28, 294, 424, 288), "reset-confirm-card.svg", _reset_overlay)
    _place_icon("reset", Rect2(66, 323, 32, 32), Color("ffda72"), _reset_overlay)
    var divider:= ColorRect.new()
    divider.position = Vector2(114, 320)
    divider.size = Vector2(1.5, 38)
    divider.color = Color("16d9ff")
    divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _reset_overlay.add_child(divider)
    _label("Reset your progress?", Rect2(129, 316, 294, 46), 23, Color("ffda72"), false, _reset_overlay, true)
    _label("Clear your personal best and times played?\nThis also ends any current run.", Rect2(52, 390, 376, 62), 15, Color("dcf6ff"), true, _reset_overlay)
    _reset_error = _label("", Rect2(52, 462, 376, 24), 12, Color("ffb0aa"), true, _reset_overlay)
    var cancel:= _button("Cancel", Rect2(52, 496, 180, 58), _cancel_reset, false, _reset_overlay)
    var confirm:= _button("Reset to 0", Rect2(248, 496, 180, 58), _confirm_reset, false, _reset_overlay)
    _apply_gem_button_skin(cancel, "reset-confirm-blue.svg")
    _apply_gem_button_skin(confirm, "reset-confirm-red.svg")
    for action_button in [cancel, confirm]:
        action_button.add_theme_font_size_override("font_size", 19)
        action_button.add_theme_color_override("font_color", Color("edfbff"))
        action_button.add_theme_color_override("font_hover_color", Color.WHITE)
        action_button.add_theme_color_override("font_pressed_color", Color.WHITE)
        action_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    cancel.focus_next = cancel.get_path_to(confirm)
    cancel.focus_previous = cancel.get_path_to(confirm)
    confirm.focus_next = confirm.get_path_to(cancel)
    confirm.focus_previous = confirm.get_path_to(cancel)
    cancel.grab_focus()

func _cancel_reset() -> void:
    if screen == "reset_confirm":
        _show_settings(return_screen)

func _confirm_reset() -> void:
    if screen != "reset_confirm":
        return
    var error: Error = progress.reset_progress()
    if error != OK:
        _reset_error.text = "Couldn't save the reset. Please try again."
        return
    _save_timer = -1.0
    _ending_score = 0
    _run_best_before = 0
    game.score = 0
    _score_target = 0
    _displayed_score = 0
    _record_celebrated = false
    _record_achieved = false
    _record_trigger_score = 0
    _record_announcements = 0
    _record_return_screen = "game"
    game.combo = 0
    game.lines_cleared = 0
    game.moves = 0
    return_screen = "home"
    _reset_overlay = null
    _show_home()

func _switch_icon(on: bool) -> Texture2D:
    if _switch_icons.has(on):
        return _switch_icons[on]
    var image:= Image.create(64, 36, false, Image.FORMAT_RGBA8)
    for y in range(36):
        for x in range(64):
            var point:= Vector2(x + 0.5, y + 0.5)
            var distance:= point.distance_to(Vector2(clampf(point.x, 18.0, 46.0), 18)) - 16.0
            var color:= MINT if on else Color("526080")
            color.a = clampf(0.5 - distance, 0.0, 1.0)
            var knob:= point.distance_to(Vector2(46 if on else 18, 18)) - 12.0
            color = color.lerp(Color("f6fcff"), clampf(0.5 - knob, 0.0, 1.0))
            image.set_pixel(x, y, color)
    var texture:= ImageTexture.create_from_image(image)
    _switch_icons[on] = texture
    return texture

func _toggle_music() -> void:
    progress.music_enabled = not progress.music_enabled
    sounds.set_music_enabled(progress.music_enabled)
    _save_progress()
    _show_settings(return_screen)

func _toggle_sound() -> void:
    progress.sound_enabled = not progress.sound_enabled
    sounds.enabled = progress.sound_enabled
    game.sound_enabled = progress.sound_enabled
    _save_progress()
    _show_settings(return_screen)

func _toggle_haptics() -> void:
    progress.haptics_enabled = not progress.haptics_enabled
    game.haptics_enabled = progress.haptics_enabled
    _save_progress()
    _show_settings(return_screen)

func _show_help(from: String) -> void:
    return_screen = from
    screen = "help"
    game.visible = false
    _clear_ui()
    _panel_header("HOW TO PLAY", "Make room for more.")
    _label("A little planning. A lot of satisfying clears.", Rect2(20, 254, 440, 26), 14, INK, true)
    _help_row(294, 1, "Pick your piece", "Drag one of your three\nblocks onto the grid.\nOr tap a piece, then tap\nthe board.")
    _help_row(444, 2, "Fill a line", "Complete any row or\ncolumn to clear it.\nClear several together\nfor bonus points.")
    _help_row(594, 3, "Keep the board open", "Use all three blocks to get\na fresh set. Your run ends\nwhen no piece can fit.")
    var done:= _button("GOT IT   →", Rect2(85, 758, 310, 73.6), _return_from_panel, true)
    _apply_gem_button_skin(done, "reference-gold-cta.png")
    done.add_theme_font_size_override("font_size", 22)
    done.add_theme_color_override("font_color", Color("29006b"))

func _help_row(y: float, step: int, title: String, body: String) -> void:
    var card:= _reference_panel(Rect2(34, y, 412, 144), "help-card.svg")
    var badge:= _reference_panel(Rect2(7, 0, 47, 43), "help-badge.svg", card)
    _label("%02d" % step, Rect2(0, 0, 47, 43), 19, RESULTS_DIGIT_COLOR, true, badge, true)
    var diagram:= preload("res://scripts/help_diagram.gd").new()
    diagram.position = Vector2(36, 30)
    diagram.size = Vector2(168, 90)
    diagram.configure(step, game)
    card.add_child(diagram)
    var divider:= ColorRect.new()
    divider.color = Color("85c6ed")
    divider.position = Vector2(224, 22)
    divider.size = Vector2(1, 98)
    divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(divider)
    var heading:= _label(title, Rect2(236, 19, 164, 31), 16 if step == 3 else 18, Color("ffdd88"), false, card, true)
    var title_width:= TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, heading.get_theme_font_size("font_size")).x
    heading.scale.x = minf(1.0, 162.0 / title_width)
    var instructions:= _label(body, Rect2(237, 50, 164, 72), 13, Color("d4ecff"), false, card)
    instructions.add_theme_constant_override("line_spacing", 0)
    instructions.vertical_alignment = VERTICAL_ALIGNMENT_TOP

func _show_privacy() -> void:
    screen = "privacy"
    _clear_ui()
    _reference_panel(Rect2(0, 0, 480, 900), "privacy-frame.svg")
    var back:= _button("←", Rect2(32, 32, 72, 50), func(): _show_settings(return_screen))
    _apply_gem_button_skin(back, "help-badge.svg")
    back.add_theme_font_size_override("font_size", 20)
    back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    _label("Play", Rect2(36, 94, 116, 65), 47, Color.WHITE, false, null, true)
    _label("privately.", Rect2(154, 94, 292, 65), 47, Color("00cceb"), false, null, true)
    _label("YOUR GAME STAYS YOURS", Rect2(38, 187, 404, 36), 20, Color("00cceb"), false, null, true)
    _privacy_row(232, "offline", "The puzzle can be played offline.", 45)
    _privacy_row(286, "chart", "Your scores and settings stay on\nthis device.", 54)
    _privacy_row(345, "android", "Android ads use Google AdMob and\nrequire an internet connection.", 54)
    _privacy_row(406, "play", "Revive up to three times per run by\nwatching 1, then 2, then 3 rewarded ads.", 58)
    _privacy_row(471, "shield", "Ad providers may process device and\nad interaction data. Privacy choices are\nshown when required by the ad provider.", 78)
    _privacy_row(554, "code", "Built with Godot Engine (MIT license).\nCrystal artwork and local audio.", 58)
    if is_instance_valid(_android_ads) and _android_ads.is_privacy_options_required():
        var privacy:= _button("Ad privacy choices", Rect2(32, 613, 416, 36), func(): _android_ads.show_privacy_options())
        privacy.name = "AdPrivacyChoicesButton"
        _apply_gem_button_skin(privacy, "reset-confirm-blue.svg")
    var licenses:= _button("Engine licenses", Rect2(28, 650, 424, 68), _show_licenses)
    var settings:= _button("Back to settings", Rect2(28, 728, 424, 68), func(): _show_settings(return_screen))
    for action_button in [licenses, settings]:
        _apply_gem_button_skin(action_button, "reset-confirm-blue.svg")
        action_button.add_theme_font_size_override("font_size", 22)
        action_button.add_theme_color_override("font_color", Color.WHITE)
        action_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    _label("OFFLINE PUZZLE · ADS NEED INTERNET", Rect2(28, 826, 424, 30), 14, Color("adc7e7"), true)

func _privacy_row(y: float, icon: String, text: String, height: float) -> void:
    var badge:= _reference_panel(Rect2(40, y + (height - 44) * 0.5, 46, 44), "help-badge.svg")
    _place_icon(icon, Rect2(10, 9, 26, 26), Color("a2efff"), badge)
    _label(text, Rect2(104, y, 338, height), 17, Color("f1f7ff"))

func _show_licenses() -> void:
    screen = "licenses"
    _clear_ui()
    _reference_panel(Rect2(0, 0, 480, 900), "privacy-frame.svg")
    var back:= _button("←", Rect2(26, 29, 66, 48), _show_privacy)
    _apply_gem_button_skin(back, "help-badge.svg")
    back.add_theme_font_size_override("font_size", 20)
    back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    _label("Open-source", Rect2(52, 83, 254, 49), 33, Color.WHITE, false, null, true)
    _label("credits", Rect2(305, 83, 145, 49), 33, Color("21cce9"), false, null, true)
    _label("Godot Engine & its contributors", Rect2(28, 130, 424, 31), 18, Color("c3edff"), true)
    var banner:= _panel(Rect2(33, 182, 414, 58))
    var banner_style:= StyleBoxFlat.new()
    banner_style.bg_color = Color("052848")
    banner_style.border_color = Color("25bdff")
    banner_style.set_border_width_all(2)
    banner_style.set_corner_radius_all(17)
    banner_style.shadow_color = Color(0, 0.65, 1, 0.22)
    banner_style.shadow_size = 6
    banner.add_theme_stylebox_override("panel", banner_style)
    _place_icon("godot", Rect2(24, 10, 40, 38), Color("94e9ff"), banner)
    var divider:= ColorRect.new()
    divider.position = Vector2(85, 15)
    divider.size = Vector2(2, 28)
    divider.color = Color("12cfff")
    banner.add_child(divider)
    _label("GODOT ENGINE", Rect2(102, 0, 294, 58), 22, Color("e5f8ff"), false, banner, true)
    var scroll:= ScrollContainer.new()
    scroll.position = Vector2(35, 255)
    scroll.size = Vector2(410, 366)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ui.add_child(scroll)
    var paragraphs:= VBoxContainer.new()
    paragraphs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    paragraphs.add_theme_constant_override("separation", 15)
    scroll.add_child(paragraphs)
    var text:= Engine.get_license_text() + "\n\nTHIRD-PARTY COMPONENTS\n\n"
    if FileAccess.file_exists("res://addons/block_busters_ads/LICENSE-Poing-Studios"):
        text += "POING STUDIOS ADMOB\n\n" + FileAccess.get_file_as_string("res://addons/block_busters_ads/LICENSE-Poing-Studios") + "\n\n"
    for component in Engine.get_copyright_info():
        text += str(component.get("name", "")) + "\n"
        for part in component.get("parts", []):
            for copyright in part.get("copyright", []):
                text += str(copyright) + "\n"
            text += "License: " + str(part.get("license", "")) + "\n"
        text += "\n"
    var licenses:= Engine.get_license_info()
    for name in licenses:
        text += str(name) + "\n" + str(licenses[name]) + "\n\n"
    text += "DEJAVU SANS UI FONTS\n\n" + FileAccess.get_file_as_string("res://assets/fonts/LICENSE-DejaVu.txt")
    for paragraph in text.split("\n\n", false):
        var row:= HBoxContainer.new()
        row.add_theme_constant_override("separation", 14)
        paragraphs.add_child(row)
        var accent:= ColorRect.new()
        accent.custom_minimum_size.x = 3
        accent.color = Color("13c8ef")
        accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.add_child(accent)
        var credits:= RichTextLabel.new()
        credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        credits.fit_content = true
        credits.scroll_active = false
        credits.add_theme_font_size_override("normal_font_size", 14)
        credits.add_theme_color_override("default_color", Color("f0f7ff"))
        credits.text = paragraph
        row.add_child(credits)
    var privacy:= _button("Back to privacy", Rect2(28, 647, 424, 68), _show_privacy)
    _apply_gem_button_skin(privacy, "reset-confirm-blue.svg")
    privacy.add_theme_font_size_override("font_size", 23)
    privacy.add_theme_color_override("font_color", Color.WHITE)
    privacy.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    _label("──────────  ◇  ──────────", Rect2(42, 737, 396, 26), 19, Color("52ddff"), true)
    var developer:= _panel(Rect2(57, 782, 366, 46))
    var developer_style:= banner_style.duplicate() as StyleBoxFlat
    developer_style.bg_color = Color("011a31")
    developer_style.set_corner_radius_all(23)
    developer.add_theme_stylebox_override("panel", developer_style)
    _label("Developed By:", Rect2(16, 0, 139, 46), 18, Color.WHITE, false, developer)
    _label("Preetham Kasarla", Rect2(155, 0, 200, 46), 18, Color("00e4ed"), false, developer, true)

func _return_from_panel() -> void:
    if screen == "licenses":
        _show_privacy()
    elif screen == "privacy":
        _show_settings(return_screen)
    elif return_screen == "pause":
        screen = "game"
        _pause()
    else:
        _show_home()

func _save_progress() -> void:
    if not is_instance_valid(progress):
        return
    _save_timer = -1.0
    var error: Error = progress.save_data()
    if error != OK:
        push_warning("Local progress could not be saved (%s)." % error_string(error))

func _format_score(value: int) -> String:
    var text:= str(value)
    var result:= ""
    for i in range(text.length()):
        if i > 0 and (text.length() - i) % 3 == 0:
            result += ","
        result += text[i]
    return result

func _prepare_capture() -> void:
    match _capture_screen:
        "game":
            _start_run()
        "settings": _show_settings("home")
        "help": _show_help("home")
        "over":
            _on_finished(2460)
            _show_results()
        "ending":
            _start_run()
            _on_finished(2460)
        "pause":
            _start_run()
            _pause()
        _: _show_home()

func _capture() -> void:
    if _captured:
        return
    _captured = true
    await RenderingServer.frame_post_draw
    if _capture_path.is_empty():
        _capture_path = "user://" + _capture_screen + ".png"
    var error:= get_viewport().get_texture().get_image().save_png(_capture_path)
    print("SCREENSHOT ", _capture_screen, " ", _capture_path, " error=", error)
    get_tree().quit(0 if error == OK else 1)
