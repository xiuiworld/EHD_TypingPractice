`timescale 1ns/1ps
module top_typing_system(
    input  wire        clk_50mhz,
    input  wire        rst_n,
    input  wire        ps2_clk,
    input  wire        ps2_data,
    output wire        vga_hsync,
    output wire        vga_vsync,
    output wire        vga_clk,
    output wire        vga_video_on,
    output wire [3:0]  vga_r,
    output wire [3:0]  vga_g,
    output wire [3:0]  vga_b,
    output wire [7:0]  lcd_data,
    output wire        lcd_rs,
    output wire        lcd_rw,
    output wire        lcd_en,
    output wire [7:0]  seg_data,
    output wire [5:0]  seg_sel
);
    localparam [1:0] S_INIT = 2'b00;
    localparam [1:0] S_PLAY = 2'b01;
    localparam [1:0] S_DONE = 2'b10;

    localparam [15:0] TARGET_LEN   = 16'd3000;
    localparam integer  RAM_DEPTH    = TARGET_LEN;
    localparam [15:0] LINE_CHARS = 16'd64;
    localparam [15:0] FOCUS_LINE = 16'd2;

    reg  [1:0] state;
    wire [1:0] state_n;
    reg  [15:0] selected_seconds;

    // 50MHz -> 25MHz divider for VGA domain.
    reg clk_25mhz;
    always @(posedge clk_50mhz or negedge rst_n) begin
        if (!rst_n) clk_25mhz <= 1'b0;
        else clk_25mhz <= ~clk_25mhz;
    end
    assign vga_clk = clk_25mhz;

    // PS/2 scan code receiver and decode.
    wire [7:0] scan_code;
    wire       scan_done;
    wire       scan_err;
    ps2_rx_ctrl u_ps2_rx(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .ps2_clk(ps2_clk),
        .ps2_data(ps2_data),
        .done(scan_done),
        .error(scan_err),
        .scan_data(scan_code)
    );

    wire        kbd_ascii_valid;
    wire [7:0]  kbd_ascii;
    wire        kbd_backspace;
    wire        kbd_enter;
    wire        kbd_esc;
    wire        kbd_shift;
    wire        scan_valid = scan_done & ~scan_err;
    ps2_key_decoder u_kbd_dec(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .scan_valid(scan_valid),
        .scan_code(scan_code),
        .ascii_valid(kbd_ascii_valid),
        .ascii(kbd_ascii),
        .backspace(kbd_backspace),
        .enter(kbd_enter),
        .esc(kbd_esc),
        .shift_state(kbd_shift)
    );

    always @(posedge clk_50mhz or negedge rst_n) begin
        if (!rst_n) begin
            selected_seconds <= 16'd180;
        end else if (state == S_INIT && kbd_ascii_valid) begin
            case (kbd_ascii)
                "1": selected_seconds <= 16'd60;
                "2": selected_seconds <= 16'd120;
                "3": selected_seconds <= 16'd180;
                "4": selected_seconds <= 16'd240;
                "5": selected_seconds <= 16'd300;
                default: selected_seconds <= selected_seconds;
            endcase
        end
    end

    // Timers and timer-based end condition.
    wire tick_1hz;
    timer_1hz u_timer(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .enable(state == S_PLAY),
        .tick(tick_1hz)
    );

    // VGA pipeline
    wire [9:0] vga_px;
    wire [9:0] vga_py;
    wire       vga_hsync_i;
    wire       vga_vsync_i;
    vga_sync_gen u_vga_sync(
        .clk_25(clk_25mhz),
        .rst_n(rst_n),
        .px(vga_px),
        .py(vga_py),
        .hsync(vga_hsync_i),
        .vsync(vga_vsync_i),
        .video_on(vga_video_on)
    );

    // Typing datapath with user RAM/counters.
    wire [15:0] cursor_ptr;
    wire [15:0] correct_cnt;
    wire [15:0] typed_chars;
    wire [15:0] time_left;
    wire [15:0] time_elapsed;
    wire [15:0] display_seconds = (state == S_INIT) ? selected_seconds : time_left;
    wire [7:0]  user_char_at_addr;
    wire        user_char_match_at_addr;
    wire        user_char_typed_at_addr;

    wire [15:0] vga_row = vga_py[9:4];
    wire [15:0] vga_col = vga_px[9:3];

    wire [15:0] cursor_line = cursor_ptr[15:6];
    wire [15:0] target_window_base =
        (cursor_line >= FOCUS_LINE) ? ((cursor_line - FOCUS_LINE) << 6) : 16'd0;

    reg [3:0] vga_text_line;
    reg       vga_target_line;
    reg       vga_user_line;
    always @(*) begin
        vga_text_line  = 4'd0;
        vga_target_line = 1'b0;
        vga_user_line   = 1'b0;
        case (vga_row)
            16'd4:  begin vga_text_line = 4'd0; vga_target_line = 1'b1; end
            16'd5:  begin vga_text_line = 4'd0; vga_user_line   = 1'b1; end
            16'd8:  begin vga_text_line = 4'd1; vga_target_line = 1'b1; end
            16'd9:  begin vga_text_line = 4'd1; vga_user_line   = 1'b1; end
            16'd12: begin vga_text_line = 4'd2; vga_target_line = 1'b1; end
            16'd13: begin vga_text_line = 4'd2; vga_user_line   = 1'b1; end
            16'd16: begin vga_text_line = 4'd3; vga_target_line = 1'b1; end
            16'd17: begin vga_text_line = 4'd3; vga_user_line   = 1'b1; end
            16'd20: begin vga_text_line = 4'd4; vga_target_line = 1'b1; end
            16'd21: begin vga_text_line = 4'd4; vga_user_line   = 1'b1; end
            16'd24: begin vga_text_line = 4'd5; vga_target_line = 1'b1; end
            16'd25: begin vga_text_line = 4'd5; vga_user_line   = 1'b1; end
            default: begin
                vga_text_line  = 4'd0;
                vga_target_line = 1'b0;
                vga_user_line   = 1'b0;
            end
        endcase
    end

    wire [15:0] vga_text_addr = target_window_base
                              + {6'd0, vga_text_line, 6'd0}
                              + {10'd0, vga_col[5:0]};
    wire [15:0] vga_user_addr = (vga_user_line && (vga_col < LINE_CHARS)) ?
                                vga_text_addr : 16'd0;
    wire [15:0] vga_target_addr = (vga_target_line && (vga_col < LINE_CHARS)) ?
                                  vga_text_addr : 16'd0;
    wire        vga_cursor_cell = (state == S_PLAY) &&
                                  vga_user_line &&
                                  (vga_col < LINE_CHARS) &&
                                  (vga_text_addr == cursor_ptr) &&
                                  (cursor_ptr < TARGET_LEN);

    wire [15:0] target_cursor_addr = cursor_ptr;
    wire [7:0]  target_cursor_char;
    target_rom #(.TEXT_LEN(TARGET_LEN)) u_target_cursor(
        .addr(target_cursor_addr),
        .ascii(target_cursor_char)
    );

    typing_datapath #(.RAM_DEPTH(RAM_DEPTH)) u_datapath(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .clear_session((state == S_INIT && state_n == S_PLAY) || (state == S_DONE && state_n == S_INIT)),
        .play_active(state == S_PLAY),
        .second_tick(tick_1hz),
        .session_seconds(selected_seconds),
        .target_char(target_cursor_char),
        .target_len(TARGET_LEN),
        .input_valid(kbd_ascii_valid && state == S_PLAY),
        .input_backspace(kbd_backspace && state == S_PLAY),
        .input_ascii(kbd_ascii),
        .cursor(cursor_ptr),
        .correct_count(correct_cnt),
        .typed_chars(typed_chars),
        .time_left(time_left),
        .time_elapsed(time_elapsed),
        .vga_rd_addr(vga_user_addr),
        .vga_rd_data(user_char_at_addr),
        .vga_rd_match(user_char_match_at_addr),
        .vga_rd_typed(user_char_typed_at_addr)
    );

    // FSM transitions and session start/end detection.
    wire done_by_text = (state == S_PLAY && ((cursor_ptr >= TARGET_LEN) ||
                        (kbd_ascii_valid && (cursor_ptr == (TARGET_LEN-16'd1)))));
    wire done_by_time = (state == S_PLAY && (time_left == 16'd0));
    wire session_start = (state == S_INIT && kbd_enter);
    always @(posedge clk_50mhz or negedge rst_n) begin
        if (!rst_n) state <= S_INIT;
        else state <= state_n;
    end

    main_fsm u_main_fsm(
        .state_cur(state),
        .enter_event(kbd_enter),
        .esc_event(kbd_esc),
        .done_time(done_by_time),
        .done_text(done_by_text),
        .state_next(state_n)
    );

    // Metrics and freeze latch for done state.
    wire [15:0] live_wpm = (time_elapsed == 16'd0) ? 16'd0 :
                           ((correct_cnt * 16'd12) / time_elapsed);
    wire [31:0] live_acc_wide = (typed_chars == 16'd0) ? 32'd0 :
                                ((correct_cnt * 16'd100) / typed_chars);
    wire [7:0]  live_acc = (live_acc_wide > 32'd255) ? 8'd255 : live_acc_wide[7:0];

    reg [15:0] frozen_wpm;
    reg [7:0]  frozen_acc;
    reg        metrics_valid;
    wire report_start = (state == S_PLAY && (done_by_time || done_by_text));

    // Refresh zeroed metrics on power-up and when returning to S_INIT.
    localparam [1:0] LCD_MODE_METRICS = 2'b10;
    reg  lcd_boot_pending;
    always @(posedge clk_50mhz or negedge rst_n) begin
        if (!rst_n) begin
            lcd_boot_pending <= 1'b1;
        end else begin
            if (state == S_DONE && state_n == S_INIT) lcd_boot_pending <= 1'b1;
            if (lcd_boot_pending && lcd_done) lcd_boot_pending <= 1'b0;
        end
    end
    wire lcd_start_request = lcd_boot_pending ? 1'b1 : report_start;
    wire [1:0] lcd_mode = LCD_MODE_METRICS;

    wire latch_metrics = (state == S_PLAY && state_n == S_DONE && !metrics_valid);

    always @(posedge clk_50mhz or negedge rst_n) begin
        if (!rst_n) begin
            frozen_wpm    <= 16'd0;
            frozen_acc    <= 8'd0;
            metrics_valid <= 1'b0;
        end else begin
            frozen_wpm    <= frozen_wpm;
            frozen_acc    <= frozen_acc;
            metrics_valid <= metrics_valid;

            if (session_start) begin
                frozen_wpm    <= 16'd0;
                frozen_acc    <= 8'd0;
                metrics_valid <= 1'b0;
            end else if (latch_metrics) begin
                frozen_wpm    <= live_wpm;
                frozen_acc    <= live_acc;
                metrics_valid <= 1'b1;
            end else if (state_n == S_INIT) begin
                metrics_valid <= 1'b0;
            end
        end
    end

    wire [15:0] out_wpm = metrics_valid ? frozen_wpm : live_wpm;
    wire [7:0]  out_acc = metrics_valid ? frozen_acc : live_acc;

    // VGA text composition
    wire [7:0] target_char_row0;
    target_rom #(.TEXT_LEN(TARGET_LEN)) u_target_vga(
        .addr(vga_target_addr),
        .ascii(target_char_row0)
    );

    wire [15:0] wpm_h_full = (out_wpm / 16'd1000) % 16'd10;
    wire [15:0] wpm_t_full = (out_wpm / 16'd100)  % 16'd10;
    wire [15:0] wpm_o_full = (out_wpm / 16'd10)   % 16'd10;
    wire [15:0] wpm_u_full = (out_wpm) % 16'd10;
    wire [7:0]  vga_acc = (out_acc > 8'd99) ? 8'd99 : out_acc;
    wire [15:0] time_h_full = (display_seconds / 16'd100) % 16'd10;
    wire [15:0] time_t_full = (display_seconds / 16'd10) % 16'd10;
    wire [15:0] time_u_full = display_seconds % 16'd10;
    wire [15:0] vga_acc_t_full = (vga_acc / 8'd10) % 8'd10;
    wire [15:0] vga_acc_u_full = vga_acc % 8'd10;
    wire [3:0] wpm_h = wpm_h_full[3:0];
    wire [3:0] wpm_t = wpm_t_full[3:0];
    wire [3:0] wpm_o = wpm_o_full[3:0];
    wire [3:0] wpm_u = wpm_u_full[3:0];
    wire [3:0] time_h = time_h_full[3:0];
    wire [3:0] time_t = time_t_full[3:0];
    wire [3:0] time_u = time_u_full[3:0];
    wire [3:0] vga_acc_t = vga_acc_t_full[3:0];
    wire [3:0] vga_acc_u = vga_acc_u_full[3:0];

    function automatic [7:0] to_ascii_4(input [3:0] d);
        to_ascii_4 = d + 8'd48;
    endfunction

    reg [7:0] vga_cell_char;
    reg [3:0] vga_fg_r;
    reg [3:0] vga_fg_g;
    reg [3:0] vga_fg_b;
    always @(*) begin
        vga_cell_char = 8'd32;
        vga_fg_r = 4'hF;
        vga_fg_g = 4'hF;
        vga_fg_b = 4'hF;
        if (!vga_video_on) begin
            vga_cell_char = 8'd32;
        end else if (vga_row == 16'd0) begin
            case (vga_col)
                21: vga_cell_char = "T";
                22: vga_cell_char = "Y";
                23: vga_cell_char = "P";
                24: vga_cell_char = "I";
                25: vga_cell_char = "N";
                26: vga_cell_char = "G";
                27: vga_cell_char = " ";
                28: vga_cell_char = "P";
                29: vga_cell_char = "R";
                30: vga_cell_char = "A";
                31: vga_cell_char = "C";
                32: vga_cell_char = "T";
                33: vga_cell_char = "I";
                34: vga_cell_char = "C";
                35: vga_cell_char = "E";
                36: vga_cell_char = " ";
                37: vga_cell_char = "S";
                38: vga_cell_char = "Y";
                39: vga_cell_char = "S";
                40: vga_cell_char = "T";
                41: vga_cell_char = "E";
                42: vga_cell_char = "M";
                default: vga_cell_char = 8'd32;
            endcase
        end else if (vga_row == 16'd1) begin
            case (vga_col)
                0:  vga_cell_char = "T";
                1:  vga_cell_char = "i";
                2:  vga_cell_char = "m";
                3:  vga_cell_char = "e";
                4:  vga_cell_char = ":";
                5:  vga_cell_char = " ";
                6:  vga_cell_char = to_ascii_4(time_h);
                7:  vga_cell_char = to_ascii_4(time_t);
                8:  vga_cell_char = to_ascii_4(time_u);
                9:  vga_cell_char = "s";
                45: vga_cell_char = "W";
                46: vga_cell_char = "P";
                47: vga_cell_char = "M";
                48: vga_cell_char = ":";
                49: vga_cell_char = " ";
                50: vga_cell_char = to_ascii_4(wpm_h);
                51: vga_cell_char = to_ascii_4(wpm_t);
                52: vga_cell_char = to_ascii_4(wpm_o);
                53: vga_cell_char = to_ascii_4(wpm_u);
                54: vga_cell_char = ",";
                55: vga_cell_char = " ";
                56: vga_cell_char = "A";
                57: vga_cell_char = "C";
                58: vga_cell_char = "C";
                59: vga_cell_char = ":";
                60: vga_cell_char = " ";
                61: vga_cell_char = to_ascii_4(vga_acc_t);
                62: vga_cell_char = to_ascii_4(vga_acc_u);
                63: vga_cell_char = "%";
                default: vga_cell_char = 8'd32;
            endcase
        end else if (vga_target_line && vga_col < LINE_CHARS) begin
            vga_cell_char = target_char_row0;
        end else if (vga_user_line && vga_col < LINE_CHARS) begin
            vga_cell_char = user_char_at_addr;
            if (vga_cursor_cell) begin
                vga_cell_char = "_";
                vga_fg_r = 4'hF;
                vga_fg_g = 4'hF;
                vga_fg_b = 4'hF;
            end else if (user_char_typed_at_addr) begin
                if (user_char_match_at_addr) begin
                    vga_fg_r = 4'h0;
                    vga_fg_g = 4'hF;
                    vga_fg_b = 4'h0;
                end else begin
                    vga_fg_r = 4'hF;
                    vga_fg_g = 4'h0;
                    vga_fg_b = 4'h0;
                end
            end
        end
    end

    vga_text_renderer u_vga_text(
        .clk(clk_25mhz),
        .rst_n(rst_n),
        .px_in(vga_px),
        .py_in(vga_py),
        .hsync_in(vga_hsync_i),
        .vsync_in(vga_vsync_i),
        .video_on_in(vga_video_on),
        .cell_char(vga_cell_char),
        .fg_r(vga_fg_r),
        .fg_g(vga_fg_g),
        .fg_b(vga_fg_b),
        .r(vga_r),
        .g(vga_g),
        .b(vga_b),
        .hsync_out(vga_hsync),
        .vsync_out(vga_vsync)
    );

    // LCD output stack
    wire lcd_start;
    wire lcd_rs_w;
    wire [7:0] lcd_data_w;
    wire lcd_done;
    lcd_reporter u_lcd_rep(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .start_report(lcd_start_request),
        .report_mode(lcd_mode),
        .wpm(out_wpm),
        .acc(out_acc),
        .start(lcd_start),
        .rs(lcd_rs_w),
        .data(lcd_data_w),
        .done(lcd_done)
    );

    lcd_controller u_lcd_ctl(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .start(lcd_start),
        .RS(lcd_rs_w),
        .data(lcd_data_w),
        .done(lcd_done),
        .LCD_RS(lcd_rs),
        .LCD_RW(lcd_rw),
        .LCD_EN(lcd_en),
        .LCD_data(lcd_data)
    );

    seg_controller u_seg(
        .clk(clk_50mhz),
        .rst_n(rst_n),
        .show(1'b1),
        .seconds(display_seconds),
        .seg_data(seg_data),
        .seg_sel(seg_sel)
    );

endmodule
