# EHD 타이핑 시스템 설계 설명서

이 문서는 현재 저장소 기준으로 동작하는 Verilog 2001/2005 스타일(`*.v`) 타이핑 연습 시스템 구조를 설명합니다.

## 현재 동작 개요

- DE2-115 보드에서 PS/2 키보드 입력을 받아 타이핑을 채점합니다.
- 목표 문장은 더 이상 내부 case 구문으로 고정되어 있지 않고, `tools/story_text.*` 기반 ROM에서 읽어옵니다.
- 문장 길이가 길어도(현재 3000자) 커서/주소 폭을 `16bit`로 확장했습니다.
- VGA는 내부에서 생성한 25MHz 픽셀 클럭 하나로 sync/text renderer를 구동하고, 같은 클럭을 보드의 `VGA_CLK`로 내보냅니다.
- VGA 폰트 ROM은 `tools/fontrom.hex`를 `$readmemh`로 읽습니다. `tools/fontrom.mif`는 원본/Quartus MIF 참고용으로 유지합니다.
- `EHD_TypingPractice.sdc`로 50MHz 입력 클럭과 25MHz VGA generated clock을 제약합니다.
- 시작 전 숫자키 `1`~`5`로 1~5분 세션 시간을 선택합니다.
- 선택 시간이 종료되거나 전체 문장을 전부 입력하면 결과를 `WPM/정확도`로 계산해
  - LCD(첫 줄 WPM / 두 번째 줄 ACC),
  - VGA 1행 우측 상태 영역
  에 출력합니다.
- HEX0~HEX3은 WPM/ACC 대신 현재 표시 시간(초)을 보여줍니다.
  - 초기 상태: 선택된 세션 시간
  - 진행/완료 상태: 남은 시간
  - HEX4~HEX5는 연결되어 있지만 현재 표시에는 사용하지 않고 꺼진 상태로 둡니다.
- VGA 입력 줄에서는 타이핑된 글자를 문자별로 채점 색상으로 표시합니다.
  - 정답: 초록
  - 오답: 빨강
  - 현재 입력 위치: 흰색 `_` 커서
  - 목표 본문 줄은 기존 흰색 표시 유지

## 모듈 구조

```text
de2_typing_system_top
└── top_typing_system
    ├── 25MHz VGA clock divider  : VGA timing/rendering 및 외부 VGA_CLK 공통 구동
    ├── state machine            : state_cur / state_next로 동작 제어
    ├── ps2_rx_ctrl        : PS/2 라인에서 스캔코드 수신
    ├── ps2_key_decoder    : 스캔코드 → ASCII/제어키 변환
    ├── timer_1hz          : 1초 tick 생성
    ├── main_fsm           : 상태 제어(S_INIT / S_PLAY / S_DONE)
    ├── typing_datapath     : 입력 RAM, 정답 플래그, 정확도 카운트, 시간 카운트 관리
    ├── target_rom         : 목표 텍스트 ROM (story_text.mif/hex 기반)
    ├── vga_sync_gen       : 640x480 타이밍 생성
    ├── vga_text_renderer  : cell 단위 문자 래스터링 및 문자별 foreground 색상 적용
    ├── font_rom           : 8x16 폰트 ROM (tools/fontrom.hex 기반)
    ├── lcd_reporter       : 결과 메시지 시퀀스 생성
    ├── lcd_controller     : LCD 제어
    └── seg_controller     : 7-seg 멀티플렉싱
```

## 핵심 파라미터 / 버스 폭

- `top_typing_system.v`
- `TARGET_LEN = 3000`
  - `RAM_DEPTH  = TARGET_LEN` (입력 RAM 용량)
  - `LINE_CHARS = 64` (VGA 본문 줄당 문자 수)
  - `FOCUS_LINE = 2` (스크롤 시작 후 현재 입력 줄을 고정하는 본문 라인)
  - 커서/주소 신호 폭: `cursor`, `target_len`, `vga_row/col`, `vga_rd_addr`를 `16bit`로 확장
- `typing_datapath.v`
- `typed_chars`를 `16bit`로 확장 (3000자 이상 실험에서 overflow 방지)
  - RAM 접근 범위 검사 시 정수 비교 사용: `cursor < RAM_DEPTH`, `vga_rd_addr < RAM_DEPTH`
  - `match_flag`를 입력 문자 주소별로 저장하고, VGA가 읽는 주소에 대해 `vga_rd_match`/`vga_rd_typed`를 함께 제공합니다.
- `target_rom.v`
  - `input addr [15:0]`
  - 메모리 `mem[0:TEXT_LEN-1]`로 구현
  - Quartus용 초기화 파일: `tools/story_text.mif`
  - 시뮬레이션용 fallback: `tools/story_text.hex` (`$readmemh`)
- `font_rom.v`
  - `input addr [11:0]`
  - 8-bit ASCII 문자 코드와 4-bit glyph row를 합쳐 4096행 ROM 주소로 사용
  - `tools/fontrom.hex`를 `$readmemh`로 읽어 합성/시뮬레이션에서 같은 폰트 데이터를 사용
  - `tools/fontrom.mif`를 수정한 경우 `tools/fontrom.hex`도 함께 재생성해야 함

## 긴 문장(전래동화 느낌) 처리

현재 목표 텍스트가 줄당 64자를 넘어가면 다음처럼 동작합니다.

- VGA 0행에는 `TYPING PRACTICE SYSTEM`을 중앙에 표시합니다.
- VGA 1행에는 왼쪽 `Time: 000s`, 오른쪽 `WPM:dddd, ACC:dd%`를 표시합니다.
- VGA 4/5행, 8/9행, 12/13행 ... 24/25행은 목표 문장/사용자 입력 쌍으로 표시합니다.
- `cursor_ptr / 64`를 기준으로 윈도우 시작 주소(`target_window_base`)를 계산합니다.
- 처음에는 입력 위치가 아래로 내려가지만, 본문 3번째 줄부터는 현재 입력 줄을 화면 중앙 근처에 고정하고 다음 줄들이 위로 올라오는 방식으로 스크롤합니다.
- 따라서 긴 동화/이야기 텍스트를 선택한 시간 동안 치는 연습도 가능합니다.

## 키 입력/진행 조건

- `1`~`5`: S_INIT에서만 세션 시간을 1~5분으로 선택
- `Enter`: S_INIT → S_PLAY
- `Esc`: S_PLAY 종료 또는 S_DONE 복귀
- `Backspace`: 현재 커서 기준 1문자 삭제 및 정답 카운트 되돌림
- 시간 종료 또는 전체 문장 입력 완료 시 `S_DONE`

## 출력 데이터 계산

- WPM: `correct_count * 12 / elapsed_time(sec)` (0초 방어 처리 포함)
- 정확도: `correct_count * 100 / typed_chars` (0타이핑 보호)
- VGA의 ACC 표시는 2자리 요구사항에 맞춰 99%로 포화 표시합니다. LCD는 3자리(`ACC:000%`) 형식을 유지합니다.

## 출력 장치별 표시

- Text LCD
  - 초기/부팅 상태: `WPM:0000`, `ACC:000%`
  - 완료 상태: `WPM:dddd`, `ACC:ddd%`
- HEX0~HEX3
  - `HEX0`: 초 1의 자리
  - `HEX1`: 초 10의 자리
  - `HEX2`: 초 100의 자리
  - `HEX3`: 초 1000의 자리
  - `HEX4~HEX7`: 미사용 또는 꺼짐
- VGA
  - 0행: 제목
  - 1행: 시간/WPM/ACC
  - 4/5행부터 4행 간격으로 목표 문장/사용자 입력 쌍 표시
  - 입력 줄의 입력된 글자는 정답이면 초록색, 오답이면 빨간색으로 표시
  - 현재 입력 위치는 입력 줄 위에 흰색 `_` 커서로 표시
  - 본문 줄은 채점 색상을 적용하지 않고 기본 흰색으로 표시
  - 화면 마지막 줄의 별도 결과 표시는 사용하지 않음

## 데이터 파일

- `tools/story_text.txt` : 읽기 쉬운 원문(수정 편의용, 현재 빌드는 hex/mif 기준)
- `tools/story_text.hex` : 한 문자 단위 hex 목록(시뮬레이션/재생성용)
- `tools/story_text.mif` : Quartus ROM 초기화용
- `tools/fontrom.mif` : VGA 폰트 원본 MIF
- `tools/fontrom.hex` : `font_rom.v`가 실제로 읽는 VGA 폰트 ROM 데이터
- `EHD_TypingPractice.sdc` : `CLOCK_50` 20ns 및 `clk_25mhz` generated clock 제약

> 참고: 현재 입력은 `scan_to_ascii_lut.v`에 정의된 영문/기호 입력만 지원합니다.
> 영문 기준으로 만든 긴 문장을 기준으로 테스트했으며, 한글 본문을 직접 넣으려면 입력 디코더와 폰트 경로 확장이 추가로 필요합니다.

## VGA 출력 경로 메모

- `top_typing_system.v` 내부 `clk_25mhz`가 `vga_sync_gen`, `vga_text_renderer`, 외부 `vga_clk`를 모두 구동합니다.
- `de2_typing_system_top.v`는 `vga_clk`를 그대로 `VGA_CLK`에 연결합니다.
- 기본 색상은 흰색 글자/검은 배경입니다. `top_typing_system.v`가 입력 줄(`vga_user_line`)에서만 현재 커서 셀은 흰색 `_`로 표시하고, 입력된 글자는 `typing_datapath.v`의 match/touched 정보를 보고 foreground 색상을 초록/빨강으로 바꿉니다. `map.rpt`에서 `VGA_R/G/B`가 모두 `stuck at GND`로 나오면 폰트 ROM 초기화가 실패한 상태일 가능성이 큽니다.
- 본문은 모니터에서 잘리는 오른쪽 끝을 피하기 위해 64자 단위로 끊습니다. 65번째 컬럼은 비워 둡니다.
- 모니터 호환성 테스트용으로 `USE_COMPOSITE_SYNC`를 `1'b1`로 바꾸면 `VGA_SYNC_N`에 `vga_hsync & vga_vsync`를 출력합니다. 기본값은 분리 sync 모드(`VGA_SYNC_N=1'b1`)입니다.

## 현재 리뷰상 주의점

- 마지막 글자 입력으로 `S_DONE`에 진입하는 순간, 결과 freeze가 마지막 입력 반영 전 값으로 잡힐 가능성이 있습니다. 정확한 최종 점수가 중요하면 `typing_datapath` 갱신 후 다음 사이클에 metrics를 latch하도록 한 박자 늦추는 구조가 더 안전합니다.
- WPM/ACC/BCD 변환과 VGA window 계산에 `/` 연산이 많이 남아 있습니다. Quartus가 `lpm_divide`를 여러 개 만들 수 있으므로, 타이밍이 빡빡하면 상수 나눗셈을 카운터/BCD 변환 FSM/shift-add 구조로 줄이는 편이 좋습니다.

## 참고 실행 명령 (WSL)

```bash
cd /mnt/c/Users/xiuiw/Documents/Codex/EHD_TypingPractice

iverilog -g2012 -Wall -s de2_typing_system_top \
  top_typing_system.v de2_typing_system_top.v ps2_rx_ctrl.v ps2_key_decoder.v \
  scan_to_ascii_lut.v timer_1hz.v target_rom.v typing_datapath.v \
  vga_sync_gen.v vga_text_renderer.v font_rom.v lcd_controller.v \
  lcd_reporter.v seg_controller.v main_fsm.v

# 필요 시 개별 top module 단독 체크
iverilog -g2012 -Wall -s top_typing_system \
  top_typing_system.v de2_typing_system_top.v ps2_rx_ctrl.v ps2_key_decoder.v \
  scan_to_ascii_lut.v timer_1hz.v target_rom.v typing_datapath.v \
  vga_sync_gen.v vga_text_renderer.v font_rom.v lcd_controller.v \
  lcd_reporter.v seg_controller.v main_fsm.v
```

테스트:

```bash
iverilog -g2012 -o /tmp/tb_ps2_key_decoder.out tb_ps2_key_decoder.v ps2_key_decoder.v scan_to_ascii_lut.v && vvp /tmp/tb_ps2_key_decoder.out
iverilog -g2012 -o /tmp/tb_main_fsm.out tb_main_fsm.v main_fsm.v && vvp /tmp/tb_main_fsm.out
```

## Quartus 오류 대응

- 오류: `Verilog HDL Port Connection error ... port "state_next" must be connected to a structural net expression`
  - 원인: `main_fsm`의 `state_next`는 모듈 출력이고, 부모 모듈에서 `reg`로 선언된 신호에 직접 연결됐을 때 발생합니다.
  - 해결: `top_typing_system.v`에서 `state_n`을 `wire`로 선언합니다.

- 오류: `Inferred latch for "frozen_wpm[15]"`
  - 원인: `frozen_wpm/frozen_acc` freeze 로직에서 일부 경로가 자기값 유지로 빠지지 않아 Quartus가 래치로 추론했습니다.
  - 해결: metrics 보존 블록에 기본값(현재 값 유지)을 먼저 넣고, 완료 시점에만 덮어쓰도록 변경했습니다.

- 경고: `Verilog HDL assignment warning ... truncated value ...`
  - 원인: 숫자 자릿수 계산값이 작은 폭의 버퍼로 전달되던 초기 구조에서 경고가 발생했습니다.
  - 해결: `top_typing_system.v`에서 자릿수 계산 버퍼를 8비트로 정리하고, 변환 함수 입력/출력 경로를 일치시켰습니다.

### 폰트 깨짐 대응

- `de2_typing_system_top.v`에서 VGA는 DE2-115 기준으로 `VGA_HS/VS`를 분리 동기 신호로 사용하고,
  `VGA_BLANK_N`/`VGA_SYNC_N`은 모두 `1'b1`로 고정합니다.
- 모니터 호환이 안 맞으면 `de2_typing_system_top.v`의
  `USE_COMPOSITE_SYNC` 파라미터를 `1'b1`로 바꿔 `VGA_SYNC_N`에 `vga_hsync&vga_vsync`를 넣어 테스트할 수 있습니다.
- `font_rom.mif`는 8-bit ASCII 인덱스(`0x20`~`0x7E`) 위주로 동작합니다.
- 한글/확장 문자는 현재 키보드 입력맵/폰트맵에서 미지원이므로, 테스트 문장은 영문 기반으로 유지합니다.
