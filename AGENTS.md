# LOST SIGNAL — 개발 기준

## 프로젝트 목표

Godot 4 / GDScript로 2인 팀이 제한 시간 7–8시간 안에 완성하는 5분 내외 플레이 프로토타입을 만든다. 기본 렌더러는 웹 호환성을 고려해 Compatibility로 설정한다. 이 문서는 해커톤 MVP의 범위를 고정한다.

## MVP 경험

먼 훗날, 우주연맹에 가입한 인류는 토머스 행성과 수교한다. 금과 보석을 수교 선물로 실은 지구 대표단의 우주선이 알 수 없는 이유로 항로를 벗어나 연맹 관할 밖의 미지의 행성에 추락한다. 지구는 마지막 신호가 잡힌 곳으로 정예 부대를 파견한다. 플레이어의 임무는 대표단 구조다. 추락 원인은 오프닝에서 밝히지 않는다.

프로젝트를 실행하면 `scenes/ui/prologue.tscn`이 열린다. Enter 또는 Space로 네 장면을 넘기고, Esc로 바로 전투에 들어간다. 전투와 재투입은 `scenes/main/main.tscn`에서 처리한다. 오프닝 대사를 바꿀 때는 `assets/story/signal_pixel.ttf`에 새 글자가 있는지 확인한다. 이 글꼴은 현재 대사에 필요한 글자 위주로 만들었다.

플레이어는 어두운 균류 행성의 한 구역에 투입되어 Pulse Rifle로 외계 생물을 상대하고, Gravity Burst로 적을 밀쳐 독성 포자 구역에 넣는다. 현장 기록 2개를 확보하면 신호 중계기를 작동시켜 원정을 완료한다. 사망하면 현재 대원은 KIA 처리되고, 다음 식별 번호의 대원이 투입된다. 이 순환에서 발견 기록은 게임 실행 중 유지한다.

## 반드시 구현할 범위

- 한 화면 안팎 크기의 고정형 Fungal Forest 전장 1개. 맵 배치는 수작업으로 만들고 적 출현 위치만 몇 지점 중에서 무작위 선택한다.
- WASD로 이동하고 마우스 커서 방향으로 조준한다. 좌클릭으로 Pulse Rifle을 발사하고 길게 누르면 연사한다. Space로 대시한다.
- 우클릭 Gravity Burst는 재사용 대기시간이 있는 특수 기능으로 구현한다.
- 서로 다른 행동을 가진 적 2종: 플레이어를 추적해 접근하는 Stalker, 느리게 접근하고 사망 시 잠깐 독성 구역을 남기는 Spore Carrier.
- 중력 파동으로 적을 밀어 독성 구역에 넣을 수 있는 단일 환경 상호작용.
- 체력과 간단한 재사용 대기시간 표시, 현장 기록 2개, 신호 중계기 목표, 승리/사망 화면과 재시작.
- KIA → 다음 부대원 번호로 재투입하는 흐름과 이번 실행 중 유지되는 발견 기록.
- 임시 도형/기본 도형 기반의 통일된 색상, 피격 피드백, 최소한의 HUD.

## MVP에서 제외

추가 바이옴, 보스, 무기 선택/인벤토리, 업그레이드, 영구 저장 파일, 이전 시체 회수, 맵 절차 생성, 복잡한 타일 아트/애니메이션, 정교한 사운드, 온라인 기능은 구현하지 않는다. 웹 내보내기는 Godot 실행 환경이 있고 기본 플레이가 완성된 경우에만 마지막 검증 시간에 시도한다. 범위 추가는 남은 시간으로 기본 플레이가 완성된 뒤에만 한다.

## 간단한 씬 구성

```text
project.godot
scenes/
  ui/prologue.tscn
  main/main.tscn
  player/player.tscn
  enemies/stalker.tscn
  enemies/spore_carrier.tscn
  world/arena.tscn
  world/field_log.tscn
  world/signal_beacon.tscn
scripts/
  prologue.gd
  game_manager.gd
  player.gd
  enemy_base.gd
  stalker.gd
  spore_carrier.gd
  weapon.gd
  hazard.gd
  hud.gd
```

폴더 구조는 필요한 만큼만 사용한다. 기능마다 작은 Scene/Script를 두되, 확장 프레임워크나 복잡한 상속 구조는 만들지 않는다.

## 통합 계약

- `Player`는 `health_changed(current, maximum)`와 `died` 신호를 제공한다.
- 적은 `take_damage(amount)`와 `apply_knockback(direction, strength)`를 제공하고, 사망할 때 `died(position)` 신호를 한 번 보낸다.
- `GameManager`가 원정 상태, 부대원 번호, 기록 획득 수, 적 출현, 승패 및 재투입을 관리한다.
- 씬 경로, 신호 이름, 메서드 인수는 두 작업자가 코딩 전에 고정하고 임의로 중복 구현하지 않는다.
- A는 `project.godot`, `main`, `player`, `weapons`, `game_manager`, `ui`를 소유한다. B는 `enemies`, `world/arena`, `world/field_log`, `world/signal_beacon`, 적 AI/환경 스크립트를 소유한다. 다른 담당 파일은 직접 수정하지 않고 필요한 변경을 먼저 조율한다.

## 구현 원칙

- 코드의 변수명, 함수명, 클래스명, 파일명은 영어로 작성한다. 기획/사용자 안내는 한국어로 작성한다.
- 프로젝트 파일과 현재 상태를 먼저 확인한다. 기존 구현을 무단으로 전체 교체하지 않는다.
- 외부 에셋이나 플러그인에 의존하지 않는다. 임시 그래픽은 나중에 교체하기 쉬운 Scene 단위로 둔다.
- 새 기능은 먼저 플레이 흐름에 연결하고, 데이터 주도 구조나 범용 시스템은 필요가 확인될 때만 만든다.
- 매 단계에서 실행 가능한 상태를 유지한다. 실제 Godot 실행이나 웹 내보내기를 못 했다면 성공한 것처럼 기록하지 않는다.
- 최종 정리에는 바뀐 파일, 구현 범위, 실제 확인한 내용, 미확인 문제를 간단히 쓴다.
