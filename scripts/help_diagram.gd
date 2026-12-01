extends Control

var step: int
var atlas: Texture2D
const HAND:= preload("res://assets/ui/help-hand.svg")
var regions: Array[Rect2] = []

func configure(number: int, game: Node) -> void:
    step = number
    atlas = game.get_tile_atlas()
    for color in range(7):
        regions.append(game.get_tile_region(color))
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _tile(at: Vector2, side: float, color: int) -> void:
    var rect:= Rect2(at, Vector2.ONE * (side - 1))
    if color == 0:
        draw_rect(rect, Color("071937"))
        draw_rect(rect, Color("225881"), false, 1)
    else:
        draw_texture_rect_region(atlas, rect, regions[color])

func _draw() -> void:
    match step:
        1:
            var origin:= Vector2(90, 8)
            for row in range(4):
                for col in range(4):
                    _tile(origin + Vector2(col, row) * 18, 18, 0)
            for offset in [Vector2.ZERO, Vector2.DOWN, Vector2.ONE]:
                _tile(Vector2(8, 28) + offset * 21, 21, 5)
                draw_rect(Rect2(origin + Vector2(18, 36) + offset * 18, Vector2(17, 17)), Color("89e7ff"), false, 1.5)
            draw_texture_rect(HAND, Rect2(39, 59, 25, 29), false)
            var curve:= Curve2D.new()
            curve.add_point(Vector2(62, 49), Vector2.ZERO, Vector2(10, -10))
            curve.add_point(Vector2(100, 48), Vector2(-12, -10))
            var arrow:= curve.get_baked_points()
            draw_polyline(arrow, Color("d8f7ff"), 2.5, true)
            draw_colored_polygon(PackedVector2Array([Vector2(97, 40), Vector2(102, 50), Vector2(90, 49)]), Color("d8f7ff"))
        2:
            for row in range(3):
                for col in range(5):
                    _tile(Vector2(23, 12) + Vector2(col, row) * 24, 24, 0)
            var center:= Vector2(83, 48)
            for ray in range(16):
                var direction:= Vector2.from_angle(TAU * ray / 16)
                var edge:= direction.orthogonal() * 6
                var tip:= center + direction * Vector2(75, 43)
                draw_polygon(PackedVector2Array([center - edge, center + edge, tip]), PackedColorArray([Color("ffcd43aa"), Color("ffcd4377"), Color("ffd96b00")]))
            for halo in range(5, 0, -1):
                draw_rect(Rect2(23, 36, 120, 24).grow(halo), Color(1, 0.72, 0.14, 0.09), false, 2)
            for col in range(5):
                _tile(Vector2(23 + 24 * col, 36), 24, 4)
            draw_rect(Rect2(22, 35, 121, 25), Color("fff0a1"), false, 2)
        3:
            var shapes:= [[Vector2.RIGHT, Vector2.DOWN, Vector2.ONE], [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE], [Vector2.DOWN, Vector2.ONE, Vector2(2, 1), Vector2(2, 0)]]
            for index in range(3):
                var origin:= Vector2(2 + 55 * index, 22)
                var frame:= StyleBoxFlat.new()
                var tint: Color = [Color("35d9ff"), Color("cd6dff"), Color("71f97e")][index]
                frame.bg_color = Color("071b37")
                frame.border_color = tint
                frame.set_border_width_all(1)
                frame.set_corner_radius_all(6)
                frame.shadow_color = Color(tint, 0.4)
                frame.shadow_size = 3
                draw_style_box(frame, Rect2(origin, Vector2(50, 48)))
                var side:= 14 if index == 2 else 17
                for offset: Vector2 in shapes[index]:
                    _tile(origin + Vector2(4 if index == 2 else 8, (48 - side * 2) * 0.5) + offset * side, side, [6, 5, 1][index])
