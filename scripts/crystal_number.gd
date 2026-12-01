extends Control


const ART_PATH:= "res://assets/ui/royal-crystal-digits.png"
const ART_HEIGHT:= 195.0
const DIGIT_REGIONS:= [
    Rect2(15, 130, 132, 195),
    Rect2(168, 130, 78, 195),
    Rect2(279, 130, 125, 195),
    Rect2(421, 130, 123, 195),
    Rect2(556, 130, 132, 195),
    Rect2(701, 130, 126, 195),
    Rect2(838, 130, 129, 195),
    Rect2(981, 130, 120, 195),
    Rect2(1114, 130, 131, 195),
    Rect2(1258, 130, 128, 195),
]
static var _shared_texture: Texture2D
static var _load_attempted:= false
var _number:= "0"
var glyph_width_scale:= 1.0:
    set(value):
        var next:= clampf(value, 0.75, 1.0)
        if glyph_width_scale != next:
            glyph_width_scale = next
            queue_redraw()

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(384, 80)

func _ready() -> void:
    _ensure_art()
    queue_redraw()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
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

func is_art_ready() -> bool:
    _ensure_art()
    return _shared_texture != null

func set_number(value: String) -> void:
    var clean:= ""
    for index in range(value.length()):
        var code:= value.unicode_at(index)
        if (code >= 48 and code <= 57) or code == 44:
            clean += String.chr(code)
    if clean.is_empty():
        clean = "0"
    if _number != clean:
        _number = clean
        queue_redraw()

func get_number() -> String:
    return _number

func _draw() -> void:
    if _shared_texture == null or size.x <= 0.0 or size.y <= 0.0:
        return
    var natural_width:= 0.0
    for index in range(_number.length()):
        var symbol:= _number.substr(index, 1)
        natural_width += 30.0 if symbol == "," else DIGIT_REGIONS[int(symbol)].size.x
    natural_width *= glyph_width_scale
    var spacing:= 2.0
    var gaps:= maxf(0.0, float(_number.length() - 1)) * spacing
    var fit:= minf(size.y / ART_HEIGHT, maxf(0.0, size.x - gaps) / natural_width)
    if fit <= 0.0:
        return
    var line_width:= natural_width * fit + gaps
    var cursor:= Vector2((size.x - line_width) * 0.5, (size.y - ART_HEIGHT * fit) * 0.5)
    var glyph_scale:= Vector2(glyph_width_scale, 1.0) * fit
    for index in range(_number.length()):
        var symbol:= _number.substr(index, 1)
        if symbol == ",":

            var comma:= PackedVector2Array([
                cursor + Vector2(11, 153) * glyph_scale,
                cursor + Vector2(26, 153) * glyph_scale,
                cursor + Vector2(20, 175) * glyph_scale,
                cursor + Vector2(6, 187) * glyph_scale,
                cursor + Vector2(10, 169) * glyph_scale,
            ])
            draw_colored_polygon(comma, Color("8adfff"))
            draw_line(comma[0], comma[1], Color("effdff"), maxf(1.0, fit * 3.0), true)
            cursor.x += 30.0 * glyph_scale.x + spacing
        else:
            var region: Rect2 = DIGIT_REGIONS[int(symbol)]
            draw_texture_rect_region(_shared_texture, Rect2(cursor, region.size * glyph_scale), region)
            cursor.x += region.size.x * glyph_scale.x + spacing
