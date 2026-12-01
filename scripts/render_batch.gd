extends RefCounted


var points:= PackedVector2Array()
var colors:= PackedColorArray()
var uvs:= PackedVector2Array()
var indices:= PackedInt32Array()

func clear() -> void:
    points.clear()
    colors.clear()
    uvs.clear()
    indices.clear()

func append_polygon(vertices: PackedVector2Array, triangles: PackedInt32Array,
        color: Color, texture_uvs: PackedVector2Array = PackedVector2Array()) -> void:
    var offset:= points.size()
    points.append_array(vertices)
    for _vertex in vertices:
        colors.append(color)
    uvs.append_array(texture_uvs)
    for index in triangles:
        indices.append(offset + index)

func submit(canvas: RID, texture: RID = RID()) -> bool:
    if indices.is_empty():
        return false
    RenderingServer.canvas_item_add_triangle_array(canvas, indices, points, colors,
        uvs, PackedInt32Array(), PackedFloat32Array(), texture)
    return true
