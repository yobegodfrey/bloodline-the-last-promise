class_name QuestionMenu
extends MenuScreen
## Asks before something is changed. Back means no.

var _question: ComicCaption
var _yes: Button
var _no: Button
var _answer: Callable


## `answer` is only called for yes.
func ask(question: String, yes: String, no: String, answer: Callable) -> void:
	_question.text = question
	_yes.text = yes
	_no.text = no
	_answer = answer
	_last_focus = _no
	open()


func _title() -> String:
	return "Hold on"


func _get_scene() -> Dictionary:
	return {"kind": &"wide", "width": 1150.0, "top": Color(0.3, 0.08, 0.12), "bottom": Color(0.86, 0.36, 0.2), "ray": Color(1.0, 0.8, 0.4, 0.3), "edge": ComicButton.GOLD}


## It interrupts, so nothing sweeps over it.
func _turns_page() -> bool:
	return false


func _build() -> void:
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_question = add_caption()
	_question.custom_minimum_size.y = 190.0
	_question.add_theme_font_size_override(&"font_size", 36)
	_yes = add_button("Yes", func() -> void:
		close()
		_answer.call())
	_no = add_button("No", close)
	for button: Button in [_yes, _no]:
		button.custom_minimum_size.y = 118.0
