# Quartus 실행 가이드 (DE2-115)

이 가이드는 DE2-115에서 `de2_typing_system_top`을 빌드/다운로드하는 절차를 정리합니다.

## 1) Quartus 프로젝트 생성

1. Quartus → New Project Wizard
2. 프로젝트 경로: `C:\Users\<사용자>\Documents\Codex\EHD_TypingPractice`
3. Top-level은 일단 지정하지 않고 마무리
4. Family/Device
   - Family: `Cyclone IV E`
   - Device: `EP4CE115F29C7`

## 2) 소스 등록

- Project → Add/Remove Files in Project
- 다음 파일을 추가
  - `de2_typing_system_top.v`
  - `top_typing_system.v`
  - `ps2_rx_ctrl.v`
  - `ps2_key_decoder.v`
  - `scan_to_ascii_lut.v`
  - `timer_1hz.v`
  - `main_fsm.v`
  - `typing_datapath.v`
  - `target_rom.v`
  - `vga_sync_gen.v`
  - `vga_text_renderer.v`
  - `font_rom.v`
  - `lcd_reporter.v`
  - `lcd_controller.v`
  - `seg_controller.v`
  - `EHD_TypingPractice.sdc`
  - `tools/fontrom.mif`
  - `tools/fontrom.hex`
  - `tools/story_text.mif`  ← 긴 문장 데이터

`font_rom.v`는 실제 폰트 데이터를 `$readmemh("tools/fontrom.hex", mem)`로 읽습니다. `tools/fontrom.mif`만 있고 `tools/fontrom.hex`가 없으면 VGA 색상 출력이 전부 0으로 합성될 수 있습니다.

VGA 입력 줄의 채점 색상은 `typing_datapath.v`의 문자별 정답 플래그를 `top_typing_system.v`가 읽고, `vga_text_renderer.v`의 foreground RGB 입력으로 넘기는 방식입니다. 목표 본문 줄은 채점 색상을 적용하지 않고 기본 흰색으로 표시합니다. 현재 입력 위치는 입력 줄에 흰색 `_` 커서로 표시합니다.

## 3) Top-level 지정

- Assignments → Settings → General → Top-level entity: `de2_typing_system_top`

## 4) 핀 할당

핵심만 먼저 바인딩하면 동작합니다.

- `SW`는 DE2의 슬라이드 스위치(18개)입니다. 본 설계는 SW 입력을 사용하지 않아 `de2_typing_system_top.v`에서 제거했습니다.

- `CLOCK_50` : `PIN_Y2`
- `KEY3`(active-low reset) : `PIN_R24`
- `PS2_CLK` : `PIN_G6`
- `PS2_DAT` : `PIN_H5`
- `LCD_BLON` : `PIN_L6`
- `LCD_DATA[7:0]` : `M5, M3, K2, K1, K7, L2, L1, L3`
- `LCD_EN` : `PIN_L4`
- `LCD_ON` : `PIN_L5`
- `LCD_RS` : `PIN_M2`
- `LCD_RW` : `PIN_M1`
- `VGA_BLANK_N` : `PIN_F11` (현재 고정 `1'b1`)
- `VGA_CLK` : `PIN_A12`
- `VGA_HS` : `PIN_G13`
- `VGA_SYNC_N` : `PIN_C10` (현재 고정 `1'b1`)
- `VGA_VS` : `PIN_C13`
- `VGA_R[7:0]` : `H10, H8, J12, G10, F12, D10, E11, E12`
- `VGA_G[7:0]` : `C9, F10, B8, C8, H12, F8, G11, G8`
- `VGA_B[7:0]` : `D12, D11, C12, A11, B11, C11, A10, B10`
- `HEX0[6:0]` : `H22, J22, L25, L26, E17, F22, G18`
- `HEX1[6:0]` : `U24, U23, W25, W22, W21, Y22, M24`
- `HEX2[6:0]` : `W28, W27, Y26, W26, Y25, AA26, AA25`
- `HEX3[6:0]` : `Y19, AF23, AD24, AA21, AB20, U21, V21`
- `HEX4[6:0]` : `AE18, AF19, AE19, AH21, AG21, AA19, AB19`
- `HEX5[6:0]` : `AH18, AF18, AG19, AH19, AB18, AC18, AD18`
- `HEX4~HEX5`는 포트와 핀은 연결되어 있지만 현재 표시에 사용하지 않아 꺼진 상태입니다.
- `HEX6~HEX7`는 설계에서 미사용해 미배치 상태로 둡니다.

## 5) story 텍스트 갱신

- 동작 중인 타이핑 문장은 `tools/story_text.mif`로 들어갑니다.
- `tools/story_text.txt`는 사람이 보는 원문이고, 실제 빌드에는 `story_text.hex/mif`를 사용합니다.
- 현재는 영문/기호 기반 입력 맵을 사용합니다(한글 스캔코드 직접 입력은 미지원).
- 긴 전래동화/문학 텍스트를 바꾸려면 `tools/story_text.hex`와 `tools/story_text.mif` 둘 다 갱신하세요.
  - 임시 작업 순서 예시(수정 후):
    1) 텍스트 내용을 `tools/story_text.txt`에 붙여 넣고
    2) `tools/story_text.hex`/`story_text.mif`의 길이/내용을 재생성
- MIF 파일의 `DEPTH`는 새 텍스트 길이(바이트 수)로 맞춰야 합니다.
- `target_rom.v`는 기본 파라미터로 `TEXT_LEN=3000`을 사용합니다.
  커스텀 텍스트를 쓰는 경우 `top_typing_system.v`의 `TARGET_LEN`과 `RAM_DEPTH`를 새 길이에 맞게 조정하세요.

## 6) 폰트 ROM 갱신

- 기본 VGA 폰트 원본은 `tools/fontrom.mif`입니다.
- 실제 RTL은 `tools/fontrom.hex`를 읽습니다.
- `tools/fontrom.mif`를 수정했다면 `tools/fontrom.hex`도 다시 생성해야 합니다.

PowerShell 예시:

```powershell
$mem = New-Object string[] 4096
for ($i = 0; $i -lt 4096; $i++) { $mem[$i] = '00' }
foreach ($line in Get-Content -LiteralPath 'tools\fontrom.mif') {
    if ($line -match '^\s*(\d+)\s*:\s*([01]{8})\s*;') {
        $mem[[int]$matches[1]] = ('{0:X2}' -f [Convert]::ToByte($matches[2], 2))
    } elseif ($line -match '^\s*\[(\d+)\.\.(\d+)\]\s*:\s*([01]{8})\s*;') {
        $value = ('{0:X2}' -f [Convert]::ToByte($matches[3], 2))
        for ($i = [int]$matches[1]; $i -le [int]$matches[2]; $i++) { $mem[$i] = $value }
    }
}
Set-Content -LiteralPath 'tools\fontrom.hex' -Value $mem -Encoding ascii
```

## 7) 타이밍 제약

- `EHD_TypingPractice.sdc`를 프로젝트에 포함합니다.
- 현재 제약 내용:
  - `CLOCK_50`: 20.000ns
  - `VGA_CLK_25`: `CLOCK_50`에서 divide-by-2 generated clock
- SDC가 누락되면 TimeQuest가 `CLOCK_50`을 1ns/1GHz로 자동 가정할 수 있어 timing report가 실제 보드 판단에 부적절해집니다.

## 8) 컴파일

1. `Processing` → `Start Compilation`
2. 오류/경고 확인
   (문자열 ROM 경로, MIF 파일 누락, 미배정 핀이 주된 체크 포인트)

### 자주 나는 경고/에러

현재 단계에서 자주 보이는 경고는 아래처럼 나눠 보면 됩니다.

- 위험도가 높은 항목(처리 우선순위 높음): 실제 연결 실패로 동작이 멈추는 타입.
- 중간: 상수 고정, 미사용 포트, 포맷/폭 경고처럼 동작엔 영향이 작은 타입.
- 낮음: 타이밍 제약 파일 미설정, 병렬 컴파일 미지원, 핀 미배정 경고.

특히 아래 항목은 많은 경우 의미는 크지 않습니다.

- `10030` (`target_rom`, `font_rom` mem.wdata/we/... no driver): 읽기 전용 ROM 초기화 파일 기반 메모리 경고. 텍스트 ROM이 정상 동작하면 무해.
- `10036`, `10858`: 렌더러/폰트 루프에서 실제로 쓰이지 않는 신호 경고. 동작 영향이 없는 경우 많음.
- `10040/13039/13410`: PS/2, LCD/HEX/VGA 상수 배치 경고는 현재 설계 의도와 맞으면 무해.
- `15610`: 미사용 포트 할당 경고. 현재는 `SW`를 빼고 `KEY3`만 남겨서 제거 대상입니다.
- `169085`: 123핀 정확 위치 미지정은 제약 파일이 아직 비어 있어 생기는 경고.
- `332012`: `EHD_TypingPractice.sdc`가 없어 시간 분석 최적화가 제한된 경고. 현재는 `EHD_TypingPractice.sdc`를 추가했으므로 다시 뜨면 SDC 파일 등록을 확인하세요.

다만 아래는 정리 권장입니다.

- `10230` / `10240` in `seg_controller.v`는 연산 비트폭/조합 기본값 보정으로 정리하는 편이 깔끔합니다.
- `10028`/`10029` 처럼 다중 드라이버는 반드시 원인 수정이 필요합니다. (`lcd_reporter`는 이미 정리됨).

- `10663: Verilog HDL Port Connection error ... "state_next" must be connected to a structural net expression`
  - 원인: `main_fsm` 출력 포트인 `state_next`를 `reg` 신호에 직접 연결했을 때 발생합니다.
  - 해결: `top_typing_system.v`에서 `state_n` 선언을 `reg`에서 `wire [1:0]`로 변경합니다.
  - 변경 파일: [top_typing_system.v](/C:/Users/xiuiw/Documents/Codex/EHD_TypingPractice/top_typing_system.v)

- `10041: Inferred latch for "frozen_wpm[15]"`
  - 원인: 지표 고정용 레지스터(`frozen_wpm/frozen_acc`)가 일부 경로에서만 갱신되도록 작성돼서 Quartus가 래치 추론으로 판단한 것입니다.
  - 해결: `top_typing_system.v`의 metrics 고정 블록에서 기본값(자기 값 유지) 후 조건 분기에서만 갱신하도록 변경했습니다.
  - 변경 파일: [top_typing_system.v](/C:/Users/xiuiw/Documents/Codex/EHD_TypingPractice/top_typing_system.v)

- `10230: Verilog HDL assignment warning ... truncated value with size ...`
  - 원인: WPM/정확도 자릿수 계산 결과를 폭을 더 작은 신호에 넣는 구조에서 발생했던 경고입니다.
  - 해결: `top_typing_system.v`에서 숫자 자릿수 워크 버스를 **8비트**로 정리하고 라우팅을 명확화했습니다.
  - 변경 파일: [top_typing_system.v](/C:/Users/xiuiw/Documents/Codex/EHD_TypingPractice/top_typing_system.v)

- `10200: Verilog HDL Conditional Statement error at typing_datapath.v:30`
  - 원인: `always @(posedge clk or negedge rst_n)`에서 `(!rst_n || clear_session)`처럼 비동기 리셋 리스트 조건과 맞지 않는 조건식을 사용한 구조였습니다.
  - 해결: `typing_datapath.v`에서 비동기 리셋은 `!rst_n`만 받도록 분리하고, `clear_session`은 동기 분기(`else if`)로 처리하도록 리팩토링했습니다.
  - 변경 파일: [typing_datapath.v](/C:/Users/xiuiw/Documents/Codex/EHD_TypingPractice/typing_datapath.v)

- `10028/10029: Constant driver conflict at lcd_reporter.rs/data`
  - 원인: `rs`와 `data`를 클럭 always 블록과 조합 always 블록에서 동시에 구동.
  - 해결: `lcd_reporter.v`에서 조합 신호는 내부 `rs_n/data_n` 레지스터에서 계산해 `assign`으로 출력에만 전달하도록 분리.
  - 변경 파일: [lcd_reporter.v](/C:/Users/xiuiw/Documents/Codex/EHD_TypingPractice/lcd_reporter.v)

- 폰트/화면 출력이 안 보일 때
  - 현재 보드 출력은 `VGA_BLANK_N=1`, `VGA_SYNC_N=1`, `VGA_HS/VS`를 사용한 분리 동기 방식입니다.
  - `top_typing_system.v` 내부 `clk_25mhz`가 VGA sync/text renderer와 외부 `VGA_CLK`를 모두 구동합니다. wrapper에서 별도 25MHz divider를 추가하지 않습니다.
  - `map.rpt`에 `VGA_R[7:0]`, `VGA_G[7:0]`, `VGA_B[7:0]`가 모두 `stuck at GND`로 나오면 화면이 검은색입니다. 이 경우 `tools/fontrom.hex` 존재 여부와 `font_rom.v`의 `$readmemh("tools/fontrom.hex", mem)` 경로를 먼저 확인하세요.
  - `fontrom.hex`가 정상이라면 `map.rpt`에서 RGB stuck warning이 사라져야 합니다.
  - 같은 보드에서 특정 모니터만 안 잡히면 `de2_typing_system_top.v`의 `USE_COMPOSITE_SYNC`를 `1'b1`로 바꿔
    `VGA_SYNC_N=vga_hsync&vga_vsync`으로 컴포지트 모드로 한번 테스트하세요.
  - 텍스트 ROM은 ASCII(0x20~0x7E) 기반인지 확인합니다.
  - `font_rom.mif`를 수정할 때 `WIDTH=8`, `DEPTH=4096` 포맷을 유지하고, 모든 행 주소가 16개씩 연속되었는지 확인합니다.

## 9) 프로그래밍

1. `Tools` → `Programmer`
2. `USB-Blaster` 연결
3. 생성된 `.sof` 선택 후 `Start`

## 10) 동작 점검

- 리셋: `KEY3` 눌러서 S_INIT 진입
- 시간 선택: 시작 전 숫자키 `1`~`5`로 1~5분 선택
- 시작: 키보드에서 `Enter`
- LCD: 초기/부팅 상태에서도 `WPM:0000`, `ACC:000%` 표시
- VGA:
  - 0행: `TYPING PRACTICE SYSTEM`
  - 1행: 왼쪽 `Time: 000s`, 오른쪽 `WPM:dddd, ACC:dd%`
  - 4/5행부터 목표 문장/입력 문장을 쌍으로 표시
  - 본문은 64자 단위로 끊고, 오른쪽 끝 65번째 컬럼은 비워 둠
  - 스크롤 시작 후에는 현재 입력 줄이 중앙 근처에 고정되고 다음 줄이 위로 올라옴
  - 현재 입력 위치는 입력 줄의 흰색 `_` 커서로 표시
  - 입력 줄에서 타이핑된 글자는 정답이면 초록색, 오답이면 빨간색으로 표시
  - 목표 본문 줄은 색상 채점 없이 흰색으로 표시
- HEX:
  - `HEX0~HEX3`: 현재 표시 시간(초)
  - 초기 상태: 선택 시간. 예: 3분 기본값은 `0180`, 5분 선택 시 `0300`
  - 진행/완료 상태: 남은 시간
  - `HEX4~HEX5`: 꺼짐
- 종료: 선택 시간이 0초가 되거나 전체 문장 입력 완료
- 완료 후: WPM/정확도는 VGA 1행/LCD에서 표시하고, HEX는 남은 시간을 유지
- 재시작: `Esc`

## 11) 로컬 시뮬레이션(WSL 추천)

```bash
cd /mnt/c/Users/xiuiw/Documents/Codex/EHD_TypingPractice

iverilog -g2012 -Wall -s de2_typing_system_top \
  de2_typing_system_top.v top_typing_system.v ps2_rx_ctrl.v ps2_key_decoder.v \
  scan_to_ascii_lut.v timer_1hz.v target_rom.v typing_datapath.v \
  vga_sync_gen.v vga_text_renderer.v font_rom.v lcd_controller.v \
  lcd_reporter.v seg_controller.v main_fsm.v
```
