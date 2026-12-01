extends Node2D


const DURATION:= 3.2
const MAX_PARTICLES:= 96
const MAX_FIREWORKS:= 7
const STREAKS_PER_FIREWORK:= 12
const ART_PATH:= "res://assets/ui/royal-record-emblem.png"
const EMBLEM_CENTER:= Vector2(240, 405)
const EMBLEM_SIZE:= Vector2(300, 300)
const BEST_PANEL:= Rect2(258, 78, 198, 62)
const GOLD:= Color("ffe294")
const ICE:= Color("b2efff")
const VIOLET:= Color("b992ff")
const FIREWORKS:= [
    {"time": 0.0, "position": Vector2(357, 109), "count": 10, "speed": 40.0, "life": 0.65, "radius": 34.0},
    {"time": 0.48, "position": Vector2(60, 321), "count": 23, "speed": 98.0, "life": 1.18, "radius": 84.0},
    {"time": 0.555, "position": Vector2(420, 321), "count": 23, "speed": 102.0, "life": 1.22, "radius": 84.0},
    {"time": 1.075, "position": Vector2(240, 406), "count": 16, "speed": 116.0, "life": 1.05, "radius": 166.0},
    {"time": 1.55, "position": Vector2(73, 465), "count": 20, "speed": 85.0, "life": 1.13, "radius": 67.0},
    {"time": 1.68, "position": Vector2(407, 459), "count": 20, "speed": 86.0, "life": 1.1, "radius": 67.0},
    {"time": 2.13, "position": Vector2(240, 344), "count": 14, "speed": 83.0, "life": 0.84, "radius": 112.0},
]

static var _shared_texture: Texture2D
static var _load_attempted:= false
var _font: Font
var _elapsed:= 0.0
var _active:= false
var _score:= 0
var _previous_best:= 0
var _event_index:= 0
var _particle_peak:= 0
var _particles: Array[Dictionary] = []
var _panel_style:= StyleBoxFlat.new()

func _init() -> void:
    z_index = 60
    set_process(false)
    set_process_input(false)
    set_process_unhandled_input(false)
    _panel_style.bg_color = Color.TRANSPARENT
    _panel_style.set_border_width_all(2)
    _panel_style.set_corner_radius_all(14)
    _panel_style.shadow_size = 12

func configure(font: Font) -> void:
    _font = font
    _ensure_art()
    queue_redraw()

func _ensure_art() -> void:
    if _load_attempted:
        return
    _load_attempted = true

    if FileAccess.file_exists(ART_PATH):
        var image:= Image.new()
        if image.load_png_from_buffer(FileAccess.get_file_as_bytes(ART_PATH)) == OK:
            _shared_texture = ImageTexture.create_from_image(image)
    if _shared_texture == null and ResourceLoader.exists(ART_PATH):
        _shared_texture = load(ART_PATH) as Texture2D

func start(score: int, previous_best: int) -> void:
    reset()
    _ensure_art()
    _score = maxi(0, score)
    _previous_best = maxi(0, previous_best)
    _active = true
    _emit_due_fireworks()
    queue_redraw()

func advance(delta: float) -> void:
    if not _active or delta <= 0.0:
        return
    _elapsed = minf(DURATION, _elapsed + delta)
    for index in range(_particles.size() - 1, -1, -1):
        var particle:= _particles[index]
        if _elapsed - float(particle["birth"]) >= float(particle["life"]):
            _particles.remove_at(index)
    _emit_due_fireworks()
    if _elapsed >= DURATION:
        _active = false
        _particles.clear()
    queue_redraw()

func reset() -> void:
    _active = false
    _elapsed = 0.0
    _score = 0
    _previous_best = 0
    _event_index = 0
    _particle_peak = 0
    _particles.clear()
    queue_redraw()

func is_active() -> bool:
    return _active

func get_state() -> Dictionary:
    var stars:= 0
    var chips:= 0
    for particle in _particles:
        if bool(particle["chip"]):
            chips += 1
        else:
            stars += 1
    return {"active": _active, "elapsed": _elapsed, "duration": DURATION,
        "score": _score, "previous_best": _previous_best, "particles": _particles.size(),
        "stars": stars, "chips": chips, "max_particles": MAX_PARTICLES,
        "particle_peak": _particle_peak, "fireworks_emitted": _event_index,
        "max_fireworks": MAX_FIREWORKS, "art_ready": _shared_texture != null,
        "max_luminous_streaks": MAX_FIREWORKS * STREAKS_PER_FIREWORK,
        "phase": _phase(), "alpha": _alpha(), "emblem_scale": _emblem_scale()}

func _phase() -> String:
    if not _active:
        return "idle"
    if _elapsed < 0.35:
        return "best_hit"
    if _elapsed < 0.72:
        return "reveal"
    return "hold" if _elapsed < 2.55 else "fade"

func _alpha() -> float:
    if not _active:
        return 0.0
    return 1.0 - smoothstep(2.55, DURATION, _elapsed)

func _emblem_scale() -> float:
    if not _active or _elapsed < 0.35:
        return 0.0
    var progress:= clampf((_elapsed - 0.35) / 0.37, 0.0, 1.0)
    var remaining:= progress - 1.0

    var back:= 1.0 + 2.1 * pow(remaining, 3.0) + 1.1 * pow(remaining, 2.0)
    return 0.38 + back * 0.62

func _emit_due_fireworks() -> void:
    while _event_index < FIREWORKS.size() and float(FIREWORKS[_event_index]["time"]) <= _elapsed:
        var event: Dictionary = FIREWORKS[_event_index]
        var birth:= float(event["time"])
        var life:= float(event["life"])

        if _elapsed - birth < life:
            for index in range(int(event["count"])):
                var seed:= index + _event_index * 31
                var angle:= float(index) * 2.399963 + float(_event_index) * 0.67
                var direction:= Vector2.from_angle(angle)
                var chip:= index % 3 == 0


                var color_index:= (floori(float(index) / 3.0) + _event_index) % 3
                var tint:= GOLD if color_index == 0 else (ICE if color_index == 1 else VIOLET)
                var particle_life:= life * (0.79 + fposmod(float(seed) * 0.171, 0.21))
                if _elapsed - birth >= particle_life:
                    continue
                if _particles.size() >= MAX_PARTICLES:
                    _particles.pop_front()
                _particles.append({"origin": event["position"], "birth": birth,
                    "life": particle_life, "chip": chip, "tint": tint,
                    "velocity": direction * float(event["speed"]) * (0.45 + fposmod(float(seed) * 0.137, 0.8)),
                    "offset": direction * (3.0 + fposmod(float(seed) * 0.319, 14.0) if _event_index else 24.0),
                    "rotation": angle, "spin": -2.1 + fposmod(float(seed) * 0.47, 4.2),
                    "size": (5.1 + fposmod(float(seed) * 0.371, 2.9)) if chip else (2.2 + fposmod(float(seed) * 0.21, 2.1))})
            _particle_peak = maxi(_particle_peak, _particles.size())
        _event_index += 1

func _particle_position(particle: Dictionary, age: float) -> Vector2:
    var progress:= clampf(age / float(particle["life"]), 0.0, 1.0)
    return Vector2(particle["origin"]) + Vector2(particle["offset"]) + Vector2(particle["velocity"]) * age * (1.0 - progress * 0.28) + Vector2(0.0, age * age * 24.0)

func _draw() -> void:
    if not _active:
        return
    var alpha:= _alpha()
    var reveal:= smoothstep(0.0, 0.35, _elapsed)

    draw_rect(Rect2(0, 188, 480, 680), Color(0.015, 0.025, 0.075, alpha * reveal * 0.17))
    _draw_best_hit(alpha)
    for event in FIREWORKS:
        var age:= _elapsed - float(event["time"])
        if age >= 0.0 and age < 0.9:
            var strength:= (1.0 - smoothstep(0.12, 0.9, age)) * alpha
            var origin: Vector2 = event["position"]
            _draw_rays(origin, float(event["radius"]) * (0.55 + age * 0.7), strength * 0.82, float(event["time"]) * 4.0)
            _draw_firework_streaks(event, age, alpha)
    _draw_title(alpha)
    var emblem_scale:= _emblem_scale()
    if emblem_scale > 0.0:
        _draw_emblem(emblem_scale, alpha * smoothstep(0.35, 0.48, _elapsed))
    for particle in _particles:
        _draw_particle(particle, alpha)

    if emblem_scale > 0.95:
        for index in range(6):
            var phase:= _elapsed * 3.1 + float(index) * 1.47
            var brightness:= pow(maxf(0.0, sin(phase)), 5.0) * alpha
            var angle:= float(index) * TAU / 6.0 - PI * 0.5
            var glint:= EMBLEM_CENTER + Vector2.from_angle(angle) * Vector2(153, 127)
            _star(glint, 4.0 + brightness * 3.7, Color(GOLD if index % 2 else ICE, brightness), 0.0)

func _draw_best_hit(alpha: float) -> void:
    var hit:= 1.0 - smoothstep(0.1, 0.85, _elapsed)
    var shimmer:= 0.48 + 0.18 * sin(_elapsed * 6.2)
    _panel_style.border_color = Color(GOLD, alpha * (0.56 + hit * 0.42))
    _panel_style.shadow_color = Color(1.0, 0.66, 0.17, alpha * (0.17 + hit * 0.28))
    draw_style_box(_panel_style, BEST_PANEL.grow(1.0 + hit * 1.5))
    _star(Vector2(448, 115), 6.0 + hit * 5.0, Color(GOLD, alpha * shimmer), 0.0)
    _crown(Vector2(357, 98 - hit * 4.0), 0.65 + smoothstep(0.0, 0.2, _elapsed) * 0.35, alpha)
    if _elapsed < 0.77:
        var travel:= clampf(_elapsed / 0.77, 0.0, 1.0)
        var arc:= PackedVector2Array()
        for index in range(23):
            var progress:= travel * float(index) / 22.0
            arc.append(Vector2(357, 116).lerp(EMBLEM_CENTER, progress) + Vector2(83.0 * sin(progress * PI), -62.0 * sin(progress * PI)))
        if arc.size() > 1:
            draw_polyline(arc, Color(GOLD, alpha * (1.0 - travel) * 0.12), 8.0, true)
            draw_polyline(arc, Color(Color("fff1c6"), alpha * (1.0 - travel) * 0.7), 1.6, true)
            _star(arc[arc.size() - 1], 5.0, Color(GOLD, alpha * (1.0 - travel)), 0.0)

func _draw_title(alpha: float) -> void:
    if _font == null or _elapsed < 0.27:
        return
    var appear:= smoothstep(0.27, 0.53, _elapsed)
    var center:= Vector2(240, 234 + (1.0 - appear) * 8.0)
    _text("NEW HIGH SCORE", center, 30, Color(Color("fff0af"), alpha * appear), 426.0, true)
    _text("PREVIOUS BEST  " + _format_number(_previous_best), Vector2(240, 258), 12, Color(Color("bed7ff"), alpha * appear * 0.94), 410.0, false)
    var line_alpha:= alpha * appear * 0.44
    draw_line(Vector2(55, 248), Vector2(114, 248), Color(GOLD, line_alpha), 1.0, true)
    draw_line(Vector2(366, 248), Vector2(425, 248), Color(GOLD, line_alpha), 1.0, true)
    _star(Vector2(48, 248), 3.7, Color(GOLD, alpha * appear), 0.0)
    _star(Vector2(432, 248), 3.7, Color(GOLD, alpha * appear), 0.0)

func _draw_emblem(emblem_scale: float, alpha: float) -> void:
    var float_y:= sin(maxf(0.0, _elapsed - 0.72) * 2.1) * 2.5
    var center:= EMBLEM_CENTER + Vector2(0, float_y)
    _draw_rays(center + Vector2(0, -4), 161.0 + sin(_elapsed * 2.0) * 8.0, alpha * 0.33, _elapsed * 0.05)
    draw_circle(center, 118.0 * emblem_scale, Color(0.23, 0.4, 1.0, alpha * 0.045))
    if _shared_texture != null:
        var dimensions:= EMBLEM_SIZE * emblem_scale
        draw_texture_rect(_shared_texture, Rect2(center - dimensions * 0.5, dimensions), false, Color(1.0, 1.0, 1.0, alpha))

    if _font != null:
        var caption_center:= center + Vector2(0, 26.0 * emblem_scale)
        _text("NEW BEST", caption_center, maxi(12, roundi(27.0 * emblem_scale)), Color(Color("ffeab0"), alpha), 208.0 * emblem_scale, true)
        _star(center + Vector2(-113.0, 27.0) * emblem_scale, 4.3 * emblem_scale, Color(GOLD, alpha), 0.0)
        _star(center + Vector2(113.0, 27.0) * emblem_scale, 4.3 * emblem_scale, Color(GOLD, alpha), 0.0)

func _draw_particle(particle: Dictionary, alpha: float) -> void:
    var age:= maxf(0.0, _elapsed - float(particle["birth"]))
    var progress:= clampf(age / float(particle["life"]), 0.0, 1.0)
    var opacity:= (1.0 - smoothstep(0.32, 1.0, progress)) * alpha
    var center:= _particle_position(particle, age)
    var rotation:= float(particle["rotation"]) + age * float(particle["spin"])
    var tint:= Color(particle["tint"], opacity)
    var radius:= float(particle["size"]) * (0.78 + (1.0 - progress) * 0.22)


    if age > 0.01:
        for segment in range(3):
            var head:= _particle_position(particle, maxf(0.0, age - float(segment) * 0.055))
            var tail:= _particle_position(particle, maxf(0.0, age - float(segment + 1) * 0.055))
            var taper:= 1.0 - float(segment) / 3.0
            draw_line(tail, head, Color(tint, opacity * taper * 0.15), 4.0 * taper, true)
            draw_line(tail, head, Color(tint, opacity * taper * 0.76), 1.2 * taper, true)
    if bool(particle["chip"]):
        _gem(center, radius, tint, rotation)
    else:
        var flicker:= 0.67 + 0.33 * sin(age * 18.0 + float(particle["rotation"]))
        _star(center, radius, Color(tint, opacity * flicker), rotation * 0.22)

func _draw_firework_streaks(event: Dictionary, age: float, alpha: float) -> void:
    var center: Vector2 = event["position"]
    var progress:= clampf(age / 0.9, 0.0, 1.0)
    var strength:= alpha * smoothstep(0.0, 0.025, age) * (1.0 - smoothstep(0.16, 0.9, age))
    var radius:= float(event["radius"])
    var seed:= float(event["time"]) * 5.3
    for index in range(STREAKS_PER_FIREWORK):
        var angle:= float(index) * TAU / float(STREAKS_PER_FIREWORK) + seed
        var direction:= Vector2.from_angle(angle)
        var reach:= radius * (0.76 + fposmod(float(index) * 0.213, 0.5))
        var head_distance:= 6.0 + reach * pow(progress, 0.65)
        var tail_length:= (18.0 + fposmod(float(index) * 0.71, 16.0)) * (1.0 - progress * 0.38)
        var head:= center + direction * head_distance + Vector2(0, age * age * 12.0)
        var tail:= center + direction * maxf(3.0, head_distance - tail_length) + Vector2(0, age * age * 7.0)
        var tint:= GOLD if index % 2 else ICE
        var normal:= Vector2(- direction.y, direction.x)
        var tapered:= PackedVector2Array([tail, head + normal * 1.0, head - normal * 1.0])
        draw_line(tail, head, Color(tint, strength * 0.13), 7.0, true)
        draw_polygon(tapered, PackedColorArray([Color(tint, 0.0), Color(tint, strength * 0.9), Color(tint, strength * 0.9)]))
        draw_line(head - direction * minf(7.0, tail_length), head, Color(1.0, 0.99, 0.95, strength * 0.85), 0.9, true)
        if index % 3 == 0:
            _star(head, 3.1, Color(tint, strength), angle * 0.13)
    var flash:= alpha * (1.0 - smoothstep(0.0, 0.34, age))
    draw_circle(center, 12.0, Color(ICE, flash * 0.12))
    _star(center, 10.0 + flash * 4.0, Color(1.0, 0.98, 0.88, flash * 0.95), 0.0)

func _draw_rays(center: Vector2, radius: float, strength: float, rotation: float) -> void:
    for index in range(10):
        var angle:= float(index) * TAU / 10.0 + rotation
        var direction:= Vector2.from_angle(angle)
        var normal:= Vector2(- direction.y, direction.x)
        var length:= radius * (0.74 + float(index % 3) * 0.13)
        var tint:= GOLD if index % 3 == 0 else ICE
        var points:= PackedVector2Array([center, center + direction * length * 0.53 + normal * 6.5, center + direction * length, center + direction * length * 0.53 - normal * 6.5])
        draw_polygon(points, PackedColorArray([Color(tint, strength * 0.3), Color(tint, strength * 0.12), Color(tint, 0.0), Color(tint, strength * 0.12)]))
        draw_line(center + direction * 6.0, center + direction * length * 0.83, Color(tint, strength * 0.23), 0.8, true)

func _star(center: Vector2, radius: float, color: Color, rotation: float) -> void:
    if color.a <= 0.002:
        return
    var points:= PackedVector2Array()
    for index in range(8):
        var length:= radius if index % 2 == 0 else radius * 0.19
        points.append(center + Vector2.from_angle(rotation - PI * 0.5 + float(index) * TAU / 8.0) * length)
    draw_circle(center, radius * 0.55, Color(color, color.a * 0.1))
    draw_colored_polygon(points, color)
    draw_circle(center, maxf(0.7, radius * 0.15), Color(1.0, 1.0, 0.96, color.a))

func _gem(center: Vector2, radius: float, color: Color, rotation: float) -> void:
    var vertices:= PackedVector2Array()
    for point in [Vector2(0, -1.35), Vector2(0.59, -0.3), Vector2(0.4, 0.65), Vector2(0, 1.25), Vector2(-0.54, 0.18), Vector2(-0.37, -0.67)]:
        vertices.append(center + Vector2(point).rotated(rotation) * radius)
    var facet:= center + Vector2(0.04, -0.06).rotated(rotation) * radius
    draw_circle(center, radius * 1.3, Color(color, color.a * 0.09))
    draw_colored_polygon(vertices, Color(color.darkened(0.12), color.a))
    draw_colored_polygon(PackedVector2Array([vertices[0], vertices[1], facet]), Color(color.lightened(0.66), color.a))
    draw_colored_polygon(PackedVector2Array([vertices[1], vertices[2], vertices[3], facet]), Color(color.darkened(0.34), color.a))
    draw_colored_polygon(PackedVector2Array([vertices[3], vertices[4], facet]), Color(color.lightened(0.28), color.a))
    draw_line(vertices[0], vertices[3], Color(0.97, 0.99, 1.0, color.a * 0.78), 0.7, true)
    vertices.append(vertices[0])
    draw_polyline(vertices, Color(0.92, 0.98, 1.0, color.a * 0.93), 0.85, true)

func _crown(center: Vector2, crown_scale: float, alpha: float) -> void:
    var points:= PackedVector2Array()
    for point in [Vector2(-18, 8), Vector2(-22, -8), Vector2(-9, -1), Vector2(0, -17), Vector2(9, -1), Vector2(22, -8), Vector2(18, 8)]:
        points.append(center + Vector2(point) * crown_scale)
    draw_colored_polygon(points, Color(Color("eeb84b"), alpha))
    draw_line(center + Vector2(-17, 7) * crown_scale, center + Vector2(17, 7) * crown_scale, Color(Color("fff4bd"), alpha), 2.0, true)
    draw_line(center + Vector2(0, -15) * crown_scale, center + Vector2(0, 5) * crown_scale, Color(Color("fff4ba"), alpha * 0.8), 1.2, true)
    for point in [Vector2(-22, -8), Vector2(0, -17), Vector2(22, -8)]:
        draw_circle(center + Vector2(point) * crown_scale, 1.7 * crown_scale, Color(Color("fff1ab"), alpha))

func _text(value: String, center: Vector2, size: int, color: Color, max_width: float, golden: bool) -> void:
    if _font == null or color.a <= 0.001:
        return
    var font_size:= size
    var width:= _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    if width > max_width:
        font_size = maxi(10, floori(float(size) * max_width / width))
        width = _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    var baseline:= center + Vector2(- width * 0.5, (_font.get_ascent(font_size) - _font.get_descent(font_size)) * 0.5)
    if golden:
        draw_string_outline(_font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(GOLD, color.a * 0.12))
        draw_string_outline(_font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, Color(0.17, 0.1, 0.06, color.a))
        draw_string(_font, baseline + Vector2(0, 1.7), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Color("bd802b"), color.a))
    draw_string(_font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _format_number(value: int) -> String:
    var digits:= str(maxi(0, value))
    var formatted:= ""
    for index in range(digits.length()):
        if index > 0 and (digits.length() - index) % 3 == 0:
            formatted += ","
        formatted += digits.substr(index, 1)
    return formatted
