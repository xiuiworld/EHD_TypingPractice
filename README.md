# EHD Typing Practice

FPGA-based typing practice system for the Terasic DE2-115 board.

The system receives PS/2 keyboard input, renders a typing practice screen over VGA, shows WPM/accuracy on the Text LCD, and displays the remaining time on HEX0~HEX3.

## Features

- Select session length with number keys `1`~`5` before starting.
- Default session length is 3 minutes.
- Start typing with `Enter`.
- Display target text and user input on a 640x480 VGA monitor.
- Show the current input position with a white `_` cursor.
- Color typed input characters by result:
  - green: correct
  - red: incorrect
- Show `WPM` and `ACC` on VGA and Text LCD.
- Show remaining seconds on HEX0~HEX3.

## Target Board

- Board: DE2-115
- FPGA family: Cyclone IV E
- Device: EP4CE115F29C7
- Toolchain: Quartus II 13.0sp1

## Main Files

| File | Role |
|---|---|
| `de2_typing_system_top.v` | DE2-115 board-level wrapper |
| `top_typing_system.v` | Main system integration |
| `typing_datapath.v` | Input RAM, scoring flags, timer counters |
| `ps2_rx_ctrl.v` / `ps2_key_decoder.v` | PS/2 keyboard input path |
| `vga_sync_gen.v` / `vga_text_renderer.v` | VGA timing and text rendering |
| `lcd_reporter.v` / `lcd_controller.v` | Text LCD output path |
| `seg_controller.v` | HEX time display controller |
| `target_rom.v` | Target text ROM |
| `tools/story_text.*` | Target text data |
| `tools/fontrom.*` | VGA font ROM data |

## Build Guide

Open `EHD_TypingPractice.qpf` in Quartus II 13.0sp1 and compile the `de2_typing_system_top` revision.

For detailed setup, pin assignment notes, and board test steps, see:

- `quartus_run_guide.md`
- `design_overview.md`

## Output Roles

| Device | Output |
|---|---|
| VGA | Title, time, WPM, ACC, target text, typed input, color feedback |
| Text LCD | WPM and accuracy summary |
| HEX0~HEX3 | Remaining time in seconds |
| HEX4~HEX7 | Unused |

## Notes

- Generated Quartus directories such as `db/`, `incremental_db/`, and `output_files/` are ignored.
- Programming files such as `.sof`, `.pof`, and `.cdf` are not tracked.
- The current keyboard and font path targets ASCII English text.
