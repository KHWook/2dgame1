# 개발 원칙: 프롬프트가 아니라 결정론으로

> 목표: **같은 입력이면 같은 게임, 같은 규칙이면 같은 코드.** 규칙은 글이 아니라 실행되는 검사로 지킨다.
> `../pixelfx-starter/docs/PRINCIPLES.md`를 Godot에 맞게 옮긴 것이다. 바꿀 때는 `docs/DECISIONS.md`에 이유를 남긴다.

## 0. 신뢰의 위계
| 순위 | 층 | 예 |
|---|---|---|
| 1 | 설계 | 시뮬레이션은 노드가 아닌 순수 데이터(`RefCounted`)라서 엔진 입력·시계·물리에 손댈 수 없다 |
| 2 | 실행되는 검사 | `tools/checks.gd` 규칙, 리플레이 테스트, 훅 |
| 3 | 글 | `CLAUDE.md`, 이 문서 |

새 규칙은 1 → 2 → 3 순서로 둘 곳을 찾는다. 같은 실수가 두 번 나오면 검사가 없는 문제다.

## 1. 구조
- `src/sim/`: 시뮬레이션. `World.step(input_frame)` 한 번이 고정 스텝 하나다. 노드도, 엔진 입력도, 시계도 없다.
- `src/main.gd`: 엔진과 시뮬레이션 사이의 유일한 다리. 키 이벤트를 `InputFrame`으로 바꾸고, `_physics_process`(60 Hz)마다 `world.step`을 부르고, `_draw`에서 월드를 읽어서 그린다. 판마다 쓸 시드도 여기서 정한다(`fresh_seed`: 시계 둘을 섞은 1~999999. `--seed=N`이나 봇이면 정해진 시드). 시뮬레이션은 시드를 받기만 한다.
- `src/art/`: 그림. `sprites.gd`는 글자 격자로 그린 스프라이트(글자 하나가 픽셀 하나), `painter.gd`는 월드를 읽어서 어떤 그림을 어디에 그릴지 정한다. `effects.gd`는 `world.events`를 읽어 잠깐 보이는 이펙트를 띄우고, `pixels.gd`는 그것들과 예고(곧 아플 곳)를 온전한 픽셀로 그리는 고리·원·선·칼자국·영역이다. `motion.gd`는 지키는 사람의 몸짓(휘두르기의 웅크림·내딛기·가라앉기, 걷기, 나르기, 맞음, 돌진, 쓰러짐)이다. `numbers.gd`는 체력의 숫자다: 사건(`hit`·`kill`의 `dmg`·`big`)과 지키는 사람의 체력 변화를 읽어 맞은 것 위로 오르는 피해 숫자(글꼴의 숫자를 픽셀 그대로 옮긴 `num_`·`numb_` 격자), 맞은 적의 작은 체력 막대를 필드의 덮개 층에 월드 좌표로 그린다. `juice.gd`는 타격감의 시간과 소리다: 히트 스톱과 보스 처치의 느린 순간(`main.gd`가 `Juice.gate`로 그 프레임에 스텝하지 않을 뿐, 그사이 누른 키는 다음 스텝에 들어가고 따라잡지 않는다), 큰 일에만 작은 흔들림(J1), 연속 처치, 울릴 소리와 음높이. `looks.gd`는 적 종류와 강화의 생김새 표다. `ground.gdshader`는 땅을 크레용 결로 그리는 셰이더로, 픽셀 아트가 아닌 것은 이것 하나다(`main.gd`가 필드 밑에 깔고, 색은 `Painter.ground_map()`에서 읽는다).
- `src/ui.gd`: 화면의 글자(Label)와 그 움직임. 강화 카드, HUD 글자, 안내, 일시정지·끝 화면. 월드를 읽기만 하고, 움직임은 실제 시간으로 돌아서 월드를 멈추지 않는다. `main.gd`가 만들고 부른다.
- `src/touch.gd`: 휴대폰의 터치 조작(조이스틱, 칼·돌진·일시정지 버튼, 누르면 다시 하기, 끝·승리 상자의 단추 둘: 마우스 클릭도 `box_press`에 묻는다). 버튼은 키와 같은 동작 이름으로, 조이스틱은 방향 번호(`InputFrame.stick`, 정수라 리플레이가 정확하다)로 바꿔 `main.gd`에 넘긴다. 시뮬레이션은 화면을 읽지 않는다.
- `src/guide.gd`: 첫 화면 안내의 상태와 입력이 하는 일(쪽 넘기기, 시작 버튼으로만 닫기, 열린 뒤 잠깐 받지 않기). `src/coach.gd`: 첫 밤의 화살표 안내. 둘 다 그리기는 `ui.gd`가 한다. 웹·모바일의 화면 배율(`stretch_for`)도 여기서 정한다.
- `src/chooser.gd`: 판을 시작할 때 캐릭터(`Config.CHARACTERS`)를 고르는 화면의 상태와 입력(카드 위치, 열린 뒤 잠깐 받지 않기, 탭·숫자 키·화살표). 그리기는 `ui.gd`가 한다. 고른 캐릭터는 `main.gd`가 뽑은 시드와 함께 `World.choose(id, seed)`로 새 판이 된다.
- `src/picker.gd`: 횃불의 강화 카드를 키로 고르기(초점, ← →·A D, Enter·Space, 뜬 뒤 잠깐 받지 않기). 고른 카드는 숫자 키와 같은 `pick_N` 동작이 되어서 월드·봇·리플레이는 모른다. 다시 뽑기 버튼의 자리와 그것이 눌림을 받는 때도 여기서 정한다(`reroll_rect`, `reroll_at`; 눌리면 R 키와 같은 `reroll` 동작). 그리기는 `ui.gd`가 한다.
- `src/records.gd`: 판에서 판으로 남는 것 전부. `user://records.json`(쓰는 곳은 `write` 하나: 옆의 `records.json.part`에 다 쓴 뒤 이름을 바꿔 덮는다)에 점수 기록, 열린 캐릭터, 캐릭터마다의 승리 수, 음악과 피해 숫자 설정, 이 기기에서 이미 보여 준 첫 등장 안내(`told`: 안내는 기기마다 한 번). 따로 `user://guide.json`(안내를 읽었는지)과 `user://character.json`(마지막에 고른 캐릭터). 파일과 날짜를 다루므로 시뮬레이션 밖에 있다. 읽지 못하는 파일은 덮어쓰지 않고 옆으로 옮겨 두고, 옮기지 못하면 저장하지 않고 경고한다. 봇의 판, 화면 없는 실행, `--goal`·`--night`·`--crowd`로 연 판은 아무것도 쓰지 않는다(`Main.keeps`).
- `src/meta.gd`: 불씨 조각, 야영지에서 산 단계(공용과 캐릭터마다), 지역마다 깬 기록과 숙련(`user://meta.json`, 아직 고르지 않은 상자도 이 기기의 것으로 함께 남는다. 쓰기는 records처럼 옆에 쓰고 이름을 바꿔 덮는다). 파일을 다루므로 시뮬레이션 밖에 있다. 판은 시작할 때 단계를 입력으로 받는다(`World.new`의 `meta`, `mastery`). 봇·리플레이·밸런스는 이 파일을 읽지 않는다.
- `src/online.gd`: 온라인 저장과 순위표(Supabase). 시뮬레이션 밖에서 meta와 records를 읽고(시작할 때 서버의 저장과 비교해 진행이 더 많은 쪽을 남기는 것만 씀), 끝난 판을 대기열(`user://online.json`)에 넣어 올린다. 모든 호출은 비동기이고, 답이 없으면 아무것도 바꾸지 않는다. HTTP는 `send(method, url, headers, body, done)` 하나짜리 전송 뒤에 있어서 `tools/online_test.gd`는 가짜 전송으로 돌고 `./verify`는 네트워크를 쓰지 않는다. 사람이 끝낸 판만 올린다(`Online.counts`: 봇·`--seed`·연출된 판·개발 플래그 제외). 화면은 `src/board_screen.gd`(상태와 입력)와 `src/board_view.gd`(그리기, ui.gd가 만들고 부름). 이름은 픽셀 폰트에 있는 글자만 칠 수 있고(A3), 서버에서 온 이름의 없는 글자는 "?"로 그린다.
- `src/sim/realm.gd`, `foes.gd`, `boss.gd`: 성터와 심장이 시뮬레이션에 더하는 것(벽·화살·어둠의 등불과 화로, 궁수·방패병·석상·거머리, 밤의 군주의 패턴). world.gd와 enemy.gd는 그쪽을 부르기만 하고, 그 지역이 아니면 아무것도 하지 않는다. 그림은 `src/art/realm_painter.gd`, `boss_painter.gd`(painter.gd는 부르는 줄만).
- `src/sim/terrain.gd`, `climb.gd`: 지역의 땅. 판의 시드로 지역의 배치(`Config.TERRAIN`의 layouts) 하나를 골라 횃불 자리와 길을 막는 것(쓰러진 나무, 가시덤불, 바위, 늪의 갈대숲·썩은 그루터기·물길, 성터의 기둥·아치, 심장의 균열·검은 수정)을 깐다. 장애물은 전부 `World.walls`(무엇인지는 `World.looks`)라서 걷는 것은 돌아가고(`Realm.detour`, 봇도) 나는 것은 넘는다. 심장은 성으로 오르는 길(`Config.CLIMB`): 뷰보다 긴 지도, 밤마다 더 위의 초소, 새벽에 횃불을 들고 다음 초소까지 걷기(`World.travel`), 마지막 밤은 성문 너머 왕좌의 방(한 화면 필드 그대로). 끝없는 밤은 아무것도 깔지 않고 rng도 쓰지 않는다. 그림은 `src/art/terrain_painter.gd`(장애물, 테두리, 숲 가장자리, 길, 초소), 카메라는 `Painter.camera`(지도 밖을 보이지 않는다).
- `src/sim/gear.gd`: 장비(`Config.GEAR`). 여정의 판이 시작할 때 입력(`meta`의 `gear`)으로 받아 캐릭터의 수치를 바꾸고(`apply`), 규칙이 움직이는 몇 곳에서 불린다(`blow_more`, `after_blow`, `killed`, `walk`, `dash_ended`). 끝없는 밤은 장비를 입지 않는다(`World._run_inputs`가 지운다). 판이 끝나면 고를 상자도 여기서 뽑는다(`chests`: 시드·지역·캐릭터·숙련·상자 번호만으로, 판의 `rng`를 쓰지 않음). 장비 화면의 상태와 입력은 `src/gear_screen.gd`, 상자는 `src/chest_screen.gd`, 그리기는 둘 다 `src/gear_view.gd`(ui.gd가 만들고 부름), 그림은 `src/art/gear_sprites.gd`, 장면 테스트는 `tools/gear_test.gd`.
- `src/journey.gd`: 여정 지도(야영지, 지역들, 끝없는 밤)의 상태와 입력(초점, 첫 누르기는 보기·두 번째는 가기, 잠긴 지역, 숙련 ◀ ▶). `src/camp.gd`: 야영지의 탭·줄·돌아가기의 상태와 입력. 그리기는 둘 다 `ui.gd`가 한다.
- `src/winbox.gd`: 이긴 새벽에 뜨는 상자의 상태와 입력(뜬 뒤 잠깐 받지 않기, Enter·Space는 계속, R은 새 판). 그리기는 `ui.gd`가 한다. 월드는 이겼다는 것을 `won` 사건으로 한 번 알릴 뿐이고(`World.won`), 상자가 떠 있는 동안 `main.gd`가 스텝을 멈춘다.
- `src/audio/`: 소리. `sfx.gd`는 효과음(`assets/sfx/`의 Ogg 파일을 읽고, 소리마다 겹 수와 음높이 흔들림을 정한다), `music.gd`는 코드로 굽는 음악(음표 표를 샘플로 굽는 `Maker`, 월드를 읽어 어느 곡인지 정하는 `state`·`urgency`, 곡 사이를 넘기는 `frame`). 그리기처럼 월드를 읽기만 한다. 재생기는 `main.gd`가 갖는다.
- `tools/`: 검사, 규칙 장면 테스트, 리플레이. `./verify`가 입구다.

## 2. 게임 결정론 (D)
| ID | 규칙 | 지키는 장치 |
|---|---|---|
| D1 | 무작위는 전부 `world.rng`(`src/sim/rng.gd`)에서. `randf()`·`randi()`·새 `RandomNumberGenerator` 금지 | check D1 + 리플레이 |
| D2 | 시뮬레이션은 시계를 읽지 않는다. 시간은 `Config.STEP`과 `world.time`뿐 | check D2 + 리플레이 |
| D3 | 엔진 타이머·`await` 금지. 나중 일은 `world.later(초, callable)` | check D3 |
| D4 | 그리기는 월드를 읽기만 한다 | 설계(시뮬레이션이 그리기를 모름) + 글. 검사 후보 |
| E1 | 화면이 알아야 할 일(타격, 처치, 장작 넣기)은 그 스텝의 `world.events`에 적는다. 규칙은 events를 읽지 않는다 | 리플레이 테스트(사건 수를 점수와 대조) + 글 |
| D5 | 고정 스텝 1/60. `project.godot`의 `physics_ticks_per_second=60` | 설정 |
| D6 | 누른 키는 정확히 한 스텝에만 `pressed`. OS 키 반복은 새 입력이 아니다 | `main.gd` 구조. 형식 검사 후보(스타터의 `verify-input-edges`) |
| S1 | `src/sim/` 파일은 `extends RefCounted`이고 노드·씬 트리·`Input`을 쓰지 않는다 | check S1 |

Godot 내장 물리(`CharacterBody2D`, `move_and_slide`)는 게임 규칙에 쓰지 않는다. 판정은 시뮬레이션이 직접 계산한다.

## 3. 일관성 (C, N)
| ID | 규칙 | 지키는 장치 |
|---|---|---|
| C1 | 글자는 UI다. 월드에 `draw_string` 하지 않고 `Label` 같은 Control에 쓴다 | check C1 |
| C5 | 꼼수를 정당화하는 주석 금지(`hack`, `for now`, `workaround`…) | check C5 |
| N1 | 튜닝 숫자는 `src/sim/config.gd`의 표에 둔다 | 글. 검사 후보 |
| A1 | 스프라이트 격자는 줄 너비가 같고 모든 글자가 `PALETTE`에 있다 | `Sprites.problems()` (`./verify`) |
| A2 | 규칙 데이터가 이름으로 찾는 스프라이트(적 종류마다 `<종류>_a`·`<종류>_b`, 강화와 덤마다 `icon_<id>`)는 전부 그려져 있고, 강화마다 화면이 아는 쪽(`side`)이 있고, 적 종류마다 첫 등장 안내(`Looks.HINTS`)가 있고, 빛 밖에서 보일 것(`glow`, `dark_glow`, `in_dark`)이 있다 | `Looks.problems()` (`./verify`) |
| A3 | 화면에 쓰는 글자(`src/`의 문자열에서 ASCII가 아닌 것)는 전부 픽셀 폰트(`assets/fonts/`, 한글에 필요한 만큼 잘라 넣음)에 있다. 다른 폰트로 대신 그려지는 글자가 없게 | `ui.gd`의 `font_problems()` (`./verify`의 fonts 줄, 자체 bad/good 포함) |
| A4 | 코드가 울리는 효과음(`_sound("…")`의 이름과 `Juice`의 소리 표)은 전부 `Sfx.SOUNDS`에 있고 `assets/sfx/<이름>.ogg` 파일이 있다. 표의 줄과 파일은 전부 어딘가에서 울린다(안 쓰는 파일이 웹 내보내기를 키우지 않게) | `sfx.gd`의 `problems()` (`./verify`의 sounds 줄, 자체 bad/good 포함) |
| A5 | 행동하는 것(캐릭터의 모든 프레임, 적 종류·보스·분신의 `_a`·`_b`와 그 등급, 줍는 것 `log`·`berry`)은 공용 외곽선 `k`(1픽셀)를 두른다. 실루엣 가장자리 픽셀의 70% 이상이 `k` | `checks.gd`의 `outline_problems` (`./verify`의 check 줄, bad/good 포함) |
| A6 | 걷는 땅 위의 장식(`Painter.LOOKS`의 `scenery` 스프라이트와 공터 흙, 숲 가장자리 `TerrainPainter.GROVE`, 심장의 길 `TerrainPainter.ROAD`)은 외곽선 `k`를 쓰지 않고, 모든 픽셀이 그 지역 땅 색과 밝기(luma, `Color.get_luminance()`) 0.10 안에 있다. 눈이 미끄러져 지나가게. 걸을 수 없는 장애물은 장식이 아니라서 A6 밖이고 A9가 대신 잰다. 이름으로: 무너진 벽 `rubble`(`RealmPainter.wall_image`), `ob_log`·`ob_bush`·`ob_rock`·`ob_reeds`·`ob_stump`·`ob_pillar`·`ob_arch`·`ob_crystal`(스프라이트), 바위 능선 `ridge`·물길 `water`·균열 `fissure`·성벽 `rampart`(`TerrainPainter`가 크기대로 그림). 지역마다 어느 것이 깔리는지는 `checks.gd`의 `obstacles()`가 `Config.TERRAIN`·`CLIMB`에서 읽는다 | `checks.gd`의 `decor_problems` (bad/good 포함) |
| A7 | 행동하는 것의 몸 색(`k`를 뺀 가장 많이 쓴 색, 등급이면 등급 색)은 모든 지역의 걷는 땅 색(땅, 공터 흙, 늪의 진흙)과 밝기가 0.14 이상 다르다. 장식의 한계(0.10)보다 커서, 땅 위의 어떤 장식도 행동하는 것만큼 튀지 않는다 | `checks.gd`의 `body_problems` (bad/good 포함) |
| A9 | 장애물(A6의 이름들)은 길이 막혔다고 읽혀야 한다: 행동하는 것의 외곽선 `k`를 쓰지 않고(적처럼 보이지 않게), 그림자를 뺀 단단한 픽셀이 평균으로 그것이 깔리는 땅과 밝기 0.08 이상 다르다(땅처럼 보이지 않게: 밝은 윗면과 어두운 발, 물의 반짝임, 균열의 불빛). 장식의 한 픽셀 한계(0.10)와 견주는 평균이라서, 장애물은 전체로 땅에서 떠오르고 장식은 어느 픽셀도 그만큼 튀지 않는다 | `checks.gd`의 `obstacle_problems` (bad/good 포함) |
| A8 | 빛은 위에서 온다: 한 색의 밝은 단은 위쪽에, 어두운 단은 아래쪽(발, 배, 머리카락 아래)에. 좌우는 정하지 않는다(옆모습은 그리는 쪽이 거울로 뒤집어 쓰므로 왼쪽 빛이 오른쪽 빛이 된다). 외곽선은 한 색 `k` 한 겹, 밀도는 격자 글자 하나가 화면 픽셀 하나(스프라이트를 늘려 그리지 않는다. 보스는 더 큰 격자로 그린다. 맞을 때 납작해짐·불꽃 일렁임 같은 잠깐의 변형만 예외. 지키는 사람의 몸짓은 늘리지 않고 머리와 몸통을 픽셀 단위로 옮긴다). 이펙트와 예고도 같은 밀도: 고리·원·선·칼자국·예고 영역은 화면 픽셀 위의 온전한 픽셀로(`src/art/pixels.gd`: 영역은 1픽셀 실선 테두리에 바둑판 속, 고리는 픽셀 토막, 선은 픽셀 점선. 화살표는 외곽선 `k`를 두른 스프라이트). 매끈한 벡터 그리기(`draw_line`·`draw_arc`·`draw_circle`·`draw_polyline`·`draw_colored_polygon`…)는 `src/`에서 쓰지 않는다 | check A8(벡터 그리기 금지, bad/good 포함) + 글. 외곽선은 A5. 빛 방향은 검사 후보 |
| A10 | 색이 곧 등급이다: 1등급은 그 종류의 색, 2등급은 모든 종류가 호박색 램프, 3등급은 모든 종류가 빨강 램프에 노란 눈(`Sprites.TIER_RAMPS`). 종류는 제 색마다 램프의 어느 단인지만 정한다(`TIER_ROLES`: light·main·shade·dark·eye, 흰 눈빛은 glint). 등급 그림의 몸 색(가장 많이 쓴 색)은 램프의 light·main·shade이고, 색칠된 픽셀의 85% 이상이 램프 색이고(나머지는 독 슬라임의 방울 같은 그 종류의 표식), 3등급에는 눈 색 픽셀이 있다. 등급이 있는 종류의 1등급 몸 색은 두 램프의 main·shade에서 0.15 이상 떨어져 있다(RGB 거리. 그래서 거머리는 와인, 북 도깨비는 파랑, 방패병의 옷은 초록) | 설계(`TIERS`는 `TIER_ROLES`와 `TIER_RAMPS`에서 만들어진다) + `checks.gd`의 `tier_problems`·`base_problems` (bad/good 포함) |
| R1 | 적 종류·강화·줍는 것을 더하면 그 규칙을 보여 주는 장면을 `tools/rules_test.gd`에 더한다 | 장면 테스트(`./verify`) + 글 |
| J1 | 화면(필드)은 드문 큰 일에만 조금 흔들린다: `Juice.SHAKE`의 줄은 보스 처치와 슬라임 왕의 착지뿐이고 2픽셀·20프레임을 넘지 않는다. 타격마다 화면을 튕기는 것(kick)은 두지 않는다. 타격의 무게는 몸(`src/art/motion.gd`)과 이펙트에 싣는다. 같은 실수가 두 번 나와서(타격마다의 흔들림, 그 뒤 타격마다의 튕김과 셋 처치의 흔들림) 한계를 `juice.gd`가 아니라 검사에 둔다 | `checks.gd`의 `shake_problems` (bad/good 포함) + 장면 `_big_shakes`·`_still_view` |
| B1 | `src/`와 `tools/`의 스크립트는 전부 컴파일된다. 리플레이가 부르지 않는 화면 쪽 스크립트도 포함 | check B1 |

그림의 원칙(A5–A8의 이유). 픽셀 아트는 줄이기가 아니라 고르기다: 게임 크기에서 읽히는 것(눈, 무기, 실루엣)을 과장하고 나머지는 버린다. 그래서 모든 격자는 손으로 친다(큰 그림을 줄여 만들지 않는다). 상단 시점에서 땅은 눈이 지나가는 곳이고 행동하는 것은 눈이 멈추는 곳이라서, 둘은 반대 예산을 쓴다: 땅과 장식은 낮은 대비(외곽선 없음, 땅과 비슷한 밝기), 캐릭터·적·중요한 줍는 것은 높은 대비(어두운 외곽선, 땅과 분명히 다른 몸 밝기). 스타일은 결정의 일관성이다: 빛 방향 하나, 외곽선 색과 두께 하나, 픽셀 밀도 하나. 새 지역의 땅 색을 정할 때도 A6·A7이 그 지역의 땅에 대해 다시 잰다.

예외는 그 줄 끝에 `# check-ok: <이유>`. 이유 없는 예외는 받지 않는다.

## 4. 완료의 정의 (G)
- G1. `./verify`가 통과해야 끝난 것이다(규칙 + 검사 자체 테스트 + 스프라이트 격자 + 규칙 장면 + 점수 기록과 남는 것 + 목표·같은 시드·음악(`tools/goals_test.gd`) + 터치 조작 + 리플레이 2회 비교 + 사건 수 대조 + 골든 비교).
- G2. 게임플레이가 바뀌면 `./verify --update-golden`으로 일부러 다시 기록하고 DECISIONS에 남긴다. 골든 직접 편집은 막혀 있다.
- G3. 말이 아니라 증거. 검사 출력, 렌더한 프레임, 리플레이 결과를 보여준다.
- G4. 검사도 검사한다. 규칙마다 `bad`/`good` 줄이 있고 `./verify`가 매번 자체 테스트를 돌린다. B1만 예외다(깨진 스크립트를 부르면 통과하는 실행에도 오류 줄이 찍힌다). B1은 심어 본 오류로 확인했다(`docs/DECISIONS.md`).
- G5. `./verify`가 도는 동안 난 실행 중 스크립트 오류(`SCRIPT ERROR`)는 어디서 났든 실패다. GDScript 함수는 오류가 나면 멈추고 빈 값을 돌려주므로, 터진 장면은 `[]`를 돌려주어 통과한 장면처럼 보인다. `tools/verify.gd`의 `ScriptErrors`(Godot `Logger`)가 오류를 듣고, `./verify` 셸 스크립트도 출력에 `SCRIPT ERROR` 줄이 있으면 실패시킨다. 자체 테스트 대신 심어 본 오류로 확인했다(`docs/DECISIONS.md`): 일부러 오류를 내는 자체 테스트는 통과하는 실행에도 오류 줄을 찍는다.
