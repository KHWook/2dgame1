## The chests (상자) a journey run ends with (src/sim/gear.gd chests, kept by src/meta.gd as last_chests): one offer
## at a time, three chests side by side, each showing the item in it. ← → (A D) move the focus between them and Enter
## or Space takes it; a first tap on a chest shows it and a second (or the take button) takes it. Like the other
## screens it hears nothing for WAIT seconds after it opens, and a tap counts only where it is let go.
## This is the screen's state and what its input means; src/gear_view.gd draws it, src/main.gd adds what is taken
## (src/meta.gd) and shows the next offer or the run's ending under it.
extends RefCounted

const Chooser := preload("res://src/chooser.gd")
const Frame := preload("res://src/frame.gd")

const WAIT := Chooser.WAIT
const CARD := Vector2(146.0, 168.0) # as tall as the card with the most words (tools/gear_test.gd lays each out)
const TOP := Frame.TOP
const LEFT := Frame.LEFT
const CARD_GAP := 5.0
const PAD := 1.5
const TAKE := Rect2(368.0, 230.0, 96.0, 24.0) # the screen's act, the last of the line of buttons (Frame.right_button(0))
const TAKE_KEYS := Chooser.START_KEYS
const LEFT_KEYS := [KEY_LEFT, KEY_A]
const RIGHT_KEYS := [KEY_RIGHT, KEY_D]
const TAKEN := "take:" # "take:<item>"

var open := false
var offer := {} # the offer shown: { items, clear, first } (src/sim/gear.gd offer)
var number := 1 # which of the run's offers this is, from 1
var count := 1 # how many the run left
var focus := 0
var quiet := 0.0
var _down := -2 # what a press began on: a chest, -1 the take button, -2 nothing


static func rect(i: int) -> Rect2:
	return Rect2(Vector2(LEFT + i * (CARD.x + CARD_GAP), TOP), CARD)


func items() -> Array:
	return offer.get("items", [])


## A chest at pos (from 0), -1 for the take button, -2 for nothing.
func spot_at(pos: Vector2) -> int:
	if TAKE.grow(PAD).has_point(pos):
		return -1
	for i in items().size():
		if rect(i).grow(PAD).has_point(pos):
			return i
	return -2


func show(offer_: Dictionary, number_: int, count_: int) -> void:
	open = true
	offer = offer_
	number = number_
	count = count_
	focus = 0
	quiet = WAIT
	_down = -2


func frame(delta: float) -> void:
	quiet = maxf(0.0, quiet - delta)


func listening() -> bool:
	return open and quiet <= 0.0


func press(pos: Vector2) -> void:
	_down = spot_at(pos) if listening() else -2


## The press let go at pos: "take:<item>" (and the screen closes: main.gd opens the next offer), or "".
func release(pos: Vector2) -> String:
	var was := _down
	_down = -2
	if was == -2 or not listening() or spot_at(pos) != was:
		return ""
	if was == -1 or was == focus:
		return _take()
	focus = was
	return ""


## A key pressed (not an echo): "take:<item>" or "".
func key(keycode: int) -> String:
	if not listening():
		return ""
	if TAKE_KEYS.has(keycode):
		return _take()
	if LEFT_KEYS.has(keycode):
		focus = maxi(0, focus - 1)
	elif RIGHT_KEYS.has(keycode):
		focus = mini(items().size() - 1, focus + 1)
	return ""


func _take() -> String:
	if items().is_empty():
		return ""
	open = false
	return TAKEN + items()[focus]
