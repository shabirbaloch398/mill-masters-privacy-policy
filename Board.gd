extends Control

const GameplayHUD = preload("res://scripts/GameplayHUD.gd")
var _local_hud: Dictionary = {}
var _opponent_hud: Dictionary = {}
var _local_tray: Array[TextureRect] = []
var _opponent_tray: Array[TextureRect] = []
var _exit_button: Button
var _exit_dialog: GameplayHUD.LeaveMatchPopup
var _exit_after_result: bool = false
var _last_board: Array[int] = []
var _last_turn: int = -1
var _deadline_ms: int = 0
const INACTIVITY_MS: int = 180000

# ============================================================
# MILL MASTERS
# Shabir Interactive
# Game Board Controller
# Godot 4.7.2
# ============================================================

const EMPTY: int = 0
const P1: int = 1
const P2: int = 2

var board: Array[int] = []

var current_player: int = P1

var placed: Dictionary = {
	P1: 0,
	P2: 0
}

var remaining: Dictionary = {
	P1: 9,
	P2: 9
}

var selected: int = -1
var removal_mode: bool = false
var game_over: bool = false
var _drag_source: int = -1
var _drag_pointer: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _drag_start: Vector2 = Vector2.ZERO
const DRAG_THRESHOLD: float = 18.0


# ============================================================
# BOARD POSITIONS
# ============================================================

const POS: Array[Vector2] = [
	Vector2(0.10, 0.10),
	Vector2(0.50, 0.10),
	Vector2(0.90, 0.10),

	Vector2(0.23, 0.23),
	Vector2(0.50, 0.23),
	Vector2(0.77, 0.23),

	Vector2(0.36, 0.36),
	Vector2(0.50, 0.36),
	Vector2(0.64, 0.36),

	Vector2(0.10, 0.50),
	Vector2(0.23, 0.50),
	Vector2(0.36, 0.50),

	Vector2(0.64, 0.50),
	Vector2(0.77, 0.50),
	Vector2(0.90, 0.50),

	Vector2(0.36, 0.64),
	Vector2(0.50, 0.64),
	Vector2(0.64, 0.64),

	Vector2(0.23, 0.77),
	Vector2(0.50, 0.77),
	Vector2(0.77, 0.77),

	Vector2(0.10, 0.90),
	Vector2(0.50, 0.90),
	Vector2(0.90, 0.90)
]


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	board.resize(24)

	for i: int in range(24):
		board[i] = EMPTY

	current_player = P1
	selected = -1
	removal_mode = false
	game_over = false

	# Native HUD, original gameplay and input are unchanged.
	var local_name: String = PlayerProfile.username if not PlayerProfile.username.is_empty() else "Player 1"
	_local_hud = GameplayHUD.profile(self, Rect2(36, 1055, 648, 142), local_name, PlayerProfile.country, PlayerProfile.avatar_id, "player", "WHITE")
	var ai: bool = GameManager.mode == GameManager.MODE_AI
	_opponent_hud = GameplayHUD.profile(self, Rect2(36, 85, 648, 142), "Computer" if ai else "Player 2", "", 0, "computer" if ai else "guest", "DARK")
	_exit_button = GameplayHUD.exit_button(self)
	_exit_button.pressed.connect(_open_exit_dialog)
	_exit_dialog = GameplayHUD.exit_dialog(self, _forfeit)
	_create_piece_trays()
	resized.connect(queue_redraw)
	queue_redraw()
	_update_status()


func _art_offset() -> Vector2:
	return Vector2((size.x - 720.0) * 0.5, (size.y - 1280.0) * 0.5)

func _vertical_padding() -> float:
	return _art_offset().y

func _get_board_rect() -> Rect2:
	# Original 616x616 board and node geometry, centered in the new layout.
	return Rect2(Vector2(52.0, 300.0) + _art_offset(), Vector2(616.0, 616.0))


# ============================================================
# BOARD INDEX TO SCREEN POSITION
# ============================================================

func _get_screen_position(index: int) -> Vector2:
	var board_rect: Rect2 = _get_board_rect()

	var normalized_position: Vector2 = POS[index]

	var screen_position: Vector2 = (
		board_rect.position +
		Vector2(
			normalized_position.x * board_rect.size.x,
			normalized_position.y * board_rect.size.y
		)
	)

	return screen_position


# ============================================================
# DRAW BOARD
# ============================================================

func _draw() -> void:
	var rect: Rect2 = _get_board_rect()
	var wood: Texture2D = preload("res://assets/ui/gameplay/royal_wood_clean.png")
	# Original clean wood texture; all visible pieces are drawn from live board state.
	draw_texture_rect(wood, rect, false)
	draw_rect(rect, Color("f2c46f"), false, 5.0)
	draw_rect(rect.grow(-9.0), Color("4e2812"), false, 5.0)
	# Exact Nine Men's Morris geometry from the existing MorrisRules.MILLS.
	for mill_variant: Variant in MorrisRules.MILLS:
		var mill: Array = mill_variant
		var a: Vector2 = _get_screen_position(int(mill[0]))
		var b: Vector2 = _get_screen_position(int(mill[1]))
		var c: Vector2 = _get_screen_position(int(mill[2]))
		for segment: Array in [[a,b],[b,c]]:
			draw_line(segment[0], segment[1], Color("392010"), 11.0, true)
			draw_line(segment[0], segment[1], Color("e9bb66"), 5.0, true)
			draw_line(segment[0], segment[1], Color("fff0b8"), 1.2, true)
	for i: int in range(24):
		var p: Vector2 = _get_screen_position(i)
		# Antique-gold empty socket. Preserve exact logical node position.
		draw_circle(p + Vector2(1.5, 2.5), 12.0, Color(0.0, 0.0, 0.0, 0.48))
		draw_circle(p, 10.5, Color("7a451b"))
		draw_circle(p, 8.0, Color("e9b85d"))
		draw_circle(p - Vector2(1.5, 2.0), 2.5, Color("fff0bd"))
		if board[i] != EMPTY:
			# Original pieces are 173x120 and 167x120. Preserve their
			# proportions instead of stretching each into a square.
			var piece_texture: Texture2D = preload("res://assets/ui/pieces/piece_white.png") if board[i] == P1 else preload("res://assets/ui/pieces/piece_black.png")
			var tex_size: Vector2 = piece_texture.get_size()
			var piece_width: float = 72.0
			var piece_height: float = piece_width * tex_size.y / tex_size.x
			var piece_rect: Rect2 = Rect2(p.x - piece_width * 0.5, p.y - piece_height * 0.5 - 1.0, piece_width, piece_height)
			draw_circle(p + Vector2(1.0, 5.0), 33.0, Color(0.0, 0.0, 0.0, 0.30))
			draw_texture_rect(piece_texture, piece_rect, false)
		if selected == i:
			draw_circle(p, 39.0, Color(0.97, 0.72, 0.29, 0.13))
			draw_arc(p, 35.0, 0.0, TAU, 64, Color("fff1bb"), 4.0, true)
			draw_arc(p, 40.0, 0.0, TAU, 64, Color("b8893d"), 1.5, true)
		if removal_mode and board[i] == _get_opponent(current_player) and i in MorrisRules.removable_positions(board, _get_opponent(current_player)):
			draw_arc(p, 29.0, 0.0, TAU, 48, Color("ff8168"), 3.0, true)

	# Only show legal moves for the currently selected piece, never guesses.
	if selected >= 0 and not removal_mode and int(placed[current_player]) >= 9 and board[selected] == current_player:
		var destinations: Array = MorrisRules.legal_destinations(board, selected, int(remaining[current_player]))
		for destination_variant: Variant in destinations:
			var dest: Vector2 = _get_screen_position(int(destination_variant))
			draw_circle(dest, 29.0, Color(0.05, 0.82, 0.72, 0.15))
			draw_arc(dest, 24.0, 0.0, TAU, 48, Color("70ead5"), 3.0, true)
			draw_circle(dest, 9.0, Color("e8c780"))
			draw_circle(dest, 5.0, Color("fff4c9"))
	if _drag_active and _drag_source >= 0:
		var preview: Texture2D = preload("res://assets/ui/pieces/piece_white.png") if current_player == P1 else preload("res://assets/ui/pieces/piece_black.png")
		var aspect: float = preview.get_size().y / preview.get_size().x
		var preview_rect: Rect2 = Rect2(_drag_pointer - Vector2(38.0, 38.0 * aspect), Vector2(76.0, 76.0 * aspect))
		draw_circle(_drag_pointer, 34.0, Color(0.99, 0.78, 0.34, 0.22))
		draw_texture_rect(preview, preview_rect, false, Color(1.0, 1.0, 1.0, 0.82))


# ============================================================
# INPUT
# ============================================================

func _input(event: InputEvent) -> void:
	if _check_inactivity():
		return
	if game_over or (is_instance_valid(_exit_dialog) and _exit_dialog.visible) or (GameManager.mode == GameManager.MODE_AI and current_player == P2):
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed:
			_pointer_down(local)
		else:
			_pointer_up(local)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		_pointer_move(get_global_transform_with_canvas().affine_inverse() * drag.position)
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * mouse.position
			if mouse.pressed:
				_pointer_down(local)
			else:
				_pointer_up(local)
	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var motion: InputEventMouseMotion = event as InputEventMouseMotion
			_pointer_move(get_global_transform_with_canvas().affine_inverse() * motion.position)

func _pointer_down(local: Vector2) -> void:
	_drag_source = -1
	_drag_active = false
	_drag_start = local
	_drag_pointer = local
	var index: int = _nearest_position(local)
	if index < 0:
		return
	get_viewport().set_input_as_handled()
	# In movement phase, pressing an owned piece selects it and begins
	# a potential drag. A short tap still uses the original tap-to-move flow.
	if not removal_mode and int(placed[current_player]) >= 9 and board[index] == current_player:
		_drag_source = index
		selected = index
		queue_redraw()
		_update_status()
		return
	_handle_position(index)

func _pointer_move(local: Vector2) -> void:
	if _drag_source < 0:
		return
	_drag_pointer = local
	if local.distance_to(_drag_start) >= DRAG_THRESHOLD:
		_drag_active = true
	if _drag_active:
		get_viewport().set_input_as_handled()
		queue_redraw()

func _pointer_up(local: Vector2) -> void:
	if _drag_source < 0:
		return
	var source: int = _drag_source
	var was_dragging: bool = _drag_active
	_drag_source = -1
	_drag_active = false
	if not was_dragging:
		queue_redraw()
		return
	var destination: int = _nearest_position(local)
	if destination >= 0 and destination != source:
		var legal: Array = MorrisRules.legal_destinations(board, source, int(remaining[current_player]))
		if destination in legal:
			selected = source
			_handle_position(destination)
	queue_redraw()


# ============================================================
# FIND NEAREST BOARD POINT
# ============================================================

func _nearest_position(
	pointer_position: Vector2
) -> int:

	var best_index: int = -1
	var best_distance: float = 45.0

	for i: int in range(24):
		var board_point: Vector2 = (
			_get_screen_position(i)
		)

		var distance_to_point: float = (
			pointer_position.distance_to(
				board_point
			)
		)

		if distance_to_point < best_distance:
			best_distance = distance_to_point
			best_index = i

	return best_index


# ============================================================
# HANDLE BOARD POSITION
# ============================================================

func _handle_position(
	position_index: int
) -> void:

	if game_over:
		return

	var opponent: int = _get_opponent(
		current_player
	)


	# --------------------------------------------------------
	# REMOVE OPPONENT PIECE
	# --------------------------------------------------------

	if removal_mode:
		var removable: Array = (
			MorrisRules.removable_positions(
				board,
				opponent
			)
		)

		if position_index in removable:
			board[position_index] = EMPTY

			AudioManager.play("capture")
			AudioManager.vibrate(55)

			remaining[opponent] = (
				int(remaining[opponent]) - 1
			)

			removal_mode = false

			if int(remaining[opponent]) < 3:
				_finish(current_player)

			else:
				_next_turn()

		queue_redraw()
		_update_status()

		return


	# --------------------------------------------------------
	# PLACEMENT PHASE
	# --------------------------------------------------------

	if int(placed[current_player]) < 9:
		if board[position_index] != EMPTY:
			return

		board[position_index] = current_player

		AudioManager.play("place")
		AudioManager.vibrate(22)

		placed[current_player] = (
			int(placed[current_player]) + 1
		)

		if MorrisRules.is_mill(
			board,
			position_index,
			current_player
		):
			removal_mode = true

			AudioManager.play("mill")
			AudioManager.vibrate(80)

		else:
			_next_turn()

		queue_redraw()
		_update_status()

		return


	# --------------------------------------------------------
	# MOVEMENT PHASE
	# --------------------------------------------------------

	if selected < 0:
		if board[position_index] == current_player:
			selected = position_index

			queue_redraw()
			_update_status()

		return


	if position_index == selected:
		selected = -1

		queue_redraw()
		_update_status()

		return


	if board[position_index] == current_player:
		selected = position_index

		queue_redraw()
		_update_status()

		return


	var legal_moves: Array = (
		MorrisRules.legal_destinations(
			board,
			selected,
			int(remaining[current_player])
		)
	)

	if position_index not in legal_moves:
		return


	var old_position: int = selected

	board[position_index] = current_player
	board[old_position] = EMPTY

	AudioManager.play("move")

	selected = -1


	if MorrisRules.is_mill(
		board,
		position_index,
		current_player
	):
		removal_mode = true

		AudioManager.play("mill")
		AudioManager.vibrate(80)

	else:
		_next_turn()


	queue_redraw()
	_update_status()


# ============================================================
# NEXT TURN
# ============================================================

func _next_turn() -> void:
	current_player = _get_opponent(
		current_player
	)

	selected = -1

	_update_status()


	if int(placed[current_player]) >= 9:
		if not _player_has_legal_move(
			current_player
		):
			_finish(
				_get_opponent(
					current_player
				)
			)

			return


	if (
		GameManager.mode == GameManager.MODE_AI
		and current_player == P2
		and not game_over
	):
		$AITimer.start()


# ============================================================
# GET OPPONENT
# ============================================================

func _get_opponent(
	player: int
) -> int:

	if player == P1:
		return P2

	return P1


# ============================================================
# PLAYER HAS LEGAL MOVE
# ============================================================

func _player_has_legal_move(
	player: int
) -> bool:

	var piece_count: int = int(
		remaining[player]
	)


	if piece_count == 3:
		for i: int in range(24):
			if board[i] == EMPTY:
				return true

		return false


	for i: int in range(24):
		if board[i] != player:
			continue

		var destinations: Array = (
			MorrisRules.legal_destinations(
				board,
				i,
				piece_count
			)
		)

		if not destinations.is_empty():
			return true


	return false


# ============================================================
# STATUS
# ============================================================

func _update_status() -> void:
	if not game_over and (_last_board != board or _last_turn != current_player):
		_last_board = board.duplicate()
		_last_turn = current_player
		_deadline_ms = Time.get_ticks_msec() + INACTIVITY_MS
	_refresh_hud()

	if game_over:
		return


	if removal_mode:
		if current_player == P1:
			$Status.text = (
				"MILL! Remove an opponent piece"
			)

		else:
			if GameManager.mode == GameManager.MODE_AI:
				$Status.text = (
					"Computer formed a MILL"
				)

			else:
				$Status.text = (
					"Player 2 formed a MILL"
				)

		return


	var player_name: String

	if current_player == P1:
		player_name = "Your"

	else:
		if GameManager.mode == GameManager.MODE_AI:
			player_name = "Computer"

		else:
			player_name = "Player 2"


	if int(placed[current_player]) < 9:
		$Status.text = (
			player_name +
			" turn • Place a piece"
		)

	elif int(remaining[current_player]) == 3:
		$Status.text = (
			player_name +
			" turn • Flying phase"
		)

	else:
		$Status.text = (
			player_name +
			" turn • Move a piece"
		)


# ============================================================
# FINISH GAME
# ============================================================


func _finish(winner: int) -> void:
	if game_over:
		return
	game_over = true
	$AITimer.stop()
	if is_instance_valid(_exit_button):
		_exit_button.hide()
	if is_instance_valid(_exit_dialog):
		_exit_dialog.hide()
	_refresh_hud()

	if winner == P1:
		AudioManager.play("victory")
	else:
		AudioManager.play("defeat")

	AudioManager.vibrate(120)
	selected = -1
	removal_mode = false

	if winner == P1:
		if GameManager.mode == GameManager.MODE_AI:
			$Status.text = "YOU WIN!"
		else:
			$Status.text = "PLAYER 1 WINS!"
	else:
		if GameManager.mode == GameManager.MODE_AI:
			$Status.text = "COMPUTER WINS!"
		else:
			$Status.text = "PLAYER 2 WINS!"

	queue_redraw()

	var ad_manager: Node = get_node_or_null("/root/AdManager")

	if ad_manager == null:
		_show_result(winner)
		return

	if not ad_manager.has_signal("ad_finished") or not ad_manager.has_method("show_match_end_ad"):
		_show_result(winner)
		return

	var callback: Callable = Callable(self, "_on_match_ad_finished").bind(winner)
	ad_manager.connect("ad_finished", callback, CONNECT_ONE_SHOT)
	ad_manager.call("show_match_end_ad")


func _on_match_ad_finished(winner: int) -> void:
	if is_inside_tree():
		_show_result(winner)



# ============================================================
# COMPUTER TURN
# ============================================================

func _on_ai_timer_timeout() -> void:
	if _check_inactivity():
		return
	if game_over:
		return

	if current_player != P2:
		return

	if GameManager.mode != GameManager.MODE_AI:
		return


	# --------------------------------------------------------
	# COMPUTER CAPTURE
	# --------------------------------------------------------

	if removal_mode:
		var removable: Array = (
			MorrisRules.removable_positions(
				board,
				P1
			)
		)

		if not removable.is_empty():
			var remove_position: int = (
				_choose_ai_capture(
					removable
				)
			)

			_handle_position(
				remove_position
			)

		return


	# --------------------------------------------------------
	# COMPUTER PLACEMENT
	# --------------------------------------------------------

	if int(placed[P2]) < 9:
		var empty_positions: Array[int] = []

		for i: int in range(24):
			if board[i] == EMPTY:
				empty_positions.append(i)


		if empty_positions.is_empty():
			return


		var placement_position: int = (
			_choose_ai_placement(
				empty_positions
			)
		)

		_handle_position(
			placement_position
		)

		# If the computer just formed a mill, current_player remains P2
		# and removal_mode is true. Schedule the computer's own capture
		# instead of waiting for human input.
		if (
			not game_over
			and current_player == P2
			and removal_mode
		):
			$AITimer.start()

		return


	# --------------------------------------------------------
	# COMPUTER MOVEMENT
	# --------------------------------------------------------

	var possible_moves: Array = []


	for i: int in range(24):
		if board[i] != P2:
			continue

		var destinations: Array = (
			MorrisRules.legal_destinations(
				board,
				i,
				int(remaining[P2])
			)
		)

		for destination_variant: Variant in destinations:
			var destination: int = int(
				destination_variant
			)

			possible_moves.append(
				[i, destination]
			)


	if possible_moves.is_empty():
		_finish(P1)
		return


	var chosen_move: Array = (
		_choose_ai_move(
			possible_moves
		)
	)

	var from_position: int = int(
		chosen_move[0]
	)

	var destination_position: int = int(
		chosen_move[1]
	)

	selected = from_position

	_handle_position(
		destination_position
	)

	# A movement can also form a mill. Keep the board locked and
	# schedule the AI capture as the next computer action.
	if (
		not game_over
		and current_player == P2
		and removal_mode
	):
		$AITimer.start()


# ============================================================
# AI PLACEMENT
# ============================================================

func _choose_ai_placement(
	empty_positions: Array[int]
) -> int:

	# --------------------------------------------------------
	# PRIORITY 1
	# ALWAYS COMPLETE AN IMMEDIATE MILL.
	# Even Easy must understand this.
	# --------------------------------------------------------

	var mill_positions: Array[int] = []


	for board_pos: int in empty_positions:
		if _placement_forms_mill(
			board_pos,
			P2
		):
			mill_positions.append(
				board_pos
			)


	if not mill_positions.is_empty():
		return _choose_best_placement(
			mill_positions
		)


	# --------------------------------------------------------
	# PRIORITY 2
	# BLOCK AN IMMEDIATE PLAYER MILL.
	# --------------------------------------------------------

	var blocking_positions: Array[int] = []


	for board_pos: int in empty_positions:
		if _placement_forms_mill(
			board_pos,
			P1
		):
			blocking_positions.append(
				board_pos
			)


	if not blocking_positions.is_empty():

		# Easy normally blocks but is allowed occasional
		# mistakes so it remains the easiest difficulty.
		if (
			GameManager.difficulty
			==
			GameManager.DIFFICULTY_EASY
		):
			if randf() <= 0.90:
				return _choose_best_placement(
					blocking_positions
				)

		else:
			# Medium and Hard never intentionally ignore
			# an immediate mill threat.
			return _choose_best_placement(
				blocking_positions
			)


	# --------------------------------------------------------
	# EASY
	# Strategic enough to look human, but still beatable.
	# --------------------------------------------------------

	if (
		GameManager.difficulty
		==
		GameManager.DIFFICULTY_EASY
	):
		var easy_candidates: Array[int] = []
		var best_easy_score: float = -999999.0


		for board_pos: int in empty_positions:
			var score: float = (
				_ai_placement_score(
					board_pos,
					false
				)
			)

			score += randf_range(
				-7.0,
				7.0
			)


			if score > best_easy_score + 0.01:
				best_easy_score = score

				easy_candidates.clear()

				easy_candidates.append(
					board_pos
				)

			elif absf(
				score - best_easy_score
			) <= 0.01:
				easy_candidates.append(
					board_pos
				)


		if not easy_candidates.is_empty():
			return easy_candidates[
				randi_range(
					0,
					easy_candidates.size() - 1
				)
			]


	# --------------------------------------------------------
	# MEDIUM / HARD
	# --------------------------------------------------------

	return _choose_best_placement(
		empty_positions
	)


# ============================================================
# CHOOSE BEST PLACEMENT
# ============================================================

func _choose_best_placement(
	candidates: Array[int]
) -> int:

	var best_score: float = -999999.0
	var best_positions: Array[int] = []


	for board_pos: int in candidates:
		var use_hard_evaluation: bool = (
			GameManager.difficulty
			==
			GameManager.DIFFICULTY_HARD
		)

		var score: float = (
			_ai_placement_score(
				board_pos,
				use_hard_evaluation
			)
		)


		if (
			GameManager.difficulty
			==
			GameManager.DIFFICULTY_MEDIUM
		):
			score += randf_range(
				-1.5,
				1.5
			)


		if score > best_score + 0.01:
			best_score = score

			best_positions.clear()

			best_positions.append(
				board_pos
			)

		elif absf(
			score - best_score
		) <= 0.01:
			best_positions.append(
				board_pos
			)


	if best_positions.is_empty():
		return candidates[
			randi_range(
				0,
				candidates.size() - 1
			)
		]


	return best_positions[
		randi_range(
			0,
			best_positions.size() - 1
		)
	]


# ============================================================
# AI PLACEMENT SCORE
# ============================================================

func _ai_placement_score(
	board_pos: int,
	hard_evaluation: bool
) -> float:

	var score: float = 0.0


	# More connected points are generally stronger.
	score += float(
		MorrisRules.ADJACENCY[
			board_pos
		].size()
	) * 2.5


	# --------------------------------------------------------
	# OFFENSIVE VALUE
	# --------------------------------------------------------

	board[board_pos] = P2

	score += float(
		_count_open_mill_threats(P2)
	) * 8.0

	score += float(
		_count_completed_mills(P2)
	) * 28.0


	if hard_evaluation:
		score += float(
			_count_double_threat_points(P2)
		) * 14.0


	board[board_pos] = EMPTY


	# --------------------------------------------------------
	# DEFENSIVE VALUE
	# How valuable would this point have been to P1?
	# --------------------------------------------------------

	board[board_pos] = P1

	score += float(
		_count_open_mill_threats(P1)
	) * 4.5

	board[board_pos] = EMPTY


	return score


# ============================================================
# DOES PLACEMENT FORM MILL?
# ============================================================

func _placement_forms_mill(
	board_pos: int,
	player: int
) -> bool:

	if board[board_pos] != EMPTY:
		return false


	board[board_pos] = player


	var creates_mill: bool = (
		MorrisRules.is_mill(
			board,
			board_pos,
			player
		)
	)


	board[board_pos] = EMPTY


	return creates_mill


# ============================================================
# AI MOVEMENT
# ============================================================

func _choose_ai_move(
	possible_moves: Array
) -> Array:

	# --------------------------------------------------------
	# PRIORITY 1
	# COMPLETE MILL
	# --------------------------------------------------------

	var mill_moves: Array = []


	for move_variant: Variant in possible_moves:
		var move: Array = move_variant

		var from_pos: int = int(
			move[0]
		)

		var destination_pos: int = int(
			move[1]
		)


		if _move_forms_mill(
			from_pos,
			destination_pos,
			P2
		):
			mill_moves.append(
				move
			)


	if not mill_moves.is_empty():
		return _choose_best_move(
			mill_moves
		)


	# --------------------------------------------------------
	# PRIORITY 2
	# BLOCK PLAYER'S IMMEDIATE MILL DESTINATIONS
	# --------------------------------------------------------

	var player_threats: Array[int] = (
		_immediate_mill_destinations(
			P1
		)
	)

	var blocking_moves: Array = []


	for move_variant: Variant in possible_moves:
		var move: Array = move_variant

		var destination_pos: int = int(
			move[1]
		)

		if destination_pos in player_threats:
			blocking_moves.append(
				move
			)


	if not blocking_moves.is_empty():

		if (
			GameManager.difficulty
			==
			GameManager.DIFFICULTY_EASY
		):
			if randf() <= 0.88:
				return _choose_best_move(
					blocking_moves
				)

		else:
			return _choose_best_move(
				blocking_moves
			)


	# --------------------------------------------------------
	# EASY
	# --------------------------------------------------------

	if (
		GameManager.difficulty
		==
		GameManager.DIFFICULTY_EASY
	):
		# Easy evaluates moves but receives large random
		# variation so it remains beatable.
		var easy_best_score: float = -999999.0
		var easy_moves: Array = []


		for move_variant: Variant in possible_moves:
			var move: Array = move_variant

			var from_pos: int = int(
				move[0]
			)

			var destination_pos: int = int(
				move[1]
			)

			var score: float = (
				_ai_move_score(
					from_pos,
					destination_pos
				)
			)

			score += randf_range(
				-12.0,
				12.0
			)


			if score > easy_best_score + 0.01:
				easy_best_score = score

				easy_moves.clear()

				easy_moves.append(
					move
				)

			elif absf(
				score - easy_best_score
			) <= 0.01:
				easy_moves.append(
					move
				)


		if not easy_moves.is_empty():
			return easy_moves[
				randi_range(
					0,
					easy_moves.size() - 1
				)
			]


	# --------------------------------------------------------
	# MEDIUM / HARD
	# --------------------------------------------------------

	return _choose_best_move(
		possible_moves
	)


# ============================================================
# CHOOSE BEST MOVE
# ============================================================

func _choose_best_move(
	candidates: Array
) -> Array:

	var best_score: float = -999999.0
	var best_moves: Array = []


	for move_variant: Variant in candidates:
		var move: Array = move_variant

		var from_pos: int = int(
			move[0]
		)

		var destination_pos: int = int(
			move[1]
		)

		var score: float = (
			_ai_move_score(
				from_pos,
				destination_pos
			)
		)


		if (
			GameManager.difficulty
			==
			GameManager.DIFFICULTY_MEDIUM
		):
			score += randf_range(
				-2.0,
				2.0
			)


		if score > best_score + 0.01:
			best_score = score

			best_moves.clear()

			best_moves.append(
				move
			)

		elif absf(
			score - best_score
		) <= 0.01:
			best_moves.append(
				move
			)


	if best_moves.is_empty():
		return candidates[
			randi_range(
				0,
				candidates.size() - 1
			)
		]


	return best_moves[
		randi_range(
			0,
			best_moves.size() - 1
		)
	]


# ============================================================
# AI MOVE SCORE
# ============================================================

func _ai_move_score(
	from_pos: int,
	destination_pos: int
) -> float:

	var score: float = 0.0

	var was_mill: bool = (
		MorrisRules.is_mill(
			board,
			from_pos,
			P2
		)
	)


	# Simulate.
	board[from_pos] = EMPTY
	board[destination_pos] = P2


	if MorrisRules.is_mill(
		board,
		destination_pos,
		P2
	):
		score += 1000.0


	score += float(
		_count_open_mill_threats(P2)
	) * 12.0


	score -= float(
		_count_open_mill_threats(P1)
	) * 10.0


	score += float(
		_count_mobility(P2)
	) * 1.5


	score -= float(
		_count_mobility(P1)
	) * 0.8


	score += float(
		MorrisRules.ADJACENCY[
			destination_pos
		].size()
	) * 1.5


	if (
		GameManager.difficulty
		==
		GameManager.DIFFICULTY_HARD
	):
		score += float(
			_count_double_threat_points(P2)
		) * 20.0


	# Restore.
	board[destination_pos] = EMPTY
	board[from_pos] = P2


	# Reward opening an existing mill if the piece can
	# potentially return later and recreate it.
	if was_mill:
		score += 5.0


	return score


# ============================================================
# MOVE FORMS MILL
# ============================================================

func _move_forms_mill(
	from_pos: int,
	destination_pos: int,
	player: int
) -> bool:

	if board[from_pos] != player:
		return false

	if board[destination_pos] != EMPTY:
		return false


	board[from_pos] = EMPTY
	board[destination_pos] = player


	var creates_mill: bool = (
		MorrisRules.is_mill(
			board,
			destination_pos,
			player
		)
	)


	board[destination_pos] = EMPTY
	board[from_pos] = player


	return creates_mill


# ============================================================
# IMMEDIATE MILL DESTINATIONS
# ============================================================

func _immediate_mill_destinations(
	player: int
) -> Array[int]:

	var result: Array[int] = []


	for board_pos: int in range(24):
		if board[board_pos] != EMPTY:
			continue


		board[board_pos] = player

		var creates_mill: bool = (
			MorrisRules.is_mill(
				board,
				board_pos,
				player
			)
		)

		board[board_pos] = EMPTY


		if creates_mill:
			result.append(
				board_pos
			)


	return result


# ============================================================
# COUNT COMPLETED MILLS
# ============================================================

func _count_completed_mills(
	player: int
) -> int:

	var total: int = 0


	for mill_variant: Variant in MorrisRules.MILLS:
		var mill: Array = mill_variant

		var a: int = int(mill[0])
		var b: int = int(mill[1])
		var c: int = int(mill[2])


		if (
			board[a] == player
			and board[b] == player
			and board[c] == player
		):
			total += 1


	return total


# ============================================================
# COUNT OPEN MILL THREATS
# ============================================================

func _count_open_mill_threats(
	player: int
) -> int:

	var total: int = 0


	for mill_variant: Variant in MorrisRules.MILLS:
		var mill: Array = mill_variant

		var player_count: int = 0
		var empty_count: int = 0


		for board_index_variant: Variant in mill:
			var board_index: int = int(
				board_index_variant
			)

			if board[board_index] == player:
				player_count += 1

			elif board[board_index] == EMPTY:
				empty_count += 1


		if (
			player_count == 2
			and empty_count == 1
		):
			total += 1


	return total


# ============================================================
# COUNT DOUBLE THREAT POINTS
# ============================================================

func _count_double_threat_points(
	player: int
) -> int:

	var total: int = 0


	for board_pos: int in range(24):
		if board[board_pos] != EMPTY:
			continue


		var mills_created: int = 0

		board[board_pos] = player


		for mill_variant: Variant in MorrisRules.MILLS:
			var mill: Array = mill_variant

			if board_pos not in mill:
				continue


			var complete: bool = true


			for board_index_variant: Variant in mill:
				var board_index: int = int(
					board_index_variant
				)

				if board[board_index] != player:
					complete = false
					break


			if complete:
				mills_created += 1


		board[board_pos] = EMPTY


		if mills_created >= 2:
			total += 1


	return total


# ============================================================
# COUNT MOBILITY
# ============================================================

func _count_mobility(
	player: int
) -> int:

	var piece_count: int = int(
		remaining[player]
	)

	var mobility: int = 0


	if piece_count == 3:
		var empty_count: int = 0

		for board_pos: int in range(24):
			if board[board_pos] == EMPTY:
				empty_count += 1

		for board_pos: int in range(24):
			if board[board_pos] == player:
				mobility += empty_count

		return mobility


	for board_pos: int in range(24):
		if board[board_pos] != player:
			continue

		var destinations: Array = (
			MorrisRules.legal_destinations(
				board,
				board_pos,
				piece_count
			)
		)

		mobility += destinations.size()


	return mobility


# ============================================================
# AI CAPTURE
# ============================================================

func _choose_ai_capture(
	removable: Array
) -> int:

	if removable.is_empty():
		return -1


	# Easy sometimes captures randomly.
	if (
		GameManager.difficulty
		==
		GameManager.DIFFICULTY_EASY
		and randf() < 0.35
	):
		return int(
			removable[
				randi_range(
					0,
					removable.size() - 1
				)
			]
		)


	var best_score: float = -999999.0

	var best_board_pos: int = int(
		removable[0]
	)


	for removable_variant: Variant in removable:
		var board_pos: int = int(
			removable_variant
		)

		var score: float = 0.0


		# More connected human pieces are valuable targets.
		score += float(
			MorrisRules.ADJACENCY[
				board_pos
			].size()
		) * 2.0


		# Reward removing a piece involved in an open
		# human mill threat.
		for mill_variant: Variant in MorrisRules.MILLS:
			var mill: Array = mill_variant

			if board_pos not in mill:
				continue


			var human_count: int = 0
			var empty_count: int = 0


			for board_index_variant: Variant in mill:
				var board_index: int = int(
					board_index_variant
				)

				if board[board_index] == P1:
					human_count += 1

				elif board[board_index] == EMPTY:
					empty_count += 1


			if (
				human_count == 2
				and empty_count == 1
			):
				score += 30.0


		if score > best_score:
			best_score = score
			best_board_pos = board_pos


	return best_board_pos


# ============================================================
# RESULT OVERLAY
# ============================================================

func _show_result(winner: int) -> void:
	if _exit_after_result:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
		return
	if has_node("RoyalResult"):
		return
	var shared := GameManager.mode != GameManager.MODE_AI
	var detail := ("Player 1 wins" if winner == P1 else "Player 2 wins") if shared else ""
	var overlay := preload("res://result_ui/RoyalResult.gd").new()
	overlay.name = "RoyalResult"
	add_child(overlay)
	overlay.present(shared or winner == P1, _on_back_pressed, detail)

func _create_piece_trays() -> void:
	_opponent_tray = GameplayHUD.create_tray(self, 244.0, P2)
	_local_tray = GameplayHUD.create_tray(self, 931.0, P1)

func _refresh_hud() -> void:
	GameplayHUD.update_tray(_local_tray, maxi(0, 9 - int(placed[P1])), P1)
	GameplayHUD.update_tray(_opponent_tray, maxi(0, 9 - int(placed[P2])), P2)
	if not _local_hud.is_empty():
		var turn: Label = _local_hud["turn"]
		turn.text = "WHITE • YOUR TURN" if current_player == P1 and not game_over else "WHITE"
		GameplayHUD.set_active(_local_hud, current_player == P1 and not game_over)
	if not _opponent_hud.is_empty():
		var turn: Label = _opponent_hud["turn"]
		turn.text = "DARK • THEIR TURN" if current_player == P2 and not game_over else "DARK"
		GameplayHUD.set_active(_opponent_hud, current_player == P2 and not game_over)

func _on_restart_pressed() -> void:
	AudioManager.play("tap")

	if has_node("AITimer"):
		$AITimer.stop()

	get_tree().reload_current_scene()


# ============================================================
# MAIN MENU
# ============================================================

func _on_back_pressed() -> void:
	AudioManager.play("tap")

	if has_node("AITimer"):
		$AITimer.stop()

	game_over = true
	selected = -1
	removal_mode = false

	get_tree().change_scene_to_file(
		"res://scenes/MainMenu.tscn"
	)


func _process(_delta: float) -> void:
	_check_inactivity()

func _check_inactivity() -> bool:
	if game_over or _deadline_ms == 0 or Time.get_ticks_msec() < _deadline_ms:
		return false
	_finish(_get_opponent(current_player))
	return true

func _open_exit_dialog() -> void:
	if game_over or _check_inactivity():
		return
	AudioManager.play("tap")
	_drag_source = -1
	_drag_active = false
	queue_redraw()
	_exit_dialog.popup_centered(Vector2i(510, 230))

func _forfeit(exit_after: bool) -> void:
	if game_over or _check_inactivity():
		return
	AudioManager.play("tap")
	_exit_after_result = exit_after
	var forfeiting_side: int = P1 if GameManager.mode == GameManager.MODE_AI else current_player
	_finish(_get_opponent(forfeiting_side))

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not game_over:
		get_viewport().set_input_as_handled()
		_open_exit_dialog()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(_exit_dialog) and not game_over:
		if _exit_dialog.visible:
			_exit_dialog.hide()
		else:
			_open_exit_dialog()
