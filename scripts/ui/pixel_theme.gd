extends Node
## Autoload that installs the runtime pixel font before any UI is built.


func _ready() -> void:
	PixelFont.install()
