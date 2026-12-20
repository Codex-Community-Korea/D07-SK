extends RefCounted

# Each stage occupies the same local arena. Position no longer determines its biome.
enum { ARCTIC, JUNGLE, DESERT, FOREST }
const CENTER := Vector2.ZERO
const SPAN := Vector2(620, 410)
const WORLD := Rect2(CENTER - SPAN, SPAN * 2)
const LANDING := Vector2.ZERO
const SURVEY_SITE := Vector2(260,-155)
const FLIGHT_RECORD := Vector2(-260,-105)
const MEDICAL_RECORD := Vector2(-260,145)
const ELITE_BODY_A := Vector2(185,215)
const ELITE_BODY_B := Vector2(-40,270)
const RELAY := Vector2(350,-190)
const NAMES := ["ARCTIC   /   설원", "JUNGLE   /   정글", "DESERT   /   사막", "FUNGAL   /   균류 숲"]
const COLORS := [Color("9adcff"), Color("9ae873"), Color("ffb769"), Color("64efd8")]
const LABELS := ["빙하늑대", "잎사마귀", "모래전갈", "포자 운반체"]
const ADVICE := [
	"분홍색 선을 따라 돌진합니다. 선이 보이면 옆으로 대시하세요.",
	"풀숲에 몸을 숨기고 옆으로 파고듭니다. 가까워지면 중력 파동을 쓰세요.",
	"발밑에 원이 나타나면 곧 가시가 솟습니다. 원 밖으로 이동하세요.",
	"쓰러진 자리에 독성 포자를 남깁니다. 중력 파동으로 다른 적을 밀어 넣으세요."
]
const BEASTS := [16, 24, 20, 5]
const DECOR := [[17,18,19], [25,26,27], [21,22,23], [8,9,10]]

# Keep the original creature and impact API for a single active expedition.
static var active_region: int = FOREST

static func at(_p: Vector2) -> int:
	return active_region

static func bounds(_region: int) -> Rect2:
	return WORLD
