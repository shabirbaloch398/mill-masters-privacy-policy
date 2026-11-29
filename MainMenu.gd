extends Control
# MILL MASTERS 2.0 - native dashboard, no image-based buttons.
const GOLD := Color("#D5AC65")
const IVORY := Color("#FFF1D1")
const MUTED := Color("#9EAFBD")
const NAVY := Color("#071725")
const PANEL := Color("#102839")
const PRO_ACTIVATION_SCREEN := preload("res://scripts/ProActivationScreen.gd")
const PRO_PLANS_SCREEN := preload("res://scripts/ProPlansScreen.gd")
const PRO_BADGE := preload("res://assets/v2/home/pro_badge.png")
const SHOP_ART := preload("res://assets/v2/backgrounds/shop_selection.png")
const BG := "res://assets/v2/backgrounds/home_background.png"
const LOGO := "res://assets/v2/branding/mill_masters_logo.png"
const AVATARS := "res://assets/v2/avatars/premium_avatars.png"
const COUNTRIES := [
	["Afghanistan", "af"], ["Albania", "al"], ["Algeria", "dz"], ["Argentina", "ar"], ["Armenia", "am"], ["Australia", "au"], ["Austria", "at"], ["Azerbaijan", "az"],
	["Bahrain", "bh"], ["Bangladesh", "bd"], ["Belarus", "by"], ["Belgium", "be"], ["Bhutan", "bt"], ["Bolivia", "bo"], ["Bosnia and Herzegovina", "ba"], ["Brazil", "br"], ["Bulgaria", "bg"],
	["Cambodia", "kh"], ["Cameroon", "cm"], ["Canada", "ca"], ["Chile", "cl"], ["China", "cn"], ["Colombia", "co"], ["Costa Rica", "cr"], ["Croatia", "hr"], ["Cyprus", "cy"], ["Czechia", "cz"],
	["Denmark", "dk"], ["Dominican Republic", "do"], ["Ecuador", "ec"], ["Egypt", "eg"], ["Estonia", "ee"], ["Ethiopia", "et"], ["Finland", "fi"], ["France", "fr"],
	["Georgia", "ge"], ["Germany", "de"], ["Ghana", "gh"], ["Greece", "gr"], ["Guatemala", "gt"], ["Hong Kong", "hk"], ["Hungary", "hu"], ["Iceland", "is"], ["India", "in"], ["Indonesia", "id"], ["Iran", "ir"], ["Iraq", "iq"], ["Ireland", "ie"], ["Israel", "il"], ["Italy", "it"],
	["Jamaica", "jm"], ["Japan", "jp"], ["Jordan", "jo"], ["Kazakhstan", "kz"], ["Kenya", "ke"], ["Kuwait", "kw"], ["Kyrgyzstan", "kg"], ["Laos", "la"], ["Latvia", "lv"], ["Lebanon", "lb"], ["Libya", "ly"], ["Lithuania", "lt"], ["Luxembourg", "lu"],
	["Malaysia", "my"], ["Maldives", "mv"], ["Malta", "mt"], ["Mexico", "mx"], ["Moldova", "md"], ["Mongolia", "mn"], ["Morocco", "ma"], ["Myanmar", "mm"], ["Nepal", "np"], ["Netherlands", "nl"], ["New Zealand", "nz"], ["Nigeria", "ng"], ["North Macedonia", "mk"], ["Norway", "no"],
	["Oman", "om"], ["Pakistan", "pk"], ["Palestine", "ps"], ["Panama", "pa"], ["Peru", "pe"], ["Philippines", "ph"], ["Poland", "pl"], ["Portugal", "pt"], ["Qatar", "qa"], ["Romania", "ro"], ["Russia", "ru"],
	["Saudi Arabia", "sa"], ["Serbia", "rs"], ["Singapore", "sg"], ["Slovakia", "sk"], ["Slovenia", "si"], ["Somalia", "so"], ["South Africa", "za"], ["South Korea", "kr"], ["Spain", "es"], ["Sri Lanka", "lk"], ["Sudan", "sd"], ["Sweden", "se"], ["Switzerland", "ch"], ["Syria", "sy"],
	["Taiwan", "tw"], ["Tajikistan", "tj"], ["Tanzania", "tz"], ["Thailand", "th"], ["Tunisia", "tn"], ["Turkey", "tr"], ["Turkmenistan", "tm"], ["Uganda", "ug"], ["Ukraine", "ua"], ["United Arab Emirates", "ae"], ["United Kingdom", "gb"], ["United States", "us"], ["Uruguay", "uy"], ["Uzbekistan", "uz"], ["Venezuela", "ve"], ["Vietnam", "vn"], ["Yemen", "ye"], ["Zambia", "zm"], ["Zimbabwe", "zw"], ["Other / Not listed", ""]
]
var root: VBoxContainer
var body: VBoxContainer
var nav: HBoxContainer
var current := "Home"
var detail := ""
var busy := false
var connecting_guest := false
var dialog: AcceptDialog
var menu_shade: ColorRect
var edit_avatar_id: int = 0
var edit_name: LineEdit
var _edit_from_settings: bool = false
var _edit_scroll: ScrollContainer
var _edit_country: String = ""
var _edit_country_button: Button
var _edit_country_picker: VBoxContainer
var _edit_country_search: LineEdit
var _edit_country_rows: VBoxContainer
var _edit_save: Button
var _editor_touch_active: bool = false
var _editor_previous_emulation: bool = false
var _balance_labels: Dictionary = {}
var _profile_balances: Dictionary = {}
var _balances_owner: String = ""
var _balances_loading: bool = false
var _balances_refresh_pending: bool = false
var _pro_active := false
var _pro_expires_unix := 0
var _pro_badge: TextureRect
var _pro_expiry_timer: Timer
var _pro_celebration: PRO_ACTIVATION_SCREEN
var _pro_popup: PopupPanel
var _pro_plans: PRO_PLANS_SCREEN
var _coin_shop: CoinShopScreen
var _shop_landing: Control
var avatar_choices: Array[Button] = []
var light_menu: bool = false
# Real server lobby state. Never generate example players or balances.
var _lobby_timer: Timer
var _lobby_expiry_timer: Timer
var _lobby_deadlines: Dictionary = {}
var _lobby_action_pending: bool = false
var _quick_state: Dictionary = {}
var _quick_panel: VBoxContainer
var _offer_publish_button: Button
var _offer_page_status: Label
const ENTRY_AMOUNTS: Array[int] = [0, 5, 50, 100, 250, 500, 1000, 5000]
var _wallet_coins: int = -1
var _offer_amount: int = 0
var _offer_target: Dictionary = {}
var _offer_value_label: Label
var _offer_payout_label: Label
var _offer_slider: HSlider
var _lobby_request_busy: bool = false
var _lobby_generation: int = 0
var _lobby_rows: Array = []
var _lobby_has_snapshot: bool = false
var _lobby_has_offer: bool = false
var _lobby_status: Label
var _lobby_count: Label
var _lobby_search: LineEdit
var _lobby_list: VBoxContainer
var _lobby_offer_button: Button
var _lobby_refresh_button: Button
var _avatar_cache: Dictionary = {}
var _rank_period: String = "all_time"
var _rank_scroll: ScrollContainer
var _rank_render_version: int = 0
var _rank_busy: bool = false
var _rank_snapshot: Dictionary = {}
var _rank_status: Label
var _rank_content: VBoxContainer

func _ready() -> void:
	for child in get_children():
		if child is CanvasItem:
			child.hide()
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 24
	theme = t
	var base := ColorRect.new()
	base.color = NAVY
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(BG):
		var bg := picture(load(BG) as Texture2D, Vector2.ZERO)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	menu_shade = shade
	var prefs := ConfigFile.new()
	if prefs.load("user://mill_masters_ui.cfg") == OK:
		light_menu = bool(prefs.get_value("appearance", "light_menu", false))
	shade.color = Color(0.02, 0.06, 0.10, 0.32)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_appearance()
	dialog = AcceptDialog.new()
	dialog.title = "Mill Masters"
	add_child(dialog)
	_pro_popup = PopupPanel.new()
	_pro_popup.add_theme_stylebox_override("panel", style(NAVY, GOLD, 20, 2))
	add_child(_pro_popup)
	_pro_expiry_timer = Timer.new()
	_pro_expiry_timer.one_shot = true
	_pro_expiry_timer.timeout.connect(_pro_expired)
	add_child(_pro_expiry_timer)
	PlayerProfile.online.pro_restored.connect(_refresh_balances_after_purchase)
	PlayerProfile.online.pro_billing.purchase_confirmed.connect(_celebrate_pro_purchase)
	_activate_billing()
	_lobby_timer = Timer.new()
	_lobby_timer.wait_time = 1.0
	_lobby_timer.timeout.connect(_poll_lobby)
	add_child(_lobby_timer)
	_lobby_expiry_timer = Timer.new()
	_lobby_expiry_timer.wait_time = 0.15
	_lobby_expiry_timer.timeout.connect(_expire_lobby_offers)
	add_child(_lobby_expiry_timer)
	_edit_from_settings = bool(get_meta("edit_guest_from_settings", false))
	if _edit_from_settings:
		show_tab("Profile", "edit")
	else:
		show_tab("Home")

func _exit_tree() -> void:
	_set_editor_touch(false)

func style(fill: Color, border: Color, radius: int = 16, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func label_text(value: String, font_size: int = 24, color: Color = IVORY) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", ThemeDB.fallback_font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func picture(tex: Texture2D, minimum: Vector2) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.custom_minimum_size = minimum
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func card(parent: Control, fill: Color = PANEL) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(fill, Color("#496778"), 20))
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	panel.add_child(v)
	return v

func action(parent: Control, title: String, callback: Callable, primary: bool = false, h: float = 76, font_size: int = 25) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size.y = h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", font_size)
	var fill := Color("#D5AC65") if primary else Color("#18364A")
	var ink := NAVY if primary else IVORY
	var edge := Color("#F6D595") if primary else Color("#64727A")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var f := fill
		if state == "hover":
			f = f.lightened(0.12)
		elif state == "pressed" or state == "hover_pressed":
			f = f.darkened(0.16)
		var s := style(f, edge, 18)
		s.border_width_bottom = 3
		s.shadow_color = Color(0, 0, 0, 0.32)
		s.shadow_size = 4
		s.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, s)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		AudioManager.play("tap")
		if callback.is_valid():
			callback.call()
	)
	parent.add_child(b)
	return b

func show_tab(tab: String, sub: String = "") -> void:
	if connecting_guest:
		return
	var editing_profile := tab == "Profile" and sub == "edit"
	_set_editor_touch(editing_profile and (OS.has_feature("android") or OS.has_feature("ios")))
	if not editing_profile:
		_edit_from_settings = false
	_balance_labels.clear()
	_pro_badge = null
	_lobby_generation += 1
	if is_instance_valid(_lobby_timer):
		_lobby_timer.stop()
	if is_instance_valid(_lobby_expiry_timer):
		_lobby_expiry_timer.stop()
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	current = tab
	detail = sub
	root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header := MarginContainer.new()
	header.add_theme_constant_override("margin_left", 22)
	header.add_theme_constant_override("margin_right", 22)
	header.add_theme_constant_override("margin_top", 20)
	root.add_child(header)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	header.add_child(row)
	var heading := label_text(("NEW GAME" if sub == "offer" else "PLAY ONLINE") if tab == "Game" and sub in ["online", "lobby", "offer"] else (tab.to_upper() if tab != "Home" else "MILL MASTERS"), 32)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(heading)
	var gear := NavButton.new()
	gear.kind = "Settings"
	gear.tooltip_text = "Settings"
	gear.custom_minimum_size = Vector2(64, 64)
	gear.pressed.connect(func():
		AudioManager.play("tap")
		go("res://scenes/Settings.tscn")
	)
	row.add_child(gear)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if editing_profile:
		_edit_scroll = scroll
		scroll.follow_focus = true
		if _editor_touch_active:
			scroll.scroll_deadzone = 16
	root.add_child(scroll)
	if tab == "Stats":
		_rank_scroll = scroll
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if tab in ["Chat", "Friends", "Daily Reward"]:
		margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	match tab:
		"Home": home()
		"Game": games(sub)
		"Chat", "Friends", "Daily Reward": _coming_soon_page(tab)
		"Stats": _build_rankings()
		"Profile":
			if sub == "edit":
				edit_profile()
			else:
				profile()
	build_nav()

func build_nav() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_bottom", 14)
	root.add_child(m)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color("#0B202F"), Color("#53616A"), 30))
	m.add_child(p)
	nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation", 3)
	p.add_child(nav)
	for name_text: String in ["Home", "Game", "Chat", "Stats", "Profile"]:
		var b := NavButton.new()
		b.kind = name_text
		b.active = current == name_text
		b.tooltip_text = name_text
		b.custom_minimum_size = Vector2(0, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_tab.bind(name_text))
		nav.add_child(b)

func select_tab(tab: String) -> void:
	AudioManager.play("tap")
	show_tab(tab)

func home() -> void:
	var info := card(body)
	profile_row(info)
	if ResourceLoader.exists(LOGO):
		body.add_child(picture(load(LOGO) as Texture2D, Vector2(0, 140)))
	var board := BoardArt.new()
	board.custom_minimum_size.y = 218
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(board)
	var tagline := label_text("The classic game of strategy", 21, MUTED)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(tagline)
	_polish_dashboard_button(action(body, "PLAY ONLINE", func(): show_tab("Game", "online"), true, 76, 28), true)
	_polish_dashboard_button(action(body, "PLAY OFFLINE", func(): show_tab("Game", "offline"), false, 76, 28), false)
	feature_grid(body)

func _polish_dashboard_button(button: Button, primary: bool) -> void:
	_home_button_skin(button, "online" if primary else "offline")
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Noto Serif", "serif"])
	font.font_weight = 700
	button.add_theme_font_override("font", font)
	button.add_theme_color_override("font_color", NAVY if primary else IVORY)

func _home_button_skin(button: Button, skin: String) -> void:
	var tex := load("res://assets/v2/home/" + skin + ".png") as Texture2D
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = tex
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			box.set_texture_margin(side, 30)
			box.set_content_margin(side, 5)
		if state in ["pressed", "hover_pressed"]:
			box.modulate_color = Color(0.84, 0.83, 0.79)
		elif state == "hover":
			box.modulate_color = Color(1.07, 1.06, 1.03)
		button.add_theme_stylebox_override(state, box)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func games(sub: String) -> void:
	if sub == "lobby":
		_build_online_lobby()
	elif sub == "offer":
		_build_offer_page()
	elif sub == "online":
		var center := CenterContainer.new()
		body.get_parent_control().size_flags_vertical = Control.SIZE_EXPAND_FILL
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(center)
		var stack := VBoxContainer.new()
		stack.custom_minimum_size.x = minf(460, get_viewport_rect().size.x - 48)
		stack.add_theme_constant_override("separation", 12)
		center.add_child(stack)
		var art := LobbyLoadingArt.new()
		art.custom_minimum_size.y = minf(stack.custom_minimum_size.x * 1.2, get_viewport_rect().size.y * 0.50)
		stack.add_child(art)
		var status := label_text("Connecting to lobby…", 25, IVORY)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(status)
		var retry := action(stack, "Retry connection", Callable(), true, 64)
		retry.hide()
		retry.pressed.connect(_connect_online.bind(status, retry, art))
		_connect_online.call_deferred(status, retry, art)
	elif sub == "offline":
		body.add_child(label_text("Choose your opponent", 29))
		_polish_dashboard_button(action(body, "Computer", func(): show_tab("Game", "difficulty"), true, 90, 28), true)
		_polish_dashboard_button(action(body, "Two players", func(): start_match(GameManager.MODE_LOCAL, GameManager.DIFFICULTY_MEDIUM), false, 90, 28), false)
	elif sub == "difficulty":
		body.add_child(label_text("Select difficulty", 29))
		_polish_dashboard_button(action(body, "Easy", func(): start_match(GameManager.MODE_AI, GameManager.DIFFICULTY_EASY), false, 92), false)
		_polish_dashboard_button(action(body, "Medium", func(): start_match(GameManager.MODE_AI, GameManager.DIFFICULTY_MEDIUM), true, 92), true)
		_polish_dashboard_button(action(body, "Hard", func(): start_match(GameManager.MODE_AI, GameManager.DIFFICULTY_HARD), false, 92), false)
		_polish_dashboard_button(action(body, "Back", func(): show_tab("Game", "offline")), false)
	else:
		body.add_child(label_text("Choose a game mode", 29))
		_polish_dashboard_button(action(body, "Play online", func(): show_tab("Game", "online"), true, 92), true)
		_polish_dashboard_button(action(body, "Play offline", func(): show_tab("Game", "offline"), false, 92), false)
		_polish_dashboard_button(action(body, "How to play", func(): go("res://scenes/HowToPlay.tscn")), false)

func _coming_soon_page(tab: String) -> void:
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := PanelContainer.new()
	panel.name = "ComingSoon"
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var frame := style(Color("#0B202C"), Color("#A48149"), 28, 2)
	frame.content_margin_top = 34
	frame.content_margin_bottom = 40
	frame.shadow_color = Color(0, 0, 0, 0.45)
	frame.shadow_size = 12
	panel.add_theme_stylebox_override("panel", frame)
	body.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)

	var medallion := PanelContainer.new()
	medallion.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	medallion.custom_minimum_size = Vector2(88, 88)
	medallion.add_theme_stylebox_override("panel", style(Color("#123541"), GOLD, 44, 2))
	content.add_child(medallion)
	var icon_key := "friends" if tab == "Friends" else "reward"
	var icon_path := "res://assets/v2/icons/" + icon_key + ".svg"
	var icon := load(icon_path) as Texture2D if tab != "Chat" and ResourceLoader.exists(icon_path) else null
	if icon != null:
		medallion.add_child(picture(icon, Vector2(58, 58)))
	else:
		var symbol := NavButton.new()
		symbol.kind = "Chat"
		symbol.disabled = true
		symbol.self_modulate = Color(1.35, 1.0, 0.64)
		medallion.add_child(symbol)

	var title_slot := Control.new()
	title_slot.custom_minimum_size.y = 72
	content.add_child(title_slot)
	var heading := label_text("COMING SOON", 39, Color("#F5D89A"))
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Noto Serif", "serif"])
	serif.font_weight = 700
	heading.add_theme_font_override("font", serif)
	heading.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	heading.add_theme_constant_override("shadow_offset_y", 3)
	title_slot.custom_minimum_size.x = heading.get_minimum_size().x + 18.0
	title_slot.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var rule := ColorRect.new()
	rule.color = Color("#A48149")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(96, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(rule)

	var motion := panel.create_tween().set_loops()
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(heading, "position:y", -8.0, 1.35)
	motion.parallel().tween_property(heading, "modulate", Color(1.05, 1.0, 0.94), 1.35)
	motion.tween_property(heading, "position:y", 0.0, 1.35)
	motion.parallel().tween_property(heading, "modulate", Color.WHITE, 1.35)

func avatar_texture(index: int) -> Texture2D:
	if _avatar_cache.has(index):
		return _avatar_cache[index] as Texture2D
	if not ResourceLoader.exists(AVATARS):
		return null
	var sheet := load(AVATARS) as Texture2D
	if sheet == null:
		return null
	var img := sheet.get_image()
	if img == null or img.is_empty():
		return null
	var w: int = floori(float(img.get_width()) / 3.0)
	var h: int = floori(float(img.get_height()) / 2.0)
	var idx: int = clampi(index, 0, 5)
	var region := Rect2i((idx % 3) * w + 3, floori(float(idx) / 3.0) * h + 3, w - 6, h - 6)
	var cropped: Texture2D = ImageTexture.create_from_image(img.get_region(region))
	_avatar_cache[index] = cropped
	return cropped

func avatar_view(index: int, diameter: float, custom: Texture2D = null) -> Control:
	var tex := custom if custom != null else avatar_texture(index)
	if tex == null:
		var fallback := NavButton.new()
		fallback.kind = "Profile"
		fallback.disabled = true
		fallback.custom_minimum_size = Vector2.ONE * diameter
		return fallback
	var portrait := picture(tex, Vector2.ONE * diameter)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment(){float d=length(UV-vec2(0.5)); vec4 c=texture(TEXTURE,UV); float edge=1.0-smoothstep(0.485,0.5,d); float ring=smoothstep(0.445,0.455,d); vec3 gold=mix(vec3(0.53,0.31,0.08),vec3(1.0,0.85,0.45),1.0-UV.y); COLOR=vec4(mix(c.rgb,gold,ring),edge); }"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	portrait.material = mat
	return portrait

func flag_texture(country: String) -> Texture2D:
	for entry in COUNTRIES:
		if entry[0] == country and entry[1] != "":
			var path: String = "res://assets/v2/flags/" + str(entry[1]) + ".svg"
			if ResourceLoader.exists(path):
				return load(path) as Texture2D
	return null

func profile_row(parent: Control, show_metrics: bool = true, editable: bool = false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var guest: String = PlayerProfile.online_guest_id()
	var diameter := 142.0 if editable else 104.0
	var frame := Control.new()
	frame.custom_minimum_size = Vector2.ONE * diameter
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var photo: Texture2D
	if not guest.is_empty() and FileAccess.file_exists(_photo_path(guest)):
		var saved := Image.load_from_file(_photo_path(guest))
		if saved != null and not saved.is_empty():
			photo = ImageTexture.create_from_image(saved)
	var portrait := avatar_view(PlayerProfile.avatar_id, diameter, photo)
	frame.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if editable:
		var pencil := Button.new()
		pencil.text = "✎"
		pencil.tooltip_text = "Choose profile photo"
		pencil.add_theme_font_size_override("font_size", 30)
		pencil.add_theme_stylebox_override("normal", style(PANEL, GOLD, 24, 2))
		frame.add_child(pencil)
		pencil.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		pencil.offset_left = -50
		pencil.offset_top = -50
		pencil.pressed.connect(_choose_photo.bind(pencil))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var username_label := label_text(PlayerProfile.username, 29)
	username_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	username_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(username_label)
	var location := HBoxContainer.new()
	info.add_child(location)
	var flag := flag_texture(PlayerProfile.country)
	if flag != null:
		location.add_child(picture(flag, Vector2(38, 28)))
	var country_label := label_text(PlayerProfile.country if not PlayerProfile.country.is_empty() else "Country not selected", 21, MUTED)
	country_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	location.add_child(country_label)
	var account_row := HBoxContainer.new()
	account_row.add_theme_constant_override("separation", 8)
	info.add_child(account_row)
	var account_label := label_text("Guest", 17, GOLD)
	account_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	account_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(account_label)
	if show_metrics:
		_pro_badge = picture(PRO_BADGE, Vector2(28, 28))
		_pro_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pro_badge.accessibility_name = "Mill Masters Pro"
		account_row.add_child(_pro_badge)
		_update_pro_badge()
	if editable:
		action(info, "Edit profile", func(): show_tab("Profile", "edit"), false, 48, 20)
	if show_metrics:
		var metrics := HBoxContainer.new()
		metrics.add_theme_constant_override("separation", 10)
		parent.add_child(metrics)
		metric(metrics, "Star", "Stars", "stars")
		metric(metrics, "Coin", "Coins", "coins")
		_update_balance_labels()
		_refresh_balances.call_deferred()

func metric(parent: Control, kind: String, title: String, key: String) -> void:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel", style(Color("#091C2A"), Color("#79623E"), 15))
	parent.add_child(shell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	shell.add_child(row)
	var icon_path := "res://assets/v2/home/" + key.trim_suffix("s") + ".png"
	var icon := load(icon_path) as Texture2D if ResourceLoader.exists(icon_path) else null
	if icon != null:
		row.add_child(picture(icon, Vector2(56, 56)))
	else:
		var symbol := NavButton.new()
		symbol.kind = kind
		symbol.disabled = true
		symbol.custom_minimum_size = Vector2(48, 48)
		row.add_child(symbol)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(label_text(title, 17, MUTED))
	var value := label_text("—", 24, GOLD)
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(value)
	_balance_labels[key] = value

func _update_balance_labels() -> void:
	if _balances_owner != PlayerProfile.player_id:
		_profile_balances.clear()
		_balances_owner = PlayerProfile.player_id
		_pro_active = false
		_pro_expires_unix = 0
		_update_pro_badge()
	for key: String in _balance_labels:
		var label: Label = _balance_labels[key]
		var amount: Variant = _profile_balances.get(key)
		if amount == null:
			label.text = "—"
			continue
		var formatted := str(int(amount))
		for offset in range(formatted.length() - 3, 0, -3):
			formatted = formatted.insert(offset, ",")
		label.text = "+" + formatted if key == "stars" and formatted != "0" else formatted

func _refresh_balances() -> void:
	if _balances_loading or _balance_labels.is_empty() or PlayerProfile.player_id.is_empty():
		return
	_balances_loading = true
	var local_id: String = PlayerProfile.player_id
	var username: String = PlayerProfile.username
	var country: String = PlayerProfile.country
	var avatar_id: int = PlayerProfile.avatar_id
	var result: Dictionary = await PlayerProfile.online.home_balances(local_id, username, country, avatar_id)
	if result.get("ok", false) and local_id == PlayerProfile.player_id:
		_balances_owner = local_id
		_profile_balances = result["data"]
		_update_balance_labels()
		var pro: Dictionary = await PlayerProfile.online.pro_status(local_id, username, country, avatar_id)
		if pro.get("ok", false) and local_id == PlayerProfile.player_id:
			var data: Dictionary = pro["data"]
			_pro_active = bool(data.get("pro_active", false))
			var expiry: Variant = data.get("expires_unix")
			_pro_expires_unix = int(expiry) if expiry != null else 0
			if data.get("coins") != null:
				_profile_balances["coins"] = data["coins"]
			_update_balance_labels()
			_update_pro_badge()
	_balances_loading = false
	if _balances_refresh_pending or local_id != PlayerProfile.player_id:
		_balances_refresh_pending = false
		_refresh_balances.call_deferred()

func _refresh_balances_after_purchase() -> void:
	if _balances_loading:
		_balances_refresh_pending = true
	else:
		_refresh_balances.call_deferred()

func _update_pro_badge() -> void:
	_pro_expiry_timer.stop()
	var badge_owner := _balances_owner == PlayerProfile.player_id and not _balances_owner.is_empty()
	var show_badge := _pro_active and badge_owner
	if show_badge and _pro_expires_unix > 0:
		var seconds_left := float(_pro_expires_unix) - Time.get_unix_time_from_system()
		show_badge = seconds_left > 0.0
		if show_badge:
			_pro_expiry_timer.start(clampf(seconds_left, 1.0, 86400.0))
	if is_instance_valid(_pro_badge):
		_pro_badge.visible = show_badge

func _pro_expired() -> void:
	if Time.get_unix_time_from_system() >= _pro_expires_unix:
		_pro_active = false
	_update_pro_badge()
	_refresh_balances_after_purchase()

func _activate_billing() -> void:
	PlayerProfile.online.pro_billing.activate(
		PlayerProfile.player_id, PlayerProfile.username, PlayerProfile.country, PlayerProfile.avatar_id
	)

func _open_pro_offer() -> void:
	var contents := _pro_popup_contents()
	section_heading(contents, "Mill Masters Pro")
	contents.add_child(label_text("Custom profile photo", 23, IVORY))
	contents.add_child(label_text("50 coins per day", 23, IVORY))
	action(contents, "View Pro Plans", _open_pro_plans, true, 58, 22)
	action(contents, "Maybe Later", _pro_popup.hide, false, 52, 20)
	_show_pro_popup()

func _open_shop_landing() -> void:
	if is_instance_valid(_shop_landing):
		return
	root.hide()
	_shop_landing = ColorRect.new()
	_shop_landing.color = Color("#080F19")
	add_child(_shop_landing)
	_shop_landing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := AspectRatioContainer.new()
	frame.ratio = float(SHOP_ART.get_width()) / float(SHOP_ART.get_height())
	frame.stretch_mode = AspectRatioContainer.STRETCH_FIT
	_shop_landing.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var artwork := TextureRect.new()
	artwork.texture = SHOP_ART
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(artwork)
	_shop_art_button(artwork, "Back", Rect2(0.024, 0.025, 0.10, 0.074), _close_shop_landing)
	_shop_art_button(artwork, "Coin Shop", Rect2(0.047, 0.243, 0.905, 0.165), _open_coin_shop)
	_shop_art_button(artwork, "Pro Plans", Rect2(0.047, 0.427, 0.905, 0.165), _open_pro_plans)
	_shop_art_button(artwork, "Remove Ads — Coming Soon", Rect2(0.047, 0.611, 0.905, 0.163))

func _shop_art_button(parent: Control, caption: String, area: Rect2, callback: Callable = Callable()) -> void:
	var button := Button.new()
	button.name = caption
	button.accessibility_name = caption
	button.tooltip_text = caption
	button.disabled = not callback.is_valid()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, GOLD, 12, 2))
	parent.add_child(button)
	button.anchor_left = area.position.x
	button.anchor_top = area.position.y
	button.anchor_right = area.end.x
	button.anchor_bottom = area.end.y
	if not button.disabled:
		button.pressed.connect(func():
			AudioManager.play("tap")
			callback.call()
		)

func _close_shop_landing() -> void:
	_shop_landing.hide()
	_shop_landing.queue_free()
	_shop_landing = null
	root.show()

func _hide_shop_parent() -> void:
	if is_instance_valid(_shop_landing):
		_shop_landing.hide()
	root.hide()

func _restore_shop_parent() -> void:
	if is_instance_valid(_shop_landing):
		_shop_landing.show()
	else:
		root.show()

func _open_coin_shop() -> void:
	if is_instance_valid(_coin_shop):
		return
	_hide_shop_parent()
	_coin_shop = CoinShopScreen.new()
	_coin_shop.menu = self
	_coin_shop.closed.connect(_close_coin_shop)
	add_child(_coin_shop)
	_coin_shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _close_coin_shop() -> void:
	_coin_shop.hide()
	_coin_shop.queue_free()
	_coin_shop = null
	_restore_shop_parent()

func _open_pro_plans() -> void:
	if is_instance_valid(_pro_plans):
		return
	_activate_billing()
	_pro_popup.hide()
	_hide_shop_parent()
	_pro_plans = PRO_PLANS_SCREEN.new()
	_pro_plans.billing = PlayerProfile.online.pro_billing
	_pro_plans.closed.connect(_close_pro_plans)
	add_child(_pro_plans)
	_pro_plans.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _close_pro_plans() -> void:
	_pro_plans.hide()
	_pro_plans.queue_free()
	_pro_plans = null
	_restore_shop_parent()

func _pro_popup_contents() -> VBoxContainer:
	_pro_popup.hide()
	for child in _pro_popup.get_children():
		_pro_popup.remove_child(child)
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pro_popup.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := card(scroll, Color("#0C2931"))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return content

func _show_pro_popup() -> void:
	var room := Vector2i(get_viewport_rect().size) - Vector2i(44, 48)
	var preferred := Vector2i(490, 330)
	_pro_popup.popup_centered(preferred.min(room).max(Vector2i(220, 200)))

func _celebrate_pro_purchase(_plan_label: String) -> void:
	if is_instance_valid(_pro_celebration):
		return
	_pro_popup.hide()
	if is_instance_valid(_pro_plans):
		_close_pro_plans()
	if is_instance_valid(_shop_landing):
		_close_shop_landing()
	if is_instance_valid(root):
		root.hide()
	_pro_celebration = PRO_ACTIVATION_SCREEN.new()
	_pro_celebration.continued.connect(_close_pro_celebration)
	_pro_celebration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pro_celebration)

func _close_pro_celebration() -> void:
	_pro_celebration.hide()
	_pro_celebration.queue_free()
	_pro_celebration = null
	if is_instance_valid(root):
		root.show()
	show_tab("Home")

func profile() -> void:
	var c := card(body)
	profile_row(c, true, true)
	action(c, "Register Email", func(): feature("Online accounts"), false, 65, 24)
	feature_grid(body)
	var shop := card(body)
	section_heading(shop, "Shop")
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 12)
	shop.add_child(sr)
	icon_tile(sr, "coins", "Buy coins", _open_coin_shop, 104)
	icon_tile(sr, "crown", "Go Pro", _open_pro_plans, 104)
	var appearance := card(body)
	section_heading(appearance, "Menu background")
	var ar := HBoxContainer.new()
	ar.add_theme_constant_override("separation", 12)
	appearance.add_child(ar)
	var dark := icon_tile(ar, "moon", "Dark theme", set_appearance.bind(false), 104)
	var light := icon_tile(ar, "sun", "Light theme", set_appearance.bind(true), 104)
	mark_theme(dark, not light_menu)
	mark_theme(light, light_menu)
	action(body, "Account settings", func(): go("res://scenes/Settings.tscn"))

func edit_profile() -> void:
	var c := card(body)
	section_heading(c, "Edit player identity")
	edit_avatar_id = PlayerProfile.avatar_id
	_edit_country = PlayerProfile.country
	avatar_choices.clear()
	c.add_child(label_text("Username", 21, MUTED))
	edit_name = _profile_field("Enter username")
	edit_name.text = PlayerProfile.username
	edit_name.max_length = 24
	c.add_child(edit_name)
	c.add_child(label_text("Country", 21, MUTED))
	_edit_country_button = action(c, "", _toggle_country_picker, false, 68, 22)
	_edit_country_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_edit_country_button.add_theme_constant_override("icon_max_width", 40)
	_update_country_button()
	_edit_country_picker = VBoxContainer.new()
	_edit_country_picker.hide()
	c.add_child(_edit_country_picker)
	_edit_country_search = _profile_field("Search country or code")
	_edit_country_search.text_changed.connect(_filter_profile_countries)
	_edit_country_picker.add_child(_edit_country_search)
	_edit_country_rows = VBoxContainer.new()
	_edit_country_rows.add_theme_constant_override("separation", 5)
	_edit_country_picker.add_child(_edit_country_rows)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	c.add_child(grid)
	for i in range(6):
		var b := Button.new()
		b.custom_minimum_size.y = 112
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(center)
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var preview := avatar_view(i, 96)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(preview)
		b.pressed.connect(choose_avatar.bind(i))
		avatar_choices.append(b)
		grid.add_child(b)
	choose_avatar(edit_avatar_id, false)
	_edit_save = action(c, "✓  Save profile", save_profile, true)
	_polish_dashboard_button(_edit_save, true)
	action(body, "Cancel", _close_profile_editor)

func _set_editor_touch(enabled: bool) -> void:
	if enabled == _editor_touch_active:
		return
	_editor_touch_active = enabled
	if enabled:
		_editor_previous_emulation = Input.emulate_mouse_from_touch
		Input.emulate_mouse_from_touch = true
	else:
		Input.emulate_mouse_from_touch = _editor_previous_emulation

func _profile_field(placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 70
	field.focus_mode = Control.FOCUS_ALL
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	field.virtual_keyboard_enabled = true
	field.virtual_keyboard_show_on_focus = true
	field.add_theme_stylebox_override("normal", style(NAVY, Color("#64727A")))
	field.add_theme_stylebox_override("focus", style(NAVY, GOLD, 16, 2))
	if _editor_touch_active:
		field.gui_input.connect(_profile_field_touch.bind(field))
	return field

func _profile_field_touch(event: InputEvent, field: LineEdit) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_focus_profile_field.call_deferred(field)

func _focus_profile_field(field: LineEdit) -> void:
	if not is_instance_valid(field) or not field.is_visible_in_tree() or not field.editable:
		return
	field.grab_focus()
	if not field.is_editing():
		field.edit()

func _toggle_country_picker() -> void:
	if connecting_guest:
		return
	_edit_country_picker.visible = not _edit_country_picker.visible
	if _edit_country_picker.visible:
		edit_name.release_focus()
		_edit_country_search.clear()
		_filter_profile_countries("")
		_reveal_profile_control(_edit_country_search)
	else:
		_edit_country_search.release_focus()
		_reveal_profile_control(_edit_country_button)

func _filter_profile_countries(query: String) -> void:
	for child in _edit_country_rows.get_children():
		_edit_country_rows.remove_child(child)
		child.queue_free()
	var needle := query.strip_edges().to_lower()
	for entry in COUNTRIES:
		var country: String = entry[0]
		var code: String = entry[1]
		if not needle.is_empty() and not country.to_lower().contains(needle) and not code.begins_with(needle):
			continue
		var option := action(_edit_country_rows, country, _select_profile_country.bind(country), country == _edit_country, 60, 21)
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.add_theme_constant_override("icon_max_width", 40)
		option.icon = flag_texture(country)
		if _editor_touch_active:
			option.mouse_filter = Control.MOUSE_FILTER_PASS
	if _edit_country_rows.get_child_count() == 0:
		_edit_country_rows.add_child(label_text("No countries found", 20, MUTED))

func _select_profile_country(country: String) -> void:
	if connecting_guest:
		return
	_edit_country = country
	_edit_country_search.release_focus()
	_edit_country_picker.hide()
	_update_country_button()
	_reveal_profile_control(_edit_country_button)

func _update_country_button() -> void:
	_edit_country_button.text = _edit_country if not _edit_country.is_empty() else "Choose country"
	_edit_country_button.icon = flag_texture(_edit_country)

func _reveal_profile_control(control: Control) -> void:
	var scroll := _edit_scroll
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll) and is_instance_valid(control) and scroll == _edit_scroll and control.is_visible_in_tree():
		scroll.ensure_control_visible(control)

func _close_profile_editor() -> void:
	if connecting_guest:
		return
	if _edit_from_settings:
		go("res://scenes/Settings.tscn")
	else:
		show_tab("Profile")

func choose_avatar(index: int, sound: bool = true) -> void:
	if connecting_guest:
		return
	edit_avatar_id = index
	if sound:
		AudioManager.play("tap")
	for i in range(avatar_choices.size()):
		var border := GOLD if i == index else Color("#405666")
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			avatar_choices[i].add_theme_stylebox_override(state, style(PANEL, border, 15, 3 if i == index else 1))

func save_profile() -> void:
	if connecting_guest:
		return
	var linked: bool = not PlayerProfile.online_guest_id().is_empty()
	var result: String = PlayerProfile.create_guest(edit_name.text, _edit_country, edit_avatar_id)
	if not result.is_empty():
		message(result)
		return
	if linked:
		connecting_guest = true
		_edit_save.disabled = true
		_edit_save.text = "Saving…"
		edit_name.release_focus()
		edit_name.editable = false
		var synced: Dictionary = await PlayerProfile.sync_online_guest()
		connecting_guest = false
		_edit_save.disabled = false
		_edit_save.text = "✓  Save profile"
		edit_name.editable = true
		if not synced.get("ok", false):
			message("Saved on this device. " + str(synced.get("error", "Online update failed. Try saving again.")))
			return
	_close_profile_editor()

func section_heading(parent: Control, value: String) -> void:
	var title := label_text(value, 25, IVORY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(title)

func feature_grid(parent: Control) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	icon_tile(grid, "shop", "Shop", _open_shop_landing)
	icon_tile(grid, "friends", "Friends", func(): show_tab("Friends", current))
	icon_tile(grid, "rankings", "Rankings", func(): show_tab("Stats"))
	icon_tile(grid, "coins", "Free coins", func(): feature("Free coins"))
	icon_tile(grid, "reward", "Daily reward", func(): show_tab("Daily Reward", current))
	icon_tile(grid, "crown", "Go Pro", _open_pro_plans)

func icon_tile(parent: Control, key: String, title: String, callback: Callable, h: float = 92) -> Button:
	var b := action(parent, "", callback, false, h)
	b.tooltip_text = title
	if current == "Home":
		_home_button_skin(b, "shortcut")
	var path := "res://assets/v2/icons/" + key + ".svg"
	if ResourceLoader.exists(path):
		b.icon = load(path) as Texture2D
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 86)
	else:
		b.text = title
	return b

func mark_theme(button: Button, selected: bool) -> void:
	if selected:
		button.add_theme_stylebox_override("normal", style(Color("#173C50"), GOLD, 18, 3))

func apply_appearance() -> void:
	if is_instance_valid(menu_shade):
		menu_shade.color = Color(0.50, 0.43, 0.30, 0.30) if light_menu else Color(0.02, 0.06, 0.10, 0.32)

func set_appearance(value: bool) -> void:
	var prefs := ConfigFile.new()
	prefs.load("user://mill_masters_ui.cfg")
	prefs.set_value("appearance", "light_menu", value)
	if prefs.save("user://mill_masters_ui.cfg") != OK:
		message("Unable to save appearance.")
		return
	light_menu = value
	apply_appearance()
	show_tab("Profile")

func feature(title: String) -> void:
	message(title + " is not connected in this development build.")

func message(value: String) -> void:
	dialog.dialog_text = value
	dialog.popup_centered(Vector2i(500, 220))

func start_match(mode: int, difficulty: int) -> void:
	GameManager.start_game(mode, difficulty)
	go("res://scenes/GameBoard.tscn")

func go(path: String) -> void:
	if busy or connecting_guest:
		return
	busy = true
	if get_tree().change_scene_to_file(path) != OK:
		busy = false
		message("Unable to open this screen.")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (current != "Home" or _pro_popup.visible or is_instance_valid(_pro_celebration) or is_instance_valid(_pro_plans) or is_instance_valid(_coin_shop) or is_instance_valid(_shop_landing)):
		get_viewport().set_input_as_handled()
		back()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(root):
		back()
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_instance_valid(root):
		PlayerProfile.online.pro_billing.refresh_owned()
		_refresh_balances_after_purchase()

func back() -> void:
	if is_instance_valid(_coin_shop):
		_close_coin_shop()
		return
	if is_instance_valid(_pro_plans):
		_close_pro_plans()
		return
	if is_instance_valid(_pro_celebration):
		_pro_celebration.finish()
		return
	if _pro_popup.visible:
		_pro_popup.hide()
		return
	if is_instance_valid(_shop_landing):
		_close_shop_landing()
		return
	if connecting_guest:
		return
	if current == "Profile" and detail == "edit":
		_close_profile_editor()
	elif current == "Game" and detail == "offer":
		show_tab("Game", "lobby")
	elif current == "Game" and detail == "difficulty":
		show_tab("Game", "offline")
	elif current == "Game" and not detail.is_empty():
		show_tab("Game")
	elif current in ["Friends", "Daily Reward"] and detail == "Profile":
		show_tab("Profile")
	elif current != "Home":
		show_tab("Home")

class CoinShopScreen extends Control:
	signal closed

	const PACKS := [
		{"quantity": "1,000", "price": "$2"},
		{"quantity": "5,000", "price": "$6.99"},
		{"quantity": "20,000", "price": "$22"},
	]
	const PAGE_SIZE := Vector2(700, 1120)
	const CARD_TOP := 294.0
	const CARD_WIDTH := 208.0
	const CARD_HEIGHT := 473.0

	var menu: Control
	var _page: Control
	var _cards: Array[Panel] = []
	var _dots: Array[Button] = []
	var _status: Label
	var _previous: Button
	var _next: Button
	var _font: SystemFont
	var _selected := 1
	var _pointer := -1
	var _drag_start := Vector2.ZERO
	var _motion: Tween

	func _ready() -> void:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "serif"])
		_font.font_weight = 700
		var backdrop := ColorRect.new()
		backdrop.color = Color("#07121D")
		add_child(backdrop)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_page = Control.new()
		_page.size = PAGE_SIZE
		add_child(_page)
		resized.connect(_fit_page)
		_fit_page()

		_panel(Rect2(10, 10, 680, 1100), Color("#0B1825"), Color("#A48149"), 29, 2)
		var back_button: Button = menu.action(_page, "‹  Back", func(): closed.emit(), false, 66, 23)
		menu._polish_dashboard_button(back_button, false)
		back_button.position = Vector2(30, 30)
		back_button.size = Vector2(137, 66)
		_label(_page, "MILL MASTERS", Rect2(150, 116, 400, 48), 27, Color("#F8D98F"))
		_label(_page, "COIN SHOP", Rect2(25, 166, 650, 93), 72, Color("#F2C66C"))
		_rule(_page, Rect2(111, 266, 478, 2))

		var coin: Texture2D = load("res://assets/v2/home/coin.png")
		for index in PACKS.size():
			_add_pack(index, coin)

		_previous = _navigation_button("‹", Rect2(155, 799, 85, 82), _select.bind(-1, true), "Previous pack", 48)
		_next = _navigation_button("›", Rect2(460, 799, 85, 82), _select.bind(1, true), "Next pack", 48)
		for index in PACKS.size():
			_dots.append(_navigation_button("●", Rect2(254 + index * 66, 799, 60, 82), _select.bind(index, false), PACKS[index]["quantity"] + " coins", 22))

		_status = _label(_page, "Preview prices • Coin purchases coming soon", Rect2(52, 927, 596, 75), 21, Color("#B9C9D0"))
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_update_selection()

	func _fit_page() -> void:
		var ratio := minf(size.x / PAGE_SIZE.x, size.y / PAGE_SIZE.y)
		_page.scale = Vector2.ONE * ratio
		_page.position = (size - PAGE_SIZE * ratio) * 0.5

	func _add_pack(index: int, coin: Texture2D) -> void:
		var x := 23.0 + 223.0 * index
		var y := CARD_TOP - 10.0 if index == _selected else CARD_TOP
		var pack := _panel(Rect2(x, y, CARD_WIDTH, CARD_HEIGHT), Color("#091622"), GOLD, 23, 2)
		_cards.append(pack)

		var emblem: TextureRect = menu.picture(coin, Vector2(108, 108))
		emblem.position = Vector2(50, 32)
		emblem.size = Vector2(108, 108)
		pack.add_child(emblem)
		_label(pack, PACKS[index]["quantity"], Rect2(8, 151, 192, 57), 39, Color("#FFF0C6"))
		_rule(pack, Rect2(31, 221, 146, 2))
		_label(pack, "COINS", Rect2(8, 232, 192, 43), 23, Color("#EBD19A"))
		_label(pack, PACKS[index]["price"], Rect2(8, 282, 192, 75), 44, Color("#F8D981"))

		var buy: Button = menu.action(pack, "BUY", _preview_pack.bind(index), true, 86, 31)
		menu._polish_dashboard_button(buy, true)
		buy.accessibility_name = "Buy " + PACKS[index]["quantity"] + " coins"
		buy.position = Vector2(16, 363)
		buy.size = Vector2(176, 86)

	func _preview_pack(index: int) -> void:
		_select(index, false)
		_status.text = "Coin purchases are coming soon."

	func _update_selection() -> void:
		for index in PACKS.size():
			var selected := index == _selected
			var border := Color("#FFE4A0") if selected else Color("#BE9458")
			var frame: StyleBoxFlat = menu.style(Color("#0A3439") if selected else Color("#091622"), border, 23, 4 if selected else 2)
			frame.shadow_color = Color(0.96, 0.63, 0.18, 0.31) if selected else Color(0, 0, 0, 0.38)
			frame.shadow_size = 13 if selected else 6
			_cards[index].add_theme_stylebox_override("panel", frame)
			var dot_color := GOLD if selected else Color("#887550")
			for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				_dots[index].add_theme_color_override(state, dot_color)
		_previous.disabled = _selected == 0
		_next.disabled = _selected == PACKS.size() - 1

	func _select(index: int, relative: bool) -> void:
		var next := clampi(_selected + index if relative else index, 0, PACKS.size() - 1)
		if _selected == next:
			return
		_selected = next
		if _motion and _motion.is_valid():
			_motion.kill()
		_motion = create_tween().set_parallel(true)
		_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for card_index in _cards.size():
			var target := CARD_TOP - 10.0 if card_index == _selected else CARD_TOP
			_motion.tween_property(_cards[card_index], "position:y", target, 0.23)
		_update_selection()

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventScreenTouch:
			_pointer_button(event.index, event.position, event.pressed, event.canceled)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_pointer_button(-2, event.position, event.pressed, false)

	func _pointer_button(pointer: int, location: Vector2, pressed: bool, canceled: bool) -> void:
		if _page.scale.x <= 0.0:
			return
		var local := _page.get_global_transform_with_canvas().affine_inverse() * location
		if pressed:
			# Start swipes above the Buy buttons so a drag never activates checkout.
			if _pointer != -1 or not Rect2(22, 284, 656, 360).has_point(local):
				return
			_pointer = pointer
			_drag_start = local
		elif _pointer == pointer:
			_pointer = -1
			var delta := local - _drag_start
			if not canceled and absf(delta.x) > 46.0 and absf(delta.x) > absf(delta.y):
				var target := clampi(_selected + (-1 if delta.x > 0.0 else 1), 0, PACKS.size() - 1)
				if target != _selected:
					AudioManager.play("tap")
					_select(target, false)
		else:
			return
		get_viewport().set_input_as_handled()

	func _panel(bounds: Rect2, fill: Color, border: Color, radius: int, width: int) -> Panel:
		var panel := Panel.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.position = bounds.position
		panel.size = bounds.size
		panel.add_theme_stylebox_override("panel", menu.style(fill, border, radius, width))
		_page.add_child(panel)
		return panel

	func _label(parent: Control, caption: String, bounds: Rect2, font_size: int, color: Color) -> Label:
		var label: Label = menu.label_text(caption, font_size, color)
		label.add_theme_font_override("font", _font)
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = bounds.position
		label.size = bounds.size
		parent.add_child(label)
		return label

	func _rule(parent: Control, bounds: Rect2) -> void:
		var line := ColorRect.new()
		line.color = Color("#9F7C47")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = bounds.position
		line.size = bounds.size
		parent.add_child(line)

	func _navigation_button(caption: String, bounds: Rect2, callback: Callable, accessible: String, font_size: int) -> Button:
		var button: Button = menu.action(_page, caption, callback, false, bounds.size.y, font_size)
		button.accessibility_name = accessible
		button.add_theme_font_override("font", _font)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_color_override("font_color", GOLD)
		button.add_theme_color_override("font_hover_color", Color("#FFE4A0"))
		button.add_theme_color_override("font_disabled_color", Color("#837354"))
		button.position = bounds.position
		button.size = bounds.size
		return button

# Native vector symbols; no PNG, SVG or font-icon dependency.
class NavButton extends Button:
	var kind := "Home"
	var active := false
	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		resized.connect(queue_redraw)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)
		queue_redraw()
	func _draw() -> void:
		var color := Color("#D5AC65") if active else Color("#94A9B7")
		if is_hovered() and not disabled:
			color = Color("#FFF1D1")
		if active:
			var s := StyleBoxFlat.new()
			s.bg_color = Color("#243E49")
			s.set_corner_radius_all(20)
			draw_style_box(s, Rect2(Vector2(2, 2), size - Vector2(4, 4)))
		if kind == "Settings" or kind == "Star" or kind == "Coin":
			var radius: float = minf(size.x, size.y) * 0.46
			var middle := size * 0.5
			draw_circle(middle, radius, Color("#705125"), true, -1.0, true)
			draw_circle(middle, radius - 2.0, Color("#D5AC65"), true, -1.0, true)
			draw_circle(middle, radius - 4.0, Color("#19394D"), true, -1.0, true)
			color = Color("#F5D892")
		var center := Vector2(size.x * 0.5, size.y * (0.35 if active else 0.5))
		var scale_factor: float = 1.0 if not button_pressed else 0.90
		draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
		match kind:
			"Home":
				poly([Vector2(-17, -2), Vector2(0, -17), Vector2(17, -2)], color)
				poly([Vector2(-12, -5), Vector2(-12, 15), Vector2(-4, 15), Vector2(-4, 5), Vector2(4, 5), Vector2(4, 15), Vector2(12, 15), Vector2(12, -5)], color)
			"Game":
				for r in [16.0, 10.0, 4.0]:
					draw_rect(Rect2(-r, -r, r * 2, r * 2), color, false, 2.5)
				for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(v * 4, v * 16, color, 2.5, true)
			"Chat":
				poly([Vector2(-16, -12), Vector2(16, -12), Vector2(16, 9), Vector2(-2, 9), Vector2(-12, 17), Vector2(-12, 9), Vector2(-16, 9), Vector2(-16, -12)], color)
				for x in [-8, 0, 8]:
					draw_circle(Vector2(x, -2), 2, color)
			"Stats":
				for i in range(3):
					var h: float = 12.0 + i * 9.0
					draw_rect(Rect2(-15 + i * 11, 15 - h, 7, h), color)
			"Profile":
				draw_arc(Vector2(0, -8), 7, 0, TAU, 32, color, 3, true)
				draw_arc(Vector2(0, 14), 13, PI, TAU, 32, color, 3, true)
			"Star":
				var pts := PackedVector2Array()
				for i in range(10):
					var r: float = 15.0 if i % 2 == 0 else 7.0
					pts.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
				draw_colored_polygon(pts, color)
			"Coin":
				draw_circle(Vector2.ZERO, 15, Color("#A9752D"), true, -1.0, true)
				draw_circle(Vector2.ZERO, 12, color, true, -1.0, true)
				draw_arc(Vector2.ZERO, 9, 0, TAU, 32, Color("#80531F"), 2, true)
				draw_line(Vector2(-5, -4), Vector2(5, -4), Color("#80531F"), 2, true)
				draw_line(Vector2(-5, 4), Vector2(5, 4), Color("#80531F"), 2, true)
			"Settings":
				draw_arc(Vector2.ZERO, 12, 0, TAU, 40, color, 3, true)
				draw_arc(Vector2.ZERO, 4, 0, TAU, 24, color, 3, true)
				for i in range(8):
					var v := Vector2.RIGHT.rotated(i * TAU / 8.0)
					draw_line(v * 12, v * 17, color, 4, true)
		draw_set_transform(Vector2.ZERO)
		if active:
			var font: Font = ThemeDB.fallback_font
			var width: float = font.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(font, Vector2((size.x - width) * 0.5, size.y - 12), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
	func poly(points: Array, color: Color) -> void:
		draw_polyline(PackedVector2Array(points), color, 3, true)

class BoardArt extends Control:
	const WOOD = "res://assets/ui/gameplay/royal_wood_clean.png"
	const WHITE_PIECE = "res://assets/ui/pieces/piece_white.png"
	const BLUE_PIECE = "res://assets/ui/pieces/piece_black.png"
	var wood: Texture2D
	var white_piece: Texture2D
	var blue_piece: Texture2D
	func _ready() -> void:
		if ResourceLoader.exists(WOOD): wood = load(WOOD) as Texture2D
		if ResourceLoader.exists(WHITE_PIECE): white_piece = load(WHITE_PIECE) as Texture2D
		if ResourceLoader.exists(BLUE_PIECE): blue_piece = load(BLUE_PIECE) as Texture2D
		resized.connect(queue_redraw)
	func _draw() -> void:
		var side: float = minf(size.x, size.y) - 18
		if side <= 0: return
		var center := size * 0.5
		var rect := Rect2(center - Vector2.ONE * side / 2, Vector2.ONE * side)
		draw_rect(rect.grow(5), Color("#B48B4A"))
		if wood != null: draw_texture_rect(wood, rect, false)
		else: draw_rect(rect, Color("#51351F"))
		for ratio in [0.4, 0.27, 0.14]:
			var r: float = side * float(ratio)
			draw_rect(Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2), Color("#E6BF76"), false, 2.5)
			for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_circle(center + v * r, 3.5, Color("#E6BF76"))
			for v: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(-1,1), Vector2(1,1)]:
				draw_circle(center + v * r, 3.5, Color("#E6BF76"))
		for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(center + v * side * 0.14, center + v * side * 0.4, Color("#E6BF76"), 2.5, true)
		for pos: Vector2 in [Vector2(-0.4,-0.4), Vector2(0.27,0), Vector2(0,0.14), Vector2(0.4,0.4)]:
			piece(blue_piece, center + pos * side, Color("#174D8B"))
		for pos: Vector2 in [Vector2(0,-0.4), Vector2(-0.27,0.27), Vector2(0.14,-0.14), Vector2(-0.4,0)]:
			piece(white_piece, center + pos * side, Color("#EEE5CF"))
	func piece(tex: Texture2D, pos: Vector2, color: Color) -> void:
		if tex != null:
			draw_texture_rect(tex, Rect2(pos - Vector2(17,17), Vector2(34,34)), false)
		else:
			draw_circle(pos, 14, color)

func _connect_online(status: Label, connect_button: Button, art: LobbyLoadingArt) -> void:
	if connecting_guest or busy or not is_instance_valid(status) or not status.is_inside_tree():
		return
	connecting_guest = true
	connect_button.hide()
	art.set_process(true)
	status.text = "Connecting to lobby…"
	while PlayerProfile.online.busy:
		await get_tree().process_frame
	var result: Dictionary = await PlayerProfile.sync_online_guest()
	if result.get("ok", false):
		result = await PlayerProfile.online.lobby_snapshot(PlayerProfile.player_id, true)
	connecting_guest = false
	if not is_instance_valid(status) or not is_instance_valid(connect_button):
		return
	connect_button.disabled = false
	if result.get("ok", false):
		if _open_match_from_result(result):
			return
		_lobby_rows = _normalize_lobby_rows(result.get("players", []))
		_quick_state = result.get("quick", {})
		_lobby_has_snapshot = true
		show_tab("Game", "lobby")
	else:
		status.text = str(result.get("error", "Connection failed.")) + "\nYour offline profile is safe. Try again."
		status.add_theme_color_override("font_color", Color("#FFAAAA"))
		art.set_process(false)
		connect_button.show()


# ============================================================
# LIVE ONLINE LOBBY
# ============================================================
func _build_online_lobby() -> void:
	var top := card(body)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	top.add_child(title_row)
	var indicator := PresenceDot.new()
	indicator.custom_minimum_size = Vector2(22, 22)
	indicator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(indicator)
	_lobby_count = label_text("Online players", 26, IVORY)
	_lobby_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_row.add_child(_lobby_count)
	_lobby_refresh_button = action(title_row, "Refresh", _manual_lobby_refresh, false, 52, 20)
	_lobby_refresh_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lobby_status = label_text("Connecting to lobby...", 19, MUTED)
	top.add_child(_lobby_status)
	_lobby_search = LineEdit.new()
	_lobby_search.placeholder_text = "Search players by name or country"
	_lobby_search.custom_minimum_size.y = 68
	_lobby_search.clear_button_enabled = true
	_lobby_search.add_theme_font_override("font", ThemeDB.fallback_font)
	_lobby_search.add_theme_font_size_override("font_size", 22)
	_lobby_search.add_theme_color_override("font_color", IVORY)
	_lobby_search.add_theme_color_override("font_placeholder_color", MUTED)
	_lobby_search.add_theme_stylebox_override("normal", style(NAVY, Color("#536D80"), 28))
	_lobby_search.add_theme_stylebox_override("focus", style(NAVY, GOLD, 28, 2))
	top.add_child(_lobby_search)
	_lobby_search.text_changed.connect(_lobby_search_changed)
	_lobby_search.focus_mode = Control.FOCUS_ALL
	_lobby_search.mouse_filter = Control.MOUSE_FILTER_STOP
	_lobby_search.virtual_keyboard_enabled = true
	_quick_panel = VBoxContainer.new()
	_quick_panel.add_theme_constant_override("separation", 8)
	body.add_child(_quick_panel)
	_lobby_list = VBoxContainer.new()
	_lobby_list.add_theme_constant_override("separation", 10)
	body.add_child(_lobby_list)
	# Offer controls stay above the existing bottom navigation, even while scrolling.
	var footer := MarginContainer.new()
	footer.add_theme_constant_override("margin_left", 22)
	footer.add_theme_constant_override("margin_right", 22)
	root.add_child(footer)
	var footer_content := VBoxContainer.new()
	footer_content.add_theme_constant_override("separation", 6)
	footer.add_child(footer_content)
	_lobby_offer_button = action(footer_content, "+ New game", _toggle_lobby_offer, true, 78, 27)
	var hint := label_text("Public offers last 5 seconds. Tap a profile to challenge.", 18, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_content.add_child(hint)
	if _lobby_has_snapshot:
		_render_lobby()
		_lobby_status.text = "Refreshing server data..."
	else:
		_lobby_offer_button.disabled = true
		_render_lobby()
	_render_quick_panel()
	_expire_lobby_offers()
	_lobby_timer.start()
	_lobby_expiry_timer.start()
	_poll_lobby.call_deferred()

func _on_lobby_page() -> bool:
	return current == "Game" and detail == "lobby" and is_instance_valid(_lobby_list)

func _manual_lobby_refresh() -> void:
	_poll_lobby(true)

func _poll_lobby(force: bool = false) -> void:
	if not _on_lobby_page() or _lobby_request_busy or _lobby_action_pending or connecting_guest or busy:
		return
	if PlayerProfile.online.busy:
		return
	_lobby_request_busy = true
	var generation: int = _lobby_generation
	if force:
		_lobby_status.text = "Refreshing online players..."
	var result: Dictionary = await PlayerProfile.online.lobby_snapshot(PlayerProfile.player_id, force)
	_lobby_request_busy = false
	if not _on_lobby_page() or generation != _lobby_generation:
		return
	_apply_lobby_result(result)

# Native stepped slider, not a row of horizontally scrolling buttons.
func _build_offer_page() -> void:
	_offer_amount = 0
	var c := card(body)
	var title := label_text("Choose entry coins" if _offer_target.is_empty() else "Challenge player", 32, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(title)
	if not _offer_target.is_empty():
		var opponent_row := HBoxContainer.new()
		opponent_row.add_theme_constant_override("separation", 12)
		c.add_child(opponent_row)
		opponent_row.add_child(avatar_view(int(_offer_target.get("avatar_id", 0)), 76.0))
		var opponent_info := VBoxContainer.new()
		opponent_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opponent_row.add_child(opponent_info)
		opponent_info.add_child(label_text(str(_offer_target.get("username", "Opponent")), 25, IVORY))
		var country_line := HBoxContainer.new()
		opponent_info.add_child(country_line)
		var country_name: String = str(_offer_target.get("country", ""))
		var flag: Texture2D = flag_texture(country_name)
		if flag != null:
			country_line.add_child(picture(flag, Vector2(34, 26)))
		country_line.add_child(label_text(country_name, 20, MUTED))
	var balance := label_text("Your coins: %d" % _wallet_coins if _wallet_coins >= 0 else "Coin balance unavailable", 24, IVORY)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(balance)
	_offer_value_label = label_text("FREE", 48, GOLD)
	_offer_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_offer_value_label)
	_offer_slider = HSlider.new()
	_offer_slider.min_value = 0
	_offer_slider.max_value = ENTRY_AMOUNTS.size() - 1
	_offer_slider.step = 1
	_offer_slider.tick_count = ENTRY_AMOUNTS.size()
	_offer_slider.ticks_on_borders = true
	_offer_slider.custom_minimum_size.y = 72
	_offer_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offer_slider.mouse_filter = Control.MOUSE_FILTER_STOP
	_offer_slider.focus_mode = Control.FOCUS_ALL
	_offer_slider.add_theme_stylebox_override("slider", style(Color("#071725"), Color("#617787"), 12, 2))
	_offer_slider.add_theme_stylebox_override("grabber_area", style(GOLD, GOLD, 12, 1))
	_offer_slider.add_theme_stylebox_override("grabber_area_highlight", style(Color("#F6D595"), GOLD, 12, 1))
	# A larger native grabber makes the control easy to drag on Android.
	var knob_image := Image.create_empty(46, 46, false, Image.FORMAT_RGBA8)
	for y: int in range(46):
		for x: int in range(46):
			var distance: float = Vector2(x - 22.5, y - 22.5).length()
			if distance <= 22.0:
				knob_image.set_pixel(x, y, Color("#FFF1D1") if distance >= 19.0 else GOLD)
	var knob: ImageTexture = ImageTexture.create_from_image(knob_image)
	_offer_slider.add_theme_icon_override("grabber", knob)
	_offer_slider.add_theme_icon_override("grabber_highlight", knob)
	_offer_slider.add_theme_icon_override("grabber_disabled", knob)
	c.add_child(_offer_slider)
	var ends := HBoxContainer.new()
	c.add_child(ends)
	var low := label_text("0", 20, MUTED)
	low.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ends.add_child(low)
	ends.add_child(label_text("5,000", 20, MUTED))
	var hint := label_text("Drag to select 0, 5, 50, 100, 250, 500, 1000 or 5000 coins.", 19, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(hint)
	_offer_payout_label = label_text("", 24, IVORY)
	_offer_payout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_offer_payout_label)
	_offer_page_status = label_text("", 22, GOLD)
	_offer_page_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_offer_page_status)
	_offer_publish_button = action(c, "CREATE GAME", _publish_selected_offer, true, 78, 26)
	action(c, "Cancel", func(): show_tab("Game", "lobby"), false, 68, 24)
	_offer_slider.value_changed.connect(_offer_slider_changed)
	_offer_slider_changed(0.0)

func _offer_slider_changed(value: float) -> void:
	_offer_amount = ENTRY_AMOUNTS[clampi(roundi(value), 0, ENTRY_AMOUNTS.size() - 1)]
	_offer_value_label.text = "FREE • 0" if _offer_amount == 0 else "%d COINS" % _offer_amount
	_offer_payout_label.text = "Winner receives %d coins" % (_offer_amount * 2)
	var insufficient: bool = _offer_amount > 0 and (_wallet_coins < _offer_amount)
	_offer_publish_button.disabled = insufficient
	_offer_publish_button.text = ("SEND CHALLENGE" if not _offer_target.is_empty() else "CREATE GAME")
	_offer_page_status.text = ("Not enough coins" if _wallet_coins >= 0 else "Coin balance unavailable. Reconnect first.") if insufficient else ("Opponent must accept within 20 seconds." if not _offer_target.is_empty() else "Public offer lasts five seconds.")
	_offer_page_status.add_theme_color_override("font_color", Color("#FFB0A6") if insufficient else GOLD)

func _challenge_player(player: Dictionary) -> void:
	if not _on_lobby_page() or not _lobby_has_snapshot or _lobby_action_pending or not _quick_state.is_empty() or bool(player.get("in_match", false)):
		return
	_offer_target = player.duplicate()
	show_tab("Game", "offer")

# Prevent one-second polling from swallowing a user's tap while a request is in flight.
func _take_lobby_action(generation: int) -> bool:
	if _lobby_action_pending or busy or connecting_guest:
		return false
	_lobby_action_pending = true
	var until: int = Time.get_ticks_msec() + 2200
	while _lobby_request_busy or PlayerProfile.online.busy:
		if generation != _lobby_generation or Time.get_ticks_msec() >= until:
			_lobby_action_pending = false
			return false
		await get_tree().create_timer(0.05).timeout
	_lobby_action_pending = false
	if generation != _lobby_generation or busy:
		return false
	_lobby_request_busy = true
	return true

func _publish_selected_offer() -> void:
	if current != "Game" or detail != "offer":
		return
	if _offer_amount > 0 and _wallet_coins < _offer_amount:
		_offer_page_status.text = "Not enough coins"
		return
	var generation: int = _lobby_generation
	var amount: int = _offer_amount
	var target_id: String = str(_offer_target.get("player_id", ""))
	_offer_slider.editable = false
	_offer_publish_button.disabled = true
	if not await _take_lobby_action(generation):
		if generation == _lobby_generation:
			_offer_slider.editable = true
			_offer_slider_changed(float(ENTRY_AMOUNTS.find(amount)))
			_offer_page_status.text = "Connection busy. Try again."
		return
	var result: Dictionary
	if target_id.is_empty():
		result = await PlayerProfile.online.set_game_offer(PlayerProfile.player_id, true, amount)
	else:
		result = await PlayerProfile.online.quick_action(PlayerProfile.player_id, "mm_direct_challenge", {"p_opponent": target_id, "p_amount": amount})
	_lobby_request_busy = false
	if generation != _lobby_generation:
		return
	if not result.get("ok", false):
		_offer_slider.editable = true
		_offer_slider_changed(float(ENTRY_AMOUNTS.find(amount)))
		_offer_page_status.text = str(result.get("error", "Unable to publish offer."))
		return
	if _open_match_from_result(result):
		return
	_wallet_coins = int(result.get("wallet_coins", -1)) if result.get("wallet_coins") != null else -1
	_lobby_rows = _normalize_lobby_rows(result.get("players", []))
	_quick_state = result.get("quick", {})
	_lobby_has_snapshot = true
	show_tab("Game", "lobby")

func _toggle_lobby_offer() -> void:
	if not _on_lobby_page() or not _lobby_has_snapshot:
		return
	if not _lobby_has_offer:
		_offer_target = {}
		show_tab("Game", "offer")
		return
	var generation: int = _lobby_generation
	if not await _take_lobby_action(generation):
		return
	_lobby_offer_button.disabled = true
	_lobby_status.text = "Cancelling game offer..."
	var result: Dictionary = await PlayerProfile.online.set_game_offer(PlayerProfile.player_id, false)
	_lobby_request_busy = false
	if not _on_lobby_page() or generation != _lobby_generation:
		return
	_apply_lobby_result(result)

func _normalize_lobby_rows(incoming: Array) -> Array:
	var rows: Array = []
	var deadlines: Dictionary = {}
	for item: Variant in incoming:
		if not item is Dictionary:
			continue
		var player: Dictionary = item.duplicate()
		if bool(player.get("has_offer", false)):
			var token: String = str(player.get("player_id", "")) + ":" + str(player.get("offer_created_at", ""))
			var deadline: int = int(player.get("offer_deadline_ticks", 0))
			if _lobby_deadlines.has(token):
				deadline = mini(deadline, int(_lobby_deadlines[token]))
			deadlines[token] = deadline
			if deadline <= Time.get_ticks_msec():
				player["has_offer"] = false
		player.erase("offer_deadline_ticks")
		rows.append(player)
	_lobby_deadlines = deadlines
	return rows

func _expire_lobby_offers() -> void:
	if not _on_lobby_page():
		return
	var changed: bool = false
	for item: Variant in _lobby_rows:
		if item is Dictionary and bool(item.get("has_offer", false)):
			var token: String = str(item.get("player_id", "")) + ":" + str(item.get("offer_created_at", ""))
			if int(_lobby_deadlines.get(token, 0)) <= Time.get_ticks_msec():
				item["has_offer"] = false
				changed = true
	if changed:
		_render_lobby()

func _render_quick_panel() -> void:
	if not is_instance_valid(_quick_panel):
		return
	for child in _quick_panel.get_children():
		_quick_panel.remove_child(child)
		child.queue_free()
	var qstatus: String = str(_quick_state.get("status", ""))
	var c := card(_quick_panel)
	if qstatus == "invite":
		var entry: int = int(_quick_state.get("entry_coins", 0))
		var direct: bool = str(_quick_state.get("kind", "quick")) == "direct"
		c.add_child(label_text(("MATCH CHALLENGE" if direct else "MATCH FOUND") + (" • FREE" if entry == 0 else " • %d COINS" % entry), 25, GOLD))
		var row := HBoxContainer.new()
		c.add_child(row)
		row.add_child(avatar_view(int(_quick_state.get("avatar_id", 0)), 68.0))
		var flag: Texture2D = flag_texture(str(_quick_state.get("country", "")))
		if flag != null:
			row.add_child(picture(flag, Vector2(34, 26)))
		row.add_child(label_text(str(_quick_state.get("username", "Opponent")), 23, IVORY))
		var accepted: bool = bool(_quick_state.get("accepted", false))
		c.add_child(label_text("Waiting for opponent to accept…" if accepted else ("Accept to start a free match." if entry == 0 else "Accept to commit %d coins. Winner receives %d coins." % [entry, entry * 2]), 20, MUTED))
		var buttons := HBoxContainer.new()
		c.add_child(buttons)
		var accept := action(buttons, "Accepted" if accepted else "Accept", _quick_reply.bind(true), true, 60, 22)
		accept.disabled = accepted or (entry > 0 and _wallet_coins < entry)
		if not accepted and entry > 0 and _wallet_coins < entry:
			c.add_child(label_text("Not enough coins", 20, Color("#FFB0A6")))
		action(buttons, "Decline", _quick_reply.bind(false), false, 60, 22)
	elif qstatus == "queued":
		c.add_child(label_text("Finding an available opponent…", 23, GOLD))
		action(c, "Cancel search", _quick_call.bind("mm_quick_cancel", {}), false, 56, 22)
	else:
		action(c, "QUICK MATCH • FREE", _quick_call.bind("mm_quick_request", {}), true, 62, 22)
	if is_instance_valid(_lobby_offer_button):
		_lobby_offer_button.disabled = not _lobby_has_snapshot or qstatus != ""

func _quick_reply(accepted: bool) -> void:
	var invite_id: String = str(_quick_state.get("id", ""))
	if not invite_id.is_empty():
		_quick_call("mm_quick_reply_coins", {"p_invite": invite_id, "p_accept": accepted, "p_amount": int(_quick_state.get("entry_coins", 0))})

func _quick_call(rpc_name: String, args: Dictionary) -> void:
	if not _on_lobby_page():
		return
	var generation: int = _lobby_generation
	if not await _take_lobby_action(generation):
		return
	var result: Dictionary = await PlayerProfile.online.quick_action(PlayerProfile.player_id, rpc_name, args)
	_lobby_request_busy = false
	if not _on_lobby_page() or generation != _lobby_generation:
		return
	if result.get("ok", false):
		_apply_lobby_result(result)
	else:
		_lobby_status.text = str(result.get("error", "Match request failed."))
		message(_lobby_status.text)

func _apply_lobby_result(result: Dictionary) -> void:
	if result.get("busy", false):
		return
	if not result.get("ok", false):
		# Never display stale players as currently online after a failed refresh.
		_wallet_coins = -1
		_lobby_rows.clear()
		_lobby_deadlines.clear()
		_quick_state = {}
		_lobby_has_snapshot = false
		_render_lobby()
		_render_quick_panel()
		_lobby_status.text = str(result.get("error", "Online lobby unavailable.")) + "\nRetrying automatically."
		_lobby_status.add_theme_color_override("font_color", Color("#FFB0A6"))
		return
	if _open_match_from_result(result):
		return
	var new_balance: int = int(result.get("wallet_coins", -1)) if result.get("wallet_coins") != null else -1
	var balance_changed: bool = new_balance != _wallet_coins
	_wallet_coins = new_balance
	var incoming: Array = _normalize_lobby_rows(result.get("players", []))
	var incoming_quick: Dictionary = result.get("quick", {})
	var changed: bool = not _lobby_has_snapshot or incoming != _lobby_rows
	var quick_changed: bool = not _lobby_has_snapshot or incoming_quick != _quick_state
	_lobby_rows = incoming
	_quick_state = incoming_quick
	_lobby_has_snapshot = true
	if changed:
		_render_lobby()
	if quick_changed or balance_changed:
		_render_quick_panel()
	_lobby_offer_button.disabled = not _quick_state.is_empty()
	_lobby_status.text = ("Your offer is live • 5-second listing" if _lobby_has_offer else "Connected • Live player list") + (" • %d coins" % _wallet_coins if _wallet_coins >= 0 else "")
	_lobby_status.add_theme_color_override("font_color", Color("#79DDA6"))

func _lobby_search_changed(_value: String) -> void:
	if _on_lobby_page():
		_render_lobby()

func _render_lobby() -> void:
	if not _on_lobby_page():
		return
	for child in _lobby_list.get_children():
		_lobby_list.remove_child(child)
		child.queue_free()
	_lobby_has_offer = false
	var other_count: int = 0
	var visible_count: int = 0
	var query_text: String = _lobby_search.text.strip_edges().to_lower()
	# Maintain server newest-first order for live offers, even after local expiry.
	var sorted_rows: Array = _lobby_rows.duplicate()
	sorted_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ao: bool = bool(a.get("has_offer", false))
		var bo: bool = bool(b.get("has_offer", false))
		if ao != bo:
			return ao
		if ao:
			return str(a.get("offer_created_at", "")) > str(b.get("offer_created_at", ""))
		return str(a.get("username", "")).nocasecmp_to(str(b.get("username", ""))) < 0
	)
	for item: Variant in sorted_rows:
		if not item is Dictionary:
			continue
		var player: Dictionary = item
		if bool(player.get("is_self", false)):
			_lobby_has_offer = bool(player.get("has_offer", false))
			continue
		other_count += 1
		var name_text: String = str(player.get("username", ""))
		var country_text: String = str(player.get("country", ""))
		if not query_text.is_empty() and not name_text.to_lower().contains(query_text) and not country_text.to_lower().contains(query_text):
			continue
		visible_count += 1
		_add_online_player(player)
	_lobby_count.text = "%d online" % other_count if _lobby_has_snapshot else "Online players"
	_lobby_offer_button.text = "Cancel game offer" if _lobby_has_offer else "+ New game"
	_lobby_offer_button.disabled = not _lobby_has_snapshot or _lobby_request_busy or not _quick_state.is_empty()
	if visible_count == 0:
		var empty := card(_lobby_list)
		var empty_title := label_text("No other players online" if query_text.is_empty() else "No matching players", 25, IVORY)
		if not _lobby_has_snapshot:
			empty_title.text = "Waiting for server data"
		empty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(empty_title)
		var subtitle := label_text("Open the game on another device with a different guest profile to test the live list." if _lobby_has_snapshot and query_text.is_empty() else ("Try a different search." if _lobby_has_snapshot else "The lobby will refresh when the connection is available."), 20, MUTED)
		subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(subtitle)

func _add_online_player(player: Dictionary) -> void:
	var panel := PanelContainer.new()
	var border: Color = GOLD if bool(player.get("has_offer", false)) else Color("#496778")
	var skin := style(Color("#102839"), border, 24)
	skin.shadow_color = Color(0, 0, 0, 0.28)
	skin.shadow_size = 4
	skin.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", skin)
	_lobby_list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var profile_button := Button.new()
	profile_button.flat = true
	profile_button.clip_contents = true
	profile_button.custom_minimum_size = Vector2(0, 104)
	profile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_button.focus_mode = Control.FOCUS_NONE
	profile_button.tooltip_text = "Challenge player"
	row.add_child(profile_button)
	var profile_content := HBoxContainer.new()
	profile_content.add_theme_constant_override("separation", 12)
	profile_button.add_child(profile_content)
	profile_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var portrait := avatar_view(int(player.get("avatar_id", 0)), 88.0)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile_content.add_child(portrait)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 5)
	profile_content.add_child(info)
	var player_name := label_text(str(player.get("username", "Player")), 26, IVORY)
	player_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	player_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(player_name)
	var country_row := HBoxContainer.new()
	country_row.add_theme_constant_override("separation", 7)
	info.add_child(country_row)
	var country_name: String = str(player.get("country", ""))
	var flag: Texture2D = flag_texture(country_name)
	if flag != null:
		country_row.add_child(picture(flag, Vector2(34, 26)))
	var country_label := label_text(country_name, 19, MUTED)
	country_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	country_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	country_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	country_row.add_child(country_label)
	var in_match: bool = bool(player.get("in_match", false))
	var offered: bool = bool(player.get("has_offer", false)) and not in_match
	var available_text := label_text("In match" if in_match else ("Public game offered" if offered else "Online"), 18, GOLD if in_match else Color("#79DDA6"))
	available_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	available_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(available_text)
	_ignore_profile_mouse(profile_content)
	profile_button.disabled = in_match
	profile_button.pressed.connect(_challenge_player.bind(player))
	if offered:
		var entry: int = int(player.get("entry_coins", 0))
		var join_button := action(row, "Play • Free" if entry == 0 else "Play • %d" % entry, _join_public_offer.bind(str(player.get("player_id", "")), str(player.get("offer_created_at", "")), entry), true, 60, 21)
		join_button.custom_minimum_size.x = 142
		join_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		join_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _ignore_profile_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_profile_mouse(child)

func _open_match_from_result(result: Dictionary) -> bool:
	var match_data: Variant = result.get("match")
	if not match_data is Dictionary or str(match_data.get("id", "")).is_empty():
		return false
	PlayerProfile.online.active_match_id = str(match_data["id"])
	PlayerProfile.online.match_seed = match_data
	go("res://scenes/OnlineGameBoard.tscn")
	return true

func _join_public_offer(host_id: String, created_at: String, entry: int) -> void:
	if host_id.is_empty() or created_at.is_empty() or not _on_lobby_page():
		return
	if entry > 0 and _wallet_coins < entry:
		message("Not enough coins")
		return
	var generation: int = _lobby_generation
	if not await _take_lobby_action(generation):
		return
	_lobby_status.text = "Joining public match..."
	var result: Dictionary = await PlayerProfile.online.match_rpc(PlayerProfile.player_id, "mm_join_offer_coins", {"p_host": host_id, "p_offer_created_at": created_at, "p_amount": entry})
	_lobby_request_busy = false
	if not _on_lobby_page() or generation != _lobby_generation:
		return
	if result.get("ok", false) and _open_match_from_result({"match": result.get("data")}):
		return
	_lobby_status.text = str(result.get("error", "Unable to join. Refreshing offers."))
	message(_lobby_status.text)
	_poll_lobby.call_deferred(true)

class PresenceDot extends Control:
	func _ready() -> void:
		resized.connect(queue_redraw)
	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center, 10.0, Color("#235A47"), true, -1.0, true)
		draw_circle(center, 6.0, Color("#79DDA6"), true, -1.0, true)


# ============================================================
# GLOBAL TOP 100 -- server-authoritative, no fabricated results.
# ============================================================
func _build_rankings() -> void:
	_rank_period = "all_time"
	_rank_snapshot = {}
	_rank_status = label_text("Connecting to rankings...", 18, MUTED)
	_rank_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var head := HBoxContainer.new()
	body.add_child(head)
	_rank_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_rank_status)
	var refresh := action(head, "Refresh", _refresh_rankings, false, 46, 18)
	refresh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rank_content = VBoxContainer.new()
	_rank_content.add_theme_constant_override("separation", 10)
	body.add_child(_rank_content)
	_render_rankings()
	if PlayerProfile.online_guest_id().is_empty():
		_rank_status.text = "Connect online to load real rankings."
		action(body, "CONNECT ONLINE", func(): show_tab("Game", "online"), true, 64, 22)
		return
	var refresh_timer := Timer.new()
	refresh_timer.wait_time = 15.0
	refresh_timer.timeout.connect(_refresh_rankings)
	root.add_child(refresh_timer)
	refresh_timer.start()
	_refresh_rankings.call_deferred()

func _on_rankings() -> bool:
	return current == "Stats" and is_instance_valid(_rank_content) and is_instance_valid(_rank_status)

func _refresh_rankings() -> void:
	if not _on_rankings() or _rank_busy or PlayerProfile.online_guest_id().is_empty():
		return
	if PlayerProfile.online.busy:
		return
	_rank_busy = true
	var generation: int = _lobby_generation
	var result: Dictionary = await PlayerProfile.online.leaderboard_snapshot(PlayerProfile.player_id)
	_rank_busy = false
	if not _on_rankings() or generation != _lobby_generation:
		return
	if not result.get("ok", false):
		_rank_status.text = str(result.get("error", "Rankings unavailable.")) + (" • Last loaded data" if not _rank_snapshot.is_empty() else "")
		_rank_status.add_theme_color_override("font_color", Color("#FFB0A6"))
		return
	var incoming: Dictionary = result.get("snapshot", {})
	var changed: bool = _rank_visible_data(incoming) != _rank_visible_data(_rank_snapshot)
	_rank_snapshot = incoming
	_rank_status.text = "Rankings • Updated from server"
	_rank_status.add_theme_color_override("font_color", Color("#79DDA6"))
	if changed:
		_render_rankings(true)

func _rank_panel(parent: Control, fill: Color = Color("#09242D"), border_color: Color = GOLD, radius: int = 16) -> VBoxContainer:
	var panel := PanelContainer.new()
	var s := style(fill, border_color, radius, 2)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", s)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	return column

func _rank_text(value: String, font_size: int, color: Color = IVORY, centered: bool = false) -> Label:
	var l := label_text(value, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _rank_art(path: String, minimum: Vector2) -> TextureRect:
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	return picture(tex, minimum)

func _rank_champion(parent: Control, title_text: String, kind: String, record: Variant) -> void:
	var selected: bool = _rank_period == kind
	var column := _rank_panel(parent, Color("#11343E") if selected else Color("#09242D"), Color("#FFE3A0") if selected else GOLD)
	column.add_child(_rank_text(title_text, 24, GOLD, true))
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(198, 198)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(frame)
	if record is Dictionary:
		var portrait: Control = avatar_view(int(record.get("avatar_id", 0)), 142)
		frame.add_child(portrait)
		portrait.position = Vector2(28, 31)
		portrait.size = Vector2(142, 142)
	else:
		var symbol := _rank_art("res://assets/v2/rewards/" + ("world_trophy.png" if kind == "monthly" else "weekly_trophy.png"), Vector2(116, 116))
		frame.add_child(symbol)
		symbol.position = Vector2(41, 44)
		symbol.size = Vector2(116, 116)
	var wreath := _rank_art("res://assets/v2/ranks/" + kind + "_frame.svg", Vector2.ZERO)
	frame.add_child(wreath)
	wreath.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if record is Dictionary:
		column.add_child(_rank_text(str(record.get("username", "")), 25, IVORY, true))
		var country_row := HBoxContainer.new()
		country_row.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(country_row)
		var country: String = str(record.get("country", ""))
		var flag := flag_texture(country)
		if flag != null:
			country_row.add_child(picture(flag, Vector2(28, 20)))
		var country_label := _rank_text(country, 16, MUTED, true)
		country_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		country_row.add_child(country_label)
		column.add_child(_rank_text("%s wins" % str(int(record.get("season_wins", 0))), 22, GOLD, true))
	else:
		column.add_child(_rank_text("Not loaded" if _rank_snapshot.is_empty() else "Not crowned yet", 21, IVORY, true))
		column.add_child(_rank_text("Awaiting server" if _rank_snapshot.is_empty() else "Awaiting tournament", 17, MUTED, true))
		column.add_child(_rank_text("—", 22, GOLD, true))
	column.add_child(_rank_text("Viewing rankings" if selected else "View rankings  ›", 17, GOLD, true))
	# A transparent native button covers the complete champion card.
	# The ScrollContainer still handles vertical touch drags.
	var hit := Button.new()
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.tooltip_text = "View " + kind + " rankings"
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hit.pressed.connect(func():
		AudioManager.play("tap")
		_rank_select_period(kind)
	)
	column.get_parent().add_child(hit)

func _rank_tier(stars: int) -> Array:
	if stars >= 50000: return ["Legend", Color("#FFD16A")]
	if stars >= 25000: return ["Grandmaster", Color("#F26369")]
	if stars >= 10000: return ["Master", Color("#B782F5")]
	if stars >= 5000: return ["Diamond", Color("#69B8FF")]
	if stars >= 3000: return ["Platinum", Color("#8DD6CE")]
	if stars >= 1500: return ["Gold", Color("#E5B953")]
	if stars >= 500: return ["Silver", Color("#C5CFDA")]
	return ["Bronze", Color("#D59A68")]

func _rank_position(position_number: int) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(66, 66)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if position_number >= 1 and position_number <= 3:
		var medals := ["gold", "silver", "bronze"]
		var medal := _rank_art("res://assets/v2/ranks/" + str(medals[position_number - 1]) + "_medal.svg", Vector2.ZERO)
		holder.add_child(medal)
		medal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ink := NAVY if position_number >= 1 and position_number <= 3 else IVORY
	var number := _rank_text(str(position_number), 27, ink, true)
	holder.add_child(number)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return holder

func _rank_separator(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("#31545C")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _rank_column_text(value: String, width: float, font_size: int, color: Color = IVORY) -> Label:
	var l := _rank_text(value, font_size, color, true)
	l.custom_minimum_size.x = width
	return l

func _rank_row(parent: Control, record: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 72
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	row.add_child(_rank_position(int(record.get("rank", 0))))
	row.add_child(avatar_view(int(record.get("avatar_id", 0)), 56))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 2)
	row.add_child(identity)
	identity.add_child(_rank_text(str(record.get("username", "")), 22))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 5)
	identity.add_child(meta)
	var flag := flag_texture(str(record.get("country", "")))
	if flag != null:
		meta.add_child(picture(flag, Vector2(25, 18)))
	var tier: Array = _rank_tier(int(record.get("lifetime_stars", record.get("stars", 0))))
	var badge := _rank_art("res://assets/v2/ranks/" + str(tier[0]).to_lower() + "_shield.svg", Vector2(19, 22))
	meta.add_child(badge)
	var tier_label := _rank_text(str(tier[0]), 15, tier[1])
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(tier_label)
	row.add_child(_rank_column_text(str(int(record.get("wins", 0))), 76, 22))
	row.add_child(_rank_column_text(str(int(record.get("stars", 0))), 106, 22, GOLD))

func _rank_period_data(snapshot: Dictionary) -> Dictionary:
	if _rank_period == "all_time":
		return {"players": snapshot.get("players", []), "my_rank": snapshot.get("my_rank"), "total": snapshot.get("total", 0)}
	var periods: Variant = snapshot.get("periods")
	if periods is Dictionary:
		var value: Variant = periods.get(_rank_period)
		if value is Dictionary:
			return value
	return {}

func _rank_visible_data(snapshot: Dictionary) -> Dictionary:
	return {"loaded": not snapshot.is_empty(), "weekly": snapshot.get("weekly"), "monthly": snapshot.get("monthly"), "list": _rank_period_data(snapshot)}

func _rank_select_period(period: String) -> void:
	if not _on_rankings() or period == _rank_period or period not in ["all_time", "weekly", "monthly"]:
		return
	_rank_period = period
	_render_rankings()

func _rank_restore_scroll(value: int, version: int, generation: int) -> void:
	# Wait for the ScrollContainer to recalculate its content height.
	await get_tree().process_frame
	if _on_rankings() and version == _rank_render_version and generation == _lobby_generation and is_instance_valid(_rank_scroll):
		_rank_scroll.scroll_vertical = value

func _render_rankings(preserve_scroll: bool = false) -> void:
	if not _on_rankings():
		return
	var offset: int = _rank_scroll.scroll_vertical if preserve_scroll and is_instance_valid(_rank_scroll) else 0
	_rank_render_version += 1
	for child in _rank_content.get_children():
		_rank_content.remove_child(child)
		child.queue_free()
	var champions := HBoxContainer.new()
	champions.add_theme_constant_override("separation", 10)
	_rank_content.add_child(champions)
	_rank_champion(champions, "Weekly Winner", "weekly", _rank_snapshot.get("weekly"))
	_rank_champion(champions, "Monthly Winner", "monthly", _rank_snapshot.get("monthly"))
	_rank_content.add_child(_rank_text("TOP 100 PLAYERS", 34, IVORY, true))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_rank_content.add_child(tabs)
	for choice: String in ["all_time", "weekly", "monthly"]:
		var caption: String = "All time" if choice == "all_time" else choice.capitalize()
		var filter_button := action(tabs, caption, _rank_select_period.bind(choice), _rank_period == choice, 48, 20)
		filter_button.size_flags_stretch_ratio = 1.0
	var data: Dictionary = _rank_period_data(_rank_snapshot)
	var period_caption: String = "ALL TIME • GLOBAL STARS"
	if _rank_period != "all_time":
		period_caption = ("THIS WEEK" if _rank_period == "weekly" else "THIS MONTH") + " • PERIOD STARS"
		if data.has("period_start"):
			period_caption += "  •  " + str(data["period_start"]) + " UTC"
	_rank_content.add_child(_rank_text(period_caption, 18, GOLD, true))
	# Put the player's own position above the long list so it remains easy to find.
	var own := _rank_panel(_rank_content, Color("#153139"))
	var own_title: String = "YOUR GLOBAL RANK" if _rank_period == "all_time" else ("YOUR WEEKLY RANK" if _rank_period == "weekly" else "YOUR MONTHLY RANK")
	own.add_child(_rank_text(own_title, 18, GOLD, true))
	var mine: Variant = data.get("my_rank")
	if mine is Dictionary:
		_rank_row(own, mine)
	else:
		var own_message: String = "Connect online to see your position"
		if not _rank_snapshot.is_empty():
			own_message = "Period rankings not available yet" if data.is_empty() else "Not ranked in this period yet"
		own.add_child(_rank_text(own_message, 18, MUTED, true))
	var table_box := _rank_panel(_rank_content, Color("#081F28"))
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 7)
	table_box.add_child(header)
	header.add_child(_rank_column_text("Rank", 66, 20, GOLD))
	var player_header := _rank_text("Player", 20, GOLD)
	player_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(player_header)
	header.add_child(_rank_column_text("Wins", 76, 20, GOLD))
	header.add_child(_rank_column_text("Stars", 106, 20, GOLD))
	_rank_separator(table_box)
	var records: Array = data.get("players", [])
	var count: int = mini(records.size(), 100)
	if count == 0:
		var empty_message: String = "No ranking data loaded"
		if not _rank_snapshot.is_empty():
			if _rank_period != "all_time" and data.is_empty():
				empty_message = "Run the period rankings SQL update"
			else:
				empty_message = "No ranked players yet" if _rank_period == "all_time" else "No verified matches this period yet"
		table_box.add_child(_rank_text(empty_message, 19, MUTED, true))
	else:
		for i in range(count):
			if records[i] is Dictionary:
				_rank_row(table_box, records[i])
				if i < count - 1:
					_rank_separator(table_box)
	_rank_content.add_child(_rank_text("Showing %d of %d ranked players" % [count, int(data.get("total", 0))], 18, MUTED, true))
	_rank_restore_scroll.call_deferred(offset, _rank_render_version, _lobby_generation)

func _photo_path(guest: String) -> String:
	return "user://portrait_" + guest.sha256_text() + ".png"

func _choose_photo(pencil: Button) -> void:
	pencil.disabled = true
	var local_id: String = PlayerProfile.player_id
	var result: Dictionary = await PlayerProfile.online.profile_photo_access(
		local_id, PlayerProfile.username, PlayerProfile.country, PlayerProfile.avatar_id
	)
	if not is_instance_valid(pencil) or not pencil.is_visible_in_tree() or pencil.is_queued_for_deletion():
		return
	pencil.disabled = false
	if local_id != PlayerProfile.player_id:
		return
	if not result.get("ok", false):
		message(str(result.get("error", "Could not verify Pro. Please retry.")))
		return
	if result.get("data") != true:
		_open_pro_offer()
		return
	var guest: String = PlayerProfile.online_guest_id()
	if guest.is_empty():
		message("Could not open your guest session. Please retry.")
		return
	var picker := FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.use_native_dialog = true
	picker.add_filter("*.png,*.jpg,*.jpeg,*.webp", "Profile photos", "image/*")
	add_child(picker)
	picker.file_selected.connect(_save_photo.bind(guest, picker), CONNECT_ONE_SHOT)
	picker.canceled.connect(picker.queue_free, CONNECT_ONE_SHOT)
	picker.popup_centered_ratio(0.8)

func _save_photo(path: String, guest: String, picker: FileDialog) -> void:
	picker.queue_free()
	if guest.is_empty() or guest != PlayerProfile.online_guest_id():
		return
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		message("Could not open that photo. Choose a PNG, JPEG, or WebP image.")
		return
	var side := mini(image.get_width(), image.get_height())
	var cropped := image.get_region(Rect2i((image.get_width() - side) >> 1, (image.get_height() - side) >> 1, side, side))
	cropped.resize(384, 384, Image.INTERPOLATE_LANCZOS)
	var destination := _photo_path(guest)
	var temp := destination + ".tmp"
	if cropped.save_png(temp) != OK or DirAccess.rename_absolute(temp, destination) != OK:
		message("Could not save the photo on this device.")
		return
	show_tab("Profile")

class LobbyLoadingArt extends Control:
	var phase := 0.0

	func _process(delta: float) -> void:
		phase = fmod(phase + delta * 4.0, TAU)
		queue_redraw()

	func _draw() -> void:
		var radius := minf(size.x * 0.39, size.y * 0.34)
		var center := Vector2(size.x * 0.5, size.y * 0.41)
		var gold := Color("#e5ad51")
		var directions := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
		for direction: Vector2 in directions:
			draw_line(center + direction * radius / 3, center + direction * radius, gold, 3, true)
		for level in range(1, 4):
			var r := radius * level / 3
			draw_rect(Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2), gold, false, 3, true)
			for direction: Vector2 in directions:
				for offset in [0.0, 1.0]:
					var point := center + (direction + direction.orthogonal() * float(offset)) * r
					draw_circle(point, 5, gold, true, -1, true)
					draw_circle(point - Vector2.ONE, 2.5, Color("#ffe6aa"), true, -1, true)
		for coord: Vector2 in [Vector2(0,-3), Vector2(3,0), Vector2(0,3), Vector2(-3,0), Vector2(-1,0), Vector2(1,0), Vector2(0,-1), Vector2(0,2)]:
			var point := center + coord * radius / 3
			var r := radius * 0.14
			var light := coord in [Vector2(3,0), Vector2(0,3), Vector2(-3,0), Vector2(0,-1)]
			draw_circle(point + Vector2(0,3), r, Color("#553713"), true, -1, true)
			draw_circle(point, r, gold, true, -1, true)
			draw_circle(point, r * 0.91, Color("#f1d49a") if light else Color("#102732"), true, -1, true)
			var crown := PackedVector2Array()
			for vertex: Vector2 in [Vector2(-0.58,-0.34),Vector2(-0.24,-0.05),Vector2(0,-0.48),Vector2(0.24,-0.05),Vector2(0.58,-0.34),Vector2(0.4,0.31),Vector2(-0.4,0.31)]:
				crown.append(point + vertex * r)
			draw_colored_polygon(crown, Color("#634421") if light else gold)
		var spinner := Vector2(size.x * 0.5, size.y * 0.90)
		for i in range(12):
			var angle := TAU * i / 12
			var intensity := (cos(angle - phase) + 1.0) * 0.5
			draw_circle(spinner + Vector2.from_angle(angle) * 24, 4.5, Color(gold, 0.12 + intensity * 0.88), true, -1, true)
