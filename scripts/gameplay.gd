class_name BlockPuzzle
extends Node2D


signal score_changed(score: int)
signal score_rewarded(placement_points: int, clear_points: int, origin: Vector2, total_score: int)
signal combo_changed(combo: int)
signal lines_changed(lines: int)
signal pieces_changed()
signal selection_changed(slot: int)
signal state_changed(state: String)
signal run_finished(score: int)
signal feedback(kind: String)

const GRID_SIZE:= 8
const CELL_SIZE:= 54.0
const BOARD_ORIGIN:= Vector2(24.0, 188.0)
const BOARD_RECT:= Rect2(BOARD_ORIGIN, Vector2(432.0, 432.0))
const BOARD_SKIN:= preload("res://assets/ui/gameplay-board.svg")
const BOARD_FRAME:= preload("res://assets/ui/gameplay-gold-frame.png")
const TRAY_SKIN:= preload("res://assets/ui/crystal-tray.svg")
const TRAY_SLOT_SKIN:= preload("res://assets/ui/crystal-tray-slot.svg")
const TRAY_SLOT_WARNING:= preload("res://assets/ui/crystal-tray-slot-warning.svg")
const TRAY_RECT:= Rect2(0, 661, 480, 184)
const TRAY_CENTERS:= [Vector2(108, 774), Vector2(240, 774), Vector2(372, 774)]
const TRAY_SLOT_SIZE:= Vector2(112, 92)
const TRAY_CELL:= 27.0
const TOUCH_LIFT:= 88.0
const PALETTE: Array[Color] = [Color("00dc4c"), Color("ff6048"), Color("3388ff"), Color("ffcb46"), Color("c343f2"), Color("21d4f2"), Color("ff762e")]
const MAX_PARTICLES:= 128
const MAX_SHARDS:= GRID_SIZE * GRID_SIZE * 3
const SHATTER_DURATION:= 0.95
const STRIKE_DURATION:= 0.5
const IMPACT_DURATION:= 0.12
const MAX_STYLE_CACHE:= 512
const POP_DURATION:= 0.18
const ATLAS_CELL:= 128
const TILE_ATLAS_PATH:= "res://assets/tiles/crystal-atlas.png"
const RenderBatch = preload("res://scripts/render_batch.gd")
const CrystalMaterial = preload("res://scripts/crystal_material.gd")
const SHAPES:= [
    [Vector2i(0, 0)],
    [Vector2i(0, 0), Vector2i(1, 0)],
    [Vector2i(0, 0), Vector2i(0, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
    [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
    [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
    [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
    [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
    [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)],
    [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
    [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
    [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
    [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)],
    [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
]

var sound_enabled:= true
var haptics_enabled:= true
var score:= 0
var combo:= 0
var lines_cleared:= 0
var moves:= 0
var board: Array[int] = []
var pieces: Array[Dictionary] = []
var selected_slot:= -1
var _state:= "menu"
var _input_locked:= false
const MAX_REVIVES:= 3
var revives_used:= 0
var _rng:= RandomNumberGenerator.new()
var _previous_opening:= PackedByteArray()
var _time:= 0.0
var last_clear_count:= 0
var last_clear_origin:= Vector2.ZERO
var _bag: Array[int] = []
var _particles: Array[Dictionary] = []
var _spark_batch_faces:= RenderBatch.new()
var _spark_batch_disc:= PackedVector2Array()
var _spark_batch_disc_indices:= PackedInt32Array()
var _spark_batch_triangle:= PackedInt32Array([0, 1, 2])
var _spark_batch_quad:= PackedInt32Array([0, 1, 2, 0, 2, 3])
var _spark_batch_wide:= PackedVector2Array()
var _spark_batch_wide_colors:= PackedColorArray()
var _spark_batch_tails:= PackedVector2Array()
var _spark_batch_tail_colors:= PackedColorArray()
var _spark_batch_edges:= PackedVector2Array()
var _spark_batch_edge_colors:= PackedColorArray()
var _spark_batch_commands:= 0
var _spark_batch_triangles:= 0
var _shards: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _cell_pops: Dictionary = {}
var _style_cache: Dictionary = {}
var _style_cache_hits:= 0
var _style_cache_misses:= 0
var _redraw_count:= 0
var _tile_atlas: ImageTexture
var _vivid_atlas: Texture2D
var _finish_viewport: SubViewport
var _atlas_builds:= 0
var _atlas_prebaked:= false
var _pointer_active:= false
var _pointer_touch:= false
var _touch_id:= -1
var _dragging:= false
var _from_tray:= false
var _press_position:= Vector2.ZERO
var _pointer_position:= Vector2.ZERO
var _ghost_cell:= Vector2i(-100, -100)
var _ghost_visible:= false
var _blocked_slots: Array[int] = []
var _blocked_notice_remaining:= 0.0
var _fracture_shapes: Dictionary = {}
var _shard_front = RenderBatch.new()
var _shard_back = RenderBatch.new()
var _shard_rim_points:= PackedVector2Array()
var _shard_rim_colors:= PackedColorArray()
var _shard_glint_points:= PackedVector2Array()
var _shard_glint_colors:= PackedColorArray()
var _shard_draw_commands:= 0
var _tile_glint_points:= PackedVector2Array()
var _tile_glint_colors:= PackedColorArray()
var _tile_glint_transform:= Transform2D.IDENTITY

func _ready() -> void:
    _rng.randomize()
    _build_tile_atlas()
    _build_crystal_finish()
    board.resize(GRID_SIZE * GRID_SIZE)
    board.fill(0)
    set_process(false)

func start_run() -> void:
    _clear_render_batches()
    _input_locked = false
    revives_used = 0
    position = Vector2.ZERO
    _blocked_slots.clear()
    _blocked_notice_remaining = 0.0
    last_clear_count = 0
    last_clear_origin = Vector2.ZERO
    score = 0
    combo = 0
    lines_cleared = 0
    moves = 0
    _bag.clear()
    _particles.clear()
    _shards.clear()
    _flashes.clear()
    _beams.clear()
    _bursts.clear()
    _cell_pops.clear()
    set_process(false)
    _cancel_pointer()
    selected_slot = -1
    _generate_opening_board()
    _deal_hand()
    _set_state("playing")
    set_process(true)
    score_changed.emit(score)
    combo_changed.emit(combo)
    lines_changed.emit(lines_cleared)
    pieces_changed.emit()
    selection_changed.emit(selected_slot)
    queue_redraw()

func restart_run() -> void:
    start_run()

func _opening_mask() -> PackedByteArray:
    var occupied:= PackedByteArray()
    occupied.resize(GRID_SIZE * GRID_SIZE)
    for index in range(board.size()):
        occupied[index] = 1 if board[index] > 0 else 0
    return occupied

func _generate_opening_board() -> void:
    board.resize(GRID_SIZE * GRID_SIZE)


    for attempt in range(16):
        board.fill(0)
        var free_row:= _rng.randi_range(0, GRID_SIZE - 1)
        var free_column:= _rng.randi_range(0, GRID_SIZE - 1)
        var pocket:= Rect2i(_rng.randi_range(0, 5), _rng.randi_range(0, 5), 3, 3)
        var palette_start:= _rng.randi_range(1, PALETTE.size())
        for group in range(_rng.randi_range(4, 5)):
            var shape: Array = SHAPES[_rng.randi_range(3, 18)]
            var anchors: Array[Vector2i] = []
            for y in range(GRID_SIZE):
                for x in range(GRID_SIZE):
                    var anchor:= Vector2i(x, y)
                    if not _shape_fits(shape, anchor):
                        continue
                    var reserved:= false
                    for offset in shape:
                        var cell: Vector2i = anchor + Vector2i(offset)
                        if cell.x == free_column or cell.y == free_row or pocket.has_point(cell):
                            reserved = true
                            break
                    if not reserved:
                        anchors.append(anchor)
            if anchors.is_empty():
                continue
            var anchor:= anchors[_rng.randi_range(0, anchors.size() - 1)]
            var color_index:= 1 + (palette_start + group - 1) % PALETTE.size()
            for offset in shape:
                board[_index(anchor + Vector2i(offset))] = color_index
        var mask:= _opening_mask()
        if board.size() - board.count(0) >= 9 and mask != _previous_opening:
            _previous_opening = mask
            return


    load_demo_board()
    if _opening_mask() == _previous_opening:
        board[3] = 0
        board[2] = 2
    _previous_opening = _opening_mask()

func load_demo_board() -> void:
    board.resize(GRID_SIZE * GRID_SIZE)
    board.fill(0)
    for cell in [Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2)]:
        board[_index(cell)] = 2
    for cell in [Vector2i(0, 5), Vector2i(0, 6), Vector2i(1, 6), Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7)]:
        board[_index(cell)] = 1
    for cell in [Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(6, 7), Vector2i(7, 7)]:
        board[_index(cell)] = 3
    queue_redraw()

func reset_to_menu() -> void:
    _clear_render_batches()
    _input_locked = false
    revives_used = 0
    position = Vector2.ZERO
    last_clear_count = 0
    last_clear_origin = Vector2.ZERO
    _blocked_slots.clear()
    _blocked_notice_remaining = 0.0
    _cancel_pointer()
    selected_slot = -1
    _set_state("menu")
    board.fill(0)
    pieces.clear()
    _particles.clear()
    _shards.clear()
    _flashes.clear()
    _beams.clear()
    _bursts.clear()
    _cell_pops.clear()
    set_process(false)
    queue_redraw()

func get_state() -> String:
    return _state

func get_board() -> Array[int]:
    return board.duplicate()

func can_revive() -> bool:
    if _state != "game_over" or revives_used >= MAX_REVIVES or board.size() != GRID_SIZE * GRID_SIZE:
        return false
    var remaining:= false
    for piece in pieces:
        if bool(piece.get("used", false)):
            continue
        var cells: Array = piece.get("cells", [])
        if cells.is_empty():
            return false
        for offset in cells:
            var cell:= Vector2i(offset)
            if cell.x < 0 or cell.y < 0 or cell.x >= GRID_SIZE or cell.y >= GRID_SIZE:
                return false
        remaining = true
    return remaining

func revive_run() -> bool:


    if not can_revive():
        return false
    var pocket_size:= Vector2i(4, 4)
    for piece in pieces:
        if bool(piece.get("used", false)):
            continue
        for offset in piece["cells"]:
            pocket_size.x = maxi(pocket_size.x, int(offset.x) + 1)
            pocket_size.y = maxi(pocket_size.y, int(offset.y) + 1)
    var pocket:= Rect2i(Vector2i.ZERO, pocket_size)
    var most_crystals:= -1
    var closest_to_center:= INF
    for y in range(GRID_SIZE - pocket_size.y + 1):
        for x in range(GRID_SIZE - pocket_size.x + 1):
            var occupied:= 0
            for dy in range(pocket_size.y):
                for dx in range(pocket_size.x):
                    if board[(y + dy) * GRID_SIZE + x + dx] > 0:
                        occupied += 1
            var distance:= (Vector2(x, y) + Vector2(pocket_size) * 0.5 - Vector2.ONE * GRID_SIZE * 0.5).length_squared()
            if occupied > most_crystals or (occupied == most_crystals and distance < closest_to_center):
                pocket.position = Vector2i(x, y)
                most_crystals = occupied
                closest_to_center = distance
    revives_used += 1
    _input_locked = false
    _cancel_pointer()
    selected_slot = -1
    _blocked_slots.clear()
    _blocked_notice_remaining = 0.0
    _particles.clear()
    _shards.clear()
    _flashes.clear()
    _beams.clear()
    _bursts.clear()
    _cell_pops.clear()
    _clear_render_batches()
    last_clear_count = 0
    last_clear_origin = Vector2.ZERO
    for y in range(pocket.position.y, pocket.end.y):
        for x in range(pocket.position.x, pocket.end.x):
            var cell:= Vector2i(x, y)
            var index:= _index(cell)
            var color_index:= board[index]
            if color_index > 0:
                _emit_crystal_shards(cell, color_index)
                var center:= BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE
                _flashes.append({"position": center, "color": _color_for(color_index), "life": IMPACT_DURATION})
                board[index] = 0
    if most_crystals > 0:
        var blast_center:= BOARD_ORIGIN + (Vector2(pocket.position) + Vector2(pocket.size) * 0.5) * CELL_SIZE
        _emit_firecracker(blast_center, true)
        set_process(true)
    _set_state("playing")
    selection_changed.emit(selected_slot)
    pieces_changed.emit()
    queue_redraw()
    return true

func set_input_locked(locked: bool) -> void:
    _input_locked = locked
    if locked:
        _cancel_pointer()
        if selected_slot >= 0:
            selected_slot = -1
            selection_changed.emit(-1)
    queue_redraw()

func is_input_locked() -> bool:
    return _input_locked

func set_paused(paused: bool) -> void:
    if paused and _state == "playing":
        _cancel_pointer()
        _set_state("paused")
    elif not paused and _state == "paused":
        _set_state("playing")

func _set_state(value: String) -> void:
    if _state != value:
        _state = value
        set_process(value != "paused" and value != "menu" and (value == "playing" or _has_effects()))
        state_changed.emit(_state)
        queue_redraw()

func _index(cell: Vector2i) -> int:
    return cell.y * GRID_SIZE + cell.x

func get_cell(position: Vector2) -> Vector2i:
    return Vector2i(floori((position.x - BOARD_ORIGIN.x) / CELL_SIZE), floori((position.y - BOARD_ORIGIN.y) / CELL_SIZE))

func get_piece_cells(slot: int) -> Array:
    if slot < 0 or slot >= pieces.size():
        return []
    return pieces[slot]["cells"].duplicate()

func _make_piece(cells: Array, color_index: int) -> Dictionary:
    var shape: Array[Vector2i] = []
    for cell in cells:
        shape.append(Vector2i(cell))
    return {"cells": shape, "color_index": color_index, "used": false}

func _shape_fits(cells: Array, anchor: Vector2i) -> bool:
    if cells.is_empty() or board.size() != GRID_SIZE * GRID_SIZE:
        return false
    for offset in cells:
        var cell: Vector2i = anchor + Vector2i(offset)
        if cell.x < 0 or cell.y < 0 or cell.x >= GRID_SIZE or cell.y >= GRID_SIZE:
            return false
        if board[_index(cell)] != 0:
            return false
    return true

func can_place(slot: int, cell: Vector2i) -> bool:
    if slot < 0 or slot >= pieces.size() or bool(pieces[slot].get("used", false)):
        return false
    return _shape_fits(pieces[slot]["cells"], cell)

func select_piece(slot: int) -> bool:
    if _input_locked or _state != "playing" or slot < 0 or slot >= pieces.size() or bool(pieces[slot].get("used", false)):
        return false
    selected_slot = slot
    _ghost_visible = false
    selection_changed.emit(selected_slot)
    feedback.emit("select")
    queue_redraw()
    return true

func place_piece(slot: int, cell: Vector2i) -> bool:
    if _input_locked:
        return false
    if _state != "playing" or not can_place(slot, cell):
        if _state == "playing":
            feedback.emit("invalid")
        return false
    var piece:= pieces[slot]
    var placement_origin:= Vector2.ZERO
    for offset in piece["cells"]:
        var position: Vector2i = cell + Vector2i(offset)
        board[_index(position)] = int(piece["color_index"])
        _cell_pops[_index(position)] = POP_DURATION
        placement_origin += BOARD_ORIGIN + (Vector2(position) + Vector2(0.5, 0.5)) * CELL_SIZE
    placement_origin /= float(piece["cells"].size())
    piece["used"] = true
    moves += 1
    set_process(true)
    var placement_points: int = piece["cells"].size() * 10
    var clear_points:= 0
    score += placement_points
    var cleared:= _clear_lines()
    if cleared > 0:
        combo += 1
        lines_cleared += cleared
        clear_points = 100 * cleared * combo
        score += clear_points
        feedback.emit("clear")
        if haptics_enabled and OS.has_feature("android"):
            Input.vibrate_handheld(35)
    else:
        combo = 0
        feedback.emit("place")
    selected_slot = -1
    _cancel_pointer()
    combo_changed.emit(combo)
    lines_changed.emit(lines_cleared)
    score_rewarded.emit(placement_points, clear_points, last_clear_origin if cleared > 0 else placement_origin, score)
    score_changed.emit(score)
    selection_changed.emit(selected_slot)
    var all_used:= true
    for candidate in pieces:
        if not bool(candidate["used"]):
            all_used = false
            break
    if all_used:
        _deal_hand()
    pieces_changed.emit()
    _check_game_over()
    queue_redraw()
    return true

func _clear_lines() -> int:
    var rows: Array[int] = []
    var columns: Array[int] = []
    for y in range(GRID_SIZE):
        var full:= true
        for x in range(GRID_SIZE):
            if board[y * GRID_SIZE + x] == 0:
                full = false
                break
        if full:
            rows.append(y)
    for x in range(GRID_SIZE):
        var full:= true
        for y in range(GRID_SIZE):
            if board[y * GRID_SIZE + x] == 0:
                full = false
                break
        if full:
            columns.append(x)
    last_clear_count = rows.size() + columns.size()
    for y in rows:
        _beams.append({"axis": 0, "line": y, "life": STRIKE_DURATION, "duration": STRIKE_DURATION})
    for x in columns:
        _beams.append({"axis": 1, "line": x, "life": STRIKE_DURATION, "duration": STRIKE_DURATION})
    while _beams.size() > 16:
        _beams.pop_front()
    var indices: Dictionary = {}
    for y in rows:
        for x in range(GRID_SIZE):
            indices[y * GRID_SIZE + x] = true
    for x in columns:
        for y in range(GRID_SIZE):
            indices[y * GRID_SIZE + x] = true


    last_clear_origin = Vector2.ZERO
    for index in indices:
        var cell:= Vector2i(int(index) % GRID_SIZE, int(index) / GRID_SIZE)
        last_clear_origin += BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE
    if not indices.is_empty():
        last_clear_origin /= float(indices.size())
    for index in indices:
        var color_index: int = board[index]
        var color:= _color_for(color_index)
        var cell:= Vector2i(int(index) % GRID_SIZE, int(index) / GRID_SIZE)
        var center:= BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE
        _flashes.append({"position": center, "color": color, "life": IMPACT_DURATION})
        _cell_pops.erase(index)
        _emit_crystal_shards(cell, color_index)
        board[index] = 0
    while _flashes.size() > GRID_SIZE * GRID_SIZE:
        _flashes.pop_front()

    if last_clear_count >= 2:
        var centers: Array[Vector2] = []
        for row in rows:
            centers.append(BOARD_ORIGIN + Vector2(2.3 if centers.size() % 2 == 0 else 5.7, row + 0.5) * CELL_SIZE)
        for column in columns:
            centers.append(BOARD_ORIGIN + Vector2(column + 0.5, 2.3 if centers.size() % 2 == 0 else 5.7) * CELL_SIZE)
        for index in range(mini(3, centers.size())):
            _emit_firecracker(centers[index], last_clear_count >= 3)
    if not indices.is_empty():
        set_process(true)
    return rows.size() + columns.size()

func has_any_move() -> bool:
    for slot in range(pieces.size()):
        if bool(pieces[slot].get("used", false)):
            continue
        for y in range(GRID_SIZE):
            for x in range(GRID_SIZE):
                if can_place(slot, Vector2i(x, y)):
                    return true
    return false

func _check_game_over() -> void:
    if _state == "playing" and not has_any_move():
        _cancel_pointer()
        _set_state("game_over")
        highlight_blocked_pieces()
        feedback.emit("game_over")
        run_finished.emit(score)

func highlight_blocked_pieces() -> void:
    _blocked_slots.clear()
    for slot in range(pieces.size()):
        if bool(pieces[slot].get("used", false)):
            continue
        var fits:= false
        for y in range(GRID_SIZE):
            for x in range(GRID_SIZE):
                if can_place(slot, Vector2i(x, y)):
                    fits = true
                    break
            if fits:
                break
        if not fits:
            _blocked_slots.append(slot)
    _blocked_notice_remaining = 2.0 if not _blocked_slots.is_empty() else 0.0
    if _state != "menu" and _state != "paused" and _blocked_notice_remaining > 0.0:
        set_process(true)
    queue_redraw()

func get_blocked_slots() -> Array[int]:
    return _blocked_slots.duplicate()

func _deal_hand() -> void:
    pieces.clear()
    for slot in range(3):
        var shape_index:= _next_shape()
        pieces.append(_make_piece(SHAPES[shape_index], _rng.randi_range(1, PALETTE.size())))


    if not has_any_move():
        for shape in SHAPES:
            var found:= false
            for y in range(GRID_SIZE):
                for x in range(GRID_SIZE):
                    if _shape_fits(shape, Vector2i(x, y)):
                        pieces[0] = _make_piece(shape, _rng.randi_range(1, PALETTE.size()))
                        found = true
                        break
                if found:
                    break
            if found:
                break

func _next_shape() -> int:
    if _bag.is_empty():
        for index in range(SHAPES.size()):
            _bag.append(index)

        for index in range(_bag.size() - 1, 0, -1):
            var other:= _rng.randi_range(0, index)
            var temporary:= _bag[index]
            _bag[index] = _bag[other]
            _bag[other] = temporary
    return _bag.pop_back()

func _piece_size(slot: int) -> Vector2:
    var size:= Vector2.ONE
    if slot >= 0 and slot < pieces.size():
        for cell in pieces[slot]["cells"]:
            size.x = maxf(size.x, float(cell.x + 1))
            size.y = maxf(size.y, float(cell.y + 1))
    return size

func _slot_at(position: Vector2) -> int:
    for slot in range(3):
        if Rect2(TRAY_CENTERS[slot] - TRAY_SLOT_SIZE * 0.5, TRAY_SLOT_SIZE).has_point(position):
            return slot
    return -1

func _cancel_pointer() -> void:
    _pointer_active = false
    _dragging = false
    _from_tray = false
    _touch_id = -1
    _ghost_visible = false

func _pointer_down(position: Vector2, is_touch: bool) -> bool:
    if _input_locked:
        return false
    var slot:= _slot_at(position)
    if slot >= 0:
        if not select_piece(slot):
            return false
        _pointer_active = true
        _pointer_touch = is_touch
        _from_tray = true
        _dragging = false
        _press_position = position
        _pointer_position = position
        return true
    if BOARD_RECT.has_point(position) and selected_slot >= 0:
        _pointer_active = true
        _pointer_touch = is_touch
        _from_tray = false
        _dragging = false
        _press_position = position
        _pointer_position = position
        _ghost_cell = get_cell(position)
        _ghost_visible = true
        return true
    return false

func _pointer_motion(position: Vector2) -> void:
    var previous_position:= _pointer_position
    var previous_cell:= _ghost_cell
    var previous_visible:= _ghost_visible
    _pointer_position = position
    if _pointer_active:
        if _from_tray and position.distance_to(_press_position) > 10.0:
            _dragging = true
        if _dragging:
            var top_left:= position - _piece_size(selected_slot) * CELL_SIZE * 0.5
            if _pointer_touch:
                top_left.y -= TOUCH_LIFT
            _ghost_cell = Vector2i(roundi((top_left.x - BOARD_ORIGIN.x) / CELL_SIZE), roundi((top_left.y - BOARD_ORIGIN.y) / CELL_SIZE))
            _ghost_visible = true
        elif not _from_tray:
            _ghost_cell = get_cell(position)
            _ghost_visible = true
    elif selected_slot >= 0:
        _ghost_visible = BOARD_RECT.has_point(position)
        _ghost_cell = get_cell(position)
    if (_dragging and position != previous_position) or _ghost_cell != previous_cell or _ghost_visible != previous_visible:
        queue_redraw()

func _pointer_up(position: Vector2) -> void:
    if not _pointer_active:
        return
    _pointer_motion(position)
    var slot:= selected_slot
    var target:= _ghost_cell
    var should_place:= _dragging or not _from_tray
    _cancel_pointer()
    if should_place:
        place_piece(slot, target)
    queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if _input_locked or _state != "playing":
        return
    if (event is InputEventMouseMotion or event is InputEventMouseButton) and event.device == -1:
        return
    var inverse:= get_global_transform_with_canvas().affine_inverse()
    if event is InputEventScreenTouch:
        var touch:= event as InputEventScreenTouch
        var position:= inverse * touch.position
        if touch.pressed and _touch_id == -1:
            if _pointer_down(position, true):
                _touch_id = touch.index
                get_viewport().set_input_as_handled()
        elif not touch.pressed and touch.index == _touch_id:
            _pointer_up(position)
            _touch_id = -1
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        var drag:= event as InputEventScreenDrag
        if drag.index == _touch_id:
            _pointer_motion(inverse * drag.position)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton:
        var mouse:= event as InputEventMouseButton
        if mouse.button_index == MOUSE_BUTTON_LEFT:
            if mouse.pressed:
                if _pointer_down(inverse * mouse.position, false):
                    get_viewport().set_input_as_handled()
            elif _pointer_active:
                _pointer_up(inverse * mouse.position)
                get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion:
        _pointer_motion(inverse * event.position)

func _has_effects() -> bool:
    return _blocked_notice_remaining > 0.0 or not _bursts.is_empty() or not _particles.is_empty() or not _shards.is_empty() or not _flashes.is_empty() or not _beams.is_empty() or not _cell_pops.is_empty()

func _process(delta: float) -> void:
    if _state == "paused" or _state == "menu":
        return
    _time += delta
    if _blocked_notice_remaining > 0.0:
        _blocked_notice_remaining = maxf(0.0, _blocked_notice_remaining - delta)

        queue_redraw()


    if not _has_effects():
        if _state == "playing":
            queue_redraw()
        elif _state != "playing":
            set_process(false)
        return
    for index in range(_bursts.size() - 1, -1, -1):
        _bursts[index]["life"] = float(_bursts[index]["life"]) - delta
        if float(_bursts[index]["life"]) <= 0.0:
            _bursts.remove_at(index)
    for index in range(_particles.size() - 1, -1, -1):
        var particle:= _particles[index]
        particle["life"] = float(particle["life"]) - delta
        if float(particle["life"]) <= 0.0:
            _particles.remove_at(index)
        else:
            particle["position"] = Vector2(particle["position"]) + Vector2(particle["velocity"]) * delta
            var firecracker:= particle.has("premium")
            if firecracker and not BOARD_RECT.grow(8).has_point(particle["position"]):
                _particles.remove_at(index)
                continue
            particle["velocity"] = Vector2(particle["velocity"]) * maxf(0.0, 1.0 - delta * (2.8 if firecracker else 0.85)) + Vector2(0, 80.0 if firecracker else 165.0) * delta
            particle["rotation"] = float(particle["rotation"]) + float(particle["spin"]) * delta
    for index in range(_shards.size() - 1, -1, -1):
        var shard:= _shards[index]
        shard["life"] = float(shard["life"]) - delta
        if float(shard["life"]) <= 0.0:
            _shards.remove_at(index)
            continue
        shard["position"] = Vector2(shard["position"]) + Vector2(shard["velocity"]) * delta

        if not BOARD_RECT.grow(10).has_point(shard["position"]):
            _shards.remove_at(index)
            continue
        shard["velocity"] = Vector2(shard["velocity"]) * maxf(0.0, 1.0 - delta * 2.15) + Vector2(0, 48) * delta
        shard["rotation"] = float(shard["rotation"]) + float(shard["spin"]) * delta
    for index in range(_flashes.size() - 1, -1, -1):
        _flashes[index]["life"] = float(_flashes[index]["life"]) - delta
        if float(_flashes[index]["life"]) <= 0.0:
            _flashes.remove_at(index)
    for index in range(_beams.size() - 1, -1, -1):
        _beams[index]["life"] = float(_beams[index]["life"]) - delta
        if float(_beams[index]["life"]) <= 0.0:
            _beams.remove_at(index)
    for index in _cell_pops.keys():
        _cell_pops[index] = float(_cell_pops[index]) - delta
        if float(_cell_pops[index]) <= 0.0:
            _cell_pops.erase(index)
    queue_redraw()
    if not _has_effects() and _state != "playing":
        set_process(false)

func _emit_crystal_shards(cell: Vector2i, color_index: int) -> void:


    var cuts:= _get_fracture_shapes(color_index, posmod(cell.x + cell.y * 3, 4))
    var center:= BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE
    var color:= _color_for(color_index)
    for index in range(cuts.size()):
        var cut: Dictionary = cuts[index]
        var centroid: Vector2 = cut["centroid"]
        var direction:= centroid.normalized().rotated(_rng.randf_range(-0.16, 0.16))
        var life:= _rng.randf_range(0.78, SHATTER_DURATION)
        var origin:= center + centroid
        _shards.append({"source_cell": cell, "color_index": color_index, "color": color,
            "center": center, "origin": origin, "position": origin,
            "velocity": direction * _rng.randf_range(100.0, 180.0),
            "rotation": 0.0, "spin": _rng.randf_range(1.8, 3.6) * (-1.0 if index % 2 == 0 else 1.0),
            "life": life, "duration": life, "points": cut["points"], "uvs": cut["uvs"],
            "triangles": cut["triangles"]})
    while _shards.size() > MAX_SHARDS:
        _shards.pop_front()

func _get_fracture_shapes(color_index: int, orientation: int) -> Array:
    var key:= color_index * 4 + orientation
    if _fracture_shapes.has(key):
        return _fracture_shapes[key]
    var fractures:= [
        PackedVector2Array([Vector2(-25, -25), Vector2(9, -25), Vector2(2, -8), Vector2(-5, -2), Vector2(-25, 14)]),
        PackedVector2Array([Vector2(9, -25), Vector2(25, -25), Vector2(25, 25), Vector2(2, 13), Vector2(-5, -2), Vector2(2, -8)]),
        PackedVector2Array([Vector2(-25, 14), Vector2(-5, -2), Vector2(2, 13), Vector2(25, 25), Vector2(-25, 25)])
    ]
    var cuts: Array = []
    var quarter_turn:= float(orientation) * PI * 0.5
    var atlas_width:= float(ATLAS_CELL * (PALETTE.size() + 2))
    for index in range(fractures.size()):
        var face: PackedVector2Array = fractures[index]
        var centroid:= Vector2.ZERO
        for vertex in face:
            centroid += vertex.rotated(quarter_turn)
        centroid /= float(face.size())
        var points:= PackedVector2Array()
        var uvs:= PackedVector2Array()
        for vertex in face:
            var tile_point: Vector2 = vertex.rotated(quarter_turn)
            points.append(tile_point - centroid)
            var texture_point:= (tile_point / 50.0 + Vector2(0.5, 0.5)) * ATLAS_CELL
            texture_point = texture_point.clamp(Vector2.ZERO, Vector2.ONE * ATLAS_CELL)
            uvs.append(Vector2((float(color_index - 1) * ATLAS_CELL + texture_point.x) / atlas_width, texture_point.y / ATLAS_CELL))
        cuts.append({"centroid": centroid, "points": points, "uvs": uvs,
            "triangles": Geometry2D.triangulate_polygon(points)})
    _fracture_shapes[key] = cuts
    return cuts

func _emit_firecracker(center: Vector2, diamond: bool) -> void:
    var tint:= Color("b9f4ff") if diamond else Color("ffd05b")
    _bursts.append({"position": center, "life": 0.38, "color": tint})
    while _bursts.size() > 3:
        _bursts.pop_front()
    var amount:= 22 if diamond else 18
    for index in range(amount):
        var angle:= TAU * float(index) / amount + _rng.randf_range(-0.09, 0.09)
        var life:= _rng.randf_range(0.55, 0.92)
        _particles.append({"position": center, "origin": center,
            "velocity": Vector2.from_angle(angle) * _rng.randf_range(170.0, 260.0),
            "life": life, "duration": life, "color": tint.lerp(Color.WHITE, 0.35 if index % 4 == 0 else 0.0),
            "size": _rng.randf_range(2.0, 3.5), "rotation": angle, "spin": 1.6,
            "premium": "diamond" if diamond else "gold"})
    while _particles.size() > MAX_PARTICLES:
        _particles.pop_front()

func _emit_particles(position: Vector2, color: Color, amount: int) -> void:

    for index in range(amount):
        var angle:= TAU * float(index) / maxf(1.0, float(amount)) + _rng.randf_range(-0.24, 0.24)
        var life:= _rng.randf_range(0.48, SHATTER_DURATION)
        _particles.append({"position": position + Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-9.0, 9.0)), "velocity": Vector2.from_angle(angle) * _rng.randf_range(65.0, 220.0) + Vector2(0, -36.0), "life": life, "duration": life, "color": color, "size": _rng.randf_range(4.0, 9.0), "rotation": angle, "spin": _rng.randf_range(-7.0, 7.0), "spark": index % 4 == 0})
    while _particles.size() > MAX_PARTICLES:
        _particles.pop_front()
    if _state != "menu" and _state != "paused":
        set_process(true)

func _color_for(index: int) -> Color:
    return PALETTE[posmod(index - 1, PALETTE.size())]

func _crystal_sway(phase: float) -> Vector2:
    return Vector2(sin(_time * 2.1 + phase), cos(_time * 1.7 + phase * 0.8))

func _box(rect: Rect2, color: Color, radius: int, border: Color = Color.TRANSPARENT, width: int = 0, glow: float = 0.0) -> void:


    color.a = snappedf(color.a, 1.0 / 16.0)
    border.a = snappedf(border.a, 1.0 / 16.0)
    glow = snappedf(glow, 1.0 / 16.0)
    if color.a <= 0.0 and border.a <= 0.0:
        return
    var key:= "%s:%s:%d:%d:%d" % [color.to_rgba32(), border.to_rgba32(), radius, width, int(glow * 16)]
    var style: StyleBoxFlat = _style_cache.get(key)
    if style == null:
        style = StyleBoxFlat.new()
        style.bg_color = color
        style.set_corner_radius_all(radius)
        style.border_color = border
        style.set_border_width_all(width)
        if glow > 0.0:
            style.shadow_color = Color(border if border.a > 0.0 else color, glow)
            style.shadow_size = 7
        if _style_cache.size() >= MAX_STYLE_CACHE:
            _style_cache.erase(_style_cache.keys()[0])
        _style_cache[key] = style
        _style_cache_misses += 1
    else:
        _style_cache_hits += 1
    draw_style_box(style, rect)

func get_render_stats() -> Dictionary:
    return {"style_cache_entries": _style_cache.size(), "style_cache_hits": _style_cache_hits, "style_cache_misses": _style_cache_misses, "redraws": _redraw_count, "particles": _particles.size(), "shards": _shards.size(), "max_shards": MAX_SHARDS, "flashes": _flashes.size(), "beams": _beams.size(), "active_pops": _cell_pops.size(), "atlas_builds": _atlas_builds, "atlas_prebaked": _atlas_prebaked, "atlas_cells": PALETTE.size() + 2, "premium_frames_loaded": BOARD_SKIN != null and TRAY_SKIN != null and TRAY_SLOT_SKIN != null,
        "shard_draw_commands": _shard_draw_commands, "fragment_shape_cache": _fracture_shapes.size(),
        "spark_draw_commands": _spark_batch_commands, "spark_triangles": _spark_batch_triangles}

# Trace the inner bevel so selection and blocked feedback follow the socket shape.
func _draw_slot_highlight(rect: Rect2, tint: Color) -> void:
    var r:= rect.grow(-5.0)
    var cut:= 12.5
    var points:= PackedVector2Array([
        Vector2(r.position.x + cut, r.position.y), Vector2(r.end.x - cut, r.position.y),
        Vector2(r.end.x, r.position.y + cut), Vector2(r.end.x, r.end.y - cut),
        Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y),
        Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut)
    ])
    draw_colored_polygon(points, Color(tint, 0.14))
    points.append(points[0])
    draw_polyline(points, tint, 3.0, true)

func _frame_glint(center: Vector2, radius: float, color: Color) -> void:

    draw_circle(center, radius * 1.1, Color(color, 0.08))
    draw_line(center - Vector2(radius * 1.4, 0), center + Vector2(radius * 1.4, 0), Color(color, 0.75), 1.0, true)
    draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(1, 1, 1, 0.95), 1.0, true)

func _build_tile_atlas() -> void:
    if _tile_atlas != null:
        return

    var baked:= Image.new()
    if FileAccess.file_exists(TILE_ATLAS_PATH):
        baked.load_png_from_buffer(FileAccess.get_file_as_bytes(TILE_ATLAS_PATH))
    elif ResourceLoader.exists(TILE_ATLAS_PATH):
        var imported:= load(TILE_ATLAS_PATH) as Texture2D
        if imported:
            baked = imported.get_image()
    if baked and not baked.is_empty() and baked.get_size() == Vector2i(ATLAS_CELL * (PALETTE.size() + 2), ATLAS_CELL):
        if baked.is_compressed():
            baked.decompress()
        _tile_atlas = ImageTexture.create_from_image(baked)
        _atlas_prebaked = true
        _atlas_builds += 1
        return

    var image:= Image.create(ATLAS_CELL * (PALETTE.size() + 2), ATLAS_CELL, false, Image.FORMAT_RGBA8)
    image.fill(Color.TRANSPARENT)
    for slot in range(PALETTE.size() + 2):
        for y in range(ATLAS_CELL):
            for x in range(ATLAS_CELL):
                var color: Color
                if slot < PALETTE.size():
                    color = _cube_pixel((float(x) + 0.5) * 96.0 / ATLAS_CELL, (float(y) + 0.5) * 96.0 / ATLAS_CELL, PALETTE[slot])
                else:
                    color = _empty_cell_pixel((float(x) + 0.5) * 96.0 / ATLAS_CELL, (float(y) + 0.5) * 96.0 / ATLAS_CELL, slot % 2 == 0)
                image.set_pixel(slot * ATLAS_CELL + x, y, color)
    _tile_atlas = ImageTexture.create_from_image(image)
    _atlas_builds += 1

func _build_crystal_finish() -> void:


    _finish_viewport = SubViewport.new()
    _finish_viewport.name = "CrystalFinishCache"
    _finish_viewport.size = Vector2i(_tile_atlas.get_size())
    _finish_viewport.disable_3d = true
    _finish_viewport.transparent_bg = true
    _finish_viewport.gui_disable_input = true
    _finish_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(_finish_viewport)
    var face:= TextureRect.new()
    face.name = "PolishedAtlas"
    face.texture = _tile_atlas
    face.size = _tile_atlas.get_size()
    face.mouse_filter = Control.MOUSE_FILTER_IGNORE
    face.material = CrystalMaterial.create(_tile_atlas.get_size())
    _finish_viewport.add_child(face)
    _vivid_atlas = _finish_viewport.get_texture()
    RenderingServer.frame_post_draw.connect(_finish_crystal_cache, CONNECT_ONE_SHOT)

func _finish_crystal_cache() -> void:

    if is_instance_valid(_finish_viewport):
        _finish_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _visible_crystal_atlas() -> Texture2D:
    return _vivid_atlas if _vivid_atlas else _tile_atlas

func _rounded_coverage(x: float, y: float, left: float, top: float, right: float, bottom: float, radius: float) -> float:


    var qx:= absf(x - (left + right) * 0.5) - (right - left) * 0.5 + radius
    var qy:= absf(y - (top + bottom) * 0.5) - (bottom - top) * 0.5 + radius
    var distance:= sqrt(maxf(qx, 0.0) * maxf(qx, 0.0) + maxf(qy, 0.0) * maxf(qy, 0.0)) + minf(maxf(qx, qy), 0.0) - radius
    return clampf(0.5 - distance, 0.0, 1.0)

func _cube_pixel(x: float, y: float, base: Color) -> Color:


    var shadow:= _rounded_coverage(x, y, 3.0, 6.0, 94.0, 95.5, 8.0) * 0.62
    var coverage:= _rounded_coverage(x, y, 2.0, 1.5, 94.0, 92.5, 7.0)
    var cut:= minf(x + y - 12.0, minf(180.0 - x - y, minf(x - y + 83.0, y - x + 84.0)))
    coverage *= clampf(cut * 0.7071 + 0.5, 0.0, 1.0)
    if coverage <= 0.0:
        return Color(0.012, 0.02, 0.07, shadow)
    var left:= x - 2.0
    var right:= 94.0 - x
    var top:= y - 1.5
    var bottom:= 92.5 - y
    var edge:= minf(minf(left, right), minf(top, bottom))
    var depth:= clampf((y - 14.0) / 68.0, 0.0, 1.0)
    var color:= base.darkened(0.12 + depth * 0.38)

    if x > y * 0.72 + 21.0:
        color = color.lerp(base.lightened(0.17), 0.13)
    else:
        color = color.lerp(base.darkened(0.5), 0.08)
    if edge < 12.0:
        if top <= left and top <= right and top <= bottom:
            color = base.lerp(Color.WHITE, 0.78 - top / 25.0)
        elif left <= right and left <= bottom:
            color = base.lerp(Color.WHITE, 0.55 - left / 34.0)
        elif right <= bottom:
            color = base.darkened(0.25 + right / 65.0)
        else:
            color = base.darkened(0.45 + bottom / 110.0)

        if x + y < 29.0:
            color = base.lerp(Color.WHITE, 0.84 if x > y else 0.49)
        elif x - y > 65.0:
            color = base.lerp(Color.WHITE, 0.32) if x + y < 94.0 else base.darkened(0.24)
        elif y - x > 63.0:
            color = base.lerp(Color.WHITE, 0.24) if x + y < 94.0 else base.darkened(0.48)
        elif x + y > 159.0:
            color = base.lerp(Color.WHITE, 0.57) if x < y else base.darkened(0.16)
    else:
        var upper_reflection:= exp(- pow((y - 25.0 - x * 0.08) / 9.0, 2.0))
        color = color.lerp(Color.WHITE, upper_reflection * 0.16)
        var light_strip:= absf(x + y * 0.48 - 55.0)
        color = color.lerp(Color.WHITE, exp(- pow(light_strip / 3.8, 2.0)) * 0.74)
        var fine_strip:= absf(x + y * 0.48 - 65.0)
        color = color.lerp(Color.WHITE, exp(- pow(fine_strip / 0.9, 2.0)) * 0.54)

        var internal_strip:= absf(x + y * 0.48 - 73.0)
        color = color.lerp(base.lightened(0.65), exp(- pow(internal_strip / 2.0, 2.0)) * 0.21)
        var caustic_y:= 77.0 - pow((x - 48.0) / 23.0, 2.0)
        var caustic:= exp(- pow((y - caustic_y) / 1.4, 2.0)) * maxf(0.0, 1.0 - absf(x - 48.0) / 38.0)
        color = color.lerp(base.lightened(0.8), caustic * 0.83)

        if edge < 13.2:
            color = color.lerp(Color.WHITE, 0.64 if top < 13.2 or left < 13.2 else 0.32)

    if edge < 1.35:
        color = base.lerp(Color.WHITE, 0.91) if top < 1.35 or left < 1.35 else base.darkened(0.59)
    elif (right < 3.0 or bottom < 3.0) and edge > 1.6:
        color = color.lerp(base.lightened(0.65), 0.67)

    var dx:= absf(x - 16.0)
    var dy:= absf(y - 13.0)
    var glint:= maxf(exp(- (dx * dx + dy * dy) / 7.0), maxf(0.0, 1.0 - dx / 6.0) * maxf(0.0, 1.0 - dy / 0.75))
    glint = maxf(glint, maxf(0.0, 1.0 - dy / 5.0) * maxf(0.0, 1.0 - dx / 0.75))
    glint = maxf(glint, exp(- (pow(x - 79.0, 2.0) + pow(y - 80.0, 2.0)) / 4.0) * 0.8)
    color = color.lerp(Color.WHITE, minf(0.95, glint))
    color.a = coverage
    return color

func _empty_cell_pixel(x: float, y: float, alternate: bool) -> Color:
    var coverage:= _rounded_coverage(x, y, 1.5, 1.5, 94.5, 94.5, 6.0)
    if coverage <= 0.0:
        return Color.TRANSPARENT
    var color:= Color("1d2b46") if alternate else Color("19263f")
    color = color.darkened((1.0 - y / 96.0) * 0.045)
    if x < 3.0 or y < 3.0:
        color = color.darkened(0.14)
    elif y > 93.0:
        color = color.lightened(0.035)
    color.a = coverage
    return color

func get_tile_atlas() -> Texture2D:
    if _tile_atlas == null:
        _build_tile_atlas()
    return _tile_atlas

func get_tile_region(color_index: int) -> Rect2:
    return Rect2(posmod(color_index - 1, PALETTE.size()) * ATLAS_CELL, 0, ATLAS_CELL, ATLAS_CELL)

func _tile(rect: Rect2, color: Color, alpha: float = 1.0, _glow: float = 0.18) -> void:
    if _tile_atlas == null:
        _build_tile_atlas()
    var index:= maxi(0, PALETTE.find(color))
    var crystal_rect:= rect.grow(rect.size.x * 0.04) if _atlas_prebaked else rect
    draw_texture_rect_region(_visible_crystal_atlas(), crystal_rect, Rect2(index * ATLAS_CELL, 0, ATLAS_CELL, ATLAS_CELL), Color(1, 1, 1, alpha))

    var phase:= fposmod(_time * 0.19 + rect.position.x * 0.007 + rect.position.y * 0.003, 1.0)
    if phase > 0.8 and alpha > 0.5:
        var shine:= sin((phase - 0.8) / 0.2 * PI) * alpha
        var center:= rect.position + rect.size * Vector2(0.79, 0.16)
        var radius:= rect.size.x * 0.075
        _tile_glint_points.append(_tile_glint_transform * (center - Vector2(radius, 0)))
        _tile_glint_points.append(_tile_glint_transform * (center + Vector2(radius, 0)))
        _tile_glint_points.append(_tile_glint_transform * (center - Vector2(0, radius)))
        _tile_glint_points.append(_tile_glint_transform * (center + Vector2(0, radius)))

        _tile_glint_colors.append(Color(1, 1, 1, shine * 0.95))
        _tile_glint_colors.append(Color(0.9, 0.98, 1, shine * 0.85))

func _draw_clear_strike(beam: Dictionary, foreground: bool = false) -> void:
    var remaining:= clampf(float(beam["life"]) / STRIKE_DURATION, 0.0, 1.0)
    var elapsed:= STRIKE_DURATION - float(beam["life"])
    var strength:= pow(remaining, 0.8)
    var horizontal:= int(beam["axis"]) == 0
    var direction:= Vector2.RIGHT if horizontal else Vector2.DOWN
    var across:= direction.orthogonal()
    var origin:= BOARD_ORIGIN + (Vector2(0, (float(beam["line"]) + 0.5) * CELL_SIZE) if horizontal else Vector2((float(beam["line"]) + 0.5) * CELL_SIZE, 0))
    var end:= origin + direction * BOARD_RECT.size.x


    if not foreground:
        draw_line(origin, end, Color(0.48, 0.31, 1.0, strength * 0.12), 30.0 * remaining + 5.0, true)
        draw_line(origin, end, Color(0.23, 0.72, 1.0, strength * 0.24), 17.0 * remaining + 3.0, true)
        draw_line(origin, end, Color(0.68, 0.94, 1.0, strength * 0.67), 7.0 * remaining + 1.0, true)
        return


    draw_line(origin, end, Color(1.0, 1.0, 1.0, strength), 2.0 + remaining * 2.2, true)
    var hot_strength:= maxf(0.0, 1.0 - elapsed / 0.34)
    if hot_strength > 0.0:
        var hot:= origin.lerp(end, clampf(elapsed / 0.26, 0.0, 1.0))
        draw_circle(hot, 11.0 * hot_strength + 2.0, Color(0.64, 0.86, 1.0, hot_strength * 0.17))
        draw_circle(hot, 3.0 + hot_strength * 2.0, Color(1, 1, 1, hot_strength))
        draw_line(hot - across * 17.0 * hot_strength, hot + across * 17.0 * hot_strength, Color(0.83, 0.97, 1.0, hot_strength), 1.3, true)
    for index in range(3):
        var point:= origin.lerp(end, (float(index) + 0.65) / 3.5)
        var glint:= strength * (0.65 + 0.35 * sin(elapsed * 15.0 + float(index)))
        var radius:= 4.0 + glint * 6.0
        draw_line(point - across * radius, point + across * radius, Color(1, 1, 1, glint), 1.1, true)
        draw_line(point - direction * radius * 0.48, point + direction * radius * 0.48, Color(0.82, 0.95, 1.0, glint), 1.0, true)

func _clip_fragment_polygons(points: PackedVector2Array) -> Array:
    var bounds:= BOARD_RECT.grow(10)
    var inside:= true
    for point in points:
        if not bounds.has_point(point):
            inside = false
            break
    if inside:
        return [points]
    return Geometry2D.intersect_polygons(points, PackedVector2Array([
        bounds.position, Vector2(bounds.end.x, bounds.position.y),
        bounds.end, Vector2(bounds.position.x, bounds.end.y)]))

func _batch_crystal_shard(shard: Dictionary) -> void:
    var remaining:= clampf(float(shard["life"]) / float(shard["duration"]), 0.0, 1.0)


    var alpha:= minf(1.0, remaining / 0.43)
    var position: Vector2 = shard["position"]
    var bounds:= BOARD_RECT.grow(10)
    var edge_distance:= minf(minf(position.x - bounds.position.x, bounds.end.x - position.x), minf(position.y - bounds.position.y, bounds.end.y - position.y))
    alpha *= clampf(edge_distance / 17.0, 0.0, 1.0)
    if alpha <= 0.0:
        return
    var color: Color = shard["color"]
    var points: PackedVector2Array = shard["points"]
    var rotation:= float(shard["rotation"])
    var separation:= clampf((1.0 - remaining - 0.08) / 0.48, 0.0, 1.0)
    var scale:= lerpf(1.0, 0.65, separation * separation * (3.0 - 2.0 * separation))
    var transform:= Transform2D(rotation, position)
    transform.x *= scale
    transform.y *= scale
    var face: PackedVector2Array = transform * points
    var backing:= PackedVector2Array()
    for vertex in face:
        backing.append(vertex + Vector2(1.5, 2.2) * scale)
    var source_triangles: PackedInt32Array = shard["triangles"]


    for polygon in _clip_fragment_polygons(backing):
        var triangles: PackedInt32Array = source_triangles if polygon == backing else Geometry2D.triangulate_polygon(polygon)
        _shard_back.append_polygon(polygon, triangles, Color(color.darkened(0.48), alpha * 0.82))
    for polygon in _clip_fragment_polygons(face):
        var uvs: PackedVector2Array = shard["uvs"]
        var triangles:= source_triangles
        if polygon != face:


            uvs = PackedVector2Array()
            triangles = Geometry2D.triangulate_polygon(polygon)
            var inverse:= transform.affine_inverse()
            var centroid: Vector2 = Vector2(shard["origin"]) - Vector2(shard["center"])
            for vertex in polygon:
                var tile_point: Vector2 = inverse * Vector2(vertex) + centroid
                var tile_uv:= (tile_point / 50.0 + Vector2(0.5, 0.5)).clamp(Vector2.ZERO, Vector2.ONE)
                uvs.append(Vector2((float(int(shard["color_index"]) - 1) + tile_uv.x) / float(PALETTE.size() + 2), tile_uv.y))
        _shard_front.append_polygon(polygon, triangles, Color(1, 1, 1, alpha), uvs)
        var rim:= Color(color.lerp(Color.WHITE, 0.68), alpha * 0.75)
        for index in range(polygon.size()):
            _shard_rim_points.append(polygon[index])
            _shard_rim_points.append(polygon[(index + 1) % polygon.size()])
            _shard_rim_colors.append(rim)
        _shard_glint_points.append(polygon[0])
        _shard_glint_points.append(polygon[1])
        _shard_glint_colors.append(Color(1, 1, 1, alpha * 0.94))
        if polygon.size() > 3:
            _shard_rim_points.append(polygon[2])
            _shard_rim_points.append(polygon[polygon.size() - 1])
            _shard_rim_colors.append(Color(0.78, 0.94, 1.0, alpha * 0.27))

func _clear_render_batches() -> void:
    _shard_front.clear()
    _shard_back.clear()
    _shard_rim_points.clear()
    _shard_rim_colors.clear()
    _shard_glint_points.clear()
    _shard_glint_colors.clear()
    _shard_draw_commands = 0
    _spark_batch_faces.clear()
    _spark_batch_wide.clear()
    _spark_batch_wide_colors.clear()
    _spark_batch_tails.clear()
    _spark_batch_tail_colors.clear()
    _spark_batch_edges.clear()
    _spark_batch_edge_colors.clear()
    _spark_batch_commands = 0
    _spark_batch_triangles = 0

func _draw_crystal_shards() -> void:
    _clear_render_batches()
    for shard in _shards:
        _batch_crystal_shard(shard)


    if _shard_back.submit(get_canvas_item()):
        _shard_draw_commands += 1
    if _shard_front.submit(get_canvas_item(), _visible_crystal_atlas().get_rid()):
        _shard_draw_commands += 1
    if not _shard_rim_points.is_empty():
        draw_multiline_colors(_shard_rim_points, _shard_rim_colors, 0.8, true)
        _shard_draw_commands += 1
    if not _shard_glint_points.is_empty():
        draw_multiline_colors(_shard_glint_points, _shard_glint_colors, 1.1, true)
        _shard_draw_commands += 1

func _draw() -> void:
    _redraw_count += 1
    _tile_glint_points.clear()
    _tile_glint_colors.clear()
    _tile_glint_transform = Transform2D.IDENTITY
    if _state == "menu":
        return


    draw_texture_rect(BOARD_SKIN, BOARD_RECT, false)
    # Fit the transparent opening to the board. Keep the corners compact and
    # stretch the straight rails between them in a single draw command.
    var frame_scale:= Vector2(24.0 / 111.0, 0.29)
    var frame_origin:= BOARD_ORIGIN - Vector2(111, 146) * frame_scale
    var frame_size:= BOARD_RECT.size / frame_scale + Vector2(222, 245)
    draw_set_transform(frame_origin, 0, frame_scale)
    RenderingServer.canvas_item_add_nine_patch(get_canvas_item(), Rect2(Vector2.ZERO, frame_size),
        Rect2(Vector2.ZERO, BOARD_FRAME.get_size()), BOARD_FRAME.get_rid(), Vector2(148, 178), Vector2(148, 133))
    draw_set_transform(Vector2.ZERO)
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var cell:= Vector2i(x, y)
            var index:= _index(cell)
            var rect:= Rect2(BOARD_ORIGIN + Vector2(cell) * CELL_SIZE + Vector2(2, 2), Vector2(CELL_SIZE - 4, CELL_SIZE - 4))
            if board.size() == GRID_SIZE * GRID_SIZE and board[index] > 0:
                if _cell_pops.has(index):
                    var progress:= float(_cell_pops[index]) / POP_DURATION
                    var grow:= sin(progress * PI) * 2.5
                    rect = rect.grow(grow)
                rect.position += _crystal_sway(float(index) * 0.4) * 0.65
                _tile(rect, _color_for(board[index]))
    if _ghost_visible and selected_slot >= 0 and selected_slot < pieces.size():
        var valid:= can_place(selected_slot, _ghost_cell)
        var ghost_color:= Color("9bfbd0") if valid else Color("ff6d80")
        for offset in pieces[selected_slot]["cells"]:
            var cell: Vector2i = _ghost_cell + Vector2i(offset)
            if cell.x >= 0 and cell.y >= 0 and cell.x < GRID_SIZE and cell.y < GRID_SIZE:
                var rect:= Rect2(BOARD_ORIGIN + Vector2(cell) * CELL_SIZE + Vector2(2, 2), Vector2(CELL_SIZE - 4, CELL_SIZE - 4))
                _box(rect, Color(ghost_color, 0.2), 4, Color(ghost_color, 0.85), 2, 0.0)
    draw_texture_rect(TRAY_SKIN, TRAY_RECT, false)
    var out_of_space:= _state == "game_over"
    for slot in range(3):
        var center: Vector2 = TRAY_CENTERS[slot]
        var selected:= slot == selected_slot
        var tray_rect:= Rect2(center - TRAY_SLOT_SIZE * 0.5, TRAY_SLOT_SIZE)
        draw_texture_rect(TRAY_SLOT_WARNING if out_of_space and _blocked_slots.has(slot) else TRAY_SLOT_SKIN, tray_rect, false)
        if _blocked_slots.has(slot):
            var pulse:= 0.78 + sin(_time * 5.0) * 0.16 if _blocked_notice_remaining > 0.0 else 0.82
            _draw_slot_highlight(tray_rect, Color(Color("a62237"), pulse))
        elif selected:
            _draw_slot_highlight(tray_rect, Color("ffdb73"))
            _frame_glint(tray_rect.position + Vector2(18, 4), 3.0, Color("fff1b8"))
        if slot >= pieces.size():
            continue
        if bool(pieces[slot]["used"]):
            draw_circle(center, 20, Color(0.22, 0.36, 0.65, 0.17))
            draw_arc(center, 20, 0.0, TAU, 32, Color(0.46, 0.64, 1.0, 0.22), 1.0, true)
            draw_line(center + Vector2(-10, 0), center + Vector2(-3, 7), Color("b6d5ff"), 3.5, true)
            draw_line(center + Vector2(-3, 7), center + Vector2(12, -9), Color("b6d5ff"), 3.5, true)
            continue
        var cells: Array = pieces[slot]["cells"]
        var extent:= _piece_size(slot)

        var tile_size:= minf(TRAY_CELL, minf((TRAY_SLOT_SIZE.x - 17) / extent.x, (TRAY_SLOT_SIZE.y - 16) / extent.y))
        var origin:= center - extent * tile_size * 0.5
        var alpha:= 0.25 if _dragging and selected else 1.0
        var sway:= _crystal_sway(float(slot) * 2.3)
        _tile_glint_transform = Transform2D(sway.x * 0.025, center + sway * 1.6)
        draw_set_transform(center + sway * 1.6, sway.x * 0.025)
        for cell in cells:
            _tile(Rect2(origin - center + Vector2(cell) * tile_size + Vector2.ONE, Vector2.ONE * (tile_size - 2)), _color_for(int(pieces[slot]["color_index"])), alpha, 0.06)
        draw_set_transform(Vector2.ZERO)
        _tile_glint_transform = Transform2D.IDENTITY
    if _dragging and selected_slot >= 0:
        var origin:= _pointer_position - _piece_size(selected_slot) * CELL_SIZE * 0.5
        if _pointer_touch:
            origin.y -= TOUCH_LIFT
        for cell in pieces[selected_slot]["cells"]:
            _tile(Rect2(origin + Vector2(cell) * CELL_SIZE + Vector2(2, 2), Vector2(CELL_SIZE - 4, CELL_SIZE - 4)), _color_for(int(pieces[selected_slot]["color_index"])), 0.92, 0.3)
    if not _tile_glint_points.is_empty():
        draw_multiline_colors(_tile_glint_points, _tile_glint_colors, 1.0, true)
    for beam in _beams:
        _draw_clear_strike(beam)
    _draw_crystal_shards()
    for beam in _beams:
        _draw_clear_strike(beam, true)
    for flash in _flashes:
        var strength:= clampf(float(flash["life"]) / IMPACT_DURATION, 0, 1)
        var center: Vector2 = flash["position"]
        var color: Color = flash["color"]


        draw_circle(center, 10.0 * strength, Color(color.lerp(Color.WHITE, 0.8), strength * 0.26))
        var crack:= Color(1, 1, 1, strength * 0.95)
        draw_polyline(PackedVector2Array([center + Vector2(-19, -21), center + Vector2(-4, -5), center + Vector2(4, -8), center + Vector2(19, 20)]), crack, 1.7, true)
        draw_line(center + Vector2(-18, 18), center + Vector2(15, -18), crack, 1.1, true)
    for burst in _bursts:
        var strength:= clampf(float(burst["life"]) / 0.38, 0.0, 1.0)
        var center: Vector2 = burst["position"]
        var tint: Color = burst["color"]
        draw_arc(center, 5 + (1.0 - strength) * 42.0, 0, TAU, 32, Color(tint, strength * 0.55), 1.3, true)
        draw_circle(center, 7.0 * strength, Color(1, 1, 1, strength * 0.85))
    _draw_firecracker_particles()

func _spark_batch_add_disc(center: Vector2, radius: float, color: Color) -> void:


    var vertices:= PackedVector2Array()
    vertices.resize(_spark_batch_disc.size())
    for index in range(_spark_batch_disc.size()):
        vertices[index] = center + _spark_batch_disc[index] * radius
    _spark_batch_faces.append_polygon(vertices, _spark_batch_disc_indices, color)

func _spark_batch_add_edge(from: Vector2, to: Vector2, color: Color, tail: bool = false) -> void:
    if tail:
        _spark_batch_tails.append(from)
        _spark_batch_tails.append(to)
        _spark_batch_tail_colors.append(color)
    else:
        _spark_batch_edges.append(from)
        _spark_batch_edges.append(to)
        _spark_batch_edge_colors.append(color)

func _draw_firecracker_particles() -> void:
    _spark_batch_commands = 0
    _spark_batch_triangles = 0
    if _particles.is_empty():
        return
    if _spark_batch_disc.is_empty():
        for index in range(12):
            _spark_batch_disc.append(Vector2.from_angle(float(index) * TAU / 12.0))
        for index in range(1, 11):
            _spark_batch_disc_indices.append_array(PackedInt32Array([0, index, index + 1]))
    _spark_batch_faces.clear()
    _spark_batch_wide.clear()
    _spark_batch_wide_colors.clear()
    _spark_batch_tails.clear()
    _spark_batch_tail_colors.clear()
    _spark_batch_edges.clear()
    _spark_batch_edge_colors.clear()
    for particle in _particles:
        var color: Color = particle["color"]
        var remaining:= clampf(float(particle["life"]) / float(particle["duration"]), 0.0, 1.0)
        color.a = minf(1.0, remaining * 2.4)
        var position: Vector2 = particle["position"]
        var size:= float(particle["size"]) * (0.65 + remaining * 0.35)
        var axis:= Vector2.from_angle(float(particle["rotation"]))
        var across:= axis.orthogonal()
        var premium: String = particle.get("premium", "")
        if not premium.is_empty():
            var direction:= Vector2(particle["velocity"]).normalized()
            var tail:= position - direction * minf(18.0, position.distance_to(particle["origin"]) * 0.6)
            _spark_batch_wide.append(tail)
            _spark_batch_wide.append(position)
            _spark_batch_wide_colors.append(Color(color, color.a * 0.2))
            _spark_batch_add_edge(tail, position, color, true)
            _spark_batch_add_disc(position, 1.5, Color(1, 1, 1, color.a))
        if premium == "diamond":
            var top:= position - across * size * 1.5
            var bottom:= position + across * size * 1.5
            var left:= position - axis * size
            var right:= position + axis * size
            _spark_batch_add_disc(position, size * 1.8, Color(0.5, 0.85, 1, color.a * 0.1))
            _spark_batch_faces.append_polygon(PackedVector2Array([top, left, bottom]), _spark_batch_triangle, color)
            _spark_batch_faces.append_polygon(PackedVector2Array([top, bottom, right]), _spark_batch_triangle, Color(1, 1, 1, color.a))
            _spark_batch_add_edge(left, right, Color(0.45, 0.7, 1, color.a))
        elif premium == "gold":
            _spark_batch_add_disc(position, size * 1.8, Color(1, 0.65, 0.15, color.a * 0.12))
            _spark_batch_faces.append_polygon(PackedVector2Array([position - axis * size, position - across * size * 0.22, position + axis * size, position + across * size * 0.22]), _spark_batch_quad, color)
            _spark_batch_add_edge(position - across * size, position + across * size, Color(1, 0.94, 0.65, color.a), true)
        elif bool(particle.get("spark", false)):
            var shine:= Color(0.92, 0.98, 1, color.a * 0.94)
            _spark_batch_add_edge(position - axis * size, position + axis * size, shine, true)
            _spark_batch_add_edge(position - across * size * 0.55, position + across * size * 0.55, shine)
        else:
            var tip:= position + axis * size * 1.55
            var left:= position - axis * size * 0.8 + across * size * 0.62
            var right:= position - axis * size * 0.55 - across * size * 0.5
            var middle:= position - axis * size * 0.25
            var pale:= color.lerp(Color(0.88, 0.98, 1.0, color.a), 0.52)
            _spark_batch_faces.append_polygon(PackedVector2Array([tip, left, middle]), _spark_batch_triangle, pale)
            _spark_batch_faces.append_polygon(PackedVector2Array([tip, middle, right]), _spark_batch_triangle, Color(color, color.a * 0.72))
            _spark_batch_add_edge(tip, left, Color(1, 1, 1, color.a * 0.84))
    if not _spark_batch_wide.is_empty():
        draw_multiline_colors(_spark_batch_wide, _spark_batch_wide_colors, 4.0, true)
        _spark_batch_commands += 1
    if _spark_batch_faces.submit(get_canvas_item()):
        _spark_batch_commands += 1
        _spark_batch_triangles = _spark_batch_faces.indices.size() / 3
    if not _spark_batch_tails.is_empty():
        draw_multiline_colors(_spark_batch_tails, _spark_batch_tail_colors, 1.3, true)
        _spark_batch_commands += 1
    if not _spark_batch_edges.is_empty():
        draw_multiline_colors(_spark_batch_edges, _spark_batch_edge_colors, 1.0, true)
        _spark_batch_commands += 1
