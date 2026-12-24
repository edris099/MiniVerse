extends Control

const GAME_KING_DOZ: String = "king_doz"
const GAME_FRUIT: String = "fruit"
const COLOR_BG: Color = Color("#080D20")
const COLOR_SURFACE: Color = Color("#121B35")
const COLOR_SURFACE_ALT: Color = Color("#1A2748")
const COLOR_TEXT: Color = Color("#F5F7FF")
const COLOR_MUTED: Color = Color("#A5B1D0")
const COLOR_CYAN: Color = Color("#65E4E7")
const COLOR_GOLD: Color = Color("#FFD27A")
const COLOR_GREEN: Color = Color("#7DE0B0")
const COLOR_RED: Color = Color("#FF8293")

var _content: VBoxContainer
var _page: String = "home"
var _selected_game: String = GAME_KING_DOZ
var _player_name: String = "بازیکن"
var _code_input: LineEdit
var _ip_input: LineEdit
var _name_input: LineEdit
var _lobby_status: Label
var _members_box: VBoxContainer
var _connection_note: Label
var _stars: Array[Vector3] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var bundled_font := load("res://assets/fonts/Vazirmatn.ttf") as Font
	if bundled_font != null:
		var app_theme := Theme.new()
		app_theme.default_font = bundled_font
		app_theme.default_font_size = 24
		theme = app_theme
	for index in range(34):
		_stars.append(Vector3(randf_range(0.0, maxf(size.x, 100.0)), randf_range(0.0, maxf(size.y, 100.0)), randf_range(7.0, 20.0)))
	NetworkManager.status_changed.connect(_on_network_status)
	NetworkManager.room_state_changed.connect(_on_room_state_changed)
	NetworkManager.game_started.connect(_on_game_started)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	NetworkManager.session_ended.connect(_on_session_ended)
	NetworkManager.room_joined.connect(_on_room_joined)
	_show_home()


func _process(delta: float) -> void:
	for index in range(_stars.size()):
		var star: Vector3 = _stars[index]
		star.y += delta * star.z
		if star.y > size.y:
			star.y = 0.0
			star.x = randf_range(0.0, maxf(size.x, 1.0))
		_stars[index] = star
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG)
	var upper_center := Vector2(size.x * 0.98, size.y * 0.08)
	var lower_left := Vector2(size.x * 0.02, size.y * 0.76)
	var lower_right := Vector2(size.x * 0.90, size.y * 0.91)
	draw_circle(upper_center, 142.0, Color(0.12, 0.25, 0.46, 0.23))
	draw_circle(upper_center, 102.0, Color(0.10, 0.32, 0.43, 0.13))
	draw_arc(upper_center, 146.0, 0.2, 4.9, 64, Color(0.39, 0.82, 0.86, 0.16), 2.0, true)
	draw_circle(lower_left, 86.0, Color(0.20, 0.25, 0.54, 0.20))
	draw_circle(lower_right, 70.0, Color(0.12, 0.42, 0.39, 0.18))
	draw_rect(Rect2(18.0, 14.0, maxf(size.x - 36.0, 0.0), 2.0), Color(0.33, 0.73, 0.80, 0.20))
	for star in _stars:
		draw_circle(Vector2(star.x, star.y), 1.5, Color(0.75, 0.91, 1.0, 0.38))

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _make_shell(page_title: String, show_back: bool = true) -> VBoxContainer:
	for child in get_children():
		child.free()
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 22)
	outer.add_theme_constant_override("margin_right", 22)
	outer.add_theme_constant_override("margin_top", 24)
	outer.add_theme_constant_override("margin_bottom", 22)
	add_child(outer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	outer.add_child(scroll)

	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 14)
	scroll.add_child(layout)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 10)
	layout.add_child(header)

	var brand := Label.new()
	brand.text = "✦  MINIVERSE"
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_color_override("font_color", COLOR_CYAN)
	brand.add_theme_font_size_override("font_size", 22)
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(brand)

	var network_badge := _label("LAN  •  ۰۱", 12, COLOR_GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	network_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(network_badge)

	if show_back:
		var back := _make_button("بازگشت  ←", "secondary", 108)
		back.custom_minimum_size.y = 48
		back.add_theme_font_size_override("font_size", 15)
		back.pressed.connect(_go_back)
		header.add_child(back)

	var title := Label.new()
	title.text = page_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_color_override("font_color", COLOR_TEXT)
	title.add_theme_font_size_override("font_size", 30)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(title)

	_content = layout
	return layout

func _show_home() -> void:
	_page = "home"
	var layout := _make_shell("دنیای بازی‌های دورهمی", false)
	layout.add_child(_label("بازی‌های گروهی، ساده و زنده؛ کنار دوستانت.", 18, COLOR_MUTED))

	var feature := _card()
	feature.custom_minimum_size.y = 148
	var feature_box := VBoxContainer.new()
	feature_box.add_theme_constant_override("separation", 10)
	feature.add_child(feature_box)
	feature_box.add_child(_label("وقتشه رقابت شروع بشه!", 25, COLOR_TEXT))
	feature_box.add_child(_label("دو بازی • یک اتاق محلی • هیجان گروهی", 16, COLOR_MUTED))
	var feature_tag := _label("نسخه آزمایشی ۰٫۱   |   بازی روی Wi-Fi", 13, COLOR_CYAN)
	feature_box.add_child(feature_tag)
	layout.add_child(feature)

	layout.add_child(_label("انتخاب بازی", 21, COLOR_TEXT))
	layout.add_child(_make_game_button("♛   شاه و دوز", "نقش مخفی  •  استراتژی  •  حدس", GAME_KING_DOZ, COLOR_GOLD))
	layout.add_child(_make_game_button("✦   میوه‌بازی", "سرعت عمل  •  رقابت گروهی", GAME_FRUIT, COLOR_GREEN))
	layout.add_child(_spacer(8))

	var exit_button := _make_button("خروج از بازی", "secondary")
	exit_button.custom_minimum_size.y = 64
	exit_button.pressed.connect(func(): get_tree().quit())
	layout.add_child(exit_button)
	layout.add_child(_label("MINIVERSE  /  PLAY TOGETHER", 12, Color("#8493B8"), HORIZONTAL_ALIGNMENT_CENTER))

func _make_game_button(title_text: String, detail: String, game_id: String, accent: Color) -> Button:
	var style_name := "game_gold" if game_id == GAME_KING_DOZ else "game_green"
	var button := _make_button(title_text + "\n" + detail, style_name)
	button.custom_minimum_size.y = 116
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_color_override("font_color", accent)
	button.pressed.connect(func():
		_selected_game = game_id
		_show_room_choices()
	)
	return button

func _show_room_choices() -> void:
	_page = "room_choices"
	var layout := _make_shell(_game_name(_selected_game))
	layout.add_child(_label("برای شروع، نام بازیکنت را وارد کن.", 18, COLOR_MUTED))

	var name_card := _card()
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 8)
	name_box.add_child(_field_label("نام بازیکن"))
	_name_input = _make_line_edit("مثلاً ادریس")
	_name_input.text = _player_name
	name_box.add_child(_name_input)
	name_card.add_child(name_box)
	layout.add_child(name_card)

	layout.add_child(_label("روش ورود به بازی", 20, COLOR_TEXT))
	var create := _make_button("＋   ساخت اتاق\nمیزبان شو و دوستانت را دعوت کن", "primary")
	create.custom_minimum_size.y = 104
	create.add_theme_font_size_override("font_size", 20)
	create.pressed.connect(_create_room)
	layout.add_child(create)

	var join := _make_button("↗   ورود به اتاق\nبا کد شش‌رقمی به دوستانت بپیوند", "game_green")
	join.custom_minimum_size.y = 104
	join.add_theme_font_size_override("font_size", 20)
	join.pressed.connect(_show_join_page)
	layout.add_child(join)

	var note := _card()
	note.add_child(_label("ارتباط چندنفره در این نسخه از طریق یک شبکه Wi-Fi محلی انجام می‌شود.", 14, COLOR_MUTED))
	layout.add_child(note)

func _show_join_page() -> void:
	if _name_input != null and is_instance_valid(_name_input):
		var entered_name: String = _name_input.text.strip_edges()
		if not entered_name.is_empty():
			_player_name = entered_name.substr(0, 18)
	_page = "join"
	var layout := _make_shell("ورود به اتاق")
	layout.add_child(_label("کد اتاق را از میزبان بگیر و وارد کن.", 18, COLOR_MUTED))

	var code_card := _card()
	var code_box := VBoxContainer.new()
	code_box.add_theme_constant_override("separation", 8)
	code_box.add_child(_field_label("کد شش‌رقمی اتاق"))
	_code_input = _make_line_edit("—  —  —  —  —  —", true)
	_code_input.max_length = 6
	_code_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_code_input.add_theme_font_size_override("font_size", 28)
	_code_input.custom_minimum_size.y = 76
	code_box.add_child(_code_input)
	code_card.add_child(code_box)
	layout.add_child(code_card)

	var network_card := _card()
	var network_box := VBoxContainer.new()
	network_box.add_theme_constant_override("separation", 8)
	network_box.add_child(_field_label("IP میزبان (اختیاری)"))
	_ip_input = _make_line_edit("مثلاً 192.168.1.10")
	_ip_input.text_direction = Control.TEXT_DIRECTION_LTR
	network_box.add_child(_ip_input)
	network_box.add_child(_field_label("فقط زمانی وارد کن که پیدا کردن خودکار اتاق کار نکرد."))
	network_card.add_child(network_box)
	layout.add_child(network_card)

	var name_card := _card()
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 8)
	name_box.add_child(_field_label("نام بازیکن"))
	_name_input = _make_line_edit("نام نمایشی شما")
	_name_input.text = _player_name
	name_box.add_child(_name_input)
	name_card.add_child(name_box)
	layout.add_child(name_card)

	var connect_button := _make_button("ورود به اتاق", "primary")
	connect_button.custom_minimum_size.y = 78
	connect_button.pressed.connect(_join_room)
	layout.add_child(connect_button)

	_connection_note = _label("برای اتصال خودکار، هر دو دستگاه باید به یک شبکه Wi-Fi متصل باشند.", 14, COLOR_MUTED)
	layout.add_child(_connection_note)

func _create_room() -> void:
	_player_name = _get_player_name()
	if NetworkManager.host_room(_selected_game, _player_name):
		_show_lobby()


func _get_player_name() -> String:
	var candidate: String = _player_name
	if _name_input != null and is_instance_valid(_name_input):
		candidate = _name_input.text.strip_edges()
	if candidate.is_empty():
		candidate = "بازیکن"
	_player_name = candidate.substr(0, 18)
	return _player_name


func _join_room() -> void:
	var requested_code := _normalize_digits(_code_input.text)
	var requested_ip := _ip_input.text
	_player_name = _name_input.text.strip_edges()
	if _player_name.is_empty():
		_player_name = "بازیکن"
	_page = "joining"
	var layout := _make_shell("در حال اتصال", false)
	layout.add_child(_label("در حال پیدا کردن اتاق…", 19, COLOR_TEXT))
	_connection_note = _label("لطفاً مطمئن شو میزبان اتاق را باز نگه داشته است.", 15, COLOR_MUTED)
	layout.add_child(_connection_note)
	_add_button_to_current("لغو", "secondary", func():
		NetworkManager.stop_session()
		_show_join_page()
	)
	NetworkManager.join_room(requested_code, _player_name, requested_ip)


func _show_lobby() -> void:
	_page = "lobby"
	var layout := _make_shell("اتاق انتظار", true)

	var code_card := _card()
	code_card.custom_minimum_size.y = 174
	var code_box := VBoxContainer.new()
	code_box.alignment = BoxContainer.ALIGNMENT_CENTER
	code_box.add_theme_constant_override("separation", 8)
	code_box.add_child(_label("کد دعوت دوستان", 17, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var code_label := _label(NetworkManager.room_code, 46, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	code_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.25))
	code_box.add_child(code_label)
	var copy_button := _make_button("کپی کد اتاق", "secondary", 150)
	copy_button.custom_minimum_size.y = 48
	copy_button.add_theme_font_size_override("font_size", 16)
	copy_button.pressed.connect(func():
		DisplayServer.clipboard_set(NetworkManager.room_code)
		_set_lobby_status("کد اتاق کپی شد.")
	)
	code_box.add_child(copy_button)
	code_card.add_child(code_box)
	layout.add_child(code_card)

	layout.add_child(_label("بازیکنان حاضر", 20, COLOR_TEXT))
	_members_box = VBoxContainer.new()
	_members_box.add_theme_constant_override("separation", 8)
	var members_card := _card()
	members_card.add_child(_members_box)
	layout.add_child(members_card)

	_lobby_status = _label("در انتظار بازیکنان…", 15, COLOR_MUTED)
	_lobby_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_lobby_status)

	var start_button := _make_button("▶   شروع بازی", "primary")
	start_button.custom_minimum_size.y = 80
	start_button.disabled = not NetworkManager.is_host
	start_button.pressed.connect(_start_game)
	layout.add_child(start_button)
	if not NetworkManager.is_host:
		start_button.text = "در انتظار شروع میزبان…"

	var connection_card := _card()
	_connection_note = _label(_local_network_hint(), 13, COLOR_MUTED)
	connection_card.add_child(_connection_note)
	layout.add_child(connection_card)

	var leave := _make_button("ترک اتاق", "secondary")
	leave.custom_minimum_size.y = 62
	leave.pressed.connect(func():
		NetworkManager.stop_session()
		_show_room_choices()
	)
	layout.add_child(leave)
	_refresh_members(NetworkManager.players)

func _refresh_members(state: Dictionary) -> void:
	if _members_box == null or not is_instance_valid(_members_box):
		return
	for child in _members_box.get_children():
		child.queue_free()
	var ids: Array = state.keys()
	ids.sort()
	for player_id in ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name_label := _label("●   " + str(state[player_id]), 17, COLOR_TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		if str(player_id) == "1":
			var host_label := _label("میزبان", 13, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			row.add_child(host_label)
		else:
			row.add_child(_label("بازیکن", 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		_members_box.add_child(row)
	if ids.is_empty():
		_members_box.add_child(_label("هنوز بازیکنی وارد نشده است.", 15, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if _lobby_status != null and is_instance_valid(_lobby_status):
		_lobby_status.text = "%d بازیکن در اتاق" % ids.size()

func _start_game() -> void:
	if not NetworkManager.is_host:
		return
	if not NetworkManager.start_game():
		_set_lobby_status("شروع بازی فقط برای میزبان فعال است.")


func _show_game(game_id: String) -> void:
	_page = "game"
	var layout := _make_shell(_game_name(game_id), false)
	var badge := _card()
	badge.custom_minimum_size.y = 108
	badge.add_child(_label("اتصال برقرار شد", 20, COLOR_GREEN))
	layout.add_child(badge)
	if game_id == GAME_KING_DOZ:
		layout.add_child(_label("شاه و دوز", 28, COLOR_GOLD))
		layout.add_child(_label("اتاق بازی آماده است. صفحه و قوانین کامل این بازی هنوز در دست توسعه‌اند.", 17, COLOR_MUTED))
	else:
		layout.add_child(_label("میوه‌بازی", 28, COLOR_GREEN))
		layout.add_child(_label("اتاق بازی آماده است. قوانین و مرحله‌های رقابتی هنوز در دست توسعه‌اند.", 17, COLOR_MUTED))
	var info_card := _card()
	info_card.add_child(_label("همه بازیکنان به شروع میزبان متصل شده‌اند.", 15, COLOR_TEXT))
	layout.add_child(info_card)
	layout.add_child(_spacer(8))
	var leave := _make_button("بازگشت به منوی اصلی", "secondary")
	leave.custom_minimum_size.y = 66
	leave.pressed.connect(func():
		NetworkManager.stop_session()
		_show_home()
	)
	layout.add_child(leave)

func _go_back() -> void:
	match _page:
		"room_choices":
			_show_home()
		"join":
			_show_room_choices()
		"lobby":
			NetworkManager.stop_session()
			_show_room_choices()
		_:
			_show_home()


func _on_network_status(message: String) -> void:
	if _page == "joining" and _connection_note != null and is_instance_valid(_connection_note):
		_connection_note.text = message
	elif _page == "lobby":
		_set_lobby_status(message)


func _on_room_state_changed(state: Dictionary) -> void:
	if _page == "lobby":
		_refresh_members(state)


func _on_room_joined() -> void:
	if _page == "joining":
		_show_lobby()


func _on_game_started(game_id: String) -> void:
	_show_game(game_id)


func _on_connection_failed(reason: String) -> void:
	if _page == "joining":
		var layout := _make_shell("اتصال برقرار نشد")
		var error_card := _card()
		error_card.add_child(_label(reason, 17, COLOR_RED))
		layout.add_child(error_card)
		layout.add_child(_label("کد اتاق، IP و اتصال Wi-Fi را بررسی کن.", 15, COLOR_MUTED))
		var retry_button := _make_button("تلاش دوباره", "primary")
		retry_button.pressed.connect(_show_join_page)
		layout.add_child(retry_button)
		var back_button := _make_button("بازگشت", "secondary")
		back_button.pressed.connect(_show_room_choices)
		layout.add_child(back_button)
	elif _page == "room_choices":
		var layout := _make_shell("ساخت اتاق ناموفق")
		var error_card := _card()
		error_card.add_child(_label(reason, 17, COLOR_RED))
		layout.add_child(error_card)
		var back_button := _make_button("بازگشت", "secondary")
		back_button.pressed.connect(_show_room_choices)
		layout.add_child(back_button)

func _on_session_ended() -> void:
	if _page != "lobby" and _page != "game":
		return
	var layout := _make_shell("ارتباط قطع شد", false)
	var notice := _card()
	notice.add_child(_label("ارتباط با میزبان پایان یافت. این نشست دیگر فعال نیست.", 17, COLOR_MUTED))
	layout.add_child(notice)
	var home_button := _make_button("بازگشت به منوی اصلی", "primary")
	home_button.pressed.connect(_show_home)
	layout.add_child(home_button)

func _set_lobby_status(message: String) -> void:
	if _lobby_status != null and is_instance_valid(_lobby_status):
		_lobby_status.text = message


func _local_network_hint() -> String:
	var addresses := NetworkManager.get_local_ip_addresses()
	if NetworkManager.is_host and not addresses.is_empty():
		return "IP محلی میزبان: " + ", ".join(addresses)
	return "هر دو دستگاه باید روی یک شبکه Wi-Fi باشند."


func _add_button_to_current(text_value: String, style: String, callback: Callable) -> void:
	var button := _make_button(text_value, style)
	button.pressed.connect(callback)
	_content.add_child(button)


func _game_name(game_id: String) -> String:
	return "👑 شاه و دوز" if game_id == GAME_KING_DOZ else "🍉 میوه‌بازی"


func _normalize_digits(value: String) -> String:
	var normalized := value
	var persian_digits := "۰۱۲۳۴۵۶۷۸۹"
	var arabic_digits := "٠١٢٣٤٥٦٧٨٩"
	for index in range(10):
		normalized = normalized.replace(persian_digits.substr(index, 1), str(index))
		normalized = normalized.replace(arabic_digits.substr(index, 1), str(index))
	return normalized


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL if height <= 1.0 else Control.SIZE_SHRINK_BEGIN
	return spacer


func _label(text_value: String, font_size: int = 16, color: Color = COLOR_TEXT, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.layout_direction = Control.LAYOUT_DIRECTION_RTL
	label.clip_text = false
	return label

func _field_label(text_value: String) -> Label:
	return _label(text_value, 14, COLOR_MUTED)


func _make_line_edit(placeholder: String, centered: bool = false) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 68
	field.add_theme_font_size_override("font_size", 21)
	field.add_theme_color_override("font_color", COLOR_TEXT)
	field.add_theme_color_override("font_placeholder_color", Color("#8997B6"))
	field.add_theme_color_override("caret_color", COLOR_CYAN)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_RIGHT
	field.layout_direction = Control.LAYOUT_DIRECTION_RTL
	field.clear_button_enabled = true
	field.select_all_on_focus = true
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color("#0D1730")
	normal_style.border_color = Color("#344A73")
	normal_style.set_border_width_all(1)
	normal_style.set_border_width_bottom(2)
	normal_style.set_corner_radius_all(15)
	normal_style.set_content_margin_all(15)
	var focus_style := normal_style.duplicate() as StyleBoxFlat
	focus_style.border_color = COLOR_CYAN
	focus_style.set_border_width_all(2)
	field.add_theme_stylebox_override("normal", normal_style)
	field.add_theme_stylebox_override("focus", focus_style)
	field.add_theme_stylebox_override("read_only", normal_style)
	return field

func _make_button(text_value: String, kind: String = "primary", width: int = 0) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(width, 72 if kind == "secondary" else 84)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if width == 0 else Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 21 if kind != "secondary" else 17)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT)
	button.add_theme_color_override("font_pressed_color", COLOR_TEXT)
	button.add_theme_stylebox_override("normal", _button_style(kind, false))
	button.add_theme_stylebox_override("hover", _button_style(kind, true))
	button.add_theme_stylebox_override("pressed", _button_style(kind, true))
	button.add_theme_stylebox_override("disabled", _button_style("disabled", false))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(AudioManager.play_click)
	return button

func _button_style(kind: String, hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	match kind:
		"primary":
			style.bg_color = Color("#247B83") if hovered else Color("#185D6B")
			style.border_color = Color("#71E7E1")
		"game_gold":
			style.bg_color = Color("#403249") if hovered else Color("#2B233C")
			style.border_color = Color("#D9B66F")
		"game_green":
			style.bg_color = Color("#20524D") if hovered else Color("#173A3A")
			style.border_color = Color("#75D9B1")
		"secondary":
			style.bg_color = Color("#2C3B5E") if hovered else Color("#192641")
			style.border_color = Color("#506A98")
		"disabled":
			style.bg_color = Color("#252C40")
			style.border_color = Color("#3A435B")
		_:
			style.bg_color = Color("#1B2947")
			style.border_color = Color("#3B527D")
	style.set_corner_radius_all(20)
	style.set_border_width_all(1)
	style.set_border_width_left(4)
	style.set_content_margin(SIDE_LEFT, 18)
	style.set_content_margin(SIDE_RIGHT, 18)
	style.set_content_margin(SIDE_TOP, 14)
	style.set_content_margin(SIDE_BOTTOM, 14)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style

func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111B34")
	style.border_color = Color("#35496F")
	style.set_border_width_all(1)
	style.set_border_width_left(3)
	style.set_corner_radius_all(20)
	style.set_content_margin(SIDE_LEFT, 18)
	style.set_content_margin(SIDE_RIGHT, 18)
	style.set_content_margin(SIDE_TOP, 16)
	style.set_content_margin(SIDE_BOTTOM, 16)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111B34")
	style.border_color = Color("#2B3D63")
	style.set_border_width_all(1)
	style.set_corner_radius_all(22)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	return panel
