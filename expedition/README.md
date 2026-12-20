# LOST SIGNAL · 균류 숲 (test2)

기준 커밋은 `3b233a8`이다. `test2` 버전만 새 장면으로 시작한다. 기존 전투 데모는 `scenes/main/main.tscn`을 F6으로 실행해 비교할 수 있다. 팀원의 `test`와 합치기 전에 조준과 사격 입력을 함께 결정한다. `test2`는 마우스, `test`의 `0709146`은 방향키와 F를 사용한다.

## 플레이 방법

1. Godot 4.7.2에서 루트의 `project.godot`을 열고 F5를 누른다. 작전 시작을 누르거나 Enter를 누른다.
2. WASD로 이동하고 마우스로 조준한다. 왼쪽 버튼을 누르고 있으면 연사한다. 움직이며 Space를 누르면 대시하고 우클릭하면 주변의 적을 밀어낸다.
3. 조종사 진우에게 다가가 E로 대화한다. 같은 키로 정찰 드론, 응급 키트, 과충전 전지, 기록을 사용한다. 드론은 근처의 적을 지도에 빨갛게 표시한다. 의무관 수아는 체력을 회복해 준다.
4. 주황색 지도 표식 두 곳에서 기록을 찾는다. 사망한 포자 운반체가 남긴 연두색 구름은 양쪽 모두에게 위험하다. 적을 그쪽으로 밀어내면 유리하다.
5. Esc로 정지하고 회수한 기록을 다시 읽는다. 기록 두 개를 확보하면 북쪽 중계기에서 E를 누른다. 전사하면 R로 재투입한다. 같은 작전에서 모은 기록은 유지된다. 페이지를 새로 고치면 초기화된다.

## 검증과 내보내기

아래 명령은 저장소 루트에서 실행한다. 웹 빌드에는 엔진과 버전이 같은 Godot Web 내보내기 템플릿이 필요하다. 에디터에서는 Editor → Manage Export Templates로 설치한다. 프리셋은 Compatibility 렌더러와 단일 스레드를 사용한다.

```sh
godot --headless --import
godot --headless --quit-after 5
godot --headless res://tests/field_check.tscn
mkdir -p build/web
touch build/.gdignore
godot --headless --export-release Web build/web/index.html
python3 -m http.server 3000 --directory build/web
```

브라우저에서 `http://localhost:3000/`을 연다. 자동 테스트는 게임 장면에서 충돌체 여유 폭을 둔 경로 탐색, 두 종의 적, 포자와 밀치기, 장비, 기록 계승, 중계기 잠금과 해제를 점검한다. 일부 검사는 위치 이동 및 메서드 호출을 사용하므로 실제 플레이로 난이도와 동선을 따로 확인한다.

## 파일 안내

- `mission.tscn`, `mission.gd`는 투입, 교전, 기록과 재투입을 담당한다. `SUPPLIES`와 `TRANSCRIPTS`에서 아이템과 서사를 조정한다.
- `ranger.gd`, `creature.gd`는 기존 Player와 EnemyBase를 상속한다. `forest.gd`에서 장애물 모양과 충돌체를 함께 배치한다.
- `display.gd`는 시작 화면과 HUD를 그린다. 지도의 점은 회복처, 사각형은 기록과 중계기다.
- `assets/field/`의 배경과 캐릭터는 이 게임을 위해 이미지 생성 도구로 제작했다. `atlas.png`는 가로 4칸씩 총 16칸이다. 첫 줄은 대원과 생존자, 둘째 줄은 생물과 장치, 셋째 줄은 지형, 마지막 줄은 보급품과 단말기다. 인물 초상화는 `crew.png`에 대원, 진우, 수아 순으로 들어 있다.
- [공개 에셋 및 라이선스 가이드](ASSETS.md)에 소재를 더하는 방법을 정리했다.
