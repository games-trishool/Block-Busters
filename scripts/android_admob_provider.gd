extends Node

const Config = preload("res://scripts/admob_config.gd")
const KINDS:= ["interstitial", "rewarded"]
const MAX_AD_AGE_MS:= 55 * 60 * 1000
const LOAD_TIMEOUT_MS:= 45000
const NATIVE_NAMES:= ["PoingGodotAdMob", "PoingGodotAdMobInterstitialAd", "PoingGodotAdMobRewardedAd", "PoingGodotAdMobConsentInformation", "PoingGodotAdMobUserMessagingPlatform"]

signal ad_opened(transaction_id: int)
signal ad_reward_earned(transaction_id: int)
signal ad_closed(transaction_id: int)
signal ad_failed(transaction_id: int, reason: String)
signal availability_changed()
signal privacy_options_changed()
signal privacy_form_opened()
signal privacy_form_closed()

var _mobile: Object
var _consent: Object
var _ump: Object
var _sdk: Dictionary = {}
var _slots: Dictionary = {}
var _connections: Array[Dictionary] = []
var _initialized:= false
var _initializing:= false
var _foreground:= true
var _stopped:= false
var _privacy_open:= false
var _form_uid:= -1
var _consent_retry_at:= 0
var _next_poll:= 0
var _active_id:= 0
var _active_uid:= -1
var _active_kind:= ""
var _active_opened:= false
var _recent_reward_uid:= -1
var _recent_reward_id:= 0
var _recent_reward_until:= 0

func _ready() -> void:
    set_process(false)

func start() -> bool:
    if OS.get_name() != "Android" or not Config.enabled():
        return false
    var error:= Config.configuration_error()
    if not error.is_empty():
        push_warning(error)
        return false
    var natives: Array[Object] = []
    for native_name in NATIVE_NAMES:
        if not Engine.has_singleton(native_name):
            push_warning("Android ads plugin missing: %s. Export with the Gradle Android preset." % native_name)
            return false
        natives.append(Engine.get_singleton(native_name))
    if not _attach_native(natives[0], natives[1], natives[2], natives[3], natives[4]):
        return false
    begin_session()
    return true

func _attach_native(mobile: Object, interstitial: Object, rewarded: Object, consent: Object, ump: Object) -> bool:

    if not _connections.is_empty():
        return false
    _mobile = mobile
    _consent = consent
    _ump = ump
    _sdk = {"interstitial": interstitial, "rewarded": rewarded}
    for kind in KINDS:
        _slots[kind] = {"uid": -1, "loaded": false, "loaded_at": 0, "requested_at": 0, "retry_at": 0, "backoff": 5}
    var bindings: Array = [
        [mobile, "on_initialization_complete", _on_initialized],
        [consent, "on_consent_info_updated_success", _on_consent_updated],
        [consent, "on_consent_info_updated_failure", _on_consent_failed],
        [ump, "on_consent_form_load_success_listener", _on_form_loaded],
        [ump, "on_consent_form_load_failure_listener", _on_consent_failed],
        [ump, "on_consent_form_dismissed", _on_form_closed],
        [ump, "on_privacy_options_form_dismissed_listener", _on_privacy_closed]
    ]
    for kind in KINDS:
        var native: Object = _sdk[kind]
        var prefix:= "on_%s_ad_" % kind
        bindings.append_array([
            [native, prefix + "loaded", _on_loaded.bind(kind)],
            [native, prefix + "failed_to_load", _on_load_failed.bind(kind)],
            [native, prefix + "showed_full_screen_content", _on_opened.bind(kind)],
            [native, prefix + "dismissed_full_screen_content", _on_closed.bind(kind)],
            [native, prefix + "failed_to_show_full_screen_content", _on_show_failed.bind(kind)]
        ])
    bindings.append([rewarded, "on_rewarded_ad_user_earned_reward", _on_earned])
    for binding in bindings:
        if not is_instance_valid(binding[0]) or not binding[0].has_signal(binding[1]):
            push_warning("Android AdMob SDK has an incompatible callback interface.")
            return false
    for binding in bindings:
        binding[0].connect(binding[1], binding[2], CONNECT_DEFERRED)
        _connections.append({"object": binding[0], "signal": binding[1], "callback": binding[2]})
    return true

func begin_session() -> void:
    set_process(true)

    if Config.test_mode():
        _initialize_sdk()
    else:
        _request_consent()

func _request_consent() -> void:
    _consent_retry_at = 0
    _consent.update({"tag_for_under_age_of_consent": bool(ProjectSettings.get_setting(Config.PREFIX + "under_age_of_consent", false)), "consent_debug_settings": null})

func _may_request_ads() -> bool:
    return Config.test_mode() or int(_consent.get_consent_status()) in [1, 3]

func _on_consent_updated() -> void:
    if _stopped:
        return
    privacy_options_changed.emit()
    if int(_consent.get_consent_status()) == 2:
        if _consent.get_is_consent_form_available():
            _ump.load_consent_form()
        else:
            _consent_retry_at = Time.get_ticks_msec() + 30000
    elif _may_request_ads():
        _initialize_sdk()
    else:
        _consent_retry_at = Time.get_ticks_msec() + 30000

func _on_consent_failed(_error: Dictionary) -> void:
    if _stopped:
        return

    if _may_request_ads():
        _initialize_sdk()
    else:
        _consent_retry_at = Time.get_ticks_msec() + 30000

func _on_form_loaded(uid: int) -> void:
    if _stopped or _privacy_open:
        return
    _form_uid = uid
    _privacy_open = true
    availability_changed.emit()
    privacy_form_opened.emit()
    _ump.show(uid)

func _on_form_closed(uid: int, error: Dictionary) -> void:
    if uid != _form_uid or not _privacy_open:
        return
    _form_uid = -1
    _finish_privacy_form(error)

func _finish_privacy_form(_error: Dictionary) -> void:
    _privacy_open = false
    privacy_form_closed.emit()
    privacy_options_changed.emit()
    if _may_request_ads():
        _initialize_sdk()
    else:
        _consent_retry_at = Time.get_ticks_msec() + 30000
    availability_changed.emit()

func is_privacy_options_required() -> bool:
    return not Config.test_mode() and is_instance_valid(_consent) and int(_consent.get_privacy_options_requirement_status()) == 2

func show_privacy_options() -> bool:
    if _active_id != 0 or _privacy_open or not is_privacy_options_required():
        return false
    _privacy_open = true
    for kind in KINDS:
        _dispose_slot(kind)
    privacy_form_opened.emit()
    availability_changed.emit()
    _ump.show_privacy_options_form()
    return true

func _on_privacy_closed(error: Dictionary) -> void:
    if _privacy_open and _form_uid == -1:
        _finish_privacy_form(error)

func _initialize_sdk() -> void:
    if _initialized:
        _load_missing()
    elif not _initializing:
        _initializing = true
        _mobile.initialize()

func _on_initialized(_status: Dictionary) -> void:
    if _stopped or _initialized:
        return
    _initialized = true
    _initializing = false
    _load_missing()

func _load_missing() -> void:
    if not _initialized or not _foreground or _stopped or _privacy_open or not _may_request_ads():
        return
    var now:= Time.get_ticks_msec()
    for kind in KINDS:
        var slot: Dictionary = _slots[kind]
        if int(slot.uid) < 0 and now >= int(slot.retry_at):
            var native: Object = _sdk[kind]
            slot.uid = int(native.create())
            slot.loaded = false
            slot.requested_at = now
            native.load(Config.unit_id(kind), {"mediation_extras": {}, "extras": {}, "google_request_agent": "Godot-BlockBusters-Poing-5.1.0"}, [], int(slot.uid))

func _on_loaded(uid: int, kind: String) -> void:
    if _stopped or int(_slots[kind].uid) != uid:
        return
    var slot: Dictionary = _slots[kind]
    slot.loaded = true
    slot.loaded_at = Time.get_ticks_msec()
    slot.backoff = 5
    availability_changed.emit()

func _on_load_failed(uid: int, _error: Dictionary, kind: String) -> void:
    if not _stopped and int(_slots[kind].uid) == uid:
        _retry_slot(kind)
        availability_changed.emit()

func is_ad_available(kind: String) -> bool:
    if kind not in KINDS or _stopped or not _initialized or not _foreground or _privacy_open or _active_id != 0 or not _may_request_ads():
        return false
    var slot: Dictionary = _slots[kind]
    return bool(slot.loaded) and int(slot.uid) >= 0 and Time.get_ticks_msec() - int(slot.loaded_at) < MAX_AD_AGE_MS

func request_ad(kind: String, transaction_id: int) -> bool:
    if transaction_id <= 0 or not is_ad_available(kind):
        return false
    var slot: Dictionary = _slots[kind]
    _active_uid = int(slot.uid)
    _active_id = transaction_id
    _active_kind = kind
    _active_opened = false
    slot.uid = -1
    slot.loaded = false
    availability_changed.emit()
    _sdk[kind].show(_active_uid)
    return true

func cancel_ad_request(_transaction_id: int) -> bool:

    return false

func _matches(uid: int, kind: String) -> bool:
    return not _stopped and _active_id > 0 and uid == _active_uid and kind == _active_kind

func _on_opened(uid: int, kind: String) -> void:
    if _matches(uid, kind) and not _active_opened:
        _active_opened = true
        ad_opened.emit(_active_id)

func _on_earned(uid: int, _item: Dictionary) -> void:
    if _matches(uid, "rewarded") and _active_opened:
        ad_reward_earned.emit(_active_id)
    elif not _stopped and uid == _recent_reward_uid and Time.get_ticks_msec() <= _recent_reward_until:
        ad_reward_earned.emit(_recent_reward_id)

func _on_closed(uid: int, kind: String) -> void:
    if not _matches(uid, kind):
        return
    var request_id:= _active_id
    if kind == "rewarded" and _active_opened:
        _recent_reward_uid = uid
        _recent_reward_id = request_id
        _recent_reward_until = Time.get_ticks_msec() + 1000
    _clear_active()
    _sdk[kind].destroy(uid)
    ad_closed.emit(request_id)
    availability_changed.emit()
    _load_missing()

func _on_show_failed(uid: int, error: Dictionary, kind: String) -> void:
    if not _matches(uid, kind) or _active_opened:
        return
    var request_id:= _active_id
    _clear_active()
    _sdk[kind].destroy(uid)
    _retry_slot(kind)
    ad_failed.emit(request_id, str(error.get("message", "Ad could not be shown.")))
    availability_changed.emit()

func _clear_active() -> void:
    _active_id = 0
    _active_uid = -1
    _active_kind = ""
    _active_opened = false

func _dispose_slot(kind: String) -> void:
    var slot: Dictionary = _slots[kind]
    if int(slot.uid) >= 0:
        _sdk[kind].destroy(int(slot.uid))
    slot.uid = -1
    slot.loaded = false

func _retry_slot(kind: String) -> void:
    _dispose_slot(kind)
    var slot: Dictionary = _slots[kind]
    slot.retry_at = Time.get_ticks_msec() + int(slot.backoff) * 1000
    slot.backoff = mini(int(slot.backoff) * 2, 120)

func _process(_delta: float) -> void:
    var now:= Time.get_ticks_msec()
    if _stopped or not _foreground or now < _next_poll:
        return
    _next_poll = now + 1000
    if _consent_retry_at > 0 and now >= _consent_retry_at:
        _request_consent()
    for kind in KINDS:
        var slot: Dictionary = _slots[kind]
        if int(slot.uid) < 0:
            continue
        if bool(slot.loaded) and now - int(slot.loaded_at) >= MAX_AD_AGE_MS:
            _dispose_slot(kind)
            availability_changed.emit()
        elif not bool(slot.loaded) and now - int(slot.requested_at) >= LOAD_TIMEOUT_MS:
            _retry_slot(kind)
            availability_changed.emit()
    _load_missing()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
        _foreground = false
    elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
        _foreground = true
        _next_poll = 0
    if _initialized and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
        availability_changed.emit()

func _exit_tree() -> void:
    _stopped = true
    for connection in _connections:
        var native: Object = connection.object
        if is_instance_valid(native) and native.is_connected(connection.signal, connection.callback):
            native.disconnect(connection.signal, connection.callback)
    _connections.clear()
    for kind in _slots:
        _dispose_slot(kind)
    if _active_id > 0:
        _sdk[_active_kind].destroy(_active_uid)
    _clear_active()
