## The words on screen and how they move: the HUD's night, score, clock and fuel time; the torch's offer as cards
## that are dealt in, lift the one in focus (src/picker.gd: moved by ← → or the mouse; or the slot the demo bot is
## about to take), and fly the taken icon
## to its HUD tile; a line naming what was just taken; a line about each new thing the first time it turns up; the
## pause screen and the end screen, which list the upgrades held by name and say which seed the run is played on.
## View only (D4): it reads the world and never writes to it. main.gd owns it, calls after_step() after each world
## step and frame() every drawn frame, and presses a card's key when chosen is emitted (a click on a card).
## Its motion runs on real time, not on simulation steps: it never holds the world, so the bot and the replay never
## wait for it. Words go in Labels (C1); the painter draws the pictures under them.
extends CanvasLayer

const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Painter := preload("res://src/art/painter.gd")
const BossPainter := preload("res://src/art/boss_painter.gd")
const Looks := preload("res://src/art/looks.gd")
const Records := preload("res://src/records.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Guide := preload("res://src/guide.gd")
const Story := preload("res://src/story.gd")
const Coach := preload("res://src/coach.gd")
const ClimbGuide := preload("res://src/art/climb_guide.gd")
const Result := preload("res://src/result.gd")
const ResultView := preload("res://src/result_view.gd")
const Chooser := preload("res://src/chooser.gd")
const Picker := preload("res://src/picker.gd")
const Winbox := preload("res://src/winbox.gd")
const Journey := preload("res://src/journey.gd")
const Camp := preload("res://src/camp.gd")
const GearScreen := preload("res://src/gear_screen.gd")
const ChestScreen := preload("res://src/chest_screen.gd")
const GearView := preload("res://src/gear_view.gd")
const BoardScreen := preload("res://src/board_screen.gd")
const BoardView := preload("res://src/board_view.gd")
const Meta := preload("res://src/meta.gd")
const Frame := preload("res://src/frame.gd")
const Juice := preload("res://src/art/juice.gd")

signal chosen(slot: int) # a card was clicked: main.gd presses that slot's key for the next step
signal rerolled # the reroll button was clicked: main.gd presses "reroll" for the next step

## One palette and three sizes for every word. Each word has a dark outline so it reads over grass, light and day.
## The words are Galmuri (assets/fonts/, SIL OFL 1.1), a Korean pixel font. A pixel font is crisp only at its own
## size and its multiples, so each size is the size its file was drawn for, one font pixel per game pixel, and the
## font is drawn without smoothing: at any whole-number window scale its pixels land on the game's pixel grid.
const INK := Color("#1a1423") # outlines
const CREAM := Color("#f3ead2") # plain words
const MUTED := Color("#b4a993") # what labels a number: "점수", "새벽까지"; every line of keys (frame_hint)
## The clock's words on the heart's climb at dawn, while the torch is carried up the road (src/sim/climb.gd).
const CLIMB_WORD := "새벽"
const CLIMB_TO := "횃불을 들고 위쪽 초소로 ▲"
const CLIMB_LAST := "성문 너머 왕좌의 방으로 ▲"
const LORD_GOAL := "군주를 무찌르세요" # the clock's place on the finale's night: no dawn comes while the night lord stands
const BOSS_GOAL := "보스를 무찌르세요" # and on a journey's last night past its end, while its boss stands
const GOLD := Color("#ffd84a") # the score, keys, the clock's last seconds, a new record
const WARM := Color("#ffe6a8") # names: upgrades, enemies, headings
const RED := Color("#ff5a4a") # danger: low fuel, a boss
const FRESH := Color("#a6e36a") # an upgrade not held yet
const SIDE_COLOUR := { "torch": Color("#ffb05a"), "keeper": Color("#9cc8ff") }
const RARE: Color = Sprites.PALETTE["p"] # a rare card's edge, badge and word: the bats' violet, used for nothing else here
const COMBO: Color = Sprites.PALETTE["L"] # a combined card's edge, tag and combo_hint line: the cool flame's blue
const SMALL := 10 # Galmuri9 is drawn for 10px
const BIG := 12 # Galmuri11 Bold, 12px: the numbers and headings that should hit hardest
const HUGE := 15 # Galmuri14, 15px
const FONT_FILES := {
	SMALL: "res://assets/fonts/Galmuri9.woff",
	BIG: "res://assets/fonts/Galmuri11-Bold.woff",
	HUGE: "res://assets/fonts/Galmuri14.woff",
}
const OUTLINE_SIZE := 2
const LINE_SPACING := 2 # pixels between the lines of a wrapped text: the pixel font has none of its own
const PANEL := Color(0.1, 0.08, 0.14, 0.9) # behind the boxes in the middle of the screen
const PAUSE_PANEL := Color(0.08, 0.06, 0.11, 1.0) # the pause list covers the HUD, so nothing shows through it
const PANEL_EDGE := Color("#4a3d5c")
const ENDINGS := { "out": "횃불이 꺼짐", "dead": "쓰러짐", "clear": "여정 완료!" } # the phases that end a run, and the result screen's title for each
## One way to write a level (docs/DECISIONS.md, the wording table): an upgrade's and a camp item's is "N단계", after
## the name it belongs to from level 2 on; only equipment is "+N" (src/gear_view.gd), which is a raise, not a level.
const LEVEL := " %d단계"
const DAWN_SOON_SECONDS := 10.0
const BOSS_NAME_WIDTH := 70.0 # room for a boss's name left of its bar
const BOSS_NAME_GAP := 4.0
const LORD_NAME_ABOVE := 14.0 # from the night lord's name's top to its bar: the name sits between the clock's panel and the bar
const BOSS_COMING := "등장!"
const PACK := "%s 떼"
const PACK_COMING := "몰려옴!"
const OMEN_WORD := "오늘 밤"
const OMEN_GAP := 6.0 # between the omen's name and the night, in the HUD

## The offer cards: size, gap, icon enlargement, colours.
const CARD := Vector2(Chooser.CARD.x, 0.0) # as tall as the tallest card's words
const CARD_GAP := 6.0
const CARD_ICON := 2.0
const CARD_TEXT_WIDTH := CARD.x - 8.0
const CARD_LINES := 4 # the most lines a card's words and combo_hint take (an R1 scene holds it): the tallest offer still clears the HUD
const CARD_BACK := Color(0.16, 0.12, 0.2, 0.97)
const CARD_EDGE := Color("#c8862f")
const CARD_TEXT := Color("#e6dcc6")
## Dealing: each card rises this far into place, flipping open, this long after the one before; then it bobs.
const DEAL_TIME := 0.32
const DEAL_APART := 0.09
const DEAL_DROP := 26.0
const BOB := 1.0 # pixels
const BOB_SPEED := 2.4 # radians per second
const FOCUS_LIFT := 4.0 # pixels a card under the mouse rises
const FOCUS_GROW := 0.06 # and how much bigger it gets
const FOCUS_RATE := 14.0 # how fast it eases there, per second
const UNFOCUSED := 0.78 # how bright the other cards stay while one is lifted
## Taking: the taken card flashes and swells while the others fall away, then its icon flies to its HUD tile.
const TAKE_TIME := 0.42
const TAKE_FALL := 22.0
const FLY_FROM := 0.12 # seconds into the take the icon leaves the card
const FLY_TIME := 0.5
const FLY_ARC := 24.0 # pixels the flight bows up
const FLASH_TIME := 0.7 # the tile's ring after the icon lands
const TOLD_TIME := 3.2 # seconds the line naming what was taken stays
const TOLD_TALE_TIME := 6.0 # and the tale a "밤의 이야기" card tells (src/story.gd), long enough to read
const TALE := "tale" # the filler (Config.FILLERS) that tells a tale
const TOLD_NEW := " 받음!" # after the name of what was just taken (an upgrade's first level, a filler)
const TOLD_LEVEL := " %d단계!" # and after one that rose a level, as the camp says of what it sold (bought)
const TOLD_GAP := 3.0 # under every panel along the top (the HUD's left one is the lowest), so it covers none of them
const TOLD_WIDTH := 240.0 # the line under the name wraps here: the box stays clear of the HUD's panels and the touch buttons
const HINT_WIDTH := 240.0 # the most a hint's box measures across: clear of the touch sword and dash buttons
const FADE := 0.2
## The score: it pops when it rises, and the gain floats up under it.
const POP_TIME := 0.3
const POP_GROW := 0.3
const GAIN_TIME := 0.9
## The run of kills (Juice.combo), over the keeper's head from Juice.COMBO_SHOWN kills on: bigger and hotter the
## longer it runs (COMBO_LOOKS: [from this many kills, font size, colour], the first that fits), popping at each kill,
## and rising away as it fades once the run is over.
const COMBO_WORD := "%d연속!"
const COMBO_LOOKS := [[12, HUGE, Color("#ff5a4a")], [8, BIG, Color("#ff9a3c")], [5, BIG, Color("#ffd84a")], [0, SMALL, Color("#ffe6a8")]]
const COMBO_ABOVE := 24.0 # from the keeper's position to the word's bottom
const COMBO_POP := 0.22 # seconds a kill's pop takes to settle
const COMBO_GROW := 0.45 # how much bigger it is at the pop
const COMBO_FADE := 0.5 # seconds it takes to fade once the run is over
const COMBO_RISE := 8.0
const GAIN_RISE := 6.0
## Hints: along the bottom, under what glows (so a warning line shows through), faded when something is behind them.
const HINT_STEPS := 60 * 4 # simulation steps a hint stays up
const HINT_BOTTOM := 18.0 # from the bottom of the screen to the hint's bottom, clear of the treetops and edge arrows
const HINT_RISE := 8.0
const BEHIND := 0.3 # how solid a line is while the keeper or a warning is behind it
const BEHIND_ENEMY := 0.6 # and while an enemy is
const BEHIND_MARGIN := 14.0
const BOT_FOCUS_AT := 50 # steps into its look at an offer the demo bot's slot lifts, so you see which it takes
## The first screen: a guide of Guide.PAGES pages with pictures (src/guide.gd decides what input does). main.gd
## shows it when the game opens (not to the demo bot) and again whenever HELP or the "?" button is pressed. Each
## page is a title and rows of [sprites, name, what to know]; "→" between sprites in a row reads as an arrow.
const INTRO_TITLE := "횃불 지기"
const GUIDE_PAGES := [
	{ "title": INTRO_TITLE, "lead": Story.PROLOGUE_LEAD, "rows": Story.PROLOGUE }, # the story (src/story.gd)
	{ "title": "횃불 지키기", "lead": "밤마다 횃불을 지켜 새벽까지 버티세요", "rows": [
		[["keeper_down_a", "→", "log", "→", "flame_l_a"], "", ""],
		[["flame_m_a"], "횃불", "밤새 줄어듦. 꺼지면 끝"],
		[["log"], "장작", "주워서 횃불에 넣으면 불이 살아남"],
		[["icon_bright"], "새벽", "버티면 다음 밤. 밤마다 더 어려워짐"],
	] },
	{ "title": "어둠에서 오는 것들", "lead": "칼로 베어서 쫓아내세요", "rows": [
		[["slime_a"], "슬라임", "횃불에 붙어 불을 덮음. 먼저 베세요"],
		[["bat_a"], "박쥐", "지기를 쫓음. 빛 밖에서 더 빠름"],
		[["moth_a"], "불나방", "횃불에 뛰어들어 연료를 태움. 먼저 베세요"],
		[["spitter_a"], "두꺼비", "멀리서 독을 뱉음. 점선에서 비키세요"],
		[["drummer_a"], "도깨비", "북을 쳐 적을 빠르게 함. 먼저 베세요"],
		[["shade_a"], "어둠", "빛 밖은 캄캄함. 적은 눈빛으로만 보임"],
		[["icon_spark"], "힘", "해 질 녘과 한밤중에 횃불이 셋 중 하나를 줌"],
	] },
	{ "title": Story.TALES_TITLE, "lead": "", "rows": [] }, # the tales heard (Guide.TALES), filled in frame()
	{ "title": "조작", "lead": "", "rows": [] }, # filled for keys or touch in frame()
]
const GUIDE_KEYS := [
	[["pad_knob"], "이동", "WASD · 방향키"],
	[["sword"], "베기", "Space · J · X (장작은 내려놓고 벰)"],
	[["icon_dash"], "돌진", "Shift · K (돌진 힘을 받은 뒤)"],
	[["pause_bars"], "멈춤", "P · Esc (H 이 설명 다시 보기)"],
]
## Under the controls, what the game is made with that is not ours (README.md says the same).
const GUIDE_CREDITS := "효과음: ElevenLabs   글꼴: Galmuri (SIL OFL)"
## On a phone the controls page has few words: touch.gd draws the stick and the buttons where they really are.
const GUIDE_TOUCH := [
	[["pad_knob"], "이동", "왼쪽 아무 데나 누르고 끌기"],
	[["sword"], "베기", "오른쪽 아무 데나 누르기"],
	[["pause_bars"], "멈춤", "오른쪽 위 버튼 (그 옆 ?는 이 설명)"],
]
## A line of keys says "keys what they do", the pairs set apart by " · " (HINT_GAP); the keys of one act stand side by
## side with a space, never "/" (checks.gd T1). The arrows stand for W A S D too, Enter for Space, Esc for Backspace.
## Every such line is MUTED and, on a menu screen, on the frame's last line (frame_hint).
const HINT_GAP := " · "
const BACK_WORD := "돌아가기" # the one name of every way back (checks.gd T1): the frame's first button, Esc in the lines of keys
const GUIDE_TURN_KEYS := "← → 넘기기 · Enter 시작"
const GUIDE_TURN_TOUCH := "옆으로 밀거나 눌러서 넘기기"
const GUIDE_NEXT := "다음 ▶"
const GUIDE_START := "시작"
const GUIDE_BACK := BACK_WORD
const GUIDE_DOT := "●"
const GUIDE_DOT_OFF := "○"
const GUIDE_BOX := Rect2(80.0, 8.0, 320.0, 204.0) # the page's panel: clear of where the controls page draws the stick and the buttons
const GUIDE_WAITING := 0.35 # how solid the buttons are while the guide does not listen yet
## The short lines under the cards, the end and the pause screen: for keys, and for a phone (src/touch.gd).
## The choosing screen (src/chooser.gd): a card per character, dealt in like the offer, the one in focus lifted.
const CHOOSE_TITLE := "누가 횃불을 지킬까요"
const CHOOSE_KEYS := "← → 고르기 · Enter 시작 · 1 2 3 바로 시작"
const CHOOSE_KEY_LONG := " · L 긴 밤" # after CHOOSE_KEYS once the long night can be chosen
const CHOOSE_KEY_BACK := " · Esc 돌아가기" # and where the map is behind the screen (maps_back)
const CHOOSE_TOUCH := "카드를 눌러 시작"
const CHOOSE_PORTRAIT := 3.0 # the character's picture on its card, this many times its size
const CHOOSE_PIPS := 5 # pips per bar
const CHOOSE_PIP := Vector2(9.0, 4.0)
const CHOOSE_PIP_OFF := Color("#3a3350")
const CHOOSE_BAR_NAME := 26.0 # the width kept for a bar's name, so the pips line up
const CHOOSE_HP := "체력"
const HP_WORDS := "체력 %d/%d" # after the health bar (Painter.HUD_HP)
const FUEL_LEFT := "남은 불 %s" # after the fuel bar: how long the torch lasts (a word of its own: not one that reads as a setting switched off)
const MASTERY := "숙련 %d" # a region's mastery level, written the same wherever it is said
const MASTERY_AFTER := " 숙련 %d" # and after a region's name
const BOSS_HP := "%d/%d"
const PICK_KEYS := "← → 고르기 · Enter 받기 · 1 2 3 바로 받기 · R 다시 뽑기" # the offer's keys (src/picker.gd)
const PICK_TOUCH := "카드를 눌러 받기"
const REROLL_WORDS := "다시 뽑기 · %d번" # the reroll button: how many are left (its key is in PICK_KEYS)
const REROLL_OFF := 0.4 # how solid the reroll button is when it would do nothing
const TAG_RARE := "희귀 · "
const TAG_COMBO := "결합 · "
const TAG_OWN := "전용 · " # an upgrade only this character is offered (a row with only)
const COMBO_HINT := "+ %s = %s" # on an ingredient: the other one, and what the two combine into
const COMBO_HELD := " · 결합" # after a combined upgrade's name on the pause screen
const TAG_NEW := "새 힘" # an upgrade not held yet
const TAG_LEVEL := "%d/%d단계" # one held: the level this card brings it to, of how many it has
const TAG_FILLER := "덤"
const FILLER_SIDE := "지금 한 번, 칸 밖"
const FREE_SLOT := " · 칸 밖" # after the side of an upgrade that takes no slot
const SLOTS := "%d / %d칸"
const NONE_HELD := "아직 없음"
const SLOT_PIP := Vector2(7.0, 7.0) # a slot on the pause screen
## The buttons under a win say what they do; their keys are on the line under them (WIN_KEYS), which a phone does
## not show. No button names its key (the review's C16). An ending has a screen of its own (src/result_view.gd).
const WIN_KEYS := "Enter 계속 지키기 · R 새 판"
const WIN_TITLE := "새벽을 지켜 냄!"
const WIN_LINE := "%s · %d번째 새벽 · 점수 %d"
const LANTERN := "등불 %d%%" # the fuel bar's words while the torch is swallowed: the lantern left
const GO_ON := "계속 지키기"
const NEW := "새 판"
const GOAL_FIRST := "%d번째 새벽까지 지키면 승리 · "
const GOAL_LEFT := "새벽이 밝음! 승리까지 %d번 · "
const JOURNEY_FIRST := "%d번째 밤의 보스를 쓰러뜨리면 여정 완료 · "
const JOURNEY_LEFT := "새벽이 밝음! 여정 완료까지 %d밤 · "
const OPENED := "새로 열림: %s"
const LONG_NAME := "긴 밤"
## A setting is "켬" or "끔" (the long night here, the leaderboard's upload); the fire going out is said with what goes out ("횃불이 꺼짐").
const LONG_WORDS := "긴 밤: %s" # the long night's button: on or off (how far it goes is said at dusk: GOAL_FIRST)
const ON := "켬"
const OFF := "끔"
const LOCKED := "%d번째 밤의 새벽을 맞으면 열림"
const LOCKED_SHADE := Color(0.22, 0.2, 0.3) # a locked character's picture
const WINS := "×%d"
const BOARD_WON := " · 승리" # after a record that reached its goal
const BOARD_LONG := " · 긴 밤" # after one played as the long night that did not (its goal was further)
const BOARD_WINS := "승리   %s"
const BUTTON := Vector2(64.0, 18.0) # the least a button of the win box measures: a thumb finds it
const BUTTON_FIRST := Color(0.3, 0.22, 0.2, 0.97) # the fill of the first of the two, the one Enter or R takes: lighter than CARD_BACK
const END_WIDTH := 266.0 # the width an end box's upgrades wrap at: with its edges the box stays right of the HUD's left panel
const PAUSE_KEYS := "P Esc 계속하기 · H 설명 · N 피해 숫자 · M 음악"
const PAUSE_TOUCH := "눌러서 계속하기 · ? 설명"
## The pause screen's way out of the run, to the journey's map (src/main.gd's quit_press): the first press only asks,
## the second leaves. The run is let go as it stands: nothing recorded, no shards.
const PAUSE_QUIT := "그만두고 지도로"
const PAUSE_QUIT_SURE := "한 번 더 누르면 지도로"
const PAUSE_QUIT_KEY := " · G 지도로" # after PAUSE_KEYS while the button is up
const PAUSE_QUIT_SIZE := Vector2(132.0, 18.0) # wide enough for PAUSE_QUIT_SURE, as tall as the win box's buttons, short of the title
const SEED := "시드 %d"
const SEED_GAP := 10.0 # pixels kept between the seed and the title it shares a line with
const INTRO_NAME := 34.0 # the width kept for a line's name, so what follows lines up
const INTRO_BLINK := 3.0 # radians per second the button that goes on breathes
const INTRO_SCRIM := 0.7
const SCREEN_SCRIM := INTRO_SCRIM # how dark the field is under every screen (front_screen)
const COACH_ABOVE := 9.0 # pixels above the thing the step guide's arrow's tip stays
const COACH_BOX := Vector2(150.0, 32.0) # the least the step guide's line measures, along the bottom
const COACH_OVER := 3.0 # between it and the offer's box, while an offer is up
const COACH_BOTTOM := 4.0 # from the bottom of the screen to its bottom
const COACH_GAP := 6.0 # between its count and its words
const MAP_FIRST := "지역을 골라 밤을 지키세요" # beside the map's title, the first time it is seen (records: told)
const CAMP_FIRST := "불씨 조각으로 단련" # and beside the camp's
const FIRST_GAP := 12.0 # from a title to that line
const GUIDE_REPLAY := "따라 하기 다시" # the guide's last page: the first night's step guide (src/coach.gd) once more
const COACH_BOB := 1.5
const PAUSE_WIDTH := 456.0 # how wide a line of the pause list is: the box it makes just fits across the view
const PAUSE_GAP := 4.0 # between a line's icon, name, words and combo_hint, and between one side's lines and the next's
const PAUSE_EDGE := 4.0 # pixels of the view the pause box leaves free above and below it together
## The journey's map (src/journey.gd) and the camp (src/camp.gd): a full-screen panel each.
const MAP_TITLE := "어디로 갈까요"
const MAP_KEYS := "← → 고르기 · ↓ 숙련과 단추 · Enter 가기"
const MAP_KEYS_MASTERY := "← → 숙련 · ↑ ↓ 옮기기 · Enter 가기" # with the keys on the info panel's mastery row
const MAP_KEYS_BUTTONS := "← → 고르기 · ↑ 위로 · Enter 누르기" # and on its buttons
const MAP_TOUCH := "눌러서 고르기 · 한 번 더 눌러 가기"
const MAP_NAMES := { "camp": "야영지", "endless": "끝없는 밤" }
const ENDLESS_IN := "%s 끝없는 밤" # a region's own endless, by the region's short name (Config.REGIONS' short)
const MAP_INFO := Rect2(16.0, 124.0, 448.0, 102.0)
const MAP_ENDLESS := "끝없는 밤 ▶" # the info panel's second button: the region's own endless (Journey.ENDLESS_GO)
const MAP_ENDLESS_SHUT := "완료하면 열림" # beside it, faint, until the region's first clear
const MAP_ENDLESS_BEST := "최고 %d번째 밤" # beside it once open, the best kept run of it
const MAP_INFO_MARGIN := 6.0 # the info panel's inner margin
const MAP_GAP := 6.0 # between a line of the info panel and the mastery buttons (tools/touch_test.gd holds it)
const MAP_DOT := 2.0 # the path's dots: this big, this far apart
const MAP_DOT_STEP := 6.0
const MAP_LOCKED := Color(0.45, 0.45, 0.5, 1.0) # a locked node's picture
const MAP_GO := "가기 ▶"
const MAP_ANY_BOSS := "판마다 다른 보스"
const MAP_MASTERY_ON := "숙련 %d: %s · %s +%d%%" # the level's own words (Config.MASTERY text)
const MAP_MASTERY_OFF := "숙련 0: 처음 그대로"
const MAP_MASTERY_NONE := "완료할 때마다 숙련이 오름 (최대 %d)"
const CAMP_TITLE := "야영지"
const CAMP_KEYS := "↑ ↓ 고르기 · ← → 탭 · PgUp PgDn 쪽 · Enter 사기 · Esc 돌아가기"
const CAMP_TOUCH := "눌러서 고르기 · 한 번 더 눌러 사기"
const CAMP_SHARED := "모두"
const CAMP_BACK := BACK_WORD
const CAMP_NOTE_TIME := 1.6
## What a camp row says its item does: what its next level does after CAMP_NEXT, with what the level bought does
## before it (CAMP_NOW_NEXT) where the row has the room; CAMP_MOST before its last level's once that is bought.
const CAMP_NEXT := "다음: %s"
const CAMP_NOW_NEXT := "지금: %s  →  다음: %s"
const CAMP_MOST := "최대: %s"
const CAMP_TEXT_ROOM := 296.0 # the width a row keeps for that line, between its icon and its cost
const SHARD_WORD := "불씨 조각" # the currency, always by its whole name (never "조각" alone: 불씨 is the spark that flies)
const SHARDS := "%s %d" # the counter: SHARD_WORD and how many, with no counting word, wherever it is written
const NAV := "%s ▶" # a button that goes to another screen (the equipment, the leaderboard), as "가기 ▶" does
const CAMP_LOCKED_TAB := "·잠김"
const CAMP_LOCKED_ROW := "잠김: %s%s 열린 뒤에 살 수 있음"
const CAMP_LOCKED_NOTE := "아직 열리지 않은 지기"
const CAMP_AFTER_ROW := "잠김: %s%s 먼저 완료하세요" # an item whose row names a region to clear first (Config.CAMP's after)
const CAMP_AFTER_NOTE := "아직 잠긴 단련"
const AT_MOST := "이미 최대" # a level or a raise asked for past the last (the camp, the equipment)
const SHORT := "%s%s 모자람" # and one there is not enough for: what is short, and its particle
const CAMP_PAGE := "%d/%d"
const CAMP_UP := "▲"
const CAMP_DOWN := "▼"
const CAMP_PAGE_OFF := 0.35 # a page button with no page that way
## One look for every button and every tab (the review's C16). A button's words are BIG and gold; a tab's are SMALL.
## What is chosen and what the keys are on are two different marks: the tab in front is filled (TAB_ON) with cream
## words, the others dark with muted words; whatever the focus is on (a tab, a row, a card, a button) has the gold
## edge, two pixels, and a glow. A button that would do nothing now is faint (BUTTON_OFF) and says nothing else:
## why is on a line beside it.
const TAB_ON := Color("#5c3f22")
const BUTTON_OFF := 0.4
const GLOW := 0.45 # how strong the gold glow round the thing in focus is

static var _fonts := {} # size -> its pixel font, loaded the first time it is asked for

var painter
var records
var bot_slot := 0 # the demo bot's slot, from 1; 0 without a bot
var bot_looked := 0 # set by main.gd: steps the demo bot has looked at this offer
var paused := false
var intro := false # set by main.gd: the first screen is up
var choosing := false # set by main.gd: the choosing screen is up
var chooser = Chooser.new() # what the choosing screen's input does; main.gd feeds it
var picker = Picker.new() # what the keys do to the offer's cards (focus, take); main.gd feeds it
var winning := false # set by main.gd: the win box is up (the world waits under it)
var winbox = Winbox.new() # what the win box's keys do; main.gd feeds it
var choose_title: Label
var choose_hint: Label
var choose_long: PanelContainer # the long night's button, drawn where it answers (Chooser.LONG)
var choose_long_label: Label
var choose_box: PanelContainer # the screen's own ground, as every menu screen has
var choose_cards: Array = [] # per character, in Chooser.ids() order: { card, style, key_style, focus }
var choose_age := 0.0 # real seconds since the choosing screen opened
var guide = Guide.new() # what the first screen's input does; main.gd feeds it
var coach = Coach.new() # the first night's arrows, on for a player who has not read the guide
var guide_box: PanelContainer
var guide_pages: Array = [] # per page: its VBoxContainer
var guide_controls: VBoxContainer # the controls page's rows, rebuilt when touch changes
var guide_tales: Array = [] # the tales page's lines: its lead, then a line per tale
var guide_controls_touch := -1 # which rows guide_controls holds: 1 touch, 0 keys, -1 none yet
var guide_dots: Label
var guide_turn: Label
var guide_right: PanelContainer
var guide_right_label: Label
var guide_left: PanelContainer
var guide_left_label: Label
var coach_box: PanelContainer # the step guide's line along the bottom: its count, its words, how it is done
var coach_count: Label
var coach_label: Label
var coach_how: Label
var coach_arrow: TextureRect
var guide_replay: PanelContainer # the guide's "again" button for the step guide (Guide.REPLAY)
var resulting := false # set by main.gd: the result screen is up (src/result.gd)
var result = Result.new() # what the result screen's input does; main.gd feeds it
var result_view # src/result_view.gd: draws it
var result_world = null # the world the result is of: the one frame() was last given
var map_first := false # set by main.gd: the map is seen for the first time, and says what it is for
var camp_first := false # and the camp
var map_first_label: Label
var camp_first_label: Label
var pause_keys: Label
var touch := false # set by main.gd: the touch controls are showing, so the words say tap instead of keys
var meta # set by main.gd: src/meta.gd, the shards and the journey's progress
var mapping := false # set by main.gd: the journey's map is up
var maps_back := false # set by main.gd: the choosing screen shows its way back to the map (Journey.TO_MAP)
var to_map: PanelContainer
var camping := false # set by main.gd: the camp is up
var journey = Journey.new() # what the map's input does; main.gd feeds it
var camp = Camp.new() # what the camp's input does; main.gd feeds it
var gearing := false # set by main.gd: the equipment screen is up (opened from the camp)
var gear = GearScreen.new() # what the equipment screen's input does; main.gd feeds it
var chesting := false # set by main.gd: a journey run's chests are up, over its ending
var chests = ChestScreen.new() # what the chests' input does; main.gd feeds it
var chest_region := "" # set by main.gd: the region the chests are from
var gear_view # src/gear_view.gd: draws the three above, over everything else
var boarding := false # set by main.gd: the leaderboard is up (opened from the map or the camp)
var board_screen = BoardScreen.new() # what the leaderboard's input does; main.gd feeds it
var board_view # src/board_view.gd: draws it, and its buttons on the map and in the camp
var map_box: PanelContainer
var map_title: Label
var map_shards: Label
var map_hint: Label
var map_dots: Array = []
var map_nodes: Array = [] # per node, in Journey.ids() order: { frame, style, icon, lock, flag, name }
var map_info: PanelContainer
var map_info_name: Label
var map_info_facts: Label
var map_info_text: Label
var map_info_best: Label
var map_info_note: Label # what the chosen mastery level does
var map_go: PanelContainer
var map_go_label: Label
var map_endless: PanelContainer # the region's endless (Journey.ENDLESS_GO), and its line above it
var map_endless_note: Label
var map_less: PanelContainer # the mastery buttons and the level between them (Journey.LESS, Journey.MORE)
var map_more: PanelContainer
var map_mastery: Label
var camp_box: PanelContainer
var camp_title: Label
var camp_shards: Label
var camp_hint: Label
var camp_note: Label
var camp_note_age := -1.0
var camp_rows: Array = [] # per row of the tab in front: { frame, style, icon, name, pips, text, cost, shard, focus }
var camp_tabs: Array = [] # per tab (Camp.tabs()): its button
var camp_leave: PanelContainer
var camp_up: PanelContainer # the page buttons (Camp.PAGE_UP, Camp.PAGE_DOWN) and the page shown between them
var camp_down: PanelContainer
var camp_page: Label

var hint_box: PanelContainer
var hint_icon: TextureRect
var hint_name: Label
var hint_text: Label
var hints_told := {} # things already queued or explained this session; what was shown is kept by records (told), once ever
var hints_waiting: Array = [] # kinds queued behind the one that is showing
var hint_steps := 0
var hint_age := 0.0

var night_label: Label
var score_word: Label
var score_label: Label
var gain_label: Label
var combo_label: Label
var climb_words: Label # on the climb's road at dawn: the next outpost's name over its stand (src/art/climb_guide.gd)
var climb_leg := -1 # the leg of the climb those words last saw set out, and the seconds since
var climb_age := 0.0
var combo_n := 0 # the run it shows (0: none)
var combo_pop := 0.0
var combo_fade := -1.0 # seconds into its fade, -1 while the run goes on
var clock_word: Label
var clock: Label
var fuel_time: Label
var coming_label: Label
var omen_label: Label
var boss_names: Array = [] # the name of each boss on the field, left of its bar (Painter.boss_bar)
var boss_hps: Array = [] # and its hp, right of it
var lord_name: Label # the night lord's name, over its bar across the top (BossPainter.BAR)
var lord_hp: Label # and its hp, right of it
var hp_label: Label # the keeper's hp, after the health bar

var box: PanelContainer
var heading: Label
var subheading: Label
var omen_row: HBoxContainer
var omen_name: Label
var omen_text: Label
var row: Control # the cards, placed by hand so they can move; under them the line of keys and the reroll button
var offers: Array = [] # per slot: { card, style, key, tag, icon, name, text, hint, focus, edge (its edge's colour at rest) }
var press: Label
var reroll: PanelContainer # drawn where it answers: Picker.reroll_rect(), in row
var reroll_label: Label
var cards_bottom := 0.0 # the cards' bottom edge in row, which the reroll button is placed from
var foot: Label
var held_head: Label
var held_flow: HFlowContainer
var opened_line: Label # what this run opened (records.fresh)
var end_buttons: HBoxContainer # the two buttons under a win, each a label in its box
var first_words: Label # "계속 지키기"
var first_box: PanelContainer
var second_words: Label # "새 판"
var second_box: PanelContainer
var end_keys: Label # the keys of those buttons, on a line under them (not on a phone)
var end_seed: Label

var pause_box: PanelContainer
var pause_title: Label
var pause_heads: HBoxContainer # a head per side: its name and its slots
var pause_list: VBoxContainer # a line per upgrade held (_pause_item)
var pause_seed: Label
var pause_quit: PanelContainer # the way out of the run (PAUSE_QUIT), left of the title
var pause_quit_room: Control # its width again on the title's right
var quit_shown := false # set by main.gd: the button is up (a person's run that has the map behind it)
var quit_asked := false # the button has been pressed once: the next press leaves the run

var told_box: PanelContainer
var told_icon: TextureRect
var told_name: Label
var told_text: Label
var told_age := -1.0
var told_time := TOLD_TIME # how long the line up now stays

var flier: TextureRect

var offer_key := ""
var last_offer: Array = []
var deal := 0.0 # seconds since this offer was dealt
var taken := -1 # the slot just taken while its card plays out, -1 otherwise
var take_age := 0.0
var fly_id := ""
var fly_from := Vector2.ZERO
var flash_age := -1.0
var shown_score := 0
var pop := 0.0
var gain := 0
var gain_age := -1.0
var last_second := -1
var tick := 0.0
var clock_time := 0.0 # real seconds, for the bob and the blinking key


## Builds every piece; overlay is the node the painter draws the HUD pictures on, layered over the hints.
func setup(the_painter, the_records, overlay: Node2D, slot: int, w) -> void:
	painter = the_painter
	records = the_records
	bot_slot = slot
	hint_box = _panel(self)
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 4)
	hint_box.add_child(hint_row)
	hint_icon = _icon(hint_row)
	hint_name = _label(hint_row, SMALL, GOLD)
	hint_text = _label(hint_row, SMALL, CREAM)
	hint_box.visible = false
	add_child(overlay)
	night_label = _label(self, SMALL, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	omen_label = _label(self, SMALL, WARM, HORIZONTAL_ALIGNMENT_RIGHT)
	score_word = _label(self, SMALL, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	score_word.text = "점수"
	score_label = _label(self, BIG, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	gain_label = _label(self, SMALL, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	combo_label = _label(self, SMALL, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	combo_label.visible = false
	climb_words = _label(self, SMALL, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	climb_words.visible = false
	clock_word = _label(self, SMALL, MUTED)
	clock_word.text = "새벽까지"
	clock = _label(self, BIG, CREAM)
	fuel_time = _label(self, SMALL, CREAM)
	hp_label = _label(self, SMALL, CREAM)
	coming_label = _label(self, SMALL, RED, HORIZONTAL_ALIGNMENT_CENTER)
	coming_label.size = Vector2(Painter.BOSS_BAR.size.x, 12.0)
	for i in Config.BOSS.counts.map(func(r): return r.count).max():
		var l := _label(self, SMALL, RED, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar: Rect2 = Painter.boss_bar(i)
		l.size = Vector2(BOSS_NAME_WIDTH, 12.0)
		l.position = Vector2(bar.position.x - BOSS_NAME_GAP - BOSS_NAME_WIDTH, bar.get_center().y - 7.0)
		boss_names.append(l)
		var n := _label(self, SMALL, CREAM)
		n.position = Vector2(bar.end.x + BOSS_NAME_GAP, bar.get_center().y - 7.0)
		boss_hps.append(n)
	lord_name = _label(self, SMALL, RED, HORIZONTAL_ALIGNMENT_CENTER)
	lord_name.size = Vector2(BossPainter.BAR.size.x, 12.0)
	lord_name.position = BossPainter.BAR.position - Vector2(0.0, LORD_NAME_ABOVE)
	lord_hp = _label(self, SMALL, CREAM)
	lord_hp.position = Vector2(BossPainter.BAR.end.x + BOSS_NAME_GAP, BossPainter.BAR.get_center().y - 7.0)

	box = _panel(self, PANEL, 6.0)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	box.add_child(lines)
	heading = _label(lines, BIG, WARM, HORIZONTAL_ALIGNMENT_CENTER)
	subheading = _label(lines, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	omen_row = HBoxContainer.new()
	omen_row.alignment = BoxContainer.ALIGNMENT_CENTER
	omen_row.add_theme_constant_override("separation", 5)
	lines.add_child(omen_row)
	_label(omen_row, SMALL, MUTED).text = OMEN_WORD
	omen_name = _label(omen_row, SMALL, GOLD)
	omen_text = _label(omen_row, SMALL, CREAM)
	row = Control.new()
	lines.add_child(row)
	for i in Config.NIGHT.offer_size:
		offers.append(_card(i))
	press = _label(row, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	reroll = make_button(row, Rect2(Vector2.ZERO, Picker.REROLL), "", false, 1.0)
	reroll_label = reroll.get_child(0)
	foot =_label(lines, BIG, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	held_head = _label(lines, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	held_head.text = "고른 힘"
	held_flow = HFlowContainer.new()
	held_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	held_flow.add_theme_constant_override("h_separation", 8)
	held_flow.add_theme_constant_override("v_separation", 1)
	held_flow.custom_minimum_size = Vector2(END_WIDTH, 0.0)
	lines.add_child(held_flow)
	opened_line = _label(lines, SMALL, FRESH, HORIZONTAL_ALIGNMENT_CENTER)
	end_buttons = HBoxContainer.new()
	end_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	end_buttons.add_theme_constant_override("separation", 12)
	lines.add_child(end_buttons)
	first_box = _end_button(true)
	first_words = first_box.get_child(0)
	second_box = _end_button(false)
	second_words = second_box.get_child(0)
	end_keys = _label(lines, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	end_seed = _seed_label(box)
	box.visible = false

	told_box = _panel(self)
	var told_row := HBoxContainer.new()
	told_row.add_theme_constant_override("separation", 4)
	told_box.add_child(told_row)
	told_icon = _icon(told_row)
	var told_lines := VBoxContainer.new()
	told_lines.add_theme_constant_override("separation", 0)
	told_row.add_child(told_lines)
	told_name = _label(told_lines, SMALL, WARM)
	told_text = _label(told_lines, SMALL, MUTED)
	told_box.visible = false

	pause_box = _panel(self, PAUSE_PANEL, 6.0)
	var pause_lines := VBoxContainer.new()
	pause_lines.add_theme_constant_override("separation", 3)
	pause_box.add_child(pause_lines)
	var pause_top := HBoxContainer.new() # the way out on the left of the title, and as much room on its right: the
	pause_lines.add_child(pause_top) # title stays in the middle and the row is no taller than the title (a full list fits)
	pause_quit = make_button(pause_top, Rect2(Vector2.ZERO, PAUSE_QUIT_SIZE), PAUSE_QUIT)
	pause_quit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_title = _label(pause_top, HUGE, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	pause_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_title.text = "일시정지"
	pause_quit_room = Control.new()
	pause_quit_room.custom_minimum_size = PAUSE_QUIT_SIZE
	pause_quit_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_top.add_child(pause_quit_room)
	pause_heads = HBoxContainer.new()
	pause_heads.add_theme_constant_override("separation", 16)
	pause_lines.add_child(pause_heads)
	pause_list = VBoxContainer.new()
	pause_list.custom_minimum_size = Vector2(PAUSE_WIDTH, 0.0)
	pause_list.add_theme_constant_override("separation", 1)
	pause_lines.add_child(pause_list)
	pause_keys = _label(pause_lines, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER) # the line of keys, last as on every screen
	pause_seed = _seed_label(pause_box)
	pause_box.visible = false

	guide_box = _panel(self, PAUSE_PANEL, 8.0)
	guide_box.position = GUIDE_BOX.position
	guide_box.custom_minimum_size = GUIDE_BOX.size
	var guide_lines := VBoxContainer.new()
	guide_box.add_child(guide_lines)
	for page in GUIDE_PAGES:
		var page_lines := VBoxContainer.new()
		page_lines.add_theme_constant_override("separation", 5)
		page_lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
		guide_lines.add_child(page_lines)
		_label(page_lines, HUGE, WARM, HORIZONTAL_ALIGNMENT_CENTER).text = page.title
		if page.lead != "":
			_label(page_lines, SMALL, CREAM, HORIZONTAL_ALIGNMENT_CENTER).text = page.lead
		for line in page.rows:
			_guide_row(page_lines, line)
		guide_pages.append(page_lines)
	var tales := VBoxContainer.new()
	tales.add_theme_constant_override("separation", 2)
	guide_pages[Guide.TALES].add_child(tales)
	guide_tales.append(_label(tales, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	for i in Story.TALES.size():
		guide_tales.append(_label(tales, SMALL, CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	guide_controls = VBoxContainer.new()
	guide_controls.add_theme_constant_override("separation", 6)
	guide_pages[Guide.CONTROLS].add_child(guide_controls)
	var credits := _label(guide_pages[Guide.CONTROLS], SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	credits.text = GUIDE_CREDITS
	credits.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	guide_turn = _label(guide_lines, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	guide_dots = _label(guide_lines, SMALL, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	guide_right = _guide_button()
	guide_right_label = guide_right.get_child(0)
	guide_left = _guide_button()
	guide_left_label = guide_left.get_child(0)
	guide_replay = make_button(self, Guide.REPLAY, GUIDE_REPLAY)
	guide_replay.visible = false
	guide_box.visible = false
	coach_arrow = TextureRect.new()
	coach_arrow.texture = Sprites.alone("coach_arrow")
	coach_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coach_arrow.visible = false
	add_child(coach_arrow)
	coach_box = _panel(self, PAUSE_PANEL, 4.0)
	(coach_box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = GOLD
	var coach_row := HBoxContainer.new()
	coach_row.add_theme_constant_override("separation", int(COACH_GAP))
	coach_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coach_box.add_child(coach_row)
	coach_count = _label(coach_row, SMALL, MUTED)
	var coach_lines := VBoxContainer.new()
	coach_lines.add_theme_constant_override("separation", 0)
	coach_row.add_child(coach_lines)
	coach_label = _label(coach_lines, BIG, GOLD)
	coach_how = _label(coach_lines, SMALL, MUTED)
	coach_box.visible = false

	choose_box = frame_ground(self)
	choose_title = frame_title(self, CHOOSE_TITLE)
	choose_hint = frame_hint(self)
	for i in Chooser.ids().size():
		choose_cards.append(_char_card(i, Chooser.ids()[i]))
	choose_long = make_button(self, Chooser.LONG, "")
	choose_long_label = choose_long.get_child(0)
	to_map = make_button(self, Journey.TO_MAP, BACK_WORD)
	for n in [choose_box, choose_title, choose_hint, choose_long, to_map]:
		n.visible = false

	_map_build()
	_camp_build()

	gear_view = GearView.new()
	add_child(gear_view)
	gear_view.build(self)
	board_view = BoardView.new()
	add_child(board_view)
	board_view.build(self)
	result_view = ResultView.new()
	add_child(result_view)
	result_view.build(self)

	flier = TextureRect.new()
	flier.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flier.stretch_mode = TextureRect.STRETCH_SCALE
	flier.visible = false
	add_child(flier)
	shown_score = w.score


## Call once after each world.step(): notices a card taken, counts the hint down, notices new things.
func after_step(w) -> void:
	if w.score < shown_score: # a new run
		shown_score = w.score
		gain_age = -1.0
	for ev in w.events:
		if ev.kind != "took":
			continue
		taken = last_offer.find(ev.id)
		take_age = 0.0
		if Config.FILLERS.has(ev.id):
			told_age = 0.0
			_fill_told(w, ev.id)
		elif taken >= 0:
			fly_id = ev.id
			var icon: TextureRect = offers[taken].icon
			fly_from = icon.get_global_rect().get_center()
	if w.score > shown_score:
		gain = (gain if gain_age >= 0.0 and gain_age < GAIN_TIME * 0.6 else 0) + w.score - shown_score
		gain_age = 0.0
		pop = 1.0
		shown_score = w.score
	coach.step(w)
	_hints(w)


## Call after each world step with the run of kills (Juice.combo) and whether that step added to it.
func combo_step(n: int, grew: bool) -> void:
	if grew and n >= Juice.COMBO_SHOWN:
		combo_n = n
		combo_pop = 1.0
		combo_fade = -1.0
	elif n < combo_n and combo_fade < 0.0: # the run is over (or a new one has started under the shown count)
		combo_fade = 0.0


## The font size and colour of a run of n kills (COMBO_LOOKS).
static func combo_look(n: int) -> Array:
	for look in COMBO_LOOKS:
		if n >= look[0]:
			return [look[1], look[2]]
	return [SMALL, CREAM]


func _combo_frame(w, delta: float) -> void:
	if combo_fade >= 0.0:
		combo_fade += delta
		if combo_fade >= COMBO_FADE:
			combo_n = 0
			combo_fade = -1.0
	combo_label.visible = combo_n > 0 and not ENDINGS.has(w.phase) and not paused
	if not combo_label.visible:
		return
	combo_pop = maxf(0.0, combo_pop - delta / COMBO_POP)
	var look := combo_look(combo_n)
	var f := font(look[0])
	if f != null:
		combo_label.add_theme_font_override("font", f)
	combo_label.add_theme_font_size_override("font_size", look[0])
	combo_label.add_theme_color_override("font_color", look[1].lerp(Color.WHITE, combo_pop * combo_pop))
	combo_label.text = COMBO_WORD % combo_n
	var k := maxf(0.0, combo_fade) / COMBO_FADE
	combo_label.modulate.a = 1.0 - k * k
	var width := _width(combo_label) + 2.0
	combo_label.size = Vector2(width, look[0] + 4.0)
	var at: Vector2 = w.player.pos - painter.cam + Vector2(-width / 2.0, -COMBO_ABOVE - combo_label.size.y - COMBO_RISE * k)
	combo_label.position = at.clamp(Vector2(2.0, 2.0), Painter.VIEW - combo_label.size - Vector2(2.0, 2.0)).round()
	combo_label.pivot_offset = Vector2(width / 2.0, combo_label.size.y)
	combo_label.scale = Vector2.ONE * (1.0 + COMBO_GROW * combo_pop * combo_pop)


## The climb's words (ClimbGuide.words: the torch in hand for SET_OUT seconds from setting out) over the stand or
## the keeper, in the view's pixels: kept off the HUD's
## panels and the hint along the bottom (under the stand instead, or not at all), hidden off the view.
func _climb_frame(w, delta: float) -> void:
	if w.travel and w.climb.leg != climb_leg:
		climb_leg = w.climb.leg
		climb_age = 0.0
	climb_age += delta
	var said: Dictionary = ClimbGuide.words(w, climb_age < ClimbGuide.SET_OUT)
	climb_words.visible = not said.is_empty() and front_screen() == "" and not paused
	if not climb_words.visible:
		return
	climb_words.text = said.text
	climb_words.size = Vector2(_width(climb_words) + 2.0, SMALL + 4.0)
	var clear: Array = painter.hud_rects(w)
	if hint_box.visible:
		clear.append(Rect2(hint_box.position, hint_box.size))
	var at = ClimbGuide.place(said.at, climb_words.size, painter.cam, Painter.VIEW, clear, said.under)
	climb_words.visible = at != null
	if at != null:
		climb_words.position = at


func set_paused(on: bool, w) -> void:
	paused = on
	quit_asked = false
	if on:
		_fill_pause(w)


## Call every drawn frame.
func frame(w, delta: float) -> void:
	clock_time += delta
	press.text = PICK_TOUCH if touch else PICK_KEYS
	result_world = w
	first_words.text = GO_ON
	second_words.text = NEW
	end_keys.text = WIN_KEYS
	winbox.frame(delta)
	pause_keys.text = (PAUSE_TOUCH if touch else PAUSE_KEYS) + (PAUSE_QUIT_KEY if quit_shown and not touch else "")
	pause_quit.visible = quit_shown
	pause_quit_room.visible = quit_shown
	(pause_quit.get_child(0) as Label).text = PAUSE_QUIT_SURE if quit_asked else PAUSE_QUIT
	style_button(pause_quit, quit_asked)
	_top(w, delta)
	var front := front_screen()
	if front != "": # the key that uncovers it must not also move or take a card
		picker.hold()
	else:
		picker.frame(delta)
	if front != "": # the offer (or the ending) waits under the screen, and is dealt once it is gone
		box.visible = false
	else:
		_offer(w, delta)
	_guide_frame(delta)
	_choose_frame(delta)
	_map_frame(w, delta)
	_camp_frame(delta)
	gear_view.frame(delta)
	board_view.frame(delta)
	result_view.frame(delta)
	if coach.finished and not records.was_told(Coach.TOLD):
		records.tell(Coach.TOLD)
	_coach_frame(w)
	_flight(w, delta)
	_told(w, delta)
	_hint_frame(w, delta)
	_combo_frame(w, delta)
	_climb_frame(w, delta)
	pause_box.visible = front == "pause"
	if pause_box.visible:
		pause_box.reset_size()
		pause_box.position = ((Painter.VIEW - pause_box.size) / 2.0).round()
	var end_up: bool = ENDINGS.has(w.phase) or winning
	for n in [night_label, score_word, score_label, hp_label]: # the HUD's words that are always up but under a screen
		n.visible = front == ""
	if front != "": # one rule for every screen: it alone is drawn, over the field dimmed at one strength
		_hide_hud()
	painter.hud_shown = front == ""
	var target := SCREEN_SCRIM if front != "" else (0.5 if end_up else (0.45 if w.phase == "pick" else 0.0))
	if taken >= 0:
		target = 0.45 * (1.0 - take_age / TAKE_TIME)
	painter.scrim = move_toward(painter.scrim, target, delta * 3.0)


## The screen in front, or "" when none is: the leaderboard, the equipment, the chests, the camp, the map, the guide
## (over any of the rest, as H brings it over the pause), the choosing screen, a run's result, the pause. A screen
## hides everything under it (the HUD, the offer, the pause under the guide) and dims the field at SCREEN_SCRIM; the
## boxes over the field (the offer, the win) are not screens and leave the HUD showing (docs/DECISIONS.md).
func front_screen() -> String:
	for s in [["board", boarding], ["gear", gearing], ["chests", chesting], ["camp", camping], ["map", mapping], ["guide", intro], ["choose", choosing], ["result", resulting], ["pause", paused]]:
		if s[1]:
			return s[0]
	return ""


## Everything of the HUD's that is words, hidden for a frame under a screen (the painter leaves out its pictures:
## Painter.hud_shown).
func _hide_hud() -> void:
	for n in [night_label, omen_label, score_word, score_label, gain_label, combo_label, clock_word, clock, fuel_time, hp_label,
			coming_label, lord_name, lord_hp, told_box, hint_box, coach_box, coach_arrow, climb_words] + boss_names + boss_hps:
		n.visible = false


## The night, the score (popping as it rises), the clock until dawn, how long the torch lasts, each boss's name, and
## the line for what is on its way.
func _top(w, delta: float) -> void:
	var night: bool = w.phase == "night"
	if w.region != "" and w.endless: # a region's endless: where, and how far
		night_label.text = "%s · %d번째 밤" % [run_place(w.region, true), w.night]
	else:
		night_label.text = ("%s%s · 밤 %d/%d" % [w.R.name, MASTERY_AFTER % w.mastery if w.mastery > 0 else "", w.night, w.R.nights]) if w.region != "" else "%d번째 밤" % w.night
	score_label.text = str(w.score)
	pop = maxf(0.0, pop - delta / POP_TIME)
	var right := Painter.VIEW.x - 4.0
	var score_w := _width(score_label)
	score_label.size = Vector2(score_w + 2.0, 14.0)
	score_label.position = Vector2(right - score_label.size.x, 1.0)
	score_label.pivot_offset = Vector2(score_label.size.x, 8.0)
	score_label.scale = Vector2.ONE * (1.0 + POP_GROW * pop * pop)
	score_label.add_theme_color_override("font_color", GOLD.lerp(Color.WHITE, pop))
	var word_w := _width(score_word)
	score_word.size = Vector2(word_w + 2.0, 12.0)
	score_word.position = Vector2(right - score_w * score_label.scale.x - 4.0 - score_word.size.x, 2.0)
	var night_w := _width(night_label)
	night_label.size = Vector2(night_w + 2.0, 12.0)
	night_label.position = Vector2(right - night_label.size.x, 13.0)
	omen_label.visible = w.omen != ""
	var omen_w := 0.0
	if omen_label.visible:
		omen_label.text = Config.OMENS[w.omen].name
		omen_w = _width(omen_label) + OMEN_GAP
		omen_label.size = Vector2(omen_w - OMEN_GAP + 2.0, 12.0)
		omen_label.position = Vector2(night_label.position.x - OMEN_GAP - omen_label.size.x + 2.0, 13.0)
	painter.score_panel = Vector2(maxf(score_w + 4.0 + word_w, night_w + omen_w), 25.0)
	gain_label.visible = gain_age >= 0.0 and gain_age < GAIN_TIME
	if gain_label.visible:
		gain_age += delta
		var k := gain_age / GAIN_TIME
		gain_label.text = "+%d" % gain
		gain_label.size = Vector2(_width(gain_label) + 2.0, 12.0)
		gain_label.position = Vector2(right - gain_label.size.x, 25.0 - GAIN_RISE * k)
		gain_label.modulate.a = 1.0 - k * k
	elif gain_age >= GAIN_TIME:
		gain_age = -1.0

	var left := maxf(0.0, Config.NIGHT.length - w.time)
	clock.visible = night
	clock_word.visible = night
	clock.text = _clock(left)
	clock_word.text = CLIMB_WORD if w.travel else "새벽까지"
	if w.travel: # the heart's climb at dawn: no clock runs on the road, it goes on at the next outpost
		clock.text = CLIMB_TO if w.climb.leg < w.climb.stands.size() - 2 else CLIMB_LAST
		left = Config.NIGHT.length
	elif w.torchless(): # the heart's finale: no dawn comes while the lord stands, so no clock counts toward one
		clock.text = LORD_GOAL
		left = Config.NIGHT.length
	elif w.dawn_waits() and left <= 0.0: # the journey's last night waits for its boss
		clock.text = BOSS_GOAL
	var soon := left < DAWN_SOON_SECONDS
	var second := int(ceilf(left))
	if soon and second != last_second:
		tick = 1.0
	last_second = second
	tick = maxf(0.0, tick - delta / POP_TIME)
	clock.add_theme_color_override("font_color", WARM if w.torchless() else RED if w.dawn_waits() and left <= 0.0 else GOLD if soon else CREAM)
	clock_word.visible = night and not (clock.text == LORD_GOAL or clock.text == BOSS_GOAL) # the order alone fills the panel
	var cw := _width(clock)
	var ww := _width(clock_word) if clock_word.visible else -4.0
	var x := roundf((Painter.VIEW.x - (cw + 4.0 + ww)) / 2.0)
	clock_word.size = Vector2(ww + 2.0, 12.0)
	clock_word.position = Vector2(x, 2.0)
	clock.size = Vector2(cw + 2.0, 16.0)
	clock.position = Vector2(x + ww + 4.0, 0.0)
	painter.clock_line = cw + 4.0 + ww + 2.0 + Painter.HUD_PAD * 2.0
	clock.pivot_offset = clock.size / 2.0
	clock.scale = Vector2.ONE * (1.0 + 0.25 * tick * tick)

	fuel_time.visible = night
	var bar: Rect2 = Painter.fuel_bar(w)
	fuel_time.position = Vector2(bar.end.x + Painter.HUD_FUEL_TEXT, bar.position.y + bar.size.y / 2.0 - 7.0)
	var smothered: bool = Painter.smothered(w)
	fuel_time.text = (FUEL_LEFT % _clock(Painter.fuel_left(w)) + (" 덮임!" if smothered else "")) if w.fuel > 0.0 else "불 꺼짐"
	if w.dark:
		fuel_time.text = LANTERN % roundi(w.lantern * 100.0)
	fuel_time.size = Vector2(_width(fuel_time) + 2.0, 12.0)
	fuel_time.add_theme_color_override("font_color", RED if Painter.fuel_low(w) or smothered else CREAM)
	painter.fuel_text_width = _width(fuel_time) if night else 0.0
	hp_label.text = HP_WORDS % [w.player.hp, w.max_hp()]
	hp_label.size = Vector2(_width(hp_label) + 2.0, 12.0)
	hp_label.position = Vector2(Painter.HUD_HP.end.x + Painter.HUD_FUEL_TEXT, Painter.HUD_HP.get_center().y - 7.0)
	hp_label.add_theme_color_override("font_color", RED if w.player.hp <= Juice.LOW_HP else CREAM)
	painter.hp_text_width = _width(hp_label)

	var lord = BossPainter.lord(w)
	lord_name.visible = night and lord != null
	lord_hp.visible = lord_name.visible
	if lord_name.visible:
		lord_name.text = lord.T.name
		_hp_words(lord_hp, lord)
	var here: Array = Painter.bosses(w)
	for i in boss_names.size():
		boss_names[i].visible = night and i < here.size()
		boss_hps[i].visible = boss_names[i].visible
		if boss_names[i].visible:
			boss_names[i].text = here[i].T.name
			_hp_words(boss_hps[i], here[i])
	var coming: Array = w.bosses_coming()
	var packs: Array = w.surges_coming()
	coming_label.visible = night and not (coming.is_empty() and packs.is_empty())
	if coming_label.visible:
		coming_label.text = coming_line(Config.ENEMY_TYPES[coming[0].kind].name, BOSS_COMING) if not coming.is_empty() else coming_line(PACK % Looks.kind_name(packs[0].kind), PACK_COMING)
		coming_label.position = Vector2(Painter.BOSS_BAR.position.x, Painter.boss_bar(here.size()).position.y - 5.0)


## A boss's hp and its full hp, written on label beside its bar.
func _hp_words(label: Label, e) -> void:
	label.text = BOSS_HP % [maxi(0, e.hp), e.full_hp]
	label.size = Vector2(_width(label) + 2.0, 12.0)


## The line for what is on its way: who, and what it does (BOSS_COMING, PACK_COMING), as a noun line: "슬라임 왕 등장!".
static func coming_line(who: String, does: String) -> String:
	return "%s %s" % [who, does]


## The box in the middle: the offer while you pick (and the taken card playing out just after), or, while the win box
## is up (winning), what the run that just won has kept. An ending has its own screen (src/result_view.gd).
func _offer(w, delta: float) -> void:
	var picking: bool = w.phase == "pick" and not winning # the offer of the night after the win waits under its box
	var end_up: bool = winning
	if picking:
		var key := ",".join(w.offer) + "/%d/%d/%s/%d" % [w.picks.size(), w.night, w.character, w.rerolls]
		if key != offer_key:
			offer_key = key
			deal = 0.0
			taken = -1
			_fill_cards(w)
			picker.show(w.offer.size())
		last_offer = w.offer.duplicate()
		deal += delta
	else:
		offer_key = ""
		picker.close()
	if taken >= 0:
		take_age += delta
		if take_age >= TAKE_TIME:
			taken = -1
	var cards_on := picking or taken >= 0
	box.visible = cards_on or end_up
	if not box.visible:
		return
	heading.visible = true
	row.visible = cards_on and not end_up
	reroll.visible = picking
	if picking:
		reroll_label.text = REROLL_WORDS % w.rerolls
		reroll_label.add_theme_color_override("font_color", GOLD if w.can_reroll() else MUTED)
		reroll.modulate.a = 1.0 if w.can_reroll() else REROLL_OFF
	for n in [foot, held_head, held_flow, opened_line, end_buttons, end_seed]:
		n.visible = end_up
	end_keys.visible = end_up and not touch
	subheading.visible = not end_up
	if end_up:
		_fill_end(w)
	elif picking:
		heading.add_theme_font_size_override("font_size", BIG)
		heading.add_theme_color_override("font_color", WARM)
		subheading.add_theme_color_override("font_color", MUTED)
		if w.time == 0.0: # the offer at dusk, between two nights: until the run is won, it says how far the goal is
			heading.text = "%d번째 밤" % w.night
			subheading.text = dusk_words(w) + "횃불이 힘을 하나 내어 줌"
		else:
			heading.text = "한밤중"
			subheading.text = "횃불이 힘을 하나 더 내어 줌"
	omen_row.visible = cards_on and not end_up and w.omen != ""
	if omen_row.visible:
		omen_name.text = Config.OMENS[w.omen].name
		omen_text.text = Config.OMENS[w.omen].text
	var fade := 1.0
	if taken >= 0:
		fade = 1.0 - smoothstep(0.3, 1.0, take_age / TAKE_TIME)
	elif not end_up:
		fade = clampf(deal / FADE, 0.0, 1.0)
	box.self_modulate.a = fade
	for n in [heading, subheading, omen_row, press]:
		n.modulate.a = fade
	reroll.modulate.a *= fade
	if row.visible:
		_cards(w, delta)
	box.reset_size()
	var top := roundf((Painter.VIEW.y - box.size.y) / 2.0)
	if (Painter.VIEW.x - box.size.x) / 2.0 < painter.hud_right(w): # keep clear of the HUD's top-left panel
		top = maxf(top, Painter.hud_bottom(w) + 3.0)
	top = minf(top, Painter.VIEW.y - box.size.y - 2.0)
	box.position = Vector2(roundf((Painter.VIEW.x - box.size.x) / 2.0), top)


## What a dusk's offer says first: on the first night the goal, on a later one that dawn came and how many more
## dawns win the run; once the run is won (or its start was past the goal), only that dawn came.
static func dusk_words(w) -> String:
	if not w.endless: # a journey: toward its clear, not the win
		return JOURNEY_FIRST % w.R.nights if w.night == 1 else JOURNEY_LEFT % (w.R.nights - w.night + 1)
	if w.won or w.night > w.goal:
		return "새벽이 밝음! "
	return GOAL_FIRST % w.goal if w.night == 1 else GOAL_LEFT % (w.goal - w.night + 1)


## The buttons of the win box, for a tap or a click (src/touch.gd): action -> where it is drawn, "go_on" and
## "restart". An ending's buttons are its screen's own (src/result.gd), tapped as every screen's are.
## Where the pause screen's way out (PAUSE_QUIT) is drawn, or an empty rect while it is not up.
func quit_rect() -> Rect2:
	return pause_quit.get_global_rect() if paused and quit_shown and pause_box.visible else Rect2()


func targets(_w) -> Dictionary:
	if winning:
		return { "go_on": first_box.get_global_rect(), "restart": second_box.get_global_rect() }
	return {}


## One of the two buttons under a win: a small edged box with its words, in end_buttons. Both are
## steady, so that neither reads as switched off; the first is told apart by a gold edge and a lighter fill.
func _end_button(first: bool) -> PanelContainer:
	var b := make_button(end_buttons, Rect2(Vector2.ZERO, BUTTON), "", false, 2.0)
	var style: StyleBoxFlat = b.get_theme_stylebox("panel")
	style.bg_color = BUTTON_FIRST if first else CARD_BACK
	style.border_color = GOLD if first else CARD_EDGE
	return b


## Each card's place and look this frame: dealt in, bobbing, lifted when focused, or taken.
func _cards(w, delta: float) -> void:
	var shown := []
	for i in offers.size():
		if offers[i].card.visible:
			shown.append(i)
	var focus: int = picker.focus if picker.open and bot_slot == 0 else -1 # the keys' card, which the mouse also moves
	if bot_slot > 0 and bot_looked >= BOT_FOCUS_AT and taken < 0:
		focus = mini(bot_slot, shown.size()) - 1
	if taken >= 0:
		focus = taken
	for i in shown:
		var o: Dictionary = offers[i]
		var card: PanelContainer = o.card
		var base: Vector2 = o.base
		var k := clampf((deal - i * DEAL_APART) / DEAL_TIME, 0.0, 1.0)
		o.focus = move_toward(o.focus, 1.0 if focus == i else 0.0, delta * FOCUS_RATE)
		var f: float = o.focus
		var pos := base + Vector2(0.0, (1.0 - _back(k)) * DEAL_DROP)
		if k >= 1.0:
			pos.y += sin(clock_time * BOB_SPEED + i * 1.7) * BOB * (1.0 - f)
		pos.y -= f * FOCUS_LIFT
		var size := Vector2(smoothstep(0.0, 1.0, k), 1.0) * (1.0 + FOCUS_GROW * f)
		var tint := Color(1.0, 1.0, 1.0, clampf(k * 2.5, 0.0, 1.0))
		if focus >= 0 and focus != i:
			tint = Color(UNFOCUSED, UNFOCUSED, UNFOCUSED, tint.a)
		if taken >= 0:
			var t := take_age / TAKE_TIME
			if i == taken:
				size *= 1.0 + 0.12 * sin(minf(t * 2.0, 1.0) * PI)
				var glow := 0.7 * (1.0 - t)
				tint = Color(1.0 + glow, 1.0 + glow, 1.0 + glow, 1.0 - smoothstep(0.55, 1.0, t))
			else:
				pos.y += TAKE_FALL * t * t
				tint.a *= 1.0 - minf(1.0, t * 3.0)
		card.position = pos.round() if k >= 1.0 and f == 0.0 and taken < 0 else pos
		card.scale = size
		card.modulate = tint
		style_focus(o.style, f, 5.0, o.edge)
		o.key_style.bg_color = o.edge.lerp(GOLD, f)


## The card slot under the mouse (or under at, a point on the screen, such as where a click or a tap landed), or -1.
func _hovered(shown: Array, at = null) -> int:
	if bot_slot > 0 or taken >= 0 or not row.is_visible_in_tree():
		return -1
	var m := row.get_local_mouse_position() if at == null else row.get_global_transform_with_canvas().affine_inverse() * (at as Vector2)
	for i in shown:
		var r := Rect2(offers[i].base, offers[i].card.size)
		if r.has_point(m) and deal >= i * DEAL_APART + DEAL_TIME * 0.5:
			return i
	return -1


func _input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	var moved := event as InputEventMouseMotion
	if paused or intro or choosing or mapping or camping or offer_key == "":
		return
	var shown := []
	for i in offers.size():
		if offers[i].card.visible:
			shown.append(i)
	if moved != null: # the mouse moving onto a card brings it into focus; one standing still leaves the keys' focus be
		picker.hover(_hovered(shown, moved.position))
		return
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT:
		return
	var i := _hovered(shown, b.position) # a tap moves no mouse, so where it landed is the event's own place
	if i >= 0:
		chosen.emit(i)
	elif bot_slot == 0 and reroll.is_visible_in_tree() and picker.reroll_at(row.get_global_transform_with_canvas().affine_inverse() * b.position, row.custom_minimum_size.x, cards_bottom):
		rerolled.emit()


## Puts this offer's words on its cards, makes them all as tall as the tallest, and lays them out.
func _fill_cards(w) -> void:
	var shown := 0
	for i in offers.size():
		var o: Dictionary = offers[i]
		var on: bool = i < w.offer.size()
		o.card.visible = on
		o.focus = 0.0
		if not on:
			continue
		shown += 1
		var id: String = w.offer[i]
		var filler: bool = Config.FILLERS.has(id)
		var next: int = 1 if filler else w.level(id) + 1
		var u: Dictionary = Config.FILLERS[id] if filler else World.upgrade(id, next, w.character)
		var icon: Texture2D = painter.icon(id, true, w.character)
		o.icon.texture = icon
		o.icon.custom_minimum_size = icon.get_size() * CARD_ICON
		o.name.text = u.name # its level is in the tag over it, once
		var rare: bool = u.get("rare", false)
		var combo: bool = u.has("needs")
		o.edge = COMBO if combo else RARE if rare else CARD_EDGE
		if filler:
			o.tag.text = TAG_FILLER
			o.tag.add_theme_color_override("font_color", MUTED)
			o.side.text = FILLER_SIDE
			o.side.add_theme_color_override("font_color", MUTED)
		else:
			var most := World.max_level(id)
			o.tag.text = (TAG_COMBO if combo else TAG_RARE if rare else TAG_OWN if u.has("only") else "") + (TAG_NEW if next == 1 else TAG_LEVEL % [next, most])
			o.tag.add_theme_color_override("font_color", COMBO if combo else RARE if rare else FRESH if next == 1 else GOLD)
			o.side.text = Looks.side_name(Looks.side(id), w.character) + ("" if World.takes_slot(id) else FREE_SLOT)
			o.side.add_theme_color_override("font_color", SIDE_COLOUR[Looks.side(id)])
		o.text.text = _wrap(o.text, w.card_text(u), CARD_TEXT_WIDTH)
		o.hint.text = "" if filler else _wrap(o.hint, combo_hint(w, id), CARD_TEXT_WIDTH)
		o.hint.visible = o.hint.text != ""
		o.card.custom_minimum_size = CARD
		o.card.size = Vector2.ZERO
	var tall := 0.0
	for o in offers:
		if o.card.visible:
			tall = maxf(tall, o.card.get_combined_minimum_size().y)
	var width := shown * CARD.x + (shown - 1) * CARD_GAP
	var full := offers.size() * CARD.x + (offers.size() - 1) * CARD_GAP
	cards_bottom = FOCUS_LIFT + 1.0 + tall
	var button := Picker.reroll_rect(full, cards_bottom)
	row.custom_minimum_size = Vector2(full, button.end.y + 1.0)
	press.position = Vector2(0.0, cards_bottom + 1.0)
	press.size = Vector2(full, button.position.y - cards_bottom - 2.0)
	reroll.position = button.position
	reroll.size = button.size
	for i in shown:
		var o: Dictionary = offers[i]
		o.card.custom_minimum_size = Vector2(CARD.x, tall)
		o.card.size = Vector2(CARD.x, tall)
		o.card.pivot_offset = o.card.size / 2.0
		o.base = Vector2((full - width) / 2.0 + i * (CARD.x + CARD_GAP), FOCUS_LIFT + 1.0)


## One offer card: the key in a badge, new or which level, the icon enlarged, the name, its side, what it does.
func _card(i: int) -> Dictionary:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BACK
	style.border_color = CARD_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(3.0)
	card.add_theme_stylebox_override("panel", style)
	row.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	card.add_child(stack)
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 4)
	stack.add_child(badge_row)
	var key := _label(badge_row, SMALL, INK, HORIZONTAL_ALIGNMENT_CENTER)
	key.remove_theme_constant_override("outline_size")
	key.text = str(i + 1)
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = CARD_EDGE
	key_style.set_corner_radius_all(2)
	key_style.content_margin_left = 4.0
	key_style.content_margin_right = 4.0
	key.add_theme_stylebox_override("normal", key_style)
	var tag := _label(badge_row, SMALL, FRESH, HORIZONTAL_ALIGNMENT_CENTER)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stack.add_child(icon)
	var name := _label(stack, SMALL, WARM, HORIZONTAL_ALIGNMENT_CENTER)
	var side := _label(stack, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var text := _label(stack, SMALL, CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	text.remove_theme_constant_override("outline_size")
	var hint := _label(stack, SMALL, COMBO, HORIZONTAL_ALIGNMENT_CENTER)
	return { "card": card, "style": style, "key": key, "key_style": key_style, "tag": tag, "icon": icon, "name": name,
		"side": side, "text": text, "hint": hint, "focus": 0.0, "base": Vector2.ZERO, "edge": CARD_EDGE }


## What an upgrade combines with and into what, for its card and its line on the pause screen: COMBO_HINT for each
## combined upgrade (a row of Config.UPGRADES with needs) that names it and that this keeper can still come to hold
## (World.can_combine). "" for an upgrade that is no ingredient, or whose combination can no longer happen.
static func combo_hint(w, id: String) -> String:
	var lines := []
	for made in Config.UPGRADES:
		var needs: Array = Config.UPGRADES[made].get("needs", [])
		if needs.has(id) and w.can_combine(made):
			var other: String = needs.filter(func(part): return part != id)[0]
			lines.append(COMBO_HINT % [World.upgrade_row(other, w.character).name, World.upgrade_row(made, w.character).name])
	return "\n".join(lines)


## The win box: the title, the keeper and the score, what this run opened, the upgrades held by name, and in the
## corner the run's seed.
func _fill_end(w) -> void:
	heading.add_theme_font_size_override("font_size", HUGE)
	heading.text = WIN_TITLE
	heading.add_theme_color_override("font_color", GOLD)
	foot.text = WIN_LINE % [Config.CHARACTERS[w.character].name, w.goal, w.score]
	foot.add_theme_color_override("font_color", CREAM)
	var opened: Array = records.fresh.map(func(id): return LONG_NAME if id == Records.LONG else Config.CHARACTERS[id].name)
	opened_line.visible = not opened.is_empty()
	opened_line.text = OPENED % ", ".join(opened)
	var ids := Painter.held(w)
	held_head.visible = not ids.is_empty()
	held_flow.visible = not ids.is_empty()
	var key := ",".join(ids) + str(w.picks.size())
	if held_flow.get_meta("key", "") != key:
		held_flow.set_meta("key", key)
		for c in held_flow.get_children():
			c.queue_free()
		for side in Looks.SIDES:
			for id in ids:
				if Looks.side(id) == side:
					held_flow.add_child(_held_item(w, id))
	_write_seed(end_seed, heading, w)


## A label for the run's seed: small and quiet, lying over a box's lines in its top right corner, beside the title in
## the middle of the box's first line. It takes no line of its own, so the box is no taller for it.
func _seed_label(over: PanelContainer) -> Label:
	var l := _label(over, SMALL, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return l


## Writes the run's seed in its label (_seed_label), which shares a line with title. The label asks for the width of
## the title with the seed at both its ends, so the box is always wide enough that the two do not meet.
func _write_seed(label: Label, title: Label, w) -> void:
	label.text = "" # the seed is not shown to players (docs/DECISIONS.md); --seed=N still plays one
	label.custom_minimum_size.x = _width(title) + 2.0 * (_width(label) + SEED_GAP)


## An upgrade held, as a small row: its icon, then its name and level in its side's colour (and, when last, that a
## level is the last).
func _held_item(w, id: String, last := false) -> HBoxContainer:
	var level: int = w.level(id)
	var u: Dictionary = World.upgrade(id, level, w.character)
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 3)
	var icon := _icon(item)
	icon.texture = painter.icon(id, true, w.character)
	icon.custom_minimum_size = icon.texture.get_size()
	var name := _label(item, SMALL, SIDE_COLOUR[Looks.side(id)])
	name.text = u.name + (LEVEL % level if level > 1 else "") + (" (최대)" if last and level >= World.max_level(id) and level > 1 else "") + (COMBO_HELD if u.has("needs") else "")
	if id == "vampire": # the kills it wants grow every night: say how far along tonight's count is
		name.text += "  %d/%d" % [w.blade_kills, w.vamp_need()]
	return item


## The pause screen: a head per side, then the upgrades held, the torch's first, each on a line of its own with what
## it does. A held ingredient's line also says what it combines into (combo_hint) while the box stays inside the view
## with those; when it would not, no line says it, and every line still says what its upgrade does. In the corner
## the run's seed.
func _fill_pause(w) -> void:
	_write_seed(pause_seed, pause_title, w)
	_pause_rows(w, true)
	if pause_box.get_combined_minimum_size().y > Painter.VIEW.y - PAUSE_EDGE:
		_pause_rows(w, false)


## The heads (per side: its name, a pip per slot of Config.BUILD.slots, the filled ones in the side's colour, and how
## many are filled) and the list under them.
func _pause_rows(w, hints: bool) -> void:
	for c in pause_heads.get_children() + pause_list.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var ids := Painter.held(w)
	for side in Looks.SIDES:
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 2)
		pause_heads.add_child(head)
		_label(head, SMALL, SIDE_COLOUR[side]).text = Looks.side_name(side, w.character) + " "
		for n in w.slots(side):
			var pip := ColorRect.new()
			pip.custom_minimum_size = SLOT_PIP
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.color = SIDE_COLOUR[side] if n < w.slots_used(side) else CHOOSE_PIP_OFF
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(pip)
		_label(head, SMALL, MUTED).text = " " + SLOTS % [w.slots_used(side), w.slots(side)]
		var mine := ids.filter(func(id): return Looks.side(id) == side)
		if not mine.is_empty() and pause_list.get_child_count() > 0: # a gap between one side's lines and the next's
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0.0, PAUSE_GAP)
			pause_list.add_child(gap)
		for id in mine:
			_pause_item(w, id, hints)
	if ids.is_empty():
		_label(pause_list, SMALL, MUTED).text = NONE_HELD


## One upgrade's line in the pause list: _held_item and what it does, broken where the line ends. Its combo_hint
## (when hints) follows on the same line where there is room, and has a line of its own under the name where there is
## not.
func _pause_item(w, id: String, hints: bool) -> void:
	var item := _held_item(w, id, true)
	var name: Label = item.get_child(1)
	item.add_theme_constant_override("separation", int(PAUSE_GAP))
	pause_list.add_child(item)
	item.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var text := _label(item, SMALL, MUTED)
	text.remove_theme_constant_override("outline_size")
	var room: float = PAUSE_WIDTH - item.get_child(0).custom_minimum_size.x - _width(name) - 2.0 * PAUSE_GAP
	text.text = _wrap(text, w.card_text(World.upgrade(id, w.level(id), w.character)), room)
	var hint: String = combo_hint(w, id) if hints else ""
	if hint == "":
		return
	var line := item
	if text.text.contains("\n") or _width(text) + PAUSE_GAP + _text_width(hint) > room:
		line = HBoxContainer.new()
		line.add_theme_constant_override("separation", int(PAUSE_GAP))
		pause_list.add_child(line)
		var under_icon := Control.new()
		under_icon.custom_minimum_size = item.get_child(0).custom_minimum_size
		line.add_child(under_icon)
	_label(line, SMALL, COMBO).text = hint


## The icon of what was just taken flies from its card to its HUD tile, which then flashes.
func _flight(w, delta: float) -> void:
	painter.hidden_pick = ""
	if fly_id != "" and taken < 0 and take_age < FLY_FROM:
		take_age = FLY_FROM # the card was gone before the flight began (the box closed early)
	var t := (take_age - FLY_FROM) / FLY_TIME if fly_id != "" else -1.0
	if fly_id != "" and taken < 0:
		take_age += delta # keeps the clock running after the card is done
	if fly_id != "" and t < 1.0:
		painter.hidden_pick = fly_id
		flier.visible = t >= 0.0
		if t >= 0.0:
			var to := Painter.icon_spot(w, fly_id)
			var e := t * t * (3.0 - 2.0 * t)
			var at := fly_from.lerp(to, e) + Vector2(0.0, -FLY_ARC * sin(e * PI))
			var size := Painter.ICON_SIZE * lerpf(CARD_ICON, 1.0, e)
			flier.texture = painter.icon(fly_id, true, w.character)
			flier.size = Vector2(size, size)
			flier.position = at - flier.size / 2.0
	elif fly_id != "":
		flier.visible = false
		painter.flash_pick = fly_id
		flash_age = 0.0
		told_age = 0.0
		_fill_told(w, fly_id)
		fly_id = ""
	if flash_age >= 0.0:
		flash_age += delta
		painter.flash = maxf(0.0, 1.0 - flash_age / FLASH_TIME)
		if flash_age >= FLASH_TIME:
			flash_age = -1.0
			painter.flash_pick = ""


func _fill_told(w, id: String) -> void:
	var filler: bool = Config.FILLERS.has(id)
	var level: int = 1 if filler else w.level(id)
	var u: Dictionary = Config.FILLERS[id] if filler else World.upgrade(id, level, w.character)
	told_icon.texture = painter.icon(id, true, w.character)
	told_icon.custom_minimum_size = told_icon.texture.get_size() * CARD_ICON
	told_name.text = u.name + (TOLD_LEVEL % level if level > 1 else TOLD_NEW)
	told_text.text = _wrap(told_text, w.card_text(u), TOLD_WIDTH)
	told_time = TOLD_TIME
	if id == TALE:
		var tale := Story.next_tale(records, w.night)
		if records != null:
			records.tell(Story.TALE_TOLD % tale)
		told_text.text = _wrap(told_text, Story.TALES[tale], TOLD_WIDTH)
		told_time = TOLD_TALE_TIME


## The line naming what was just taken, under the clock, for a few seconds.
func _told(w, delta: float) -> void:
	told_box.visible = told_age >= 0.0 and told_age < told_time and w.phase == "night" and not paused
	if told_age >= 0.0:
		told_age += delta
		if told_age >= told_time:
			told_age = -1.0
	if not told_box.visible:
		return
	told_box.reset_size()
	var k := minf(told_age / FADE, 1.0) * minf((told_time - told_age) / (FADE * 2.0), 1.0)
	told_box.position = Vector2(roundf((Painter.VIEW.x - told_box.size.x) / 2.0), told_top(w) - (1.0 - minf(told_age / FADE, 1.0)) * HINT_RISE)
	told_box.modulate.a = k * _behind(w, Rect2(told_box.position, told_box.size))


## Where the line naming what was taken goes: under the lowest of the panels along the top.
static func told_top(w) -> float:
	return Painter.hud_bottom(w) + TOLD_GAP


## Notices each kind of thing the first time it turns up (ever, on this device: records.told) and queues a line
## about it; counts the showing one down. While a boss is on the field only a boss's own line comes up, so nothing
## else lies over the marks of its patterns: the others wait until it is gone.
func _hints(w) -> void:
	var here: Array = w.enemies.map(func(e): return Looks.thing(e.kind, e.tier))
	if not w.berries.is_empty():
		here.append("berry")
	for thing in here:
		if Looks.hint(thing, w.character) != "" and not hints_told.has(thing) and not records.was_told(thing):
			hints_told[thing] = true
			hints_waiting.append(thing)
	if w.phase == "night":
		hint_steps = maxi(0, hint_steps - 1)
		var next := next_hint(w, hints_waiting)
		if hint_steps == 0 and next >= 0:
			var thing: String = hints_waiting.pop_at(next)
			records.tell(thing)
			show_hint(w, thing)


## Puts a thing's line up along the bottom: its picture, its name and the rest wrapped so the box is at most
## HINT_WIDTH across.
func show_hint(w, thing: String) -> void:
	var line: String = Looks.hint(thing, w.character)
	var cut := line.find(": ")
	hint_name.text = line.substr(0, cut) if cut > 0 else ""
	var tex := Sprites.alone("berry" if thing == "berry" else Sprites.tiered(Looks.FRAMES[0] % thing.get_slice("~", 0), int(thing.get_slice("~", 1)) if "~" in thing else 1))
	hint_icon.texture = tex
	hint_icon.custom_minimum_size = tex.get_size() / (2.0 if tex.get_height() > 24 else 1.0)
	var room := HINT_WIDTH - hint_icon.custom_minimum_size.x - _width(hint_name) - 4.0 * 2.0 - 8.0 # the row's two gaps, the panel's margins
	hint_text.text = _wrap(hint_text, line.substr(cut + 2) if cut > 0 else line, room)
	if Story.BOSSES.has(thing): # a boss's line opens with who it is (src/story.gd)
		hint_text.text = _wrap(hint_text, Story.BOSSES[thing], room) + "\n" + hint_text.text
	hint_steps = HINT_STEPS
	hint_age = 0.0


## Which of the waiting things' lines comes up next: the first, or while a boss is on the field the first boss's;
## -1 for none.
static func next_hint(w, waiting: Array) -> int:
	var fight: bool = w.enemies.any(func(e): return e.T.get("boss", false) and not e.dead)
	for i in waiting.size():
		if not fight or Config.ENEMY_TYPES.get(String(waiting[i]).get_slice("~", 0), {}).get("boss", false):
			return i
	return -1


## The hint along the bottom (over the line for what is on its way when there is one), rising in, faded when
## something is behind it.
func _hint_frame(w, delta: float) -> void:
	hint_box.visible = hint_steps > 0 and w.phase == "night"
	if not hint_box.visible:
		return
	hint_age += delta
	hint_box.reset_size()
	var bottom := Painter.VIEW.y - HINT_BOTTOM
	if coming_label.visible:
		bottom = coming_label.position.y - 2.0
	elif boss_names[0].visible:
		bottom = minf(bottom, Painter.boss_bar(Painter.bosses(w).size() - 1).position.y - 7.0) # above the top bar's name and hp
	if coach_box.visible: # and over the step guide's line
		bottom = minf(bottom, coach_box.position.y - 2.0)
	var k := minf(hint_age / FADE, 1.0)
	hint_box.position = Vector2(roundf((Painter.VIEW.x - hint_box.size.x) / 2.0), roundf(bottom - hint_box.size.y + (1.0 - k) * HINT_RISE))
	var out := minf(1.0, hint_steps / (60.0 * FADE * 2.0))
	hint_box.modulate.a = k * out * _behind(w, Rect2(hint_box.position, hint_box.size))


## How solid a line over the field should be: faint while the keeper, something about to strike, or the arrow for
## a boss or a pack on its way is under it, and see-through while an enemy is.
func _behind(w, r: Rect2) -> float:
	var near := r.grow(BEHIND_MARGIN)
	var cam: Vector2 = painter.cam # the world's point at the view's top-left: these are the view's pixels
	if near.has_point(w.player.pos - cam):
		return BEHIND
	for b in w.bosses_coming() + w.surges_coming():
		if near.has_point(painter.coming_arrow(w, b.from - cam)[0]):
			return BEHIND
	var solid := 1.0
	for e in w.enemies:
		if e.move == "warn" and (near.has_point(e.pos - cam) or near.has_point(e.move_to - cam)):
			return BEHIND
		if r.grow(4.0).has_point(e.pos - cam):
			solid = BEHIND_ENEMY
	return solid


## Seconds as m:ss, rounded up so the clock reads 0:00 only when the time is really out.
static func _clock(seconds: float) -> String:
	if is_inf(seconds):
		return "-:--"
	var s := int(ceilf(seconds))
	return "%d:%02d" % [s / 60, s % 60]


## Ease out with a small overshoot, 0 to 1.
static func _back(k: float) -> float:
	var s := 1.6
	var t := k - 1.0
	return 1.0 + t * t * ((s + 1.0) * t + s)


## The words broken into lines at spaces only, each no wider than width in label's font. The label's own autowrap
## would also break inside a Korean word.
func _wrap(label: Label, words: String, width: float) -> String:
	return wrapped(label.get_theme_font("font"), words, width)


## words in font at size SMALL, broken as _wrap breaks them.
static func wrapped(font: Font, words: String, width: float) -> String:
	var lines: Array = []
	for word in words.split(" "):
		var longer: String = word if lines.is_empty() else lines[-1] + " " + word
		if not lines.is_empty() and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x <= width:
			lines[-1] = longer
		else:
			lines.append(word)
	return "\n".join(lines)


func _text_width(words: String) -> float:
	return clock_word.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x


## How wide a label's words are on screen.
static func _width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x


## The guide: the page that is up, its dots, and its buttons (the right one breathing once it listens).
func _guide_frame(delta: float) -> void:
	guide.frame(delta)
	guide_box.visible = intro
	guide_right.visible = intro
	guide_left.visible = intro and guide.start_shown() and not guide.last()
	guide_replay.visible = intro and guide.replay_shown()
	if not intro:
		return
	style_button(guide_replay, false, guide.listening())
	if guide_controls_touch != int(touch):
		guide_controls_touch = int(touch)
		for child in guide_controls.get_children():
			child.free()
		for line in GUIDE_TOUCH if touch else GUIDE_KEYS:
			_guide_row(guide_controls, line)
	for i in guide_pages.size():
		guide_pages[i].visible = i == guide.page
	if guide.page == Guide.TALES:
		guide_tales[0].text = Story.TALES_LEAD % [Story.heard(records), Story.TALES.size()]
		for i in Story.TALES.size():
			var heard: bool = records != null and records.was_told(Story.TALE_TOLD % i)
			guide_tales[i + 1].text = Story.TALES[i] if heard else Story.TALE_UNHEARD
			guide_tales[i + 1].add_theme_color_override("font_color", CREAM if heard else MUTED)
	var dots := []
	for i in Guide.PAGES:
		dots.append(GUIDE_DOT if i == guide.page else GUIDE_DOT_OFF)
	guide_dots.text = " ".join(dots)
	guide_turn.text = GUIDE_TURN_TOUCH if touch else GUIDE_TURN_KEYS
	var start := GUIDE_BACK if guide.returning else GUIDE_START
	guide_right_label.text = start if guide.last() else GUIDE_NEXT
	guide_left_label.text = start
	var ready: bool = guide.listening()
	guide_right.position = Guide.RIGHT.position
	guide_right.size = Guide.RIGHT.size
	guide_left.position = Guide.LEFT.position
	guide_left.size = Guide.LEFT.size
	guide_right.modulate.a = (0.75 + 0.25 * sin(clock_time * INTRO_BLINK)) if ready else GUIDE_WAITING
	guide_left.modulate.a = 1.0 if ready else GUIDE_WAITING


## The choosing screen: the cards dealt in one after another, bobbing, the one in focus lifted and gold-edged, the
## heading over them and what to press under them; the cards are drawn at Chooser.rect(), where they answer.
func _choose_frame(delta: float) -> void:
	chooser.frame(delta)
	choose_age = choose_age + delta if choosing else 0.0
	for n in [choose_box, choose_title, choose_hint]:
		n.visible = choosing and not intro
	choose_long.visible = choosing and chooser.long_open
	to_map.visible = choosing and maps_back
	for i in choose_cards.size():
		choose_cards[i].card.visible = choosing
	if not choosing:
		return
	var ready: bool = chooser.listening()
	choose_hint.text = CHOOSE_TOUCH if touch else CHOOSE_KEYS + (CHOOSE_KEY_LONG if chooser.long_open else "") + (CHOOSE_KEY_BACK if maps_back else "")
	style_button(to_map, false, ready)
	style_button(choose_long, false, ready)
	choose_long_label.text = LONG_WORDS % (ON if chooser.long else OFF)
	choose_long_label.add_theme_color_override("font_color", GOLD if chooser.long else MUTED)
	choose_long.size = Chooser.LONG.size
	for i in choose_cards.size():
		var c: Dictionary = choose_cards[i]
		var id: String = Chooser.ids()[i]
		var locked: bool = chooser.locked.has(id)
		var won: int = records.wins.get(id, 0)
		c.lock.visible = locked
		c.lock.pivot_offset = c.lock.size / 2.0
		c.portrait.self_modulate = LOCKED_SHADE if locked else Color.WHITE
		var words: String = LOCKED % Config.UNLOCKS.opens[id] if locked else Config.CHARACTERS[id].text
		if c.text.get_meta("words", "") != words:
			c.text.set_meta("words", words)
			c.text.text = _wrap(c.text, words, Chooser.CARD.x - 10.0)
		c.text.add_theme_color_override("font_color", GOLD if locked else CARD_TEXT)
		c.crown.visible = won > 0
		c.wins.visible = won > 0
		c.wins.text = WINS % won
	for i in choose_cards.size():
		var c: Dictionary = choose_cards[i]
		var card: PanelContainer = c.card
		var k := clampf((choose_age - i * DEAL_APART) / DEAL_TIME, 0.0, 1.0)
		c.focus = move_toward(c.focus, 1.0 if chooser.focus == i else 0.0, delta * FOCUS_RATE)
		var f: float = c.focus
		var pos: Vector2 = Chooser.rect(i).position + Vector2(0.0, (1.0 - _back(k)) * DEAL_DROP)
		if k >= 1.0:
			pos.y += sin(clock_time * BOB_SPEED + i * 1.7) * BOB * (1.0 - f)
		pos.y -= f * FOCUS_LIFT
		card.size = Chooser.CARD
		card.pivot_offset = Chooser.CARD / 2.0
		card.position = pos.round() if k >= 1.0 and f == 0.0 else pos
		card.scale = Vector2(smoothstep(0.0, 1.0, k), 1.0) * (1.0 + FOCUS_GROW * f)
		var shade := 1.0 if f > 0.5 else UNFOCUSED
		card.modulate = Color(shade, shade, shade, clampf(k * 2.5, 0.0, 1.0))
		var style: StyleBoxFlat = c.style
		style_focus(style, f, 5.0)
		c.key_style.bg_color = CARD_EDGE.lerp(GOLD, f)


## One character's card: its key, its picture enlarged, its name, what it does, a bar for its hearts and its other
## bars (Config.CHARACTERS), and its weakness.
func _char_card(i: int, id: String) -> Dictionary:
	var row_: Dictionary = Config.CHARACTERS[id]
	var card := PanelContainer.new()
	card.custom_minimum_size = Chooser.CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BACK
	style.border_color = CARD_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(4.0)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	card.add_child(stack)
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 3)
	stack.add_child(badge_row)
	var key := _label(badge_row, SMALL, INK, HORIZONTAL_ALIGNMENT_CENTER)
	key.remove_theme_constant_override("outline_size")
	key.text = str(i + 1)
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = CARD_EDGE
	key_style.set_corner_radius_all(2)
	key_style.content_margin_left = 4.0
	key_style.content_margin_right = 4.0
	key.add_theme_stylebox_override("normal", key_style)
	var crown := _icon(badge_row) # beside the key once this character has won: a crown and how many times
	crown.texture = Sprites.alone("crown")
	crown.custom_minimum_size = crown.texture.get_size()
	var wins := _label(badge_row, SMALL, GOLD)
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = Sprites.alone(Looks.character(id).sprite + "_down_a")
	portrait.custom_minimum_size = portrait.texture.get_size() * CHOOSE_PORTRAIT
	stack.add_child(portrait)
	var lock := TextureRect.new()
	lock.texture = Sprites.alone("lock")
	lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock.scale = Vector2(2.0, 2.0) # about its middle, which _choose_frame keeps as the card lays it out
	portrait.add_child(lock)
	_label(stack, BIG, WARM, HORIZONTAL_ALIGNMENT_CENTER).text = row_.name
	var text := _label(stack, SMALL, CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	text.remove_theme_constant_override("outline_size")
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bars: Array = [[CHOOSE_HP, World.character_stats(id).hp / Config.HEART]] + row_.bars # a pip per heart's worth (20 hp)
	for bar in bars:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		stack.add_child(line)
		var bar_name := _label(line, SMALL, MUTED)
		bar_name.text = bar[0]
		bar_name.custom_minimum_size = Vector2(CHOOSE_BAR_NAME, 0.0)
		for n in CHOOSE_PIPS:
			var pip := ColorRect.new()
			pip.custom_minimum_size = CHOOSE_PIP
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.color = GOLD if n < bar[1] else CHOOSE_PIP_OFF
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(pip)
	_label(stack, SMALL, RED if row_.trait.begins_with("약점") else FRESH, HORIZONTAL_ALIGNMENT_CENTER).text = row_.trait
	return { "card": card, "style": style, "key_style": key_style, "focus": 0.0, "portrait": portrait, "lock": lock, "text": text, "crown": crown, "wins": wins }


## A row of a guide page: its pictures (a "→" among them is an arrow), a name, and what to know.
func _guide_row(parent: Node, line: Array) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 5)
	r.alignment = BoxContainer.ALIGNMENT_CENTER if line[1] == "" else BoxContainer.ALIGNMENT_BEGIN
	parent.add_child(r)
	for sprite in line[0]:
		if sprite == "→":
			_label(r, BIG, MUTED).text = sprite
			continue
		var picture := _icon(r)
		var tex := Sprites.alone(sprite)
		picture.texture = tex
		# a row of pictures only shows them at twice their size; beside words, in a 16-pixel square
		picture.custom_minimum_size = tex.get_size() * 2.0 if line[1] == "" else Vector2(16.0, 16.0)
	if line[1] == "":
		return
	var line_name := _label(r, SMALL, GOLD)
	line_name.text = line[1]
	line_name.custom_minimum_size = Vector2(INTRO_NAME, 0.0)
	_label(r, SMALL, CREAM).text = line[2]


func _guide_button() -> PanelContainer:
	var b := make_button(self, Rect2(), "")
	b.visible = false
	return b


## A button, in the one look every button has (TAB_ON's note): its words BIG and gold in the middle of a dark box
## with the cards' edge, at r under parent. As a tab its words are SMALL. style_button and style_tab give it its
## look each frame.
static func make_button(parent: Node, r: Rect2, words: String, as_tab := false, margin := 2.0) -> PanelContainer:
	var b := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = CARD_BACK
	back.border_color = CARD_EDGE
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	back.set_content_margin_all(margin)
	b.add_theme_stylebox_override("panel", back)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	var l := make_label(b, SMALL if as_tab else BIG, MUTED if as_tab else GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = words
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	return b


## The gold edge and glow of whatever the focus is on, f of the way there (0 none, 1 all), on a button's, a row's or
## a card's box; glow is how far the glow reaches at 1.
static func style_focus(style: StyleBoxFlat, f: float, glow := 3.0, edge := CARD_EDGE) -> void:
	style.border_color = edge.lerp(GOLD, f)
	style.set_border_width_all(2 if f > 0.5 else 1)
	style.shadow_color = Color(GOLD, GLOW * f)
	style.shadow_size = int(round(glow * f))


## A button this frame: in focus or not, and faint while it would do nothing (the screen is not listening yet, or
## there is nothing for it to do).
static func style_button(b: PanelContainer, focused: bool, live := true) -> void:
	style_focus(b.get_theme_stylebox("panel"), 1.0 if focused else 0.0)
	b.modulate.a = 1.0 if live else BUTTON_OFF


## A tab this frame: the one in front filled, with cream words; the one the keys are on gold-edged.
static func style_tab(b: PanelContainer, front: bool, focused: bool, live := true) -> void:
	var style: StyleBoxFlat = b.get_theme_stylebox("panel")
	style.bg_color = TAB_ON if front else CARD_BACK
	style_focus(style, 1.0 if focused else 0.0)
	(b.get_child(0) as Label).add_theme_color_override("font_color", CREAM if front else MUTED)
	b.modulate.a = 1.0 if live else BUTTON_OFF


## The frame's parts (src/frame.gd), made under parent: a screen's ground, its title, its counter, its line of keys.
static func frame_ground(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = PAUSE_PANEL
	back.border_color = PANEL_EDGE
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	p.add_theme_stylebox_override("panel", back)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2.ZERO
	p.custom_minimum_size = Frame.VIEW
	parent.add_child(p)
	return p


static func frame_title(parent: Node, words: String) -> Label:
	var l := make_label(parent, HUGE, WARM)
	l.text = words
	l.position = Frame.TITLE
	return l


static func frame_counter(parent: Node) -> Label:
	var l := make_label(parent, BIG, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	l.size = Vector2(220.0, 14.0)
	l.position = Vector2(Frame.RIGHT - l.size.x, Frame.COUNTER_TOP)
	return l


static func frame_hint(parent: Node, colour := MUTED) -> Label:
	var l := make_label(parent, SMALL, colour)
	l.position = Frame.HINT.position
	l.size = Frame.HINT.size
	return l


## The step guide (src/coach.gd): its line in a box along the bottom (over the line for what is on its way and the
## bosses' bars when those are up), faint while something is behind it, and a bobbing arrow in the field above what
## to go to. Not under a screen, nor while a taken card plays out.
func _coach_frame(w) -> void:
	var show: Dictionary = {} if front_screen() != "" or winning or taken >= 0 else coach.now(w)
	coach_box.visible = not show.is_empty()
	coach_arrow.visible = not show.is_empty() and show.at != null
	if show.is_empty():
		return
	coach_count.text = show.count
	coach_label.text = show.words
	coach_how.text = (show.how_touch + HINT_GAP + Coach.SKIP_TOUCH) if touch else (show.how + HINT_GAP + Coach.SKIP_KEYS)
	coach_box.custom_minimum_size = COACH_BOX
	coach_box.reset_size()
	coach_box.position = Vector2(roundf((Painter.VIEW.x - coach_box.size.x) / 2.0), roundf(coach_bottom(w) - coach_box.size.y))
	if w.phase == "pick" and box.visible: # over the offer, whose cards and keys fill the middle and the bottom
		coach_box.position.y = maxf(2.0, box.position.y - coach_box.size.y - COACH_OVER)
	coach_box.modulate.a = _behind(w, Rect2(coach_box.position, coach_box.size)) if w.phase == "night" else 1.0
	if show.at == null:
		return
	var bob := roundf(COACH_BOB * sin(clock_time * BOB_SPEED * 2.0))
	var tip: Vector2 = show.at - painter.cam - Vector2(0.0, COACH_ABOVE + bob)
	var tex: Texture2D = coach_arrow.texture
	coach_arrow.position = (tip - Vector2(tex.get_width() / 2.0, tex.get_height())).round()


## The bottom edge of the step guide's line: the screen's, or just over the line for what is on its way, or over the
## bosses' bars with their names.
func coach_bottom(w) -> float:
	var bottom := Painter.VIEW.y - COACH_BOTTOM
	if coming_label.visible:
		bottom = minf(bottom, coming_label.position.y - 2.0)
	if boss_names[0].visible:
		bottom = minf(bottom, Painter.boss_bar(Painter.bosses(w).size() - 1).position.y - 7.0)
	return bottom


## Where the step guide's line answers a tap or a click (it skips the guide), or an empty rectangle while it is not up.
func coach_rect() -> Rect2:
	return Rect2(coach_box.position, coach_box.size) if coach_box.visible else Rect2()


func _label(parent: Node, size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return make_label(parent, size, colour, align)


## A label in the palette, with the dark outline every word has.
static func make_label(parent: Node, size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	var f := font(size)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	l.add_theme_constant_override("line_spacing", LINE_SPACING)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## The pixel font drawn for this size (SMALL, BIG or HUGE), unsmoothed. It is read straight from its file, so the
## game runs without the editor having imported it. Each font's .import says "keep", so an export (the web build) holds
## the file itself, unimported (export_presets.cfg also lists them). Null if it is not there: Godot's own font.
static func font(size: int) -> Font:
	if not _fonts.has(size):
		var path: String = FONT_FILES[size]
		var f := FontFile.new()
		if f.load_dynamic_font(path) != OK:
			f = null
		if f != null:
			f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.hinting = TextServer.HINTING_NONE
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			f.generate_mipmaps = false
			f.allow_system_fallback = true # a sign the font lacks, such as ◀, still shows
		_fonts[size] = f
	return _fonts[size]


## Rule A3: every character in a string in src/ that is not plain ASCII is in each pixel font (the fonts are cut down
## to what Korean text needs, docs/DECISIONS.md), so no word falls back to another font. Plus its own bad/good pair.
static func font_problems() -> Array:
	var out := []
	if not missing("가◀·").is_empty() or missing("\u0e01").is_empty():
		out.append("A3 selftest: the font check does not tell a covered character from a missing one.")
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	for path in _scripts("res://src"):
		for m in strings.search_all(FileAccess.get_file_as_string(path)):
			for c in missing(m.get_string()):
				out.append("%s: '%s' (U+%04X) is not in the pixel font. Fix: use another character, or add it to the font subset (docs/DECISIONS.md, Galmuri)." % [path, c, c.unicode_at(0)])
	return out


## The characters of text that some pixel font lacks, each once. ASCII control characters and spaces are skipped.
static func missing(text: String) -> Array:
	var out := []
	for i in text.length():
		var c := text.unicode_at(i)
		if c <= 0x20 or out.has(char(c)):
			continue
		for size in FONT_FILES:
			var f := font(size)
			if f == null or not f.has_char(c):
				out.append(char(c))
				break
	return out


static func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


func _icon(parent: Node) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(icon)
	return icon


func _panel(parent: Node, colour := Color(0.1, 0.08, 0.14, 0.82), margin := 4.0) -> PanelContainer:
	var p := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = colour
	back.border_color = PANEL_EDGE
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	back.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", back)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p




## A node of the map: its picture in a framed square, a lock or a cleared flag over it, its name under it.
func _map_build() -> void:
	map_box = frame_ground(self)
	map_title = frame_title(self, MAP_TITLE)
	map_first_label = _label(self, SMALL, GOLD)
	map_first_label.text = MAP_FIRST
	map_first_label.visible = false
	map_shards = frame_counter(self)
	var ids: Array = Journey.ids()
	for i in ids.size() - 1: # the path: dots from each node to the next
		var a: Vector2 = Journey.node_rect(i).get_center()
		var b: Vector2 = Journey.node_rect(i + 1).get_center()
		var n := int(a.distance_to(b) / MAP_DOT_STEP)
		for k in range(1, n):
			var at := a.lerp(b, float(k) / n)
			if Journey.node_rect(i).grow(3.0).has_point(at) or Journey.node_rect(i + 1).grow(3.0).has_point(at):
				continue
			var dot := ColorRect.new()
			dot.color = Sprites.PALETTE["m"]
			dot.size = Vector2.ONE * MAP_DOT
			dot.position = (at - dot.size / 2.0).round()
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(dot)
			map_dots.append(dot)
	for i in ids.size():
		var id: String = ids[i]
		var r: Rect2 = Journey.node_rect(i)
		var frame := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = CARD_BACK
		style.border_color = CARD_EDGE
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		frame.add_theme_stylebox_override("panel", style)
		frame.position = r.position
		frame.size = r.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(frame)
		var icon := TextureRect.new()
		icon.texture = Sprites.alone(Looks.place(id))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.size = icon.texture.get_size() * 2.0
		icon.position = r.get_center() - icon.size / 2.0
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		var lock := TextureRect.new()
		lock.texture = Sprites.alone("lock")
		lock.size = lock.texture.get_size()
		lock.position = r.end - lock.size - Vector2(2.0, 2.0)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lock)
		var flag := TextureRect.new()
		flag.texture = Sprites.alone("flag")
		flag.size = flag.texture.get_size()
		flag.position = Vector2(r.end.x - flag.size.x - 2.0, r.position.y + 2.0)
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(flag)
		var name := _label(self, SMALL, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		name.text = place_name(id)
		name.size = Vector2(r.size.x + 40.0, 12.0)
		name.position = Vector2(r.position.x - 20.0, r.end.y + 2.0)
		map_nodes.append({ "frame": frame, "style": style, "icon": icon, "lock": lock, "flag": flag, "name": name, "focus": 0.0 })
	map_info = _panel(self, CARD_BACK, MAP_INFO_MARGIN)
	map_info.position = MAP_INFO.position
	map_info.custom_minimum_size = MAP_INFO.size
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	map_info.add_child(info)
	map_info_name = _label(info, BIG, WARM)
	map_info_facts = _label(info, SMALL, MUTED)
	map_info_text = _label(info, SMALL, CREAM)
	map_info_best = _label(info, SMALL, GOLD)
	map_info_note = _label(info, SMALL, MUTED)
	map_go = make_button(self, Journey.GO, MAP_GO)
	map_go_label = map_go.get_child(0)
	map_endless = make_button(self, Journey.ENDLESS_GO, MAP_ENDLESS)
	map_endless_note = _label(self, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	map_endless_note.size = Vector2(Journey.ENDLESS_GO.size.x, 12.0)
	map_endless_note.position = Vector2(Journey.ENDLESS_GO.position.x, Journey.ENDLESS_GO.position.y - 15.0)
	map_less = make_button(self, Journey.LESS, "◀")
	map_more = make_button(self, Journey.MORE, "▶")
	map_mastery = _label(self, SMALL, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	map_mastery.size = Vector2(Journey.MORE.position.x - Journey.LESS.end.x, 12.0)
	map_mastery.position = Vector2(Journey.LESS.end.x, Journey.LESS.get_center().y - 7.0)
	map_hint = frame_hint(self)
	_map_show(false)


## A place's name on the map: a region's, the camp's, the endless night's.
static func place_name(id: String) -> String:
	return Config.REGIONS[id].name if Config.REGIONS.has(id) else MAP_NAMES[id]


## Where a run was, in a line: a region's name, a region's endless ("숲 끝없는 밤"), or the classic endless's.
static func run_place(region: String, is_endless: bool) -> String:
	if region == "":
		return MAP_NAMES.endless
	return ENDLESS_IN % Config.REGIONS[region].get("short", Config.REGIONS[region].name) if is_endless else place_name(region)


func _map_show(on: bool) -> void:
	for n in [map_box, map_title, map_shards, map_info, map_go, map_endless, map_endless_note, map_hint, map_less, map_more, map_mastery] + map_dots:
		n.visible = on
	for node in map_nodes:
		for key in ["frame", "icon", "lock", "flag", "name"]:
			node[key].visible = on


## The map: the node in focus lifted and gold-edged, locked ones grey with a lock, cleared ones flagged; what the
## focused place is, under them, with its go button.
func _map_frame(w, delta: float) -> void:
	journey.frame(delta)
	_map_show(mapping)
	map_first_label.visible = mapping and map_first
	if not mapping:
		return
	map_shards.text = SHARDS % [SHARD_WORD, meta.shards if meta != null else 0]
	map_first_label.position = Vector2(Frame.LEFT + _width(map_title) + FIRST_GAP, Frame.COUNTER_TOP + 2.0)
	map_hint.text = MAP_TOUCH if touch else { "mastery": MAP_KEYS_MASTERY, "buttons": MAP_KEYS_BUTTONS }.get(journey.zone, MAP_KEYS)
	var ids: Array = Journey.ids()
	for i in ids.size():
		var id: String = ids[i]
		var node: Dictionary = map_nodes[i]
		node.focus = move_toward(node.focus, 1.0 if journey.focus == i and not journey.on_board else 0.0, delta * FOCUS_RATE)
		var f: float = node.focus
		var r: Rect2 = Journey.node_rect(i)
		var lift := Vector2(0.0, -roundf(f * FOCUS_LIFT))
		var shake := Vector2(roundf(sin(clock_time * 60.0) * 2.0), 0.0) if journey.refused > 0.0 and journey.focus == i else Vector2.ZERO
		node.frame.position = r.position + lift + shake
		node.icon.position = (r.get_center() - node.icon.size / 2.0 + lift + shake).round()
		node.lock.position = r.end - node.lock.size - Vector2(2.0, 2.0) + lift + shake
		node.flag.position = Vector2(r.end.x - node.flag.size.x - 2.0, r.position.y + 2.0) + lift
		var locked: bool = journey.locked.has(id)
		node.lock.visible = locked
		node.flag.visible = meta != null and Config.REGIONS.has(id) and meta.cleared(id)
		node.icon.modulate = MAP_LOCKED if locked else Color.WHITE
		node.name.add_theme_color_override("font_color", MUTED if locked else (GOLD if f > 0.5 else CREAM))
		style_focus(node.style, f, 5.0)
	var id: String = ids[journey.focus]
	map_info_name.text = place_name(id)
	var info := place_info(id, meta, records)
	map_info_facts.text = info[0]
	map_info_text.text = _wrap(map_info_text, info[1], map_text_width()) # left of the mastery buttons, never under them
	map_info_best.text = info[2]
	var locked: bool = journey.locked.has(id)
	map_info_best.add_theme_color_override("font_color", RED if locked else GOLD)
	map_info_note.text = ""
	var most: int = journey.mastery_most.get(id, -1)
	for n in [map_less, map_more, map_mastery]:
		n.visible = most >= 0 and not locked
	if most >= 0 and not locked:
		var level: int = journey.chosen()
		map_mastery.text = MASTERY % level
		var on_row: bool = journey.zone == "mastery" and not touch
		style_button(map_less, on_row, level > 0 and journey.listening())
		style_button(map_more, on_row, level < most and journey.listening())
		if level > 0:
			map_info_note.text = MAP_MASTERY_ON % [level, Config.MASTERY.levels[level - 1].text, SHARD_WORD, roundi(Config.MASTERY.shards * level * 100.0)]
		elif most == 0:
			map_info_note.text = MAP_MASTERY_NONE % Config.MASTERY.most
		else:
			map_info_note.text = MAP_MASTERY_OFF
	var buttons: Array = journey.buttons()
	var keyed: bool = journey.zone == "buttons" and not touch
	style_button(map_go, keyed and buttons[clampi(journey.button, 0, buttons.size() - 1)] == Journey.GO_ID, not locked and journey.listening()) # faint for a locked place: why is on the line beside it
	var region: bool = buttons.has(Journey.ENDLESS_ID)
	map_endless.visible = region
	map_endless_note.visible = region
	if region:
		var open: bool = journey.endless_open()
		var shake := Vector2(roundf(sin(clock_time * 60.0) * 2.0), 0.0) if journey.refused > 0.0 and journey.refused_endless else Vector2.ZERO
		map_endless.position = Journey.ENDLESS_GO.position + shake
		style_button(map_endless, keyed and journey.button == 0, open and journey.listening()) # faint until the first clear: why is on the line above it
		var best: Dictionary = records.best_endless(id) if records != null and open else {}
		map_endless_note.text = MAP_ENDLESS_SHUT if not open else (MAP_ENDLESS_BEST % best.night if not best.is_empty() else "")
		map_endless_note.add_theme_color_override("font_color", MUTED if not open else GOLD)


## How wide the map's line about a place may be: from the info panel's margin to the mastery buttons, a gap short.
static func map_text_width() -> float:
	return Journey.LESS.position.x - MAP_INFO.position.x - MAP_INFO_MARGIN - MAP_GAP


## What the map says of a place: [facts, what it is like, how far it has gone (or why it is locked)].
static func place_info(id: String, store, _recs = null) -> Array:
	if id == Journey.CAMP:
		var have := 0
		var most := 0
		for item in Config.CAMP:
			most += Config.CAMP[item].levels.size()
			have += store.level(item) if store != null else 0
		return [SHARDS % [SHARD_WORD, store.shards if store != null else 0], "마지막 마을. 불씨 조각으로 사는 단련. 모든 판에 남음", "단련 %d/%d단계" % [have, most]]
	var reg: Dictionary = Config.REGIONS[id]
	var bosses := [MAP_ANY_BOSS] # a turn of the run's boss order (World.boss_order): another every run
	if reg.bosses[reg.nights].has("kinds"):
		bosses = reg.bosses[reg.nights].kinds.map(func(kind): return Config.ENEMY_TYPES[kind].name)
	var facts := "밤 %d번 · 마지막 밤에 %s · 완료하면 %s +%d" % [reg.nights, ", ".join(bosses), SHARD_WORD, reg.clear_shards]
	if store != null and not store.unlocked(id):
		var after: String = Config.REGIONS[reg.after].name
		return [facts, reg.text, "잠김: %s%s 먼저 완료하세요" % [after, Looks.particle(after, "를")]]
	var b: Dictionary = store.best(id) if store != null else { "cleared": false, "night": 0, "score": 0 }
	var best := "아직 가 보지 않음"
	if b.cleared:
		best = "완료! 최고 %d점" % b.score
	elif b.score > 0:
		best = "최고 %d점 · %d번째 밤까지" % [b.score, b.night]
	return [facts, reg.text, best]


## The camp: its shards, its tabs (the shared items, then each character's), a row per item of the tab in front with
## its levels as pips, what its next level does and costs, and a back button. The rows are made for the most any tab
## has and filled for the tab in front.
func _camp_build() -> void:
	camp_box = frame_ground(self)
	camp_title = frame_title(self, CAMP_TITLE)
	camp_first_label = _label(self, SMALL, GOLD)
	camp_first_label.text = CAMP_FIRST
	camp_first_label.visible = false
	camp_shards = frame_counter(self)
	for i in Camp.tabs().size():
		var t: String = Camp.tabs()[i]
		camp_tabs.append(make_button(self, Camp.tab_rect(i), CAMP_SHARED if t == Camp.SHARED else Config.CHARACTERS[t].name, true))
	var most := 0
	var most_levels := 0
	for t in Camp.tabs():
		most = maxi(most, mini(Camp.items_of(t).size(), Camp.PER_PAGE))
		for key in Camp.items_of(t):
			most_levels = maxi(most_levels, Meta.row(key).levels.size())
	for i in most:
		var r: Rect2 = Camp.row_rect(i)
		var frame := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = CARD_BACK
		style.border_color = CARD_EDGE
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		style.set_content_margin_all(3.0)
		frame.add_theme_stylebox_override("panel", style)
		frame.position = r.position
		frame.size = r.size
		frame.custom_minimum_size = r.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(frame)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		frame.add_child(line)
		var icon := _icon(line)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 3)
		words.add_child(top)
		var name := _label(top, SMALL, WARM)
		name.custom_minimum_size = Vector2(80.0, 0.0)
		var pips := []
		for n in most_levels:
			var pip := ColorRect.new()
			pip.custom_minimum_size = CHOOSE_PIP
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			top.add_child(pip)
			pips.append(pip)
		var text := _label(words, SMALL, CARD_TEXT)
		text.remove_theme_constant_override("outline_size")
		var cost_row := HBoxContainer.new()
		cost_row.add_theme_constant_override("separation", 2)
		line.add_child(cost_row)
		var shard := _icon(cost_row)
		shard.texture = Sprites.alone("shard")
		shard.custom_minimum_size = shard.texture.get_size()
		var cost := _label(cost_row, BIG, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		cost.custom_minimum_size = Vector2(34.0, 0.0)
		camp_rows.append({ "frame": frame, "style": style, "icon": icon, "name": name, "pips": pips, "text": text, "cost": cost, "shard": shard, "focus": 0.0 })
	camp_leave = make_button(self, Camp.BACK, CAMP_BACK)
	camp_up = make_button(self, Camp.PAGE_UP, CAMP_UP)
	camp_down = make_button(self, Camp.PAGE_DOWN, CAMP_DOWN)
	camp_page = _label(self, SMALL, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	camp_page.size = Vector2(Camp.PAGE_UP.size.x, 12.0)
	camp_page.position = Vector2(Camp.PAGE_UP.position.x, (Camp.PAGE_UP.end.y + Camp.PAGE_DOWN.position.y) / 2.0 - 7.0)
	camp_hint = frame_hint(self)
	camp_note = frame_hint(self, GOLD) # in the hint's place while it shows
	_camp_show(false)


func _camp_show(on: bool) -> void:
	for n in [camp_box, camp_title, camp_shards, camp_leave, camp_hint, camp_note, camp_up, camp_down, camp_page] + camp_tabs:
		n.visible = on
	for r in camp_rows:
		r.frame.visible = on
	if not on:
		camp_note_age = -1.0


## A purchase tried at the camp (main.gd calls it with the item as the store names it): a short word on how it went.
func bought(key: String, ok: bool, locked := false) -> void:
	camp_note_age = 0.0
	if locked:
		camp_note.text = CAMP_LOCKED_NOTE
		camp_note.add_theme_color_override("font_color", RED)
	elif not ok and meta.waits_for(key) != "":
		camp_note.text = CAMP_AFTER_NOTE
		camp_note.add_theme_color_override("font_color", RED)
	elif ok:
		camp_note.text = "%s %d단계!" % [Meta.row(key).name, meta.level(key)]
		camp_note.add_theme_color_override("font_color", FRESH)
	else:
		camp_note.text = AT_MOST if meta.cost(key) < 0 else short_of(SHARD_WORD)
		camp_note.add_theme_color_override("font_color", RED)


func _camp_frame(delta: float) -> void:
	camp.frame(delta)
	_camp_show(camping)
	camp_first_label.visible = camping and camp_first
	if not camping:
		return
	camp_shards.text = SHARDS % [SHARD_WORD, meta.shards]
	camp_first_label.position = Vector2(Frame.LEFT + _width(camp_title) + FIRST_GAP, Frame.COUNTER_TOP + 2.0)
	camp_hint.text = CAMP_TOUCH if touch else CAMP_KEYS
	if camp_note_age >= 0.0:
		camp_note_age += delta
		camp_note.modulate.a = clampf((CAMP_NOTE_TIME - camp_note_age) / FADE, 0.0, 1.0)
		if camp_note_age >= CAMP_NOTE_TIME:
			camp_note_age = -1.0
	camp_note.visible = camp_note_age >= 0.0
	camp_hint.visible = not camp_note.visible
	var tab_id: String = Camp.tabs()[camp.tab]
	var shut: bool = tab_id != Camp.SHARED and records != null and not records.is_open(tab_id) # a character not open yet
	for i in camp_tabs.size():
		var t: String = Camp.tabs()[i]
		camp_tabs[i].get_child(0).text = (CAMP_SHARED if t == Camp.SHARED else Config.CHARACTERS[t].name) + ("" if t == Camp.SHARED or records == null or records.is_open(t) else CAMP_LOCKED_TAB)
		style_tab(camp_tabs[i], camp.tab == i, false, camp.listening()) # the keys' focus is on a row: ← → turn the tab under it
	var paged: bool = camp.pages() > 1
	camp_up.visible = paged
	camp_down.visible = paged
	camp_page.visible = paged
	camp_page.text = CAMP_PAGE % [camp.page + 1, camp.pages()]
	style_button(camp_up, false, camp.listening() and camp.page > 0)
	style_button(camp_down, false, camp.listening() and camp.page < camp.pages() - 1)
	var keys: Array = camp.shown()
	var first: int = camp.page * Camp.PER_PAGE # the item the page's first row shows
	for i in camp_rows.size():
		var r: Dictionary = camp_rows[i]
		r.frame.visible = i < keys.size()
		if i >= keys.size():
			continue
		var key: String = keys[i]
		var row_: Dictionary = Meta.row(key)
		r.icon.texture = Sprites.alone(Looks.camp_icon(key))
		r.icon.custom_minimum_size = r.icon.texture.get_size() * 2.0
		r.name.text = row_.name
		r.focus = move_toward(r.focus, 1.0 if camp.focus == first + i else 0.0, delta * FOCUS_RATE)
		var f: float = r.focus
		var n: int = meta.level(key)
		var rows: Array = row_.levels
		for k in r.pips.size():
			r.pips[k].visible = k < rows.size()
			r.pips[k].color = GOLD if k < n else CHOOSE_PIP_OFF
		var cost: int = meta.cost(key)
		r.text.text = camp_words(rows, n, r.text.get_theme_font("font"))
		r.cost.text = str(cost) if cost >= 0 else "최대"
		r.shard.visible = cost >= 0
		r.cost.add_theme_color_override("font_color", (GOLD if meta.shards >= cost else RED) if cost >= 0 else FRESH)
		var waits: String = meta.waits_for(key)
		r.icon.modulate = MAP_LOCKED if shut or waits != "" else Color.WHITE
		if shut:
			var who_name: String = Config.CHARACTERS[tab_id].name
			r.text.text = CAMP_LOCKED_ROW % [who_name, Looks.particle(who_name, "가")]
			r.cost.text = ""
			r.shard.visible = false
		elif waits != "":
			var place: String = Config.REGIONS[waits].name
			r.text.text = CAMP_AFTER_ROW % [place, Looks.particle(place, "를")]
			r.cost.add_theme_color_override("font_color", MUTED)
		style_focus(r.style, f, 4.0)
		r.frame.modulate = Color.WHITE if f > 0.5 else Color(0.85, 0.85, 0.85, 1.0)
	style_button(camp_leave, camp.focus == camp.items().size() and not (camp.on_board or camp.on_gear), camp.listening())


## "X가 모자람": what there is not enough of, with the particle it takes.
static func short_of(what: String) -> String:
	return SHORT % [what, Looks.particle(what, "가")]


## What a camp row says of an item at level n of rows (its levels): CAMP_NEXT, CAMP_NOW_NEXT where both fit in
## CAMP_TEXT_ROOM in font, CAMP_MOST.
static func camp_words(rows: Array, n: int, font_: Font) -> String:
	if n >= rows.size():
		return CAMP_MOST % rows[-1].text
	var both: String = CAMP_NOW_NEXT % [rows[n - 1].text, rows[n].text] if n > 0 else ""
	if both != "" and font_.get_string_size(both, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x <= CAMP_TEXT_ROOM:
		return both
	return CAMP_NEXT % rows[n].text
