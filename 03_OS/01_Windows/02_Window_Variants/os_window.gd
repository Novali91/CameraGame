class_name OSWindow
extends Control

# Change if margins change
const MARGIN_SIZE: int = 15

const LEFT: int = 1
const RIGHT: int = 2
const BOTTOM: int = 8
const TOP: int = 4

const HALF_CURSOR_SIZE: int = 12

@onready var _os_bar: OSBar = $Window/ResizeMargins/VBoxContainer/OSBar
@onready var _window: PanelContainer = $Window
@onready var _resize_margins: MarginContainer = $Window/ResizeMargins

## We should put these in a better place (probably in Desktop?)
@onready var _hori_cursor = preload("res://01_Assets/02_Icons/side_cursor.png")
@onready var _vert_cursor = preload("res://01_Assets/02_Icons/vertical_cursor.png")
@onready var _bl_cursor = preload("res://01_Assets/02_Icons/bottom_left_cursor.png")
@onready var _br_cursor = preload("res://01_Assets/02_Icons/bottom_right_cursor.png")
@onready var _default_cursor = preload("res://01_Assets/02_Icons/default_cursor.png")

var _reset_cursor: bool = false
var desktop: Desktop
var taskbar_icon: TaskbarIcon

var is_minimized: bool = false

var _is_maximized: bool = false

# For returning when unmaximizing
var _prev_size: Vector2
var _prev_pos: Vector2

var _prev_pos_min: Vector2

enum ResizeLocation {
	TOP,
	LEFT,
	RIGHT,
	BOTTOM,
	TOP_LEFT,
	TOP_RIGHT,
	BOTTOM_LEFT,
	BOTTOM_RIGHT,
	NONE
}

# If holding down on a side of the window to resize:
var _resizing: bool = false
var _cur_loc: ResizeLocation = ResizeLocation.NONE

var _last_mouse_pos: Vector2

# To resize:
# _check_resize: See if mouse is in any of the areas to start resizing

# If holding down on the top bar of window to drag:
var _dragging: bool = false

func _ready() -> void:
	_os_bar.close_pressed.connect(_close)
	_os_bar.minimize_pressed.connect(_minimize)
	_os_bar.maximize_pressed.connect(_maximize_pressed)
	_resize_margins.clicked.connect(_check_resize)
	_resize_margins.unclicked.connect(_unresize)
	_os_bar.clicked.connect(_bar_pressed)
	_os_bar.unclicked.connect(_bar_unpressed)
	_resize_margins.hovered.connect(_hover_resize_handles)
	_resize_margins.mouse_exited.connect(_unhover_resize_handles)
	pass


func _physics_process(delta: float) -> void:
	var delta_mouse_pos = get_global_mouse_position() - _last_mouse_pos
	if _resizing:
		_resize(delta_mouse_pos)
	elif _dragging:
		_drag(delta_mouse_pos)
		
	_last_mouse_pos = get_global_mouse_position()
	pass

func taskbar_icon_pressed() -> void:
	selected()
	
	if is_minimized:
		_unminimize()
	else:
		_minimize()
	pass

## For buttons in the top bar:
func _minimize() -> void:
	
	var tween: Tween = create_tween()
	
	_prev_pos_min = global_position
	
	tween.tween_property(self, "position", taskbar_icon.global_position+(0.2 * taskbar_icon.size), 0.15)
	tween.parallel().tween_property(self, "scale", Vector2(0.1, 0.1), 0.15)
	tween.parallel().tween_property(self, "visible", false, 0.3)
	
	is_minimized = true
	pass

func _unminimize() -> void:
	
	var tween: Tween = create_tween()
	
	visible = true
	is_minimized = false
	
	tween.tween_property(self, "position", _prev_pos_min, 0.15)
	tween.parallel().tween_property(self, "scale", Vector2(1, 1), 0.15)
	
	
	pass

func _maximize_pressed() -> void:
	if _is_maximized: 
		_unmaximize(true)
	
	else:
		_maximize()

func _maximize() -> void:
	_prev_pos = global_position
	_prev_size = size
	
	# Parallel tween to make it big
	
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", Vector2.ZERO, 0.15)
	tween.parallel().tween_property(self, "size", GameInfo.SCREEN_SIZE, 0.15)
	
	selected()
	
	# Change sprite of maximize button
	_os_bar.set_unmax_sprite()
	
	_is_maximized = true
	
	pass

func _unmaximize(from_button: bool) -> void:
	
	# Parallel tween to set size and pos to prev size and prev pos
	if from_button:
		var tween: Tween = create_tween()
		tween.tween_property(self, "position", _prev_pos, 0.15)
		tween.parallel().tween_property(self, "size", _prev_size, 0.15)
	
	selected()
	
	_is_maximized = false
	
	# Change sprite of maximize button
	_os_bar.set_max_sprite()
	

func _close() -> void:
	desktop.window_closed(self)
	queue_free()
	pass

func _check_resize(pos: Vector2) -> void:
	var loc: ResizeLocation = _calculate_resize(pos)
	
	if loc == ResizeLocation.NONE:
		return
	
	_cur_loc = loc
	_resizing = true
	
	if _is_maximized:
		_unmaximize(false)
	
	## Change cursor?
	
	pass

func _unresize() -> void:
	_resizing = false
	_cur_loc = ResizeLocation.NONE
	
	if _reset_cursor:
		if _hover_resize_handles(get_global_mouse_position()):
			_reset_cursor = false
	
	## Change cursor?
	
	pass
## For resizing:
func _calculate_resize(pos: Vector2) -> ResizeLocation:
	## Left is 1, right is 2, top is 4, bottom is 8, switch statement to figure out what the number represents (eg, top-left is 5)
	var total: int = 0
	
	var pos_x: float = pos.x
	var pos_y: float = pos.y
	var glob_x: float = global_position.x
	var glob_y: float = global_position.y
	
	## Ensure it's not out of bounds:
	
	## Check left/right:
	
	if pos_x >= glob_x and pos_x <= (glob_x+MARGIN_SIZE):
		total = LEFT
	elif pos_x <= glob_x + size.x and pos_x >= glob_x + size.x - MARGIN_SIZE:
		total = RIGHT
	
	if pos_y >= glob_y and pos_y <= (glob_y+MARGIN_SIZE):
		total += TOP
	elif pos_y <= glob_y+size.y and pos_y >= glob_y + size.y - MARGIN_SIZE:
		total += BOTTOM
	
	return _determine_location(total)

func _determine_location(loc: int) -> ResizeLocation:
	match loc:
		0: 
			return ResizeLocation.NONE
		LEFT:
			return ResizeLocation.LEFT
		RIGHT:
			
			return ResizeLocation.RIGHT
		BOTTOM:
			return ResizeLocation.BOTTOM
		TOP:
			return ResizeLocation.TOP
		LEFT+BOTTOM:
			return ResizeLocation.BOTTOM_LEFT
		LEFT+TOP:
			return ResizeLocation.TOP_LEFT
		RIGHT+BOTTOM:
			return ResizeLocation.BOTTOM_RIGHT
		RIGHT+TOP:
			return ResizeLocation.TOP_RIGHT
		_:
			return ResizeLocation.NONE

func _resize(delta_mouse: Vector2) -> void:
	
	var min_size: Vector2 = get_custom_minimum_size()
	match _cur_loc:
		ResizeLocation.LEFT:
			var old_width: float = size.x
			size.x = max(size.x - delta_mouse.x, min_size.x)
			global_position.x += old_width - size.x
			
		ResizeLocation.RIGHT:
			size.x += delta_mouse.x
			
		ResizeLocation.BOTTOM:
			size.y += delta_mouse.y
			
		ResizeLocation.TOP:
			var old_height: float = size.y
			size.y = max(size.y - delta_mouse.y, min_size.y)
			global_position.y += old_height - size.y

		ResizeLocation.TOP_LEFT:
			var old_size: Vector2 = size
			
			size.x = max(size.x - delta_mouse.x, min_size.x)
			size.y = max(size.y - delta_mouse.y, min_size.y)

			global_position.x += old_size.x - size.x
			global_position.y += old_size.y - size.y
			
		ResizeLocation.TOP_RIGHT:
			var old_height: float = size.y

			size.x = max(size.x + delta_mouse.x, min_size.x)
			size.y = max(size.y - delta_mouse.y, min_size.y)

			global_position.y += old_height - size.y
			
		ResizeLocation.BOTTOM_LEFT:
			var old_width: float = size.x

			size.x = max(size.x - delta_mouse.x, min_size.x)
			size.y = max(size.y + delta_mouse.y, min_size.y)

			global_position.x += old_width - size.x
			
		ResizeLocation.BOTTOM_RIGHT:
			size.x += delta_mouse.x
			size.y += delta_mouse.y
	pass

func _hover_resize_handles(pos: Vector2) -> bool:
	
	if _resizing:
		return false
	
	var cur_pos: ResizeLocation = _calculate_resize(pos)
	
	match cur_pos:
		ResizeLocation.LEFT:
			DisplayServer.cursor_set_custom_image(_hori_cursor, 0, Vector2(HALF_CURSOR_SIZE, 0))
		ResizeLocation.RIGHT:
			DisplayServer.cursor_set_custom_image(_hori_cursor)
		ResizeLocation.TOP:
			DisplayServer.cursor_set_custom_image(_vert_cursor, 0, Vector2(0, HALF_CURSOR_SIZE))
		ResizeLocation.BOTTOM:
			DisplayServer.cursor_set_custom_image(_vert_cursor)
		ResizeLocation.BOTTOM_LEFT:
			DisplayServer.cursor_set_custom_image(_bl_cursor, 0, Vector2(HALF_CURSOR_SIZE, 0))
		ResizeLocation.TOP_RIGHT:
			DisplayServer.cursor_set_custom_image(_bl_cursor, 0, Vector2(0, HALF_CURSOR_SIZE))
		ResizeLocation.BOTTOM_RIGHT:
			DisplayServer.cursor_set_custom_image(_br_cursor)
		ResizeLocation.TOP_LEFT:
			DisplayServer.cursor_set_custom_image(_br_cursor, 0, Vector2(HALF_CURSOR_SIZE, HALF_CURSOR_SIZE))
		ResizeLocation.NONE:
			_unhover_resize_handles()
			return true
	return false

func _unhover_resize_handles() -> void:
	## Set cursor back to whatever we make default cursor
	if _resizing:
		_reset_cursor = true
		return
	
	DisplayServer.cursor_set_custom_image(_default_cursor)
	
	pass

## For the bar movement

func _bar_pressed(pos: Vector2) -> void:
	_dragging = true
	
	if _is_maximized:
		_unmaximize(false)
	
	pass

func _bar_unpressed() -> void:
	
	_dragging = false
	
	pass

func _drag(delta_mouse: Vector2) -> void:
	global_position += delta_mouse

func selected() -> void:
	move_to_front()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				selected()
