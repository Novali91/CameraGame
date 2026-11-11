extends TextureButton

@onready var _maximize_sprite: Texture2D = preload("res://01_Assets/02_Icons/window.png")
@onready var _unmaximize_sprite: Texture2D = preload("res://01_Assets/02_Icons/unmaximize_button.png")

signal clicked()
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pressed.connect(_is_pressed)
	pass # Replace with function body.

func _is_pressed() -> void:
	clicked.emit()

func set_max_sprite() -> void:
	texture_normal = _maximize_sprite

func set_min_sprite() -> void:
	texture_normal = _unmaximize_sprite
