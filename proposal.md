# FPGA 디지털 시스템 설계 명세서 및 프로젝트 제안서

## 하드웨어 FSM 기반 실시간 타자 속도 측정 시스템 (Verilog HDL 구현 기준)

### 1. 프로젝트 개요

본 프로젝트는 순수 하드웨어 로직(Verilog HDL)을 이용하여 스탠드얼론 타자 속도 측정 시스템을 구현합니다. LLM 및 설계자는 본 명세서에 정의된 Top-level I/O, 모듈별 인터페이스, FSM 상태 정의, 메모리 구조를 기반으로 RTL(Register Transfer Level) 설계를 진행해야 합니다.

### 2. Top-Level 인터페이스 사양

시스템의 최상위 모듈(`top_typing_system`)은 다음과 같은 외부 I/O 포트를 가집니다.

- **시스템 입력:** `clk_50mhz` (System Clock), `rst_n` (Active-low Asynchronous Reset)
- **PS/2 인터페이스:** `ps2_clk`, `ps2_data`
- **VGA 디스플레이:** `vga_hsync`, `vga_vsync`, `vga_r[3:0]`, `vga_g[3:0]`, `vga_b[3:0]`
- **결과 출력부:** `lcd_data[7:0]`, `lcd_rs`, `lcd_rw`, `lcd_en` (Text LCD), `seg_data[7:0]`, `seg_sel[3:0]` (7-Segment)

### 3. 내부 모듈 아키텍처 및 계층 구조

시스템은 다음의 하위 모듈들로 분리하여 설계 및 인스턴시에이션(Instantiation) 합니다.

### 3.1. 입력 및 전처리 블록 (Input Block)

- `ps2_rx_ctrl`: PS/2 프로토콜 수신부. `ps2_clk`의 하강 에지(Falling Edge)를 감지하여 11-bit 프레임을 수신하고 8-bit Scan Code를 출력. 내부 메타스테이빌리티 방지를 위한 2-stage Synchronizer(Double Flip-Flop) 필수 적용.
- `scan_to_ascii_lut`: 8-bit Scan Code를 8-bit ASCII Code로 변환하는 Combinational Logic (Look-Up Table). Shift 키 입력 처리를 위한 플래그 레지스터 포함.

### 3.2. 메인 제어 및 연산 블록 (Control & Datapath Block)

- `main_fsm`: 전체 시스템의 상태(S_INIT, S_PLAY, S_DONE)를 제어하는 중앙 상태 머신.
- `timer_1hz`: 50MHz `clk_50mhz`를 분주하여 1초 단위의 Enable Pulse를 생성(카운터 최대값: 49,999,999).
- `typing_datapath`:
    - **Target ROM:** 사용자에게 제시할 문장 데이터가 저장된 읽기 전용 메모리.
    - **User RAM:** 사용자가 입력한 문자를 저장하는 메모리.
    - **Comparator & ALU:** `Target ROM` 데이터와 `User RAM` 데이터를 주소 단위로 실시간 비교. 정답 수 카운터(`correct_cnt`) 및 경과 시간(`time_elapsed`)을 기반으로 WPM(Words Per Minute) 및 ACC(Accuracy) 계산 로직 포함.

### 3.3. 디스플레이 출력 블록 (Display Block)

- `vga_sync_gen`: 25MHz 클럭(PLL 또는 분주기 사용)을 기반으로 640x480 해상도용 HSYNC, VSYNC 및 화면 활성화 신호(`video_on`), 픽셀 좌표(`pixel_x`, `pixel_y`) 생성.
- `vga_text_renderer`:
    - 화면을 80열 30행(8x16 픽셀 문자 기준)의 텍스트 그리드로 분할.
    - `pixel_x`, `pixel_y`의 상위 비트를 이용하여 `Target ROM` 및 `User RAM`의 문자를 Fetch.
    - Fetch된 ASCII 코드를 인덱스로 삼아 `font_rom` (8x16 픽셀 데이터, 256문자 기준 4KB 크기)에서 해당 픽셀 렌더링 데이터를 읽어와 RGB 값으로 변환.
- `lcd_controller` / `seg_controller`: FSM 상태가 `S_DONE`일 때, 계산된 최종 WPM, ACC를 BCD 변환하여 디스플레이로 전송.

### 4. FSM (Finite State Machine) 상태 및 동작 정의

메인 컨트롤러(`main_fsm`)는 3개의 상태로 정의되며, 각 상태에 따른 동작과 전이 조건은 다음과 같습니다.

1. **`S_INIT` (State 00): 초기화 대기 상태**
    - **동작:** RAM 초기화, 커서 포인터(Address) 0으로 초기화, 시간 카운터(60초) 리셋, WPM/ACC 값 0 초기화. VGA 화면에 초기 대기 메시지 출력.
    - **전이 조건:** PS/2 모듈로부터 'Enter' 키(ASCII: 0x0D) 입력 감지 시 `S_PLAY`로 전이.
2. **`S_PLAY` (State 01): 실시간 측정 상태**
    - **동작:** * `timer_1hz` 신호에 맞춰 남은 시간 카운트다운 진행.
        - PS/2 입력 시마다 `User RAM`에 해당 문자를 Write하고 커서 포인터 증가. (단, 백스페이스 입력 시 포인터 감소 및 해당 주소 데이터 초기화).
        - `Comparator`를 통해 입력된 길이만큼의 일치 여부를 판별하여 정답 횟수 갱신.
    - **전이 조건:** 남은 시간 카운터가 0이 되거나, 제시어의 마지막 문자까지 입력이 완료되면 `S_DONE`으로 전이.
3. **`S_DONE` (State 10): 결과 출력 상태**
    - **동작:** PS/2 입력(타이핑 데이터) 무시. 최종 연산된 WPM 및 ACC 레지스터 값을 고정(Freeze)하여 `lcd_controller`로 전달. VGA 텍스트 화면 하단에 결과 고정 출력.
    - **전이 조건:** 사용자가 재시작 키(예: 'ESC')를 입력하면 `S_INIT`으로 전이.

### 5. 타이밍 및 클럭 도메인 제어 (CDC) 제약 사항

- **클럭 도메인 분리:** 시스템 로직은 50MHz에서 동작하나, VGA 컨트롤러는 반드시 25MHz 도메인에서 동작해야 함. (FPGA 내장 PLL 또는 클럭 분주기 회로 구성 필수).
- **메모리 접근 파이프라인:** VGA 렌더링 시 `Grid 좌표 계산 -> ROM/RAM ASCII Fetch -> Font ROM Pixel Fetch`로 이어지는 다중 메모리 접근은 최소 2~3 클럭의 파이프라인 지연(Latency)이 발생하므로, VGA 신호 출력 시 이 지연을 보상하는 동기화 로직을 반영해야 함.
- **입력 디바운싱 및 동기화:** PS/2 클럭(`ps2_clk`) 라인은 노이즈 방지를 위해 디바운싱(Debouncing) 필터와 2-stage 동기화기를 통해 50MHz 클럭 도메인 내의 신호로 안전하게 변환되어야 함.