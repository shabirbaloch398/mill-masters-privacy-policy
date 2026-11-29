extends Node
# Development integration. Only the public client key belongs in the game.
const URL := "https://qawofnnxpbaavlpgynmv.supabase.co"
const KEY := "sb_publishable_URK1IgY0G79qcZCDa1Qsmw_N1_g5LGZ"
const SESSION_PATH := "user://mm_online_guest_session.cfg"
const PROFILES := "/rest/v1/player_profiles"
var busy: bool = false
var active_match_id: String = ""
var match_seed: Dictionary = {}
var _http: HTTPRequest
var _access: String = ""
var _refresh: String = ""
var _uid: String = ""
var _owner: String = ""
var _deleted: bool = false
# Presence belongs to the authenticated session, not the menu scene.
var presence_active: bool = false
var _presence_timer: Timer
var _last_heartbeat: int = -15000
var _suspended: bool = false

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_presence_timer = Timer.new()
	_presence_timer.wait_time = 15.0
	_presence_timer.timeout.connect(_presence_tick)
	add_child(_presence_timer)
	_presence_timer.start()

func has_binding() -> bool:
	return FileAccess.file_exists(SESSION_PATH) or not _owner.is_empty()

func linked_id(local_id: String) -> String:
	if _owner == local_id and not _deleted and not _uid.is_empty():
		return _uid
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) == OK and str(cfg.get_value("session", "local_id", "")) == local_id and not bool(cfg.get_value("session", "deleted", false)):
		return str(cfg.get_value("session", "user_id", ""))
	return ""

func _request(path: String, method: HTTPClient.Method, data: Dictionary = {}, authenticated: bool = true) -> Dictionary:
	var headers := PackedStringArray(["apikey: " + KEY, "Accept: application/json", "Content-Type: application/json"])
	if authenticated:
		headers.append("Authorization: Bearer " + _access)
	var payload := ""
	if method == HTTPClient.METHOD_POST or method == HTTPClient.METHOD_PATCH:
		payload = JSON.stringify(data)
	var err: int = _http.request(URL + path, headers, method, payload)
	if err != OK:
		return {"ok": false, "error": "Could not start network request (%d)." % err}
	var response: Array = await _http.request_completed
	var code: int = int(response[1])
	if int(response[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "Network unavailable or request timed out."}
	if code < 200 or code >= 300:
		var error_text: String = "Server rejected the request (HTTP %d)." % code
		if path.begins_with("/rest/v1/rpc/mm_"):
			var error_bytes: PackedByteArray = response[3]
			var error_payload: Variant = JSON.parse_string(error_bytes.get_string_from_utf8())
			if error_payload is Dictionary and str(error_payload.get("code", "")) == "P0001":
				error_text = str(error_payload.get("message", error_text)).left(180)
		return {"ok": false, "code": code, "error": error_text}
	var bytes: PackedByteArray = response[3]
	var parsed: Variant = null
	if not bytes.is_empty():
		parsed = JSON.parse_string(bytes.get_string_from_utf8())
	return {"ok": true, "data": parsed}

func _save_binding() -> String:
	var cfg := ConfigFile.new()
	cfg.set_value("session", "local_id", _owner)
	cfg.set_value("session", "user_id", _uid)
	cfg.set_value("session", "refresh_token", _refresh)
	cfg.set_value("session", "deleted", _deleted)
	if cfg.save(SESSION_PATH) != OK:
		return "Could not save the online session. Keep this profile and retry."
	return ""

func _load_binding(local_id: String) -> String:
	if not _owner.is_empty():
		if _owner != local_id:
			return "The saved online account belongs to another local profile."
		return ""
	if not FileAccess.file_exists(SESSION_PATH):
		return ""
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) != OK:
		return "Cannot read the saved online session. Do not reset the local profile."
	var session_owner_id := str(cfg.get_value("session", "local_id", ""))
	if session_owner_id != local_id:
		return "The saved online account belongs to another local profile."
	var uid := str(cfg.get_value("session", "user_id", ""))
	var refresh := str(cfg.get_value("session", "refresh_token", ""))
	var deleted := bool(cfg.get_value("session", "deleted", false))
	if uid.is_empty() or (refresh.is_empty() and not deleted):
		return "Saved online session is incomplete. Account recovery is required."
	_owner = session_owner_id
	_uid = uid
	_refresh = refresh
	_deleted = deleted
	return ""

func _authenticate(local_id: String, allow_create: bool) -> String:
	var failure := _load_binding(local_id)
	if not failure.is_empty():
		return failure
	if _deleted:
		return "Account deletion is pending local cleanup. Open Settings to finish."
	if not _access.is_empty():
		# Freshly verify the token; an expired token is refreshed below.
		var live: Dictionary = await _request("/auth/v1/user", HTTPClient.METHOD_GET)
		var live_user: Variant = live.get("data")
		if live.get("ok", false) and live_user is Dictionary and str(live_user.get("id", "")) == _uid and bool(live_user.get("is_anonymous", false)):
			return _save_binding()
		_access = ""
	var result: Dictionary
	if not _refresh.is_empty():
		result = await _request("/auth/v1/token?grant_type=refresh_token", HTTPClient.METHOD_POST, {"refresh_token": _refresh}, false)
	elif not allow_create or not _owner.is_empty():
		return "No recoverable online guest session."
	else:
		result = await _request("/auth/v1/signup", HTTPClient.METHOD_POST, {"data": {"source": "mill_masters_guest"}}, false)
	if not result.get("ok", false):
		return str(result.get("error", "Authentication failed."))
	var data: Variant = result.get("data")
	if not data is Dictionary:
		return "Invalid authentication response."
	var user: Variant = data.get("user")
	if not user is Dictionary:
		return "Missing server user."
	var next_id := str(user.get("id", ""))
	var next_access := str(data.get("access_token", ""))
	var next_refresh := str(data.get("refresh_token", ""))
	if next_id.is_empty() or next_access.is_empty() or next_refresh.is_empty() or not bool(user.get("is_anonymous", false)):
		return "Incomplete anonymous authentication session."
	if not _uid.is_empty() and next_id != _uid:
		return "Recovered account does not match the saved account."
	_owner = local_id
	_uid = next_id
	_access = next_access
	_refresh = next_refresh
	failure = _save_binding()
	if not failure.is_empty():
		return failure
	var verified: Dictionary = await _request("/auth/v1/user", HTTPClient.METHOD_GET)
	var verified_user: Variant = verified.get("data")
	if not verified.get("ok", false) or not verified_user is Dictionary:
		return "Could not verify the server identity. Retry online connection."
	if str(verified_user.get("id", "")) != _uid or not bool(verified_user.get("is_anonymous", false)):
		return "Unexpected server identity."
	return ""

func sync_profile(local_id: String, username: String, country: String, avatar_id: int) -> Dictionary:
	if busy:
		return {"ok": false, "error": "Another account request is running."}
	busy = true
	var result: Dictionary = await _sync(local_id, username, country, avatar_id)
	busy = false
	return result

func _sync(local_id: String, username: String, country: String, avatar_id: int) -> Dictionary:
	if local_id.is_empty() or username.strip_edges().length() < 3 or username.length() > 24 or country.strip_edges().is_empty() or country.length() > 100 or avatar_id < 0 or avatar_id > 5:
		return {"ok": false, "error": "Complete your local profile first."}
	var failure: String = await _authenticate(local_id, true)
	if not failure.is_empty():
		return {"ok": false, "error": failure}
	var filter := PROFILES + "?id=eq." + _uid.uri_encode()
	var read_path := filter + "&select=id,username,country,avatar_id"
	var initial: Dictionary = await _request(read_path, HTTPClient.METHOD_GET)
	var rows: Variant = initial.get("data")
	if not initial.get("ok", false) or not rows is Array:
		return {"ok": false, "error": str(initial.get("error", "Invalid cloud profile response."))}
	var fields := {"username": username, "country": country, "avatar_id": avatar_id}
	var written: Dictionary
	if rows.is_empty():
		fields["id"] = _uid
		written = await _request(PROFILES, HTTPClient.METHOD_POST, fields)
	else:
		written = await _request(filter, HTTPClient.METHOD_PATCH, fields)
	if not written.get("ok", false):
		return written
	var check: Dictionary = await _request(read_path, HTTPClient.METHOD_GET)
	var saved: Variant = check.get("data")
	if not check.get("ok", false) or not saved is Array or saved.size() != 1:
		return {"ok": false, "error": "Could not verify the saved cloud profile."}
	var row: Variant = saved[0]
	if not row is Dictionary or str(row.get("id", "")) != _uid or str(row.get("username", "")) != username or str(row.get("country", "")) != country or int(row.get("avatar_id", -1)) != avatar_id:
		return {"ok": false, "error": "Cloud profile verification failed."}
	return {"ok": true, "id": _uid}

func delete_guest(local_id: String) -> String:
	if busy:
		return "Another account request is running. Try again shortly."
	if not has_binding():
		return ""
	busy = true
	var failure: String = await _delete_guest(local_id)
	busy = false
	return failure

func _delete_guest(local_id: String) -> String:
	var failure := _load_binding(local_id)
	if not failure.is_empty():
		return failure
	if not _deleted:
		failure = await _authenticate(local_id, false)
		if not failure.is_empty():
			return failure
		var response: Dictionary = await _request("/rest/v1/rpc/delete_my_guest_account", HTTPClient.METHOD_POST, {})
		if not response.get("ok", false):
			return str(response.get("error", "Online deletion failed."))
		if response.get("data") != true:
			return "Server did not confirm account deletion. Local profile retained."
		_deleted = true
		presence_active = false
		_access = ""
		_refresh = ""
	# Keep a deletion marker until local profile cleanup succeeds.
	return _save_binding()

func finish_delete() -> String:
	if FileAccess.file_exists(SESSION_PATH):
		var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))
		if err != OK:
			return "Could not remove saved session. Retry account deletion."
	presence_active = false
	_last_heartbeat = -15000
	_owner = ""
	_uid = ""
	_access = ""
	_refresh = ""
	_deleted = false
	return ""

func cleanup_deleted_if_no_profile(profile_exists: bool) -> void:
	if profile_exists or not FileAccess.file_exists(SESSION_PATH):
		return
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) == OK and bool(cfg.get_value("session", "deleted", false)):
		finish_delete()


# ================== ONLINE LOBBY ==================
# All lobby requests share the account manager's existing HTTP lock.
# No client-side writes to presence or game_offers tables.
func _lobby_rpc(rpc_name: String, arguments: Dictionary = {}) -> Dictionary:
	if _access.is_empty():
		var recovery_error: String = await _authenticate(_owner, false)
		if not recovery_error.is_empty():
			return {"ok": false, "error": recovery_error}
	var response: Dictionary = await _request("/rest/v1/rpc/" + rpc_name, HTTPClient.METHOD_POST, arguments)
	if int(response.get("code", 0)) == 401:
		# Refresh only the existing account. Never create a replacement identity.
		_access = ""
		var failure: String = await _authenticate(_owner, false)
		if not failure.is_empty():
			return {"ok": false, "error": failure}
		response = await _request("/rest/v1/rpc/" + rpc_name, HTTPClient.METHOD_POST, arguments)
	return response

func _lobby_heartbeat(force: bool = false) -> Dictionary:
	var now_ms: int = Time.get_ticks_msec()
	if not force and presence_active and now_ms - _last_heartbeat < 12000:
		return {"ok": true}
	var result: Dictionary = await _lobby_rpc("mm_heartbeat")
	if result.get("ok", false) and result.get("data") == true:
		_last_heartbeat = Time.get_ticks_msec()
		presence_active = true
		return {"ok": true}
	return {"ok": false, "error": str(result.get("error", "Presence was not confirmed by the server."))}

func _lobby_bound(local_id: String) -> bool:
	return not local_id.is_empty() and _owner == local_id and not _deleted and not _uid.is_empty() and (not _access.is_empty() or not _refresh.is_empty())

func lobby_snapshot(local_id: String, force: bool = false) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Account request in progress."}
	if _suspended or not _lobby_bound(local_id):
		return {"ok": false, "error": "Connect your online guest account first."}
	busy = true
	var result: Dictionary = await _lobby_snapshot_locked(force)
	busy = false
	return result

func _lobby_snapshot_locked(force: bool) -> Dictionary:
	var heartbeat: Dictionary = await _lobby_heartbeat(force)
	if not heartbeat.get("ok", false):
		return heartbeat
	var started_ms: int = Time.get_ticks_msec()
	var response: Dictionary = await _lobby_rpc("mm_lobby_read")
	if not response.get("ok", false):
		return response
	var payload: Variant = response.get("data")
	if not payload is Dictionary or not payload.get("players") is Array:
		return {"ok": false, "error": "Invalid online lobby response."}
	var result: Dictionary = payload
	result["ok"] = true
	# Use a conservative monotonic deadline: request time + server remaining time.
	# Never extend an offer's local display time because of response latency.
	for item: Variant in result["players"]:
		if item is Dictionary and bool(item.get("has_offer", false)):
			item["offer_deadline_ticks"] = started_ms + clampi(int(item.get("offer_remaining_ms", 0)), 0, 5000)
		if item is Dictionary:
			item.erase("offer_remaining_ms")
	return result

func quick_action(local_id: String, rpc_name: String, arguments: Dictionary = {}) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Connection busy. Try again."}
	if _suspended or not _lobby_bound(local_id):
		return {"ok": false, "error": "Connect your online guest account first."}
	if rpc_name not in ["mm_quick_request", "mm_quick_reply", "mm_quick_reply_coins", "mm_quick_cancel", "mm_direct_challenge"]:
		return {"ok": false, "error": "Unsupported quick match action."}
	busy = true
	var heartbeat: Dictionary = await _lobby_heartbeat(false)
	if not heartbeat.get("ok", false):
		busy = false
		return heartbeat
	var response: Dictionary = await _lobby_rpc(rpc_name, arguments)
	if not response.get("ok", false):
		busy = false
		return response
	var result: Dictionary = await _lobby_snapshot_locked(false)
	busy = false
	return result

func set_game_offer(local_id: String, enabled: bool, amount: int = 0) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Another online request is running. Try again."}
	if _suspended or not _lobby_bound(local_id):
		return {"ok": false, "error": "Connect your online guest account first."}
	busy = true
	var heartbeat: Dictionary = await _lobby_heartbeat(true)
	if not heartbeat.get("ok", false):
		busy = false
		return heartbeat
	var rpc_name: String = "mm_create_offer_coins" if enabled else "mm_cancel_offer"
	var args: Dictionary = {"p_amount": amount} if enabled else {}
	var result: Dictionary = await _lobby_rpc(rpc_name, args)
	if not result.get("ok", false):
		busy = false
		return result
	if result.get("data") != true:
		busy = false
		return {"ok": false, "error": "The server did not confirm the offer change."}
	# Read back the authoritative list rather than assuming the action succeeded.
	var snapshot: Dictionary = await _lobby_snapshot_locked(false)
	busy = false
	return snapshot

func _presence_tick() -> void:
	if busy or _suspended or not presence_active or not _lobby_bound(_owner):
		return
	busy = true
	await _lobby_heartbeat(false)
	busy = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_suspended = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_suspended = false
		_last_heartbeat = -15000

# Read the signed-in guest's balances without entering the online lobby.
func home_balances(local_id: String) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Account request in progress."}
	if _suspended or linked_id(local_id).is_empty():
		return {"ok": false, "error": "Connect your guest in Play Online first."}
	busy = true
	var failure: String = _load_binding(local_id)
	if not failure.is_empty() or not _lobby_bound(local_id):
		busy = false
		return {"ok": false, "error": failure if not failure.is_empty() else "Reconnect in Play Online."}
	var response: Dictionary = await _lobby_rpc("mm_home_balances")
	busy = false
	if response.get("ok", false) and not response.get("data") is Dictionary:
		return {"ok": false, "error": "Balances are unavailable."}
	return response

# Read-only rankings, reusing the existing authenticated guest session.
func leaderboard_snapshot(local_id: String) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Account request in progress."}
	if _suspended or linked_id(local_id).is_empty():
		return {"ok": false, "error": "Connect your online guest account first."}
	busy = true
	var failure: String = _load_binding(local_id)
	if not failure.is_empty() or not _lobby_bound(local_id):
		busy = false
		return {"ok": false, "error": failure if not failure.is_empty() else "Recover your online account first."}
	var response: Dictionary = await _lobby_rpc("mm_leaderboard_snapshot")
	busy = false
	if not response.get("ok", false):
		return response
	var payload: Variant = response.get("data")
	if not payload is Dictionary:
		return {"ok": false, "error": "Ranking data is unavailable."}
	return {"ok": true, "snapshot": payload}

# Match RPCs share the existing session and HTTP lock. No direct table writes.
func match_rpc(local_id: String, rpc_name: String, arguments: Dictionary = {}) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Connection busy. Try again."}
	if _suspended or not _lobby_bound(local_id):
		return {"ok": false, "error": "Recover your online account first."}
	if rpc_name not in ["mm_join_offer", "mm_join_offer_checked", "mm_join_offer_coins", "mm_match_state", "mm_match_move"]:
		return {"ok": false, "error": "Unsupported match request."}
	busy = true
	var response: Dictionary = await _lobby_rpc(rpc_name, arguments)
	busy = false
	return response

func profile_photo_access(local_id: String) -> Dictionary:
	if busy:
		return {"ok": false, "busy": true, "error": "Account request in progress."}
	if _suspended or linked_id(local_id).is_empty():
		return {"ok": false, "error": "Connect your guest in Play Online first."}
	busy = true
	var failure: String = _load_binding(local_id)
	if not failure.is_empty() or not _lobby_bound(local_id):
		busy = false
		return {"ok": false, "error": failure if not failure.is_empty() else "Reconnect in Play Online."}
	var response: Dictionary = await _lobby_rpc("mm_can_use_profile_photo")
	busy = false
	if response.get("ok", false) and typeof(response.get("data")) != TYPE_BOOL:
		return {"ok": false, "error": "Could not verify Pro. Please retry."}
	return response
