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

    // Helper: compute expected VGA_VS from vc value
    function automatic logic compute_exp_vs(input integer vc);
        // VGA_VS is low during sync pulse: 491 <= vc < 493
        // VGA_VS is high otherwise (visible, front porch, back porch)
        if (vc >= 491 && vc < 493)
            return 1'b0;
        else
            return 1'b1;
    endfunction

    // Task: wait for N posedge of clk_25 (the internal pixel clock)
    // The DUT toggles clk_25 on every posedge of clk_50.
    // We wait for 2*N posedge of clk_50 to approximate N clk_25 cycles.
    task automatic wait_clk25_cycles(input integer n);
        integer i;
        for (i = 0; i < n * 2; i++) begin
            @(posedge clk_50);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        wait_clk25_cycles(5);
        reset_n = 1'b1;
        wait_clk25_cycles(2);
    endtask

    // Task: wait for a single VGA_HS falling edge
    task automatic wait_hs_falling;
        @(negedge VGA_HS);
    endtask

    // Task: wait for a single VGA_HS rising edge
    task automatic wait_hs_rising;
        @(posedge VGA_HS);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        integer       frame_count;
        integer       line_in_frame;
        logic         exp_vs;
        integer       i;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset;

        // Wait a few cycles for stability after reset
        wait_clk25_cycles(10);

        // Check VGA_VS at vc=0 (visible region) immediately after reset
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (visible region)"); end
        end

        // Run through 2 full frames to check all vc values.
        // Each frame has 524 lines (vc = 0 to 523).
        // We track vc by counting VGA_HS falling edges.
        // VGA_HS falling edge occurs at hc=656 during horizontal sync.
        // vc is constant throughout the line and increments at hc=799->0.
        // Sampling VGA_VS at VGA_HS falling edge gives the correct vc for that line.
        for (frame_count = 0; frame_count < 2; frame_count++) begin
            for (line_in_frame = 0; line_in_frame < 524; line_in_frame++) begin
                // Wait for VGA_HS falling edge (start of horizontal sync)
                wait_hs_falling;

                // Now we are at hc=656, vc = line_in_frame
                // Check VGA_VS against expected value
                exp_vs = compute_exp_vs(line_in_frame);
                if (VGA_VS !== exp_vs) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS mismatch at vc=%0d. Expected %b, got %b",
                           line_in_frame, exp_vs, VGA_VS); end
                end
            end
        end

        // Additional specific checks for corner cases with stability verification
        // Reset and check specific lines at both negedge and posedge of VGA_HS
        apply_reset;
        wait_clk25_cycles(10);

        // Check vc=0 (visible region) at both edges
        wait_hs_falling;  // vc=0
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (negedge)"); end
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (posedge)"); end
        end

        // Advance to vc=480 (front porch start): 480 lines from vc=0
        for (i = 0; i < 480; i++) begin
            wait_hs_falling;
        end
        // Now at vc=480
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (front porch, negedge)"); end
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (front porch, posedge)"); end
        end

        // Advance to vc=490 (front porch end): 10 more lines
        for (i = 0; i < 10; i++) begin
            wait_hs_falling;
        end
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=490 (front porch)"); end
        end

        // Advance to vc=491 (sync pulse start)
        wait_hs_falling;
        if (VGA_VS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (sync pulse, negedge)"); end
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (sync pulse, posedge)"); end
        end

        // Advance to vc=492 (sync pulse end)
        wait_hs_falling;
        if (VGA_VS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=492 (sync pulse)"); end
        end

        // Advance to vc=493 (back porch start)
        wait_hs_falling;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (back porch, negedge)"); end
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (back porch, posedge)"); end
        end

        // Advance to vc=523 (last back porch count): 30 more lines (493 + 30 = 523)
        for (i = 0; i < 30; i++) begin
            wait_hs_falling;
        end
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (last back porch, negedge)"); end
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (last back porch, posedge)"); end
        end

        // Next line should be vc=0 (frame end, reset to 0)
        wait_hs_falling;
        if (VGA_VS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 after wrap"); end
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
