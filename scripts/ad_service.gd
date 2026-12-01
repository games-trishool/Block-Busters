extends Node


signal started(kind: String)
signal finished(kind: String, earned: bool, outcome: String)
signal availability_changed()

const INTERSTITIAL:= "interstitial"
const REWARDED:= "rewarded"
const REQUEST_TIMEOUT_SECONDS:= 12.0
const REWARD_CALLBACK_GRACE_SECONDS:= 0.75
const PROVIDER_SIGNALS:= ["ad_opened", "ad_reward_earned", "ad_closed", "ad_failed", "availability_changed"]

var _provider: Object
var _next_id:= 0
var _active_id:= 0
var _kind:= ""
var _opened:= false
var _closed:= false
var _earned:= false
var _request_remaining:= 0.0
var _reward_remaining:= 0.0

func _ready() -> void:
    set_process(false)

func set_provider(provider: Object) -> bool:


    if is_busy():
        return false
    if provider != null:
        if not is_instance_valid(provider) or not provider.has_method("is_ad_available") or not provider.has_method("request_ad"):
            return false
        for signal_name in PROVIDER_SIGNALS:
            if not provider.has_signal(signal_name):
                return false
    _disconnect_provider()
    _provider = provider
    if is_instance_valid(_provider):
        _provider.connect("ad_opened", _on_opened)
        _provider.connect("ad_reward_earned", _on_reward_earned)
        _provider.connect("ad_closed", _on_closed)
        _provider.connect("ad_failed", _on_failed)
        _provider.connect("availability_changed", _on_availability_changed)
    availability_changed.emit()
    return true

func _disconnect_provider() -> void:
    if not is_instance_valid(_provider):
        return
    var callbacks:= [_on_opened, _on_reward_earned, _on_closed, _on_failed, _on_availability_changed]
    for index in range(PROVIDER_SIGNALS.size()):
        if _provider.is_connected(PROVIDER_SIGNALS[index], callbacks[index]):
            _provider.disconnect(PROVIDER_SIGNALS[index], callbacks[index])

func is_available(kind: String) -> bool:
    return kind in [INTERSTITIAL, REWARDED] and not is_busy() and is_instance_valid(_provider) and bool(_provider.call("is_ad_available", kind))

func is_busy() -> bool:
    return _active_id > 0

func show_ad(kind: String) -> bool:


    if not is_available(kind):
        return false
    _next_id += 1
    _active_id = _next_id
    _kind = kind
    _opened = false
    _closed = false
    _earned = false
    _request_remaining = REQUEST_TIMEOUT_SECONDS
    _reward_remaining = 0.0
    set_process(true)
    started.emit(kind)
    var request_id:= _active_id
    var accepted:= bool(_provider.call("request_ad", kind, request_id))
    if not accepted and _matches(request_id):
        _complete(false, "failed")
    return true

func _matches(request_id: int) -> bool:
    return request_id > 0 and request_id == _active_id

func _on_opened(request_id: int) -> void:
    if not _matches(request_id) or _closed:
        return
    _opened = true
    _request_remaining = 0.0


    set_process(false)

func _on_reward_earned(request_id: int) -> void:
    if not _matches(request_id) or _kind != REWARDED or not _opened:
        return
    _earned = true
    if _closed:
        _complete(true, "rewarded")

func _on_closed(request_id: int) -> void:
    if not _matches(request_id) or _closed:
        return
    _closed = true
    if not _opened:
        _complete(false, "failed")
    elif _kind == INTERSTITIAL:
        _complete(false, "closed")
    elif _earned:
        _complete(true, "rewarded")
    else:


        _reward_remaining = REWARD_CALLBACK_GRACE_SECONDS
        set_process(true)

func _on_failed(request_id: int, _reason: String) -> void:
    if _matches(request_id):
        _complete(false, "failed")

func _on_availability_changed() -> void:
    availability_changed.emit()

func _process(delta: float) -> void:
    if not is_busy():
        set_process(false)
        return
    if _closed:
        _reward_remaining -= delta
        if _reward_remaining <= 0.0:
            _complete(false, "closed")
    elif not _opened:
        _request_remaining -= delta
        if _request_remaining <= 0.0:
            _cancel_timed_out_request()

func _cancel_timed_out_request() -> void:
    var request_id:= _active_id
    var cancelled:= false
    if is_instance_valid(_provider) and _provider.has_method("cancel_ad_request"):
        cancelled = bool(_provider.call("cancel_ad_request", request_id))
    if not _matches(request_id) or _opened:
        return
    if cancelled:
        _complete(false, "timeout")
    else:


        set_process(false)

func _complete(earned: bool, outcome: String) -> void:
    if not is_busy():
        return
    var completed_kind:= _kind
    _active_id = 0
    _kind = ""
    _opened = false
    _closed = false
    _earned = false
    _request_remaining = 0.0
    _reward_remaining = 0.0
    set_process(false)
    finished.emit(completed_kind, earned, outcome)
    availability_changed.emit()

func get_state() -> Dictionary:
    return {"busy": is_busy(), "transaction_id": _active_id, "kind": _kind,
        "opened": _opened, "closed": _closed, "earned": _earned,
        "configured": is_instance_valid(_provider)}

func _exit_tree() -> void:
    _disconnect_provider()
