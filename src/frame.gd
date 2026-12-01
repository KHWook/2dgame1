## The one frame every menu screen is laid out in (the map, the camp, the equipment, the chests, the leaderboard, the
## choosing screen): from the top, a line with the screen's title on the left and its counter (the ember shards) on
## the right; a line of tabs; what the screen holds; a line of buttons, the way back ("돌아가기") first on the left and
## the ways on (another screen, the screen's own act) from the right; and along the very bottom the line that says
## which keys do what. A screen without one of these leaves its place empty and moves nothing else, so the eye finds
## each thing in the same spot on every screen (docs/DECISIONS.md, the review's C12).
## These are only the numbers: each screen's state file places what answers a tap from them (src/camp.gd,
## src/journey.gd, ...), and src/ui.gd draws the title, the counter, the buttons and the hint line there
## (frame_title, frame_counter, frame_hint, button, tab).
## Sizes are a thumb's: a tab and a button are 24 tall (tools/touch_test.gd and the screens' tests hold the least).
## Icons are drawn at twice their size in rows and cards; a row's inside is at least 22 tall so the 11x11 icons to
## come (22 at twice) fit where today's 9x9 (18) sit.
extends RefCounted

const VIEW := Vector2(480.0, 270.0)
const LEFT := 16.0 # the left edge of everything a screen draws
const RIGHT := 464.0 # and the right
const TITLE := Vector2(LEFT, 3.0) # the title's top-left
const COUNTER_TOP := 5.0 # the counter's top; its right edge is RIGHT
const TABS_TOP := 26.0
const TAB_TALL := 24.0
const TOP := 54.0 # the top of what the screen holds
const BOTTOM := 226.0 # and the bottom
const BUTTONS_TOP := 230.0
const BUTTON := Vector2(96.0, 24.0)
const BUTTON_GAP := 8.0
const BACK := Rect2(LEFT, BUTTONS_TOP, BUTTON.x, BUTTON.y) # the way back, on every screen that has one
const HINT := Rect2(LEFT, 257.0, RIGHT - LEFT, 12.0) # the line of keys (or what a tap does), and a short note in its place
const ICON_ROOM := 22.0 # the least a row's or a card's inside is tall: an 11x11 icon at twice its size


## The button i places from the right end of the line of buttons (0 the last), each wide across.
static func right_button(i: int, wide := BUTTON.x) -> Rect2:
	return Rect2(RIGHT - (i + 1) * wide - i * BUTTON_GAP, BUTTONS_TOP, wide, BUTTON.y)
