extends StaticBody3D

@onready var prompt_label: Label3D = $Label3D

func interact():
	print("Picked up item")
	queue_free() # destroys item

func show_prompt():
	prompt_label.visible = true

func hide_prompt():
	prompt_label.visible = false
