`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLK_DIV_RESET =====
module tb_REQ_CLK_DIV_RESET;
    reg __req_done = 1'b0;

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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and verify reset behavior
    task apply_reset();
        begin
            reset_n = 1'b0;
            SW = 9'h0;
            pixel = 3'h0;
            read_data = 3'h0;
            repeat(5) @(posedge clk_50);
        end
    endtask

    // Task to wait for a specific number of clk_50 cycles
    task wait_clk50(int n);
        begin
            repeat(n) @(posedge clk_50);
        end
    endtask

    // Instantiate DUT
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

    // Main test sequence
    initial begin
        integer clk50_count;
        integer line_period;
        integer prev_line_period;
        integer line_idx;
        integer timeout;
        reg    prev_VGA_HS;
        reg    VGA_HS_stable;

        // Initialize
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;

        // Wait for initial stabilization
        wait_clk50(5);

        // ============================================
        // Test 1: reset_active
        // Verify that during reset, clk_25 is cleared to 0.
        // Since clk_25 is internal, we verify indirectly:
        // - VGA_HS and VGA_VS should remain stable (no clk_25 edges)
        // - No transitions occur on any clk_25-driven outputs
        // ============================================
        $display("Starting test: reset_active");

        // Apply reset
        reset_n = 1'b0;

        // Wait a few cycles for reset to take effect
        wait_clk50(5);

        // Sample current state of sync signals
        prev_VGA_HS = VGA_HS;

        // Wait several more clk_50 cycles while reset is active
        wait_clk50(20);

        // Verify VGA_HS has not changed during reset
        // If clk_25 were toggling, VGA_HS would eventually change
        if (VGA_HS !== prev_VGA_HS) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed during reset (from %b to %b). clk_25 may not be cleared.",
                   prev_VGA_HS, VGA_HS); end
        end

        // Verify VGA_VS is stable during reset
        // Sample and check after additional cycles
        prev_VGA_HS = VGA_HS;
        wait_clk50(10);
        if (VGA_HS !== prev_VGA_HS) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed during extended reset. clk_25 may not be cleared."); end
        end

        $display("PASS: reset_active test completed");

        // ============================================
        // Test 2: clock_toggle
        // Verify that after reset release, clk_25 toggles
        // on every rising edge of clk_50, producing 25 MHz.
        //
        // Strategy:
        // - Measure the period of VGA_HS (time between two
        //   consecutive falling edges). This period must be
        //   an even number of clk_50 cycles, confirming
        //   clk_25 toggles on clk_50 rising edges.
        // - Verify VGA_HS transitions occur only on clk_50
        //   rising edges (stable at negedge).
        // - Verify consistent line period across multiple lines.
        // ============================================
        $display("Starting test: clock_toggle");

        // Release reset synchronously
        @(posedge clk_50);
        reset_n = 1'b1;

        // Wait for the first VGA_HS falling edge with timeout
        timeout = 0;
        while (VGA_HS === 1'b1 && timeout < 5000) begin
            @(posedge clk_50);
            timeout = timeout + 1;
        end
        if (timeout >= 5000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Timeout waiting for first VGA_HS falling edge after reset release"); end
        end

        // Now at first VGA_HS falling edge.
        // Measure the period of VGA_HS by timing between consecutive falling edges.
        // This gives us one complete horizontal line period in clk_50 cycles.

        // Measure first line period
        clk50_count = 0;
        // We are at a falling edge. Wait for next falling edge.
        // First, wait for VGA_HS to go high
        while (VGA_HS === 1'b0) begin
            @(posedge clk_50);
            clk50_count = clk50_count + 1;
        end
        // Now VGA_HS is high, wait for it to go low again
        while (VGA_HS === 1'b1) begin
            @(posedge clk_50);
            clk50_count = clk50_count + 1;
        end
        // Now at second falling edge. clk50_count is the line period.
        line_period = clk50_count;

        // Verify line period is even (clk_25 toggles on clk_50 rising edges)
        if ((line_period % 2) !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period is %0d clk_50 cycles (odd). clk_25 is not toggling on every clk_50 rising edge.",
                   line_period); end
        end

        // Verify line period is reasonable (at least 100 clk_50 cycles)
        if (line_period < 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period is only %0d clk_50 cycles, unreasonably short.", line_period); end
        end

        $display("Measured line period: %0d clk_50 cycles (%0d clk_25 cycles)", line_period, line_period/2);

        // Verify consistency across multiple lines (no drift, stable clock division)
        prev_line_period = line_period;
        for (line_idx = 0; line_idx < 10; line_idx = line_idx + 1) begin
            clk50_count = 0;
            // Wait for VGA_HS to go high
            while (VGA_HS === 1'b0) begin
                @(posedge clk_50);
                clk50_count = clk50_count + 1;
            end
            // Wait for VGA_HS to go low
            while (VGA_HS === 1'b1) begin
                @(posedge clk_50);
                clk50_count = clk50_count + 1;
            end
            // Check period matches previous
            if (clk50_count !== prev_line_period) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period changed from %0d to %0d clk_50 cycles. clk_25 frequency is not stable.",
                       prev_line_period, clk50_count); end
            end
        end
        $display("Verified %0d consecutive lines with consistent period", 10);

        // Verify VGA_HS transitions occur only on clk_50 rising edges
        // Sample VGA_HS at negedge clk_50 and ensure it matches the value
        // sampled at the previous posedge (no transitions between posedge events)
        for (line_idx = 0; line_idx < 5; line_idx = line_idx + 1) begin
            // Sample at posedge
            @(posedge clk_50);
            prev_VGA_HS = VGA_HS;
            // Sample at negedge - should be same
            @(negedge clk_50);
            if (VGA_HS !== prev_VGA_HS) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed between clk_50 rising edges (at negedge). clk_25 may not be synchronous to clk_50."); end
            end
        end
        $display("Verified VGA_HS transitions occur only on clk_50 rising edges");

        // Additional check: Verify that after reset, clk_25 starts from 0.
        // We can infer this by checking that the first VGA_HS edge timing
        // is consistent with clk_25 starting from 0 after reset.
        // Re-apply reset and measure time to first VGA_HS edge.
        $display("Verifying clk_25 initial value after reset");

        // Apply reset again
        reset_n = 1'b0;
        wait_clk50(10);

        // Release reset synchronously
        @(posedge clk_50);
        reset_n = 1'b1;

        // Count clk_50 cycles until first VGA_HS transition (any edge)
        // If clk_25 starts at 0, the first rising edge of clk_25 occurs
        // on the first posedge clk_50 after reset release.
        // VGA_HS should eventually change state.
        clk50_count = 0;
        prev_VGA_HS = VGA_HS;
        timeout = 0;
        while (VGA_HS === prev_VGA_HS && timeout < 5000) begin
            @(posedge clk_50);
            clk50_count = clk50_count + 1;
            timeout = timeout + 1;
        end
        if (timeout >= 5000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Timeout waiting for VGA_HS transition after second reset"); end
        end

        // The time to first transition should be consistent with clk_25 starting from 0.
        // We don't know the exact VGA timing, but we can verify that the transition
        // occurs after a reasonable number of cycles (not immediate, not excessive).
        if (clk50_count < 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS transitioned too quickly after reset (%0d cycles). clk_25 may not have started from 0.",
                   clk50_count); end
        end

        $display("First VGA_HS transition after reset occurred after %0d clk_50 cycles", clk50_count);

        // Final comprehensive check: Verify 2:1 clock ratio by measuring
        // the number of VGA_HS transitions over a known number of clk_50 cycles.
        // Over N clk_50 cycles, there should be N/2 clk_25 cycles.
        // We can count VGA_HS falling edges over a large number of clk_50 cycles
        // and verify the ratio.
        begin
            integer total_clk50;
            integer falling_edge_count;
            integer expected_falling_edges;

            total_clk50 = line_period * 10;  // 10 complete lines
            falling_edge_count = 0;

            // Count falling edges over total_clk50 cycles
            for (clk50_count = 0; clk50_count < total_clk50; clk50_count = clk50_count + 1) begin
                @(posedge clk_50);
                // Detect falling edge: previous sample was high, current is low
                // We need to track previous value
            end

            // Alternative approach: count falling edges by detecting transitions
            prev_VGA_HS = VGA_HS;
            falling_edge_count = 0;
            for (clk50_count = 0; clk50_count < total_clk50; clk50_count = clk50_count + 1) begin
                @(posedge clk_50);
                if (prev_VGA_HS === 1'b1 && VGA_HS === 1'b0) begin
                    falling_edge_count = falling_edge_count + 1;
                end
                prev_VGA_HS = VGA_HS;
            end

            // Expected: total_clk50 / line_period falling edges (one per line)
            expected_falling_edges = total_clk50 / line_period;
            if (falling_edge_count !== expected_falling_edges) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Expected %0d VGA_HS falling edges over %0d clk_50 cycles, got %0d. clk_25 timing is incorrect.",
                       expected_falling_edges, total_clk50, falling_edge_count); end
            end
            $display("Verified %0d VGA_HS falling edges over %0d clk_50 cycles", falling_edge_count, total_clk50);
        end

        $display("PASS: [REQ_CLK_DIV_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog to prevent infinite simulation
    initial begin
        #10000000;  // 10 ms timeout
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Simulation timeout - possible deadlock"); end
    end

endmodule

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;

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

    // Instantiate DUT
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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and check vertical counter reset behavior
    task automatic check_reset_vertical_counter();
        integer i;
        begin
            // Initialize inputs
            clk_50    = 0;
            reset_n   = 1;
            SW        = 9'h0;
            pixel     = 3'h0;
            read_data = 3'h0;

            // Apply reset
            @(negedge clk_50);
            reset_n = 0;
            // Hold reset for several clock cycles
            repeat(5) @(negedge clk_50);

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset, got %b", VGA_VS); end
            end

            // Release reset
            reset_n = 1;
            @(negedge clk_50);

            // After reset release, the vertical counter should be 0.
            // The VGA_VS should remain deasserted (1) because vc=0 is not in the VSYNC pulse region.
            // According to VGA 640x480@60Hz timing:
            //   Vertical sync pulse occurs when vc >= 490 and vc < 492 (2 lines).
            //   So at vc=0, VGA_VS should be 1.
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) after reset release (vc=0), got %b", VGA_VS); end
            end

            // Additional check: let the vertical counter advance a few lines
            // and ensure VGA_VS behaves correctly (not stuck).
            // Wait for a few horizontal lines to pass.
            // Each line takes 800 pixel clocks (at 25 MHz, which is clk_50/2).
            // We'll wait enough 50 MHz cycles to cover several lines.
            repeat(2000) @(negedge clk_50);

            // VGA_VS should still be 1 because we haven't reached the vsync region yet.
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS unexpectedly asserted after reset release, got %b", VGA_VS); end
            end

            $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
            begin __req_done = 1'b1; wait (!__req_done); end
        end
    endtask

    // Run the test
    initial begin
        check_reset_vertical_counter();
    end

endmodule

// ===== Requirement Group: REQ_VERTICAL_SYNC_TIMING =====
module tb_REQ_VERTICAL_SYNC_TIMING;
    reg __req_done = 1'b0;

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

    // Clock generation: 50 MHz, period 20 ns
    always #10 clk_50 = ~clk_50;

    // Task: wait for N posedge of clk_50
    task automatic wait_clk50_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge clk_50);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        wait_clk50_cycles(10);
        reset_n = 1'b1;
        wait_clk50_cycles(4);
    endtask

    // Task: sample VGA_VS at clk_25 rate (every 2 clk_50 cycles)
    // and count VGA_HS falling edges to track horizontal lines
    task automatic sample_frame(
        output logic [523:0] vs_pattern,
        output integer       total_lines
    );
        integer       line_count;
        logic         prev_hs;
        logic         vs_val;
        integer       cycle_count;
        integer       idx;

        line_count  = 0;
        prev_hs     = VGA_HS;
        cycle_count = 0;
        total_lines = 0;

        // Initialize pattern
        for (idx = 0; idx < 524; idx++) begin
            vs_pattern[idx] = 1'b0;
        end

        // Sample at clk_25 rate until we complete one full frame
        // A frame is 524 lines, each line is 800 clk_25 cycles
        // We detect line boundaries by VGA_HS falling edges
        while (line_count < 524) begin
            // Wait for 2 clk_50 cycles (1 clk_25 cycle)
            @(posedge clk_50);
            @(posedge clk_50);

            // Sample VGA_VS at this clk_25 cycle
            vs_val = VGA_VS;

            // Detect VGA_HS falling edge to mark line boundary
            if (prev_hs == 1'b1 && VGA_HS == 1'b0) begin
                // Record VGA_VS for this line
                if (line_count < 524) begin
                    vs_pattern[line_count] = vs_val;
                end
                line_count = line_count + 1;
            end

            prev_hs = VGA_HS;
            cycle_count = cycle_count + 1;

            // Safety timeout: prevent infinite loop
            if (cycle_count > 1000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Timeout waiting for frame completion"); end
            end
        end

        total_lines = line_count;
    endtask

    // Task: verify VGA_VS pattern against specification
    task automatic verify_vs_pattern(
        input logic [523:0] vs_pattern,
        input integer       frame_num
    );
        integer vc;
        logic   expected_vs;

        for (vc = 0; vc < 524; vc++) begin
            // Compute expected VGA_VS based on specification:
            // High: visible (0-479), front porch (480-490), back porch (493-523)
            // Low: sync pulse (491-492)
            if (vc >= 491 && vc <= 492) begin
                expected_vs = 1'b0;
            end else begin
                expected_vs = 1'b1;
            end

            if (vs_pattern[vc] !== expected_vs) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: VGA_VS mismatch at vc=%0d. Expected %b, got %b",
                       frame_num, vc, expected_vs, vs_pattern[vc]); end
            end
        end
    endtask

    // Task: verify specific regions in detail
    task automatic verify_regions(
        input logic [523:0] vs_pattern,
        input integer       frame_num
    );
        integer vc;

        // Verify visible region: vc 0 to 479, VGA_VS should be high
        for (vc = 0; vc < 480; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Visible region violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]); end
            end
        end

        // Verify front porch: vc 480 to 490, VGA_VS should be high
        for (vc = 480; vc < 491; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Front porch violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]); end
            end
        end

        // Verify sync pulse: vc 491 to 492, VGA_VS should be low
        for (vc = 491; vc < 493; vc++) begin
            if (vs_pattern[vc] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Sync pulse violation at vc=%0d. VGA_VS should be low, got %b",
                       frame_num, vc, vs_pattern[vc]); end
            end
        end

        // Verify back porch: vc 493 to 523, VGA_VS should be high
        for (vc = 493; vc < 524; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Back porch violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]); end
            end
        end
    endtask

    // Task: verify frame-to-frame consistency
    task automatic verify_frame_consistency(
        input logic [523:0] vs_pattern1,
        input logic [523:0] vs_pattern2
    );
        integer vc;

        for (vc = 0; vc < 524; vc++) begin
            if (vs_pattern1[vc] !== vs_pattern2[vc]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame inconsistency at vc=%0d. Frame1=%b, Frame2=%b",
                       vc, vs_pattern1[vc], vs_pattern2[vc]); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        logic [523:0] vs_pattern_frame1;
        logic [523:0] vs_pattern_frame2;
        integer       total_lines_frame1;
        integer       total_lines_frame2;
        integer       i;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset;

        // Wait for DUT to stabilize after reset
        wait_clk50_cycles(20);

        // Sample first complete frame
        $display("INFO: Sampling frame 1...");
        sample_frame(vs_pattern_frame1, total_lines_frame1);

        // Verify we captured exactly 524 lines
        if (total_lines_frame1 != 524) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: Expected 524 lines, got %0d", total_lines_frame1); end
        end

        // Verify VGA_VS pattern for frame 1
        verify_vs_pattern(vs_pattern_frame1, 1);

        // Verify specific regions for frame 1
        verify_regions(vs_pattern_frame1, 1);

        // Sample second complete frame to verify consistency
        $display("INFO: Sampling frame 2...");
        sample_frame(vs_pattern_frame2, total_lines_frame2);

        // Verify we captured exactly 524 lines
        if (total_lines_frame2 != 524) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 2: Expected 524 lines, got %0d", total_lines_frame2); end
        end

        // Verify VGA_VS pattern for frame 2
        verify_vs_pattern(vs_pattern_frame2, 2);

        // Verify specific regions for frame 2
        verify_regions(vs_pattern_frame2, 2);

        // Verify frame-to-frame consistency
        verify_frame_consistency(vs_pattern_frame1, vs_pattern_frame2);

        // Additional corner case: verify frame wrap behavior
        // Check that vc=523 (last back porch) is high and vc=0 (next frame start) is high
        if (vs_pattern_frame1[523] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=523 (last back porch) should be high"); end
        end
        if (vs_pattern_frame1[0] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=0 (visible start) should be high"); end
        end

        // Verify transition from sync pulse to back porch
        if (vs_pattern_frame1[492] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=492 (sync pulse end) should be low"); end
        end
        if (vs_pattern_frame1[493] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=493 (back porch start) should be high"); end
        end

        // Verify transition from front porch to sync pulse
        if (vs_pattern_frame1[490] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=490 (front porch end) should be high"); end
        end
        if (vs_pattern_frame1[491] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=491 (sync pulse start) should be low"); end
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Instantiate DUT
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and wait for a few clock cycles
    task automatic apply_reset(input logic reset_value);
        reset_n = reset_value;
        // Wait a few clock edges to allow DUT to settle
        repeat(5) @(posedge clk_50);
    endtask

    // Task to check LEDR[8:0] against SW[8:0]
    task automatic check_led_sw_match();
        if (LEDR[8:0] !== SW[8:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] (0x%h) does not match SW[8:0] (0x%h)",
                   LEDR[8:0], SW[8:0]); end
        end
    endtask

    // Task to check LEDR[9] against reset_n
    task automatic check_led_reset_match();
        if (LEDR[9] !== reset_n) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] (%b) does not match reset_n (%b)",
                   LEDR[9], reset_n); end
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'h000;
        pixel     = 3'b000;
        read_data = 3'b000;

        // Apply reset (active low)
        apply_reset(1'b0);

        // ------------------------------------------------------------
        // Test 1: Check LEDR after reset (reset_n = 0)
        // LEDR[9] should be 0, LEDR[8:0] should match SW[8:0]
        // ------------------------------------------------------------
        SW = 9'h0AA;
        @(posedge clk_50);
        #1; // small delay to avoid race
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 2: Release reset (reset_n = 1)
        // LEDR[9] should become 1, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 3: Change SW to all zeros
        // ------------------------------------------------------------
        SW = 9'h000;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 4: Change SW to all ones
        // ------------------------------------------------------------
        SW = 9'h1FF;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 5: Change SW to alternating pattern (0x155)
        // ------------------------------------------------------------
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 6: Assert reset again while SW is non-zero
        // LEDR[9] should go to 0, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b0);
        SW = 9'h0AA;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 7: Release reset again
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h0F0;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 8: Random SW values with reset_n = 1
        // ------------------------------------------------------------
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // ------------------------------------------------------------
        // Test 9: Random SW values with reset_n = 0
        // ------------------------------------------------------------
        apply_reset(1'b0);
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_CLK_DIV_RESET u_REQ_CLK_DIV_RESET();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_VERTICAL_SYNC_TIMING u_REQ_VERTICAL_SYNC_TIMING();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_CLK_DIV_RESET.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_VERTICAL_SYNC_TIMING.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
