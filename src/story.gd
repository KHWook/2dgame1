## The story, in the few places the screen tells it (docs/DECISIONS.md, 2026-12-02): the night lord swallowed the sun,
## and the last fire left in the world is the torch. Keeping it alight through a night wakes the sun the lord holds for
## a while, and that is dawn; the journey climbs to the heart of the dark to set it free.
## Where it is told: the guide's first page (PROLOGUE), a line about each place on the map (Config.REGIONS' text), a
## line over a boss's first-sighting hint (BOSSES, src/ui.gd's show_hint), a tale with each "밤의 이야기" card taken
## (TALES, kept as heard on this device: records' told, "tale_N"), read again on the guide's page of tales, and the
## end of the journey (FINALE, src/result.gd). Every line is a noun-ended statement (docs/PRINCIPLES.md, T2).
extends RefCounted

## The guide's first page: its lead under the title, and rows as the guide's other pages have them.
const PROLOGUE_LEAD := "밤의 군주가 해를 삼킨 지 백 번째 밤"
const PROLOGUE := [
	[["flame_m_a"], "횃불", "세상에 남은 마지막 불"],
	[["icon_bright"], "새벽", "횃불이 밤새 타면 갇힌 해가 잠깐 깨어남"],
	[["node_heart"], "심장", "해가 갇힌 곳. 군주를 쓰러뜨리면 해가 돌아옴"],
]

## A line over the first-sighting hint of each boss: who it is.
const BOSSES := {
	"boar_chief": "숲을 차지한 짐승의 우두머리",
	"slime_king": "늪의 빛을 먹고 자란 왕",
	"shade_lord": "밤의 군주가 떨군 그림자",
	"night_lord": "해를 삼킨 어둠의 주인",
}

## The tales the torch tells, one with each "밤의 이야기" card taken, in this order on a device; when all are heard,
## the night's own (its number round the list).
const TALES := [
	"불씨 조각은 부서진 해의 부스러기",
	"늪의 안개는 군주가 내쉰 숨",
	"멧돼지들은 해가 사라진 뒤 숲의 주인이 됨",
	"성터의 해골은 해를 지키던 옛 파수꾼",
	"칼을 든 지기는 그날 성의 마지막 생존자",
	"나무꾼은 어둠 속 숲길을 누구보다 잘 앎",
	"불씨 술사는 조각 속 해의 목소리를 들음",
	"해는 아직 군주 안에서 꺼지지 않음",
]
const TALE_TOLD := "tale_%d" # in records' told: tale i was heard
const TALES_TITLE := "밤의 이야기"
const TALES_LEAD := "횃불이 내미는 \"밤의 이야기\" 카드에서 들음 · %d/%d"
const TALE_UNHEARD := "· · ·"

## The end of the journey: the result screen's two lines once the night lord falls.
const FINALE := ["밤의 군주가 쓰러지고 해가 풀려남", "다시 저물지 않는 아침"]


## The tale a "밤의 이야기" card tells now: the first not yet heard on this device (recs: src/records.gd, or null),
## else the night's own.
static func next_tale(recs, night: int) -> int:
	for i in TALES.size():
		if recs == null or not recs.was_told(TALE_TOLD % i):
			return i
	return posmod(night - 1, TALES.size())


## How many tales have been heard on this device.
static func heard(recs) -> int:
	var n := 0
	for i in TALES.size():
		if recs != null and recs.was_told(TALE_TOLD % i):
			n += 1
	return n
