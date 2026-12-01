extends Node

const DURATION_SECONDS:= 5.0
signal ad_opened(transaction_id: int)
signal ad_reward_earned(transaction_id: int)
signal ad_closed(transaction_id: int)
signal ad_failed(transaction_id: int, reason: String)
signal availability_changed()
signal countdown_changed(seconds_remaining: int)
var _id:= 0
var _kind:= ""
var _remaining:= 0.0
var _last_seconds:= 0
var _foreground:= true
func _ready() -> void:
    set_process(false)
func is_ad_available(kind: String) -> bool:
    return kind in ["interstitial", "rewarded"] and _id == 0 and _foreground
func request_ad(kind: String, transaction_id: int) -> bool:
    if transaction_id <= 0 or not is_ad_available(kind):
        return false
    _id = transaction_id
    _kind = kind
    _remaining = DURATION_SECONDS
    _last_seconds = int(DURATION_SECONDS)
    ad_opened.emit(_id)
    countdown_changed.emit(_last_seconds)
    availability_changed.emit()
    set_process(true)
    return true
func _process(delta: float) -> void:
    if _id <= 0 or not _foreground:
        return
    _remaining = maxf(0.0, _remaining - maxf(0.0, delta))
    var seconds:= ceili(_remaining)
    if seconds != _last_seconds:
        _last_seconds = seconds
        countdown_changed.emit(seconds)
    if _remaining <= 0.0:
        _finish_preview(true)
func skip_preview() -> void:
    _finish_preview(false)
func _finish_preview(completed: bool) -> void:
    if _id <= 0:
        return
    var request_id:= _id
    var earned:= completed and _kind == "rewarded"
    _id = 0
    _kind = ""
    _remaining = 0.0
    set_process(false)
    if earned:
        ad_reward_earned.emit(request_id)
    ad_closed.emit(request_id)
    availability_changed.emit()
func cancel_ad_request(_request_id: int) -> bool:
    return false
func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
        _foreground = false
        availability_changed.emit()
    elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
        _foreground = true
        availability_changed.emit()
