extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const GAME_KING_DOZ: String = "king_doz"
const GAME_FRUIT: String = "fruit"

var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	print("UI_SMOKE_TEST: begin")
	var viewport_width := int(ProjectSettings.get_setting("display/window/size/viewport_width"))
	var viewport_height := int(ProjectSettings.get_setting("display/window/size/viewport_height"))
	var window_width := int(ProjectSettings.get_setting("display/window/size/window_width_override"))
	var window_height := int(ProjectSettings.get_setting("display/window/size/window_height_override"))
	_expect(viewport_width == 432, "logical viewport width matches UI design size")
	_expect(viewport_height == 768, "logical viewport height matches UI design size")
	_expect(window_width == viewport_width, "window width does not downscale the UI")
	_expect(window_height == viewport_height, "window height does not downscale the UI")
	var app := MAIN_SCENE.instantiate() as Control
	if app == null:
		push_error("UI_SMOKE_TEST: main scene could not be instantiated.")
		get_tree().quit(1)
		return

	add_child(app)
	await get_tree().process_frame

	_expect(app.get("_page") == "home", "home page builds")
	app.call("_show_room_choices")
	print("UI_SMOKE_TEST: room choices passed")
	_expect(app.get("_page") == "room_choices", "room-choice page builds")
	_expect(app.get("_name_input") is LineEdit, "player-name field builds")

	var name_field := app.get("_name_input") as LineEdit
	name_field.text = "  MiniVerse Test  "
	_expect(str(app.call("_get_player_name")) == "MiniVerse Test", "player name is trimmed")
	_expect(str(app.get("_player_name")) == "MiniVerse Test", "player name is retained")

	app.call("_show_join_page")
	print("UI_SMOKE_TEST: join page passed")
	_expect(app.get("_page") == "join", "join page builds")
	var code_field := app.get("_code_input") as LineEdit
	_expect(code_field != null, "room-code field builds")
	if code_field != null:
		code_field.text = "۱۲۳۴۵۶"
		_expect(str(app.call("_normalize_digits", code_field.text)) == "123456", "Persian digits normalize")
		code_field.text = "١٢٣٤٥٦"
		_expect(str(app.call("_normalize_digits", code_field.text)) == "123456", "Arabic-Indic digits normalize")

	app.call("_show_lobby")
	print("UI_SMOKE_TEST: lobby passed")
	_expect(app.get("_page") == "lobby", "lobby page builds")
	app.call("_refresh_members", {"1": "Host", "2": "Guest"})
	_expect(app.get("_members_box") is VBoxContainer, "lobby roster builds")

	app.call("_show_game", GAME_KING_DOZ)
	_expect(app.get("_page") == "game", "King & Doz game screen builds")
	app.call("_show_game", GAME_FRUIT)
	print("UI_SMOKE_TEST: game screens passed")
	_expect(app.get("_page") == "game", "Fruit game screen builds")

	app.set("_page", "joining")
	app.call("_on_connection_failed", "Smoke-test connection failure")
	_expect(app.get("_page") == "connection_error", "connection-error page state is updated")
	var error_note := app.get("_connection_note") as Label
	_expect(is_instance_valid(error_note), "connection error label remains valid")
	NetworkManager.status_changed.emit("Late network status after connection failure")
	_expect(app.get("_page") == "connection_error", "late status does not return to stale join UI")
	app.set("_page", "room_choices")
	app.call("_on_connection_failed", "Smoke-test room failure")
	_expect(app.get("_page") == "room_error", "room-error page state is updated")
	app.set("_page", "game")
	app.call("_on_session_ended")
	_expect(app.get("_page") == "game", "session-ended screen builds")

	app.set("_page", "room_choices")
	app.call("_go_back")
	_expect(app.get("_page") == "home", "back navigation returns home")
	app.call("_show_room_choices")
	app.set("_page", "join")
	app.call("_go_back")
	_expect(app.get("_page") == "room_choices", "back navigation returns to game choices")

	var edit := app.call("_make_line_edit", "CI field", true) as LineEdit
	_expect(edit != null, "line-edit factory executes")
	if edit != null:
		app.add_child(edit)
		var normal_style := edit.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(normal_style != null, "line-edit normal style exists")
		if normal_style != null:
			_expect(normal_style.get_border_width(SIDE_BOTTOM) == 2, "line-edit bottom border is configured")

	for kind in ["primary", "game_gold", "game_green", "secondary", "disabled", "unknown"]:
		var style := app.call("_button_style", kind, false) as StyleBoxFlat
		_expect(style != null, "button style builds: " + kind)
		if style != null:
			_expect(style.get_border_width(SIDE_LEFT) == 4, "button accent border is configured: " + kind)

	var test_button := app.call("_make_button", "CI button", "primary") as Button
	_expect(test_button != null, "button factory executes")
	if test_button != null:
		app.add_child(test_button)
	print("UI_SMOKE_TEST: style builders passed")
	var test_card := app.call("_card") as PanelContainer
	_expect(test_card != null, "card factory executes")
	if test_card != null:
		app.add_child(test_card)
	_expect(not NetworkManager.start_game(), "non-host cannot start a game")

	var generated_code := str(NetworkManager.call("_generate_room_code"))
	_expect(generated_code.length() == 6 and generated_code.is_valid_int(), "room code is six numeric digits")
	_expect(str(NetworkManager.call("_clean_player_name", "  ")) == "بازیکن", "empty player name gets fallback")

	# Exercise the ENet host creation and host-only start path on the CI runner.
	print("UI_SMOKE_TEST: starting ENet host")
	var host_created: bool = NetworkManager.host_room(GAME_KING_DOZ, "CI Host")
	print("UI_SMOKE_TEST: ENet host creation returned: ", host_created)
	_expect(host_created, "ENet host can be created")
	if host_created:
		_expect(NetworkManager.is_host, "host role is assigned")
		_expect(NetworkManager.room_code.length() == 6, "host publishes a six-digit room code")
		_expect(NetworkManager.players.get("1", "") == "CI Host", "host is inserted into the roster")
		app.call("_show_lobby")
		_expect(NetworkManager.start_game(), "host can start the game")
		_expect(NetworkManager.game_has_started, "host start state is locked")
		_expect(app.get("_page") == "game", "host start event reaches the UI")
		print("UI_SMOKE_TEST: host start passed")

	print("UI_SMOKE_TEST: cleaning up")
	NetworkManager.stop_session(false)
	# Attach every factory-created Control to the tested scene so it is freed
	# with the scene instead of leaving orphan Nodes and renderer resources.
	app.theme = null
	app.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	if not _failures.is_empty():
		for failure in _failures:
			push_error("UI_SMOKE_TEST: " + failure)
		get_tree().quit(1)
		return

	print("UI_SMOKE_TEST: PASS")
	get_tree().quit(0)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
