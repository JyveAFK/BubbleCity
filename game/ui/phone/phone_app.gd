class_name PhoneApp
extends VBoxContainer
## One screen of the phone (CityPhone). To add one: extend this, make its controls in _ready(),
## and add it to the phone with add_app(); it gets its own button at the bottom of the phone.
## The game runs on while the phone is up, so an app must not take the keyboard (its buttons
## come from CityPhone.button(), which never take the focus).

## Its name on the phone's button and at the top of the screen.
var strName: String = "App"
## A button at the top right, beside the name, made in _ready(); or null.
var nodHeader: Button = null


## What its button says, looked at again now and then.
func tab_text() -> String:
	return strName


## It has come on the screen, or gone off it (another app, or the phone put away).
func opened() -> void:
	pass


func closed() -> void:
	pass


## A few times a second while it is on the screen.
func refresh() -> void:
	pass


## Its buttons in order, for the pad to step through.
func buttons() -> Array[Button]:
	var arrOut: Array[Button] = []
	if nodHeader != null:
		arrOut.append(nodHeader)
	for nodButton: Node in find_children("*", "Button", true, false):
		if (nodButton as Button).is_visible_in_tree():
			arrOut.append(nodButton as Button)
	return arrOut
