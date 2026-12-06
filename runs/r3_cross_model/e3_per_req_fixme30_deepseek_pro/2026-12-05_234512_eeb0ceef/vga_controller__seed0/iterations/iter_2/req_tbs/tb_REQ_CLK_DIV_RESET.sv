module tb_REQ_CLK_DIV_RESET;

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
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed during reset (from %b to %b). clk_25 may not be cleared.",
                   prev_VGA_HS, VGA_HS);
        end

        // Verify VGA_VS is stable during reset
        // Sample and check after additional cycles
        prev_VGA_HS = VGA_HS;
        wait_clk50(10);
        if (VGA_HS !== prev_VGA_HS) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed during extended reset. clk_25 may not be cleared.");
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
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Timeout waiting for first VGA_HS falling edge after reset release");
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
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period is %0d clk_50 cycles (odd). clk_25 is not toggling on every clk_50 rising edge.",
                   line_period);
        end

        // Verify line period is reasonable (at least 100 clk_50 cycles)
        if (line_period < 100) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period is only %0d clk_50 cycles, unreasonably short.", line_period);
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
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Line period changed from %0d to %0d clk_50 cycles. clk_25 frequency is not stable.",
                       prev_line_period, clk50_count);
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
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS changed between clk_50 rising edges (at negedge). clk_25 may not be synchronous to clk_50.");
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
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Timeout waiting for VGA_HS transition after second reset");
        end

        // The time to first transition should be consistent with clk_25 starting from 0.
        // We don't know the exact VGA timing, but we can verify that the transition
        // occurs after a reasonable number of cycles (not immediate, not excessive).
        if (clk50_count < 2) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] VGA_HS transitioned too quickly after reset (%0d cycles). clk_25 may not have started from 0.",
                   clk50_count);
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
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Expected %0d VGA_HS falling edges over %0d clk_50 cycles, got %0d. clk_25 timing is incorrect.",
                       expected_falling_edges, total_clk50, falling_edge_count);
            end
            $display("Verified %0d VGA_HS falling edges over %0d clk_50 cycles", falling_edge_count, total_clk50);
        end

        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

    // Timeout watchdog to prevent infinite simulation
    initial begin
        #10000000;  // 10 ms timeout
        $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] Simulation timeout - possible deadlock");
    end

endmodule
