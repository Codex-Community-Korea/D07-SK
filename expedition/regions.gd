extends RefCounted

# The camera, minimap, ground and every creature use these same world coordinates.
enum { ARCTIC, JUNGLE, DESERT, FOREST }
const CENTER := Vector2(-640, -480)
const SPAN := Vector2(3072, 2048)
const WORLD := Rect2(CENTER - SPAN, SPAN * 2)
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

static func at(p: Vector2) -> int:
	return int(p.x >= CENTER.x) + 2 * int(p.y >= CENTER.y)

static func bounds(region: int) -> Rect2:
	return Rect2(WORLD.position + Vector2(region % 2, region >> 1) * SPAN, SPAN)
