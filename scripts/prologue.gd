extends Control

const ART := preload("res://assets/story/prologue.png")
const FONT := preload("res://assets/story/signal_pixel.ttf")
const BATTLE := "res://scenes/main/main.tscn"
const INK := Color("#080f1c")
const WHITE := Color("#f0f5f9")
const MUTED := Color("#acbdce")
const PAGES := [
	["수교식", "먼 훗날, 우주연맹에 가입한 인류는", "토머스 행성과 정식으로 수교를 맺었다.", Color("#ffda87")],
	["출항", "지구 대표단이 토머스 행성으로 출발했다.", "화물칸엔 수교 선물로 준비한 금과 보석이 가득했다.", Color("#79dfff")],
	["항로 이탈", "우주선은 알 수 없는 이유로 항로를 벗어나", "우주연맹 관할 밖의 미지의 행성에 추락했다.", Color("#ff9275")],
	["구조 명령", "지구는 마지막 신호가 잡힌 곳에 정예 부대를 파견했다.", "“대표단을 찾아라. 한 명도 두고 오지 마라.”", Color("#68f6d8")],
]

var page := 0
var elapsed := 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var skip := event.is_action("ui_cancel")
	if not skip and not event.is_action("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	if skip or page == PAGES.size() - 1:
		get_tree().change_scene_to_file(BATTLE)
	else:
		page += 1
		elapsed = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var entry: Array = PAGES[page]
	var accent: Color = entry[3]
	draw_rect(Rect2(0, 0, 960, 540), INK)
	# Trim the edges of each strip so adjacent frames stay out of view.
	var strip := ART.get_height() / float(PAGES.size())
	var crop := Rect2(4, page * strip + 4, ART.get_width() - 8, strip - 8)
	draw_texture_rect_region(ART, Rect2(0, 0, 960, 355), crop)
	if page == PAGES.size() - 1:
		_draw_distress_signal()
	# Fade into the new transmission without delaying the next key press.
	if elapsed < 0.24:
		draw_rect(Rect2(0, 0, 960, 355), Color(INK, 1.0 - elapsed / 0.24))

	draw_rect(Rect2(0, 354, 960, 2), Color("#263244"))
	draw_rect(Rect2(0, 354, 960.0 * (page + 1) / PAGES.size(), 2), accent)
	_draw_wave(Vector2(44, 383), accent)
	_text(Vector2(94, 390), entry[0], 18, accent)
	_text(Vector2(844, 394), "%02d / %02d" % [page + 1, PAGES.size()], 24, MUTED)
	_text(Vector2(44, 430), entry[1], 24, WHITE)
	_text(Vector2(44, 465), entry[2], 24, WHITE)

	_key(Vector2(44, 490), "ESC", 48, "건너뛰기", MUTED)
	_key(Vector2(772, 490), "ENTER", 68, "투입" if page == PAGES.size() - 1 else "다음", accent)
	var tip := 907 + roundi(2.0 * sin(elapsed * 4.0))
	for i in 5:
		draw_rect(Rect2(tip + 2 * i, 495 + 2 * i, 2, 18 - 4 * i), accent)


func _text(at: Vector2, value: String, pixels: int, color: Color) -> void:
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _key(at: Vector2, key: String, width: int, caption: String, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, 28)), Color(color, 0.10))
	draw_rect(Rect2(at, Vector2(width, 28)), Color(color, 0.55), false, 1.0)
	_text(at + Vector2(10, 25), key, 24, color)
	_text(at + Vector2(width + 12, 21), caption, 16, color)


func _draw_wave(at: Vector2, color: Color) -> void:
	var heights := [3, 9, 5, 14, 7, 4, 2]
	for i in heights.size():
		var h := roundi(heights[i] * (0.80 + 0.20 * sin(elapsed * 5.0 + i)))
		draw_rect(Rect2(at.x + 6 * i, at.y - h, 3, h * 2), color)


func _draw_distress_signal() -> void:
	# The red beacon in the wreck repeats two short pulses.
	var beacon := Vector2(653, 155)
	var phase := fmod(elapsed, 2.4)
	for start in [0.0, 0.44]:
		var age: float = (phase - start) / 0.9
		if age < 0.0 or age > 1.0:
			continue
		var strength := 1.0 - age
		draw_circle(beacon, 4 + age * 32, Color(1.0, 0.42, 0.34, strength * 0.72), false, 1.0)
		draw_circle(beacon, 10, Color(1.0, 0.18, 0.08, strength * 0.35))
		draw_circle(beacon, 2, Color(1.0, 0.95, 0.87, strength))
