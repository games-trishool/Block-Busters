extends RefCounted


const EXTENT:= Vector2(496, 472)
const VERTICAL_RATIO:= 0.91

static func warp(point: Vector2) -> Vector2:
    var uv:= point / EXTENT
    var perspective:= 0.94 + uv.y * 0.06
    var bend:= sin(uv.x * PI) * 14.0 * (0.35 + uv.y * 0.65)
    var lifted_edge:= pow(uv.x, 5.0) * 18.0 * (0.35 + uv.y * 0.65)
    return Vector2(
        (point.x - EXTENT.x * 0.5) * perspective + EXTENT.x * 0.5 + (uv.y - 0.5) * 18.0,
        point.y - bend - lifted_edge
    )

static func silhouette() -> PackedVector2Array:
    var points:= PackedVector2Array()
    for edge in range(4):
        for step in range(25):
            var t:= float(step) / 25.0
            var point:= Vector2.ZERO
            match edge:
                0: point = Vector2(t * EXTENT.x, 0)
                1: point = Vector2(EXTENT.x, t * EXTENT.y)
                2: point = Vector2((1.0 - t) * EXTENT.x, EXTENT.y)
                3: point = Vector2(0, (1.0 - t) * EXTENT.y)
            points.append(warp(point))
    return points

static func visual_bounds(rotation: float) -> Rect2:
    var first:= true
    var bounds:= Rect2()
    for point in silhouette():
        for depth in [Vector2.ZERO, Vector2(3, 8)]:
            var transformed: Vector2 = ((point + depth - EXTENT * 0.5) * Vector2(1, VERTICAL_RATIO)).rotated(rotation)
            if first:
                bounds = Rect2(transformed, Vector2.ZERO)
                first = false
            else:
                bounds = bounds.expand(transformed)
    return bounds

static func apply(texture_rect: TextureRect, origin: Vector2, divisions: Vector2i) -> void:
    if texture_rect.texture == null or texture_rect.has_node("CurvedSurface"):
        return
    var texture: Texture2D = texture_rect.texture
    var source:= Rect2(Vector2.ZERO, texture.get_size())
    if texture is AtlasTexture:
        source = texture.region
        texture = texture.atlas


    var uv_origin:= (source.position + Vector2.ONE * 0.25) / texture.get_size()
    var uv_size:= (source.size - Vector2.ONE * 0.5) / texture.get_size()
    var vertices:= PackedVector3Array()
    var uvs:= PackedVector2Array()
    var colors:= PackedColorArray()
    var indices:= PackedInt32Array()
    for y in range(divisions.y + 1):
        for x in range(divisions.x + 1):
            var uv:= Vector2(float(x) / divisions.x, float(y) / divisions.y)
            var original:= origin + uv * texture_rect.size
            var curved:= warp(original) - origin
            vertices.append(Vector3(curved.x, curved.y, 0))
            uvs.append(uv_origin + uv * uv_size)
            var across:= original.x / EXTENT.x
            var light:= 1.0 + sin(across * PI) * 0.055 - pow(across, 5.0) * 0.08
            colors.append(Color(light, light, light, 1.0))
    for y in range(divisions.y):
        for x in range(divisions.x):
            var start:= y * (divisions.x + 1) + x
            var below:= start + divisions.x + 1
            indices.append_array(PackedInt32Array([start, start + 1, below, start + 1, below + 1, below]))
    var arrays:= []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh:= ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var surface:= MeshInstance2D.new()
    surface.name = "CurvedSurface"
    surface.mesh = mesh
    surface.texture = texture
    texture_rect.add_child(surface)

    texture_rect.self_modulate.a = 0.0

static func draw_depth(canvas: Node2D) -> void:
    var outline:= silhouette()
    for layer in [3, 2, 1]:
        var shadow:= PackedVector2Array()
        for point in outline:
            shadow.append(point + Vector2(3, 5 + layer * 2))
        canvas.draw_colored_polygon(shadow, Color(0.01, 0.04, 0.15, 0.12 + (4 - layer) * 0.04))
    var lower_face:= PackedVector2Array()
    for step in range(33):
        lower_face.append(warp(Vector2(float(step) / 32.0 * EXTENT.x, EXTENT.y)))
    for step in range(32, -1, -1):
        lower_face.append(warp(Vector2(float(step) / 32.0 * EXTENT.x, EXTENT.y)) + Vector2(2, 5))
    canvas.draw_colored_polygon(lower_face, Color("194387"))
    var rim:= PackedVector2Array()
    for step in range(33):
        rim.append(warp(Vector2(float(step) / 32.0 * EXTENT.x, EXTENT.y)) + Vector2(1, 3))
    canvas.draw_polyline(rim, Color(0.4, 0.85, 1.0, 0.7), 1.1, true)
