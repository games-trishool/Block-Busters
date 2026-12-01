extends Node2D


signal reward_merged(amount: int)
signal all_settled()

const MAX_REWARDS:= 8
const MAX_PARTICLES:= 48
const MAX_RAY_BURSTS:= MAX_REWARDS + 1
const BOARD_RECT:= Rect2(24, 188, 432, 432)
const PLACEMENT_DURATION:= 0.7
const CLEAR_DURATION:= 1.4
const CLEAR_FONT_SIZE:= 48
const CLEAR_FLIGHT_START:= 0.42
const CLEAR_RAY_FADE_END:= 0.7
const MERGE_PULSE_SECONDS:= 0.28
const PLACEMENT_COALESCE_WINDOW:= 0.16
const GOLD:= Color("ffe49a")
const ICE:= Color("b9efff")
const CHIP_COLORS:= [Color("79d9ff"), Color("bd96ff"), Color("ff8fc7"), Color("88edff")]
const RenderBatch = preload("res://scripts/render_batch.gd")

class RewardFace:
    extends Node2D


    var font: Font
    var text:= ""
    var font_size:= 48
    var baseline:= Vector2.ZERO
    var clear:= true
    var diamond:= false
    var redraws:= 0

    func _draw() -> void:
        if font == null or text.is_empty():
            return
        redraws += 1
        var tint:= ICE if diamond else GOLD
        var bevel:= Color("86d8ff") if diamond else Color("f7bc55")
        var face:= Color("effdff") if diamond else Color("fff5d4")
        if clear:
            draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(tint, 0.1))
        draw_string(font, baseline + Vector2(0, 2.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.03, 0.07, 0.17, 0.95))
        draw_string_outline(font, baseline + Vector2(0, 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3 if clear else 2, Color(bevel, 0.88))
        draw_string(font, baseline + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, bevel)
        draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, face)
        draw_string_outline(font, baseline + Vector2(0, -0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, Color(1.0, 1.0, 0.96, 0.7))

var _panel_rect:= Rect2(24, 111, 226, 61)
var _target:= Vector2(105, 149)
var _font: Font
var _entries: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _sequence:= 0
var _generation:= 0
var _unemitted_points:= 0
var _had_activity:= false
var _merge_pulse_remaining:= 0.0
var _merge_clear:= false
var _merge_seed:= 0
var _pulse_style:= StyleBoxFlat.new()
var _face_layouts:= 0
var _effect_batch:= RenderBatch.new()
var _effect_edges:= PackedVector2Array()
var _effect_edge_colors:= PackedColorArray()
var _disc_unit:= PackedVector2Array()
var _disc_indices:= PackedInt32Array()
var _star_units: Array[PackedVector2Array] = []
var _star_indices: Array[PackedInt32Array] = []
var _chip_unit:= PackedVector2Array([Vector2(-0.58, -0.7), Vector2(0.38, -1.0), Vector2(1.0, -0.16), Vector2(0.15, 0.95), Vector2(-1.0, 0.32), Vector2(-0.1, -0.05)])
var _triangle_indices:= PackedInt32Array([0, 1, 2])
var _quad_indices:= PackedInt32Array([0, 1, 2, 0, 2, 3])
var _effect_batch_commands:= 0
var _effect_triangles:= 0

func _init() -> void:

    z_index = 50
    set_process(false)
    _pulse_style.bg_color = Color.TRANSPARENT
    _pulse_style.set_border_width_all(1)
    _pulse_style.set_corner_radius_all(12)
    _pulse_style.shadow_size = 8

    for index in range(16):
        _disc_unit.append(Vector2.from_angle(TAU * float(index) / 16.0))
    for index in range(1, 15):
        _disc_indices.append_array(PackedInt32Array([0, index, index + 1]))
    for count in [8, 16]:
        var points:= PackedVector2Array()
        for index in range(count):
            var length:= 0.16 if index % 2 == 1 else (0.48 if count == 16 and index % 4 == 2 else 1.0)
            points.append(Vector2.from_angle(- PI * 0.5 + TAU * float(index) / float(count)) * length)
        _star_units.append(points)
        _star_indices.append(Geometry2D.triangulate_polygon(points))

func configure(panel_rect: Rect2, target: Vector2, font: Font) -> void:
    _panel_rect = panel_rect
    _target = target
    _font = font
    queue_redraw()

func spawn_placement(amount: int) -> void:
    var origin:= Vector2(_panel_rect.end.x - 37.0, _panel_rect.position.y + _panel_rect.size.y * 0.53)
    _spawn(amount, "placement", origin, 0)

func spawn_clear(amount: int, origin: Vector2, lines: int = 1) -> void:

    var half_width:= 60.0
    if _font:
        half_width = maxf(half_width, _font.get_string_size(_text(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, CLEAR_FONT_SIZE).x * 0.5 + 8.0)
    half_width = minf(half_width, BOARD_RECT.size.x * 0.5 - 8.0)
    var safe_origin:= Vector2(
        clampf(origin.x, BOARD_RECT.position.x + half_width, BOARD_RECT.end.x - half_width),
        clampf(origin.y, BOARD_RECT.position.y + 50.0, BOARD_RECT.end.y - 44.0))
    _spawn(amount, "clear", safe_origin, maxi(1, lines))

func _spawn(amount: int, kind: String, origin: Vector2, lines: int) -> void:
    if amount <= 0:
        return
    _sequence += 1
    _had_activity = true
    if kind == "placement":
        for index in range(_entries.size() - 1, -1, -1):
            var nearby:= _entries[index]
            if nearby["kind"] == "placement" and float(nearby["age"]) < PLACEMENT_COALESCE_WINDOW:


                nearby["amount"] = int(nearby["amount"]) + amount
                nearby["coalesced"] = int(nearby["coalesced"]) + 1
                _refresh_face(nearby)
                _emit_sparks(nearby["origin"], GOLD, 3, _sequence, 32.0, 0.22)
                queue_redraw()
                return
    if _entries.size() >= MAX_REWARDS:

        var chosen:= _entries.size() - 1
        for index in range(_entries.size() - 1, -1, -1):
            if _entries[index]["kind"] == kind:
                chosen = index
                break
        var entry:= _entries[chosen]
        entry["amount"] = int(entry["amount"]) + amount
        entry["coalesced"] = int(entry["coalesced"]) + 1
        if kind == "clear" and entry["kind"] != kind:
            entry["kind"] = kind
            entry["origin"] = origin
            entry["age"] = 0.0
            entry["duration"] = CLEAR_DURATION if kind == "clear" else PLACEMENT_DURATION
        entry["lines"] = maxi(int(entry["lines"]), lines)
        _refresh_face(entry)
    else:
        _entries.append({"amount": amount, "kind": kind, "origin": origin,
            "age": 0.0, "duration": CLEAR_DURATION if kind == "clear" else PLACEMENT_DURATION,
            "seed": _sequence, "trail_clock": 0.0, "lines": lines, "coalesced": 0})
        _refresh_face(_entries.back())
    if kind == "clear":
        _emit_crystal_burst(origin, _sequence, 14, 68.0, 0.5)
    else:
        _emit_sparks(origin, GOLD, 4, _sequence, 42.0, 0.3)
    queue_redraw()

func _refresh_face(entry: Dictionary) -> void:
    var face:= entry.get("face") as RewardFace
    if face == null:
        face = RewardFace.new()
        face.set_process(false)
        add_child(face)
        entry["face"] = face
    face.font = _font
    face.text = _text(int(entry["amount"]))
    face.clear = entry["kind"] == "clear"
    face.diamond = int(entry["lines"]) >= 3
    face.font_size = CLEAR_FONT_SIZE if face.clear else 21
    var width:= _font.get_string_size(face.text, HORIZONTAL_ALIGNMENT_LEFT, -1, face.font_size).x if _font else 0.0
    face.baseline = Vector2(- width * 0.5, (_font.get_ascent(face.font_size) - _font.get_descent(face.font_size)) * 0.5) if _font else Vector2.ZERO
    entry["text_width"] = width
    _face_layouts += 1
    face.queue_redraw()
    _update_visual(entry)

func _update_visual(entry: Dictionary) -> Dictionary:
    var visual:= _visual(entry)
    entry["visual"] = visual
    var face: RewardFace = entry["face"]
    var base_size:= float(face.font_size)
    var fit:= (240.0 if face.clear else 90.0) / maxf(1.0, float(entry["text_width"]))
    var scale_amount:= minf(float(visual["font_size"]) / base_size, fit)
    face.position = visual["position"]
    face.scale = Vector2.ONE * scale_amount
    face.modulate.a = float(visual["alpha"])
    face.visible = face.modulate.a > 0.0
    visual["text_width"] = float(entry["text_width"]) * scale_amount
    return visual

func _retire_face(entry: Dictionary) -> void:
    var face:= entry.get("face") as RewardFace
    if is_instance_valid(face):
        face.visible = false
        face.queue_free()

func advance(delta: float) -> void:
    if delta <= 0.0 or not is_active():
        return
    var step:= maxf(0.0, delta)
    var generation:= _generation
    _merge_pulse_remaining = maxf(0.0, _merge_pulse_remaining - step)
    if _merge_pulse_remaining <= 0.0:
        _merge_clear = false
    for index in range(_particles.size() - 1, -1, -1):
        var particle:= _particles[index]
        particle["age"] = float(particle["age"]) + step
        if float(particle["age"]) >= float(particle["duration"]):
            _particles.remove_at(index)
    var merges: Array[int] = []
    for index in range(_entries.size() - 1, -1, -1):
        var entry:= _entries[index]
        entry["age"] = float(entry["age"]) + step
        var duration:= float(entry["duration"])
        if float(entry["age"]) >= duration:
            var overshoot:= float(entry["age"]) - duration
            merges.push_front(int(entry["amount"]))
            _unemitted_points += int(entry["amount"])
            _retire_face(entry)
            _entries.remove_at(index)
            _merge_pulse_remaining = maxf(_merge_pulse_remaining, MERGE_PULSE_SECONDS - overshoot)
            if entry["kind"] == "clear":
                _merge_clear = _merge_clear or overshoot < MERGE_PULSE_SECONDS
                _merge_seed = int(entry["seed"]) + 91
                _emit_crystal_burst(_target, _merge_seed, 14, 88.0, 0.34, overshoot)
            else:
                _emit_sparks(_target, ICE, 10, int(entry["seed"]) + 91, 92.0, 0.3, overshoot)
        else:
            entry["trail_clock"] = float(entry["trail_clock"]) + step
            var visual:= _update_visual(entry)
            if visual["phase"] == "fly" and float(entry["trail_clock"]) >= 0.035:
                entry["trail_clock"] = fmod(float(entry["trail_clock"]), 0.035)
                if entry["kind"] == "clear":
                    _emit_flight_sparks(entry, visual)
                else:
                    _emit_sparks(visual["position"], GOLD, 1,
                        int(entry["seed"]) + int(float(entry["age"]) * 90.0), 18.0, 0.2)

    for amount in merges:
        _unemitted_points -= amount
        reward_merged.emit(amount)
        if generation != _generation:
            return
    queue_redraw()
    if _had_activity and not is_active():
        _had_activity = false
        all_settled.emit()

func reset() -> void:
    _generation += 1
    _unemitted_points = 0
    for entry in _entries:
        _retire_face(entry)
    _entries.clear()
    _particles.clear()
    _effect_batch.clear()
    _effect_edges.clear()
    _effect_edge_colors.clear()
    _effect_batch_commands = 0
    _effect_triangles = 0
    _merge_pulse_remaining = 0.0
    _merge_clear = false
    _had_activity = false
    queue_redraw()

func pending_points() -> int:
    var total:= _unemitted_points
    for entry in _entries:
        total += int(entry["amount"])
    return total

func is_active() -> bool:
    return not _entries.is_empty() or not _particles.is_empty() or _merge_pulse_remaining > 0.0

func get_state() -> Dictionary:
    var entries: Array[Dictionary] = []
    var stars:= 0
    var chips:= 0
    var rays:= 1 if _merge_clear and _merge_pulse_remaining > 0.0 else 0
    var face_redraws:= 0
    for particle in _particles:
        if particle["kind"] == "chip":
            chips += 1
        else:
            stars += 1
    for entry in _entries:
        var visual:= _visual(entry)
        face_redraws += int(entry["face"].redraws)
        if entry["kind"] == "clear" and float(visual["flight"]) < CLEAR_RAY_FADE_END:
            rays += 1
        entries.append({"kind": entry["kind"], "amount": entry["amount"], "age": entry["age"],
            "phase": visual["phase"], "position": visual["position"], "alpha": visual["alpha"],
            "font_size": visual["font_size"], "coalesced": entry["coalesced"], "lines": entry["lines"]})
    return {"active_count": _entries.size(), "pending_points": pending_points(),
        "particles": _particles.size(), "merge_pulse": _merge_pulse_remaining,
        "stars": stars, "chips": chips, "rays": rays,
        "entries": entries, "max_rewards": MAX_REWARDS, "max_particles": MAX_PARTICLES,
        "max_ray_bursts": MAX_RAY_BURSTS, "face_layouts": _face_layouts,
        "active_face_redraws": face_redraws, "retained_faces": _entries.size(),
        "effect_batch_commands": _effect_batch_commands, "effect_triangles": _effect_triangles}

func _visual(entry: Dictionary) -> Dictionary:
    var clear: bool = entry["kind"] == "clear"
    var age:= float(entry["age"])
    var appear:= 0.14 if clear else 0.12
    var launch:= CLEAR_FLIGHT_START if clear else 0.22
    var duration:= float(entry["duration"])
    var flight:= clampf((age - launch) / (duration - launch), 0.0, 1.0)
    var reveal:= clampf(age / appear, 0.0, 1.0)
    var phase:= "appear" if age < appear else ("hold" if age < launch else "fly")
    var eased:= flight * flight * (3.0 - 2.0 * flight)
    var position:= _position(entry, eased)
    var size:= lerpf(float(CLEAR_FONT_SIZE) if clear else 21.0, 24.0 if clear else 19.0, eased)
    var pop:= 0.78 + 0.22 * (1.0 - pow(1.0 - reveal, 3.0))
    var alpha:= reveal * (1.0 - smoothstep(0.84, 1.0, flight) * 0.7)
    return {"position": position, "alpha": alpha, "font_size": size * pop,
        "flight": flight, "eased": eased, "phase": phase}

func _position(entry: Dictionary, progress: float) -> Vector2:
    var origin: Vector2 = entry["origin"]
    var control:= (origin + _target) * 0.5 + Vector2(0.0, -12.0)
    if entry["kind"] == "clear":
        control = Vector2(clampf(origin.x + 65.0, 56.0, 428.0),
            maxf(_target.y + 8.0, origin.y - maxf(90.0, (origin.y - _target.y) * 0.85)))
    var remaining:= 1.0 - progress
    return origin * remaining * remaining + control * (2.0 * remaining * progress) + _target * progress * progress

func _text(amount: int) -> String:
    var digits:= str(amount)
    var formatted:= ""
    for index in range(digits.length()):
        if index > 0 and (digits.length() - index) % 3 == 0:
            formatted += ","
        formatted += digits.substr(index, 1)
    return "+" + formatted

func _emit_sparks(center: Vector2, tint: Color, amount: int, seed: int, speed: float, life: float, elapsed: float = 0.0) -> void:
    for index in range(amount):
        var phase:= float(seed) * 0.73 + float(index) * 2.399963
        var duration:= life * (0.75 + fposmod(float(index + seed) * 0.217, 0.25))
        if elapsed >= duration:
            continue
        _append_particle({"origin": center, "velocity": Vector2.from_angle(phase) * speed * (0.6 + fposmod(float(index) * 0.319, 0.4)),
            "age": elapsed, "duration": duration, "tint": tint,
            "kind": "star", "rotation": 0.0, "spin": 0.0, "eight_point": false,
            "size": 1.4 + fposmod(float(seed + index) * 0.43, 1.5)})

func _emit_crystal_burst(center: Vector2, seed: int, amount: int, speed: float, life: float, elapsed: float = 0.0) -> void:
    for index in range(amount):
        var phase:= float(seed) * 0.73 + float(index) * 2.399963
        var duration:= life * (0.8 + fposmod(float(seed + index) * 0.217, 0.2))
        if elapsed >= duration:
            continue
        var chip:= index % 4 == 0
        var direction:= Vector2.from_angle(phase)
        var tint: Color = CHIP_COLORS[(seed + floori(float(index) * 0.25)) % CHIP_COLORS.size()] if chip else (ICE if index % 3 else Color("fff4cf"))
        var spread:= 38.0 + float(index % 3) * 9.0 if chip else 14.0 + float(index % 3) * 7.0
        var bounds:= BOARD_RECT.grow(-7.0)


        if center.distance_to(_target) < 1.0:
            spread *= 0.42
            bounds = _panel_rect.grow(-5.0)
        _append_particle({"origin": _ray_point(center + direction * spread, bounds), "bounds": bounds,
            "velocity": direction * speed * (0.55 + fposmod(float(index) * 0.319, 0.4)),
            "age": elapsed, "duration": duration, "tint": tint,
            "kind": "chip" if chip else "star", "rotation": phase,
            "spin": 2.4 if chip else 0.15, "eight_point": index % 3 == 1,
            "size": 4.0 + fposmod(float(seed + index) * 0.43, 1.4) if chip else 2.8 + fposmod(float(seed + index) * 0.43, 2.4)})

func _emit_flight_sparks(entry: Dictionary, visual: Dictionary) -> void:


    var eased:= float(visual["eased"])
    var motion:= (_position(entry, minf(1.0, eased + 0.018)) - _position(entry, maxf(0.0, eased - 0.018))).normalized()
    var normal:= Vector2(- motion.y, motion.x)
    var seed:= int(entry["seed"]) + int(float(entry["age"]) * 90.0)
    var side:= -1.0 if seed % 2 == 0 else 1.0
    var center: Vector2 = visual["position"]
    _append_particle({"origin": center + normal * side * 6.0, "velocity": - motion * 18.0 + normal * side * 13.0,
        "age": 0.0, "duration": 0.34, "tint": ICE if seed % 3 else Color.WHITE,
        "kind": "star", "rotation": 0.0, "spin": 0.1, "eight_point": seed % 3 == 0,
        "size": 3.1 + fposmod(float(seed) * 0.43, 1.6)})
    _append_particle({"origin": center - normal * side * 10.0, "velocity": - motion * 24.0 - normal * side * 12.0,
        "age": 0.0, "duration": 0.43, "tint": CHIP_COLORS[seed % CHIP_COLORS.size()],
        "kind": "chip", "rotation": float(seed) * 0.71, "spin": side * 2.4,
        "eight_point": false, "size": 3.6 + fposmod(float(seed) * 0.31, 1.3)})

func _append_particle(particle: Dictionary) -> void:
    _particles.append(particle)
    while _particles.size() > MAX_PARTICLES:
        _particles.pop_front()

func _spark(center: Vector2, radius: float, color: Color, rotation: float = 0.0, eight_point: bool = false) -> void:
    var index:= 1 if eight_point else 0
    var axis:= Vector2.from_angle(rotation) * radius
    var points: PackedVector2Array = Transform2D(axis, axis.orthogonal(), center) * _star_units[index]
    _batch_disc(center, radius * 0.55, Color(color, color.a * 0.1))
    _effect_batch.append_polygon(points, _star_indices[index], color)
    _batch_disc(center, maxf(0.6, radius * 0.16), Color(1.0, 1.0, 1.0, color.a))

func _crystal_chip(center: Vector2, radius: float, color: Color, rotation: float) -> void:
    var axis:= Vector2.from_angle(rotation) * radius
    var vertices: PackedVector2Array = Transform2D(axis, axis.orthogonal(), center) * _chip_unit
    _batch_disc(center, radius * 1.35, Color(color, color.a * 0.07))
    var facets:= PackedColorArray([Color(color.lightened(0.65), color.a),
        Color(1.0, 1.0, 1.0, color.a * 0.75), Color(color.darkened(0.32), color.a),
        Color(color.lightened(0.22), color.a), color])
    var rim:= Color(0.91, 0.98, 1.0, color.a * 0.87)
    for index in range(5):
        var next:= (index + 1) % 5
        _effect_batch.append_polygon(PackedVector2Array([vertices[index], vertices[next], vertices[5]]), _triangle_indices, facets[index])
        _effect_edges.append(vertices[index])
        _effect_edges.append(vertices[next])
        _effect_edge_colors.append(rim)

func _batch_disc(center: Vector2, radius: float, color: Color) -> void:
    var vertices: PackedVector2Array = Transform2D(Vector2(radius, 0), Vector2(0, radius), center) * _disc_unit
    _effect_batch.append_polygon(vertices, _disc_indices, color)

func _batch_gradient(vertices: PackedVector2Array, triangles: PackedInt32Array, colors: PackedColorArray) -> void:
    var offset: int = _effect_batch.points.size()
    _effect_batch.points.append_array(vertices)
    _effect_batch.colors.append_array(colors)
    for index in triangles:
        _effect_batch.indices.append(offset + index)

func _flush_effect_batch() -> void:
    if _effect_batch.submit(get_canvas_item()):
        _effect_batch_commands += 1
        _effect_triangles += _effect_batch.indices.size() / 3
    _effect_batch.clear()

func _ray_point(point: Vector2, bounds: Rect2) -> Vector2:
    if not bounds.has_area():
        return point
    return Vector2(clampf(point.x, bounds.position.x, bounds.end.x), clampf(point.y, bounds.position.y, bounds.end.y))

func _ray_burst(center: Vector2, radius: float, strength: float, seed: int, bounds: Rect2 = Rect2()) -> void:

    for index in range(8):
        var phase:= float(seed) * 0.37 + float(index) * TAU / 8.0
        var direction:= Vector2.from_angle(phase)
        var normal:= Vector2(- direction.y, direction.x)
        var length:= radius * (0.7 + fposmod(float(seed + index) * 0.137, 0.3))
        var wide:= radius * (0.075 if index % 2 else 0.1)
        var points:= PackedVector2Array([
            _ray_point(center + direction * 3.0, bounds),
            _ray_point(center + direction * length * 0.46 + normal * wide, bounds),
            _ray_point(center + direction * length, bounds),
            _ray_point(center + direction * length * 0.46 - normal * wide, bounds)])
        _batch_gradient(points, _quad_indices, PackedColorArray([Color(0.72, 0.94, 1.0, strength * 0.48),
            Color(0.36, 0.69, 1.0, strength * 0.32), Color(0.49, 0.7, 1.0, 0.0),
            Color(0.36, 0.69, 1.0, strength * 0.32)]))
        var core:= PackedVector2Array([
            _ray_point(center - normal * 1.7, bounds),
            _ray_point(center + direction * length * 0.91, bounds),
            _ray_point(center + normal * 1.7, bounds)])
        _batch_gradient(core, _triangle_indices, PackedColorArray([Color(0.88, 0.98, 1.0, strength * 0.72),
            Color(0.65, 0.89, 1.0, 0.0), Color(0.88, 0.98, 1.0, strength * 0.72)]))

func _clear_aura(entry: Dictionary, visual: Dictionary) -> void:
    var flight:= float(visual["flight"])
    var strength:= float(visual["alpha"]) * (1.0 - smoothstep(0.12, CLEAR_RAY_FADE_END, flight))
    if strength <= 0.0:
        return
    var center: Vector2 = visual["position"]
    var reveal:= clampf(float(entry["age"]) / 0.14, 0.0, 1.0)
    var travel:= smoothstep(0.0, CLEAR_RAY_FADE_END, flight)
    var birth_radius:= 90.0 + minf(8.0, float(int(entry["lines"]) - 1) * 3.0)
    var radius:= lerpf(birth_radius, 45.0, travel) * (0.68 + reveal * 0.32)
    _batch_disc(center, lerpf(57.0, 30.0, travel), Color(0.24, 0.55, 1.0, strength * 0.09))
    _batch_disc(center, lerpf(33.0, 20.0, travel), Color(0.34, 0.74, 1.0, strength * 0.12))
    _ray_burst(center, radius, strength, int(entry["seed"]), BOARD_RECT.grow(-7.0))

func _reward_trail(entry: Dictionary, flight: float, alpha: float) -> void:
    var clear: bool = entry["kind"] == "clear"
    var segments:= 8 if clear else 5
    var points:= PackedVector2Array()
    var halo:= PackedColorArray()
    var blue:= PackedColorArray()
    var ice:= PackedColorArray()
    var core:= PackedColorArray()
    var satellite:= PackedColorArray()
    for segment in range(segments + 1):
        var progress:= maxf(0.0, flight - float(segment) * 0.045)
        var point:= _position(entry, progress * progress * (3.0 - 2.0 * progress))
        if not points.is_empty() and points[points.size() - 1].distance_squared_to(point) < 0.0001:
            break
        points.append(point)
        var tail_alpha:= alpha * (1.0 - float(segment) / float(segments))
        halo.append(Color(0.23, 0.43, 1.0, tail_alpha * (0.1 if clear else 0.12)))
        blue.append(Color(0.29, 0.65, 1.0, tail_alpha * 0.25))
        ice.append(Color(0.63, 0.91, 1.0, tail_alpha * (0.72 if clear else 0.35)))
        core.append(Color(0.96, 0.99, 1.0, tail_alpha * (0.93 if clear else 0.75)))
        satellite.append(Color(0.67, 0.86, 1.0, tail_alpha * 0.32))
    if points.size() < 2:
        return


    draw_polyline_colors(points, halo, 20.0 if clear else 3.0, true)
    if clear:
        draw_polyline_colors(points, blue, 12.0, true)
    draw_polyline_colors(points, ice, 4.0 if clear else 1.7, true)
    draw_polyline_colors(points, core, 1.5 if clear else 1.0, true)
    if clear:
        var offset_points:= PackedVector2Array()
        for index in range(points.size()):
            var direction:= (points[maxi(0, index - 1)] - points[mini(points.size() - 1, index + 1)]).normalized()
            var taper:= 1.0 - float(index) / float(segments)
            offset_points.append(points[index] + Vector2(- direction.y, direction.x) * (3.0 + taper * 3.0))
        draw_polyline_colors(offset_points, satellite, 1.0, true)

func _draw() -> void:
    if not _font:
        return
    _effect_batch.clear()
    _effect_edges.clear()
    _effect_edge_colors.clear()
    _effect_batch_commands = 0
    _effect_triangles = 0
    if _merge_pulse_remaining > 0.0:
        var strength:= _merge_pulse_remaining / MERGE_PULSE_SECONDS
        _pulse_style.border_color = Color(ICE, strength * 0.9)
        _pulse_style.shadow_color = Color(0.3, 0.7, 1.0, strength * 0.3)
        draw_style_box(_pulse_style, _panel_rect.grow(-5))
        _batch_disc(_target, 17.0 + (1.0 - strength) * 10.0, Color(0.5, 0.85, 1.0, strength * 0.07))
        if _merge_clear:
            _ray_burst(_target, 35.0, strength * 0.5, _merge_seed, _panel_rect.grow(-5.0))
            draw_arc(_target, 18.0 + (1.0 - strength) * 14.0, - PI * 0.8, PI * 0.7, 28,
                Color(0.69, 0.93, 1.0, strength * 0.4), 1.2, true)
    for entry in _entries:
        var visual: Dictionary = entry["visual"]
        if entry["kind"] == "clear":
            _clear_aura(entry, visual)
    _flush_effect_batch()
    for entry in _entries:
        var visual: Dictionary = entry["visual"]
        if float(visual["flight"]) > 0.01:
            _reward_trail(entry, float(visual["flight"]), float(visual["alpha"]))
    for particle in _particles:
        var age:= float(particle["age"])
        var life:= 1.0 - age / float(particle["duration"])
        var center: Vector2 = Vector2(particle["origin"]) + Vector2(particle["velocity"]) * age + Vector2(0, age * age * 18.0)
        if particle.has("bounds"):
            center = _ray_point(center, particle["bounds"])
        var radius:= float(particle["size"]) * (0.65 + life * 0.35)
        var rotation:= float(particle["rotation"]) + age * float(particle["spin"])
        var tint:= Color(particle["tint"], minf(1.0, life * 1.5) * 0.94)
        if particle["kind"] == "chip":
            _crystal_chip(center, radius, tint, rotation)
        else:
            _spark(center, radius, tint, rotation, bool(particle["eight_point"]))
    for entry in _entries:
        var visual: Dictionary = entry["visual"]
        var alpha:= float(visual["alpha"])
        if alpha <= 0.0:
            continue
        var center: Vector2 = visual["position"]
        var clear: bool = entry["kind"] == "clear"
        var tint:= ICE if int(entry["lines"]) >= 3 else GOLD
        var font_size:= float(visual["font_size"])
        var width:= float(visual["text_width"])
        _batch_disc(center, 19.0 if clear else 10.0, Color(tint, alpha * 0.035))
        if clear and visual["phase"] != "fly":
            var twinkle:= 0.65 + sin(float(entry["age"]) * 11.0) * 0.25
            _spark(center + Vector2(- width * 0.5 - 6.0, - float(font_size) * 0.34), 5.2, Color(1.0, 0.98, 0.87, alpha * twinkle), 0.0, true)
            _spark(center + Vector2(width * 0.5 + 5.0, float(font_size) * 0.22), 4.0, Color(ICE, alpha * (1.2 - twinkle)))
    _flush_effect_batch()
    if not _effect_edges.is_empty():
        draw_multiline_colors(_effect_edges, _effect_edge_colors, 0.8, true)
        _effect_batch_commands += 1
