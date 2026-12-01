extends RefCounted


static var _finish: ShaderMaterial

static func create(atlas_size: Vector2) -> ShaderMaterial:
    if _finish:
        return _finish
    var shader:= Shader.new()
    shader.code = "shader_type canvas_item;\nrender_mode blend_disabled;\nuniform vec2 crystal_texel;\nvarying vec4 draw_tint;\nvoid vertex() {\n    draw_tint = COLOR;\n}\nvoid fragment() {\n    vec4 crystal = texture(TEXTURE, UV);\n    bool uses_crystal_atlas = all(lessThan(abs(TEXTURE_PIXEL_SIZE - crystal_texel), crystal_texel * 0.01));\n    if (uses_crystal_atlas && UV.x < 7.0 / 9.0 && crystal.a > 0.01) {\n        float brightest = max(crystal.r, max(crystal.g, crystal.b));\n        float darkest = min(crystal.r, min(crystal.g, crystal.b));\n        float saturation = (brightest - darkest) / max(brightest, 0.001);\n        float colored_glass = smoothstep(0.10, 0.43, saturation);\n        float luminance = dot(crystal.rgb, vec3(0.2126, 0.7152, 0.0722));\n        // Stronger jewel color and luminous midtones. Silver/white reflections\n        // retain their detail and keep the face from looking washed out.\n        vec3 vivid = clamp(mix(vec3(luminance), crystal.rgb, 1.38), 0.0, 1.0);\n        vivid = min((vivid + vivid * (vec3(1.0) - vivid) * 0.18) * 1.06, vec3(1.0));\n        crystal.rgb = mix(crystal.rgb, vivid, colored_glass);\n        // A thin polished reflection inside the face, using the existing\n        // texture sample with no blur or extra render pass.\n        vec2 face = vec2(fract(UV.x * 9.0), UV.y);\n        float interior = smoothstep(0.12, 0.19, face.x) * (1.0 - smoothstep(0.82, 0.89, face.x));\n        interior *= smoothstep(0.12, 0.19, face.y) * (1.0 - smoothstep(0.82, 0.89, face.y));\n        float reflection = 1.0 - smoothstep(0.002, 0.010, abs(face.x + face.y * 0.46 - 0.73));\n        crystal.rgb = mix(crystal.rgb, vec3(0.94, 0.99, 1.0), reflection * interior * 0.28);\n    }\n    // Preserve the drag-source fade and shattering fragments' lifetime alpha.\n    COLOR = crystal * draw_tint;\n}\n"


    _finish = ShaderMaterial.new()
    _finish.shader = shader
    _finish.set_shader_parameter("crystal_texel", Vector2.ONE / atlas_size)
    return _finish
