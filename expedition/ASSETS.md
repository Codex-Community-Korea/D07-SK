# LOST SIGNAL · 공개 에셋 활용 가이드

## 지금 쓰는 소재

배경과 캐릭터 이미지는 프로젝트용으로 생성했고 외부 게임의 스프라이트는 포함하지 않았다. 제출 전 대회가 요구하는 생성형 AI 사용 표기를 확인한다.

| 소재 | 출처 | 적용 위치 |
|---|---|---|
| [Chakra Petch Bold](https://fonts.google.com/specimen/Chakra+Petch) | Google Fonts, SIL OFL 1.1 | 타이틀, 대원 식별 번호, 거리 |
| [Noto Sans CJK KR](https://github.com/notofonts/noto-cjk) | Adobe, SIL OFL 1.1 | 한국어 대사와 안내. 용량을 줄이기 위해 `FieldSans.otf`에 사용 글자만 포함 |

글꼴 라이선스는 `assets/fonts/`에 있고 Web 내보내기에 포함한다. 한국어 대사를 추가하면 새 글자가 깨질 수 있다. 전체 Noto Sans KR 폰트를 쓰거나 아래 예시로 현재 장면에 필요한 글자만 다시 추출한다. 이 명령은 Debian의 fonts-noto-cjk와 fontTools가 있는 환경용이다. 게임 실행에는 필요 없다.

```sh
cat expedition/*.gd > /tmp/lost-signal-text
pyftsubset /usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc --font-number=1 --text-file=/tmp/lost-signal-text --unicodes="U+0020-007E" --output-file=assets/fonts/FieldSans.otf --name-IDs='*'
```

## 장면과 구역별 그림

- `assets/field/chapters.png`는 수교, 출항, 추락, 구조 명령 순으로 배치한 2×2 프롤로그 그림이다.
- `assets/field/ground.png`는 위쪽에 균류 숲과 설원, 아래쪽에 사막과 정글이 있는 2×2 시트다. `forest.gd`가 스테이지별 지면 셀과 색을 `terrain.gdshader`에 전달한다.
- `assets/field/biomes.png`는 투명 배경의 4×4 시트다. 첫 세 줄에는 각각 설원, 사막, 정글의 생물과 지형이 있다. 마지막 줄에는 착륙선의 닫힌 모습과 열린 모습, 예물함, 신호 장치가 있다. `art.gd`에서 16~31번을 사용한다.

무기 세 종은 프로젝트용으로 그린 80×32 투명 픽셀 스프라이트다. pulse_rifle.png, scattergun.png, arc_repeater.png 모두 손잡이 기준점은 (24, 13), 총구는 (78, 13)이다. ranger_suit.png는 기존 atlas.png의 첫 두 대원 동작에서 고정된 소총을 분리한 그림이다. 원본 시트는 그대로 유지한다.

## 추가 소재를 찾을 때

| 어디에서 | 찾는 방법 | 이 프로젝트에 쓰는 법 |
|---|---|---|
| [Kenney](https://kenney.nl/assets) | Input Prompts 검색. 키보드·마우스 표기를 한 세트에서 고른다. | 조작 안내를 짧게 만들고 키 설정 변경에도 대응한다. 다운로드 페이지와 동봉 라이선스에서 CC0 여부를 확인한다. |
| [Game-icons.net](https://game-icons.net/) | radar, radio tower, spore, first aid를 검색하고 SVG나 PNG로 받는다. | 지도에서 중계기와 의료 시설의 모양을 구분한다. 개별 아이콘의 작가·라이선스를 확인하고 CC BY라면 저작자, 링크, 수정 내역을 표기한다. |
| [itch.io 픽셀 SF 에셋](https://itch.io/game-assets/tag-pixel-art/tag-science-fiction) | top-down, 8 directions, 64x64 조건을 추가한다. | 대원의 다방향 걷기·사격 시트 후보를 비교한다. 무료 다운로드라도 공개 Git 저장소에 원본을 재배포할 수 있는지 별도로 확인한다. |
| [OpenGameArt](https://opengameart.org/) | 2D Art와 CC0 필터로 alien flora, sci-fi ruins를 검색한다. | 지면의 잔해, 작은 균류, 탐사 장비로 반복되는 풍경을 보완한다. 작품별 라이선스와 표기 문구를 보관한다. |

## 적용 순서

1. 공개 저장소에 파일을 올릴 수 있는 라이선스부터 확인한다. 출처 URL, 제작자, 라이선스 전문, 수정 내용을 같은 폴더에 보관한다. 재배포가 금지된 팩은 원본을 커밋하지 않는다.
2. PNG를 `assets/field/`에 넣고 Godot의 FileSystem에서 가져오기를 확인한다. 4×4 시트를 교체하려면 셀 순서와 중심을 유지한다. 다른 크기의 시트는 `art.gd`에서 셀 규격을 분리한다.
3. 960×540 화면에서 캐릭터 발과 충돌체, 총구와 탄의 방향, 밝은 포자 위의 HUD 가독성을 비교한다. 청록은 아군, 주황은 작전 목표, 분홍은 적, 연두는 독성 범위로 유지한다.
