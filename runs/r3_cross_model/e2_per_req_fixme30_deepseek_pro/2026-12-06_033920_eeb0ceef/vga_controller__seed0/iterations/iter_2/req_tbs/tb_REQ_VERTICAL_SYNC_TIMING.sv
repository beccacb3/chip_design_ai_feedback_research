module tb_REQ_VERTICAL_SYNC_TIMING;

    // DUT signals
    reg        reset_n;
    reg        clk_50;
    reg  [8:0] SW;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire       VGA_VS;
    wire       VGA_HS;
    wire [10:0] read_addr;

    // DUT instantiation
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .SW        (SW),
        .pixel     (pixel),
        .read_data (read_data),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz -> period 20 ns
    always #10 clk_50 = ~clk_50;

    // Vertical timing constants (in lines)
    localparam V_VISIBLE      = 480;
    localparam V_FRONT_PORCH  = 11;
    localparam V_SYNC_PULSE   = 2;
    localparam V_BACK_PORCH   = 31;
    localparam V_TOTAL        = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 524

    // Horizontal timing constants (in 25 MHz clock cycles)
    localparam H_VISIBLE      = 640;
    localparam H_FRONT_PORCH  = 16;
    localparam H_SYNC_PULSE   = 96;
    localparam H_BACK_PORCH   = 48;
    localparam H_TOTAL        = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // Testbench tracking variables
    integer current_line;    // 0 to V_TOTAL-1
    integer current_cycle;   // 0 to H_TOTAL-1

    // Task to advance one 25 MHz clock cycle (two 50 MHz posedge events)
    task automatic advance_one_pixel_cycle;
        @(posedge clk_50);
        @(posedge clk_50);
    endtask

    // Task to advance N pixel cycles
    task automatic advance_pixel_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            advance_one_pixel_cycle();
        end
    endtask

    // Task to advance one complete horizontal line (H_TOTAL pixel cycles)
    task automatic advance_one_line;
        advance_pixel_cycles(H_TOTAL);
    endtask

    // Task to advance N complete horizontal lines
    task automatic advance_lines(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            advance_one_line();
        end
    endtask

    // Task to apply reset and wait for stabilization
    task automatic apply_reset;
        reset_n = 1'b0;
        advance_pixel_cycles(10);
        reset_n = 1'b1;
        advance_pixel_cycles(10);
    endtask

    // Task to check VGA_VS at the current position
    task automatic check_vga_vs(input string scenario, input integer line);
        reg expected_vs;
        begin
            // Determine expected VGA_VS based on line number per specification
            if (line >= 491 && line < 493) begin
                expected_vs = 1'b0;  // sync pulse
            end else begin
                expected_vs = 1'b1;  // visible, front porch, back porch
            end

            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Scenario %s: VGA_VS mismatch at line=%0d. Expected %b, got %b",
                       scenario, line, expected_vs, VGA_VS);
            end
        end
    endtask

    // Task to advance to a specific line (0-indexed) and cycle 0 of that line
    // Handles forward and backward (wrap-around) line movement
    task automatic goto_line(input integer target_line);
        integer lines_to_advance;
        begin
            if (target_line < 0 || target_line >= V_TOTAL) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] goto_line: invalid target_line=%0d", target_line);
            end
            lines_to_advance = target_line - current_line;
            if (lines_to_advance < 0) begin
                // Wrap around: advance to end of frame, then to target
                lines_to_advance = (V_TOTAL - current_line) + target_line;
            end
            advance_lines(lines_to_advance);
            current_line = target_line;
            current_cycle = 0;
        end
    endtask

    // Task to advance to a specific cycle within the current line
    // Handles backward movement by wrapping to next line
    task automatic goto_cycle(input integer target_cycle);
        integer cycles_to_advance;
        begin
            if (target_cycle < 0 || target_cycle >= H_TOTAL) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] goto_cycle: invalid target_cycle=%0d", target_cycle);
            end
            cycles_to_advance = target_cycle - current_cycle;
            if (cycles_to_advance < 0) begin
                // Need to go backward: wrap to next line and advance to target
                cycles_to_advance = (H_TOTAL - current_cycle) + target_cycle;
                advance_pixel_cycles(cycles_to_advance);
                // We've crossed a line boundary
                current_line = (current_line + 1) % V_TOTAL;
            end else begin
                advance_pixel_cycles(cycles_to_advance);
            end
            current_cycle = target_cycle;
        end
    endtask

    // Task to check VGA_VS across an entire line at several sample points
    task automatic check_vga_vs_across_line(input string scenario, input integer line);
        begin
            // Sample at beginning, middle, and end of line
            goto_cycle(0);
            check_vga_vs(scenario, line);

            goto_cycle(H_TOTAL / 2);
            check_vga_vs(scenario, line);

            goto_cycle(H_TOTAL - 1);
            check_vga_vs(scenario, line);

            // Return to cycle 0 for consistency (wraps to next line)
            goto_cycle(0);
        end
    endtask

    // =========================================================================
    // Main test procedure
    // =========================================================================
    initial begin
        // Initialize inputs
        reset_n = 1'b0;
        clk_50 = 1'b0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Initialize tracking variables
        current_line = 0;
        current_cycle = 0;

        // Apply reset
        apply_reset();
        current_line = 0;
        current_cycle = 0;

        // =====================================================================
        // Scenario: visible_region (vc < 480)
        // =====================================================================
        $display("Testing visible_region (vc < 480)");
        begin
            integer line;
            // Check several lines within the visible region
            for (line = 0; line < 480; line = line + 40) begin
                goto_line(line);
                check_vga_vs_across_line("visible_region", line);
            end
            // Check the last visible line (479)
            goto_line(479);
            check_vga_vs_across_line("visible_region_last", 479);
        end

        // =====================================================================
        // Scenario: front_porch (480 <= vc < 491)
        // =====================================================================
        $display("Testing front_porch (480 <= vc < 491)");
        begin
            // Check first line of front porch
            goto_line(480);
            check_vga_vs_across_line("front_porch_start", 480);

            // Check middle line of front porch
            goto_line(485);
            check_vga_vs_across_line("front_porch_middle", 485);

            // Check last line of front porch
            goto_line(490);
            check_vga_vs_across_line("front_porch_end", 490);
        end

        // =====================================================================
        // Scenario: sync_pulse (491 <= vc < 493)
        // =====================================================================
        $display("Testing sync_pulse (491 <= vc < 493)");
        begin
            // Check first line of sync pulse
            goto_line(491);
            check_vga_vs_across_line("sync_pulse_start", 491);

            // Check last line of sync pulse
            goto_line(492);
            check_vga_vs_across_line("sync_pulse_end", 492);
        end

        // =====================================================================
        // Scenario: back_porch (493 <= vc < 524)
        // =====================================================================
        $display("Testing back_porch (493 <= vc < 524)");
        begin
            integer line;
            // Check first line of back porch
            goto_line(493);
            check_vga_vs_across_line("back_porch_start", 493);

            // Check middle line of back porch
            goto_line(508);
            check_vga_vs_across_line("back_porch_middle", 508);

            // Check last line of back porch (523)
            goto_line(523);
            check_vga_vs_across_line("back_porch_end", 523);
        end

        // =====================================================================
        // Scenario: last_back_porch_count (explicitly check vc=523)
        // =====================================================================
        $display("Testing last_back_porch_count (vc=523)");
        goto_line(523);
        check_vga_vs_across_line("last_back_porch_count", 523);

        // =====================================================================
        // Scenario: frame_end (vc reaches 523, then resets to 0)
        // =====================================================================
        $display("Testing frame_end (vc=523 reset to 0)");
        // We are at line 523. Advance one more line to wrap to line 0.
        advance_one_line();
        current_line = 0;
        current_cycle = 0;

        // Verify we are now in visible region (line 0)
        check_vga_vs_across_line("frame_end_visible", 0);

        // =====================================================================
        // Additional: Verify VGA_VS transitions at region boundaries
        // =====================================================================
        $display("Testing VGA_VS transitions at region boundaries");

        // Transition from visible (line 479) to front porch (line 480)
        // Both should have VGA_VS high
        goto_line(479);
        check_vga_vs("visible_to_front_porch_479", 479);
        goto_line(480);
        check_vga_vs("visible_to_front_porch_480", 480);

        // Transition from front porch (line 490) to sync pulse (line 491)
        // VGA_VS should go from high to low
        goto_line(490);
        check_vga_vs("front_porch_to_sync_490", 490);
        goto_line(491);
        check_vga_vs("front_porch_to_sync_491", 491);

        // Transition from sync pulse (line 492) to back porch (line 493)
        // VGA_VS should go from low to high
        goto_line(492);
        check_vga_vs("sync_to_back_porch_492", 492);
        goto_line(493);
        check_vga_vs("sync_to_back_porch_493", 493);

        // Transition from back porch (line 523) to visible (line 0)
        // VGA_VS should remain high
        goto_line(523);
        check_vga_vs("back_porch_to_visible_523", 523);
        advance_one_line();
        current_line = 0;
        current_cycle = 0;
        check_vga_vs("back_porch_to_visible_0", 0);

        // =====================================================================
        // Comprehensive check: sample every line across a full frame
        // =====================================================================
        $display("Running full frame comprehensive check");
        begin
            integer line;
            // Start from line 0
            goto_line(0);
            for (line = 0; line < V_TOTAL; line = line + 1) begin
                check_vga_vs("full_frame_check", line);
                advance_one_line();
                current_line = (line + 1) % V_TOTAL;
                current_cycle = 0;
            end
        end

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

endmodule
