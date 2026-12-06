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

    // Clock generation: 50 MHz, period 20 ns
    always #10 clk_50 = ~clk_50;

    // Internal DUT state tracking
    // The DUT uses a 25 MHz clock derived from clk_50.
    // Horizontal counter (hc) and vertical counter (vc) update on posedge of clk_25.
    // We model the expected behavior based on the specification.

    // Expected vertical counter
    integer exp_vc;
    // Expected VGA_VS
    logic exp_vs;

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
    // clk_25 rising edge occurs when clk_50 rises and clk_25 was low.
    // We can simply wait for N posedge of clk_50 where clk_25 toggles.
    // But to be safe, we wait for 2*N posedge of clk_50.
    task automatic wait_clk25_cycles(input integer n);
        integer i;
        for (i = 0; i < n * 2; i++) begin
            @(posedge clk_50);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset();
        reset_n = 1'b0;
        wait_clk25_cycles(5);
        reset_n = 1'b1;
        wait_clk25_cycles(2);
    endtask

    // Task: advance to a specific vertical counter value
    // We need to wait until the DUT's internal vc reaches the target.
    // Since we cannot directly access vc, we use the fact that vc increments
    // when hc completes a full line (hc goes from 0 to some max and resets).
    // The horizontal total is 800 cycles (including visible, porches, sync).
    // We can advance line by line by waiting for hc to wrap.
    // To simplify, we can wait for VGA_VS to change state as a marker.
    // But for precise control, we can count lines by monitoring VGA_HS pulses.
    // VGA_HS pulses low once per line. We can count VGA_HS falling edges.
    task automatic advance_to_vc(input integer target_vc);
        integer line_count;
        // We assume we start at some known vc after reset (vc=0).
        // We count VGA_HS falling edges to track lines.
        // First, wait for VGA_HS to be high, then wait for falling edge.
        // But we need to know current vc. After reset, vc=0.
        // We'll maintain a local line counter.
        // This task assumes exp_vc is maintained globally.
        while (exp_vc != target_vc) begin
            // Wait for VGA_HS falling edge (end of line)
            @(negedge VGA_HS);
            // After negedge, hc is in sync pulse, vc has already incremented?
            // Actually, vc increments when hc resets to 0, which happens after
            // the sync pulse and back porch. The VGA_HS goes low during sync pulse.
            // The vc increment occurs at the end of the line (when hc wraps).
            // The exact timing: hc counts 0..799. VGA_HS is low for hc 656..751.
            // vc increments when hc goes from 799 to 0.
            // So vc increments after the back porch, before the next line starts.
            // VGA_HS falling edge is at hc=656, vc has not incremented yet.
            // We need to wait until the end of the line.
            // Instead, we can wait for VGA_HS rising edge, then wait some more.
            // Simpler: wait for VGA_HS to go high, then wait for it to go low again?
            // Actually, we can just wait for the next VGA_HS falling edge,
            // but that would be the next line's sync pulse.
            // Let's use a different approach: we know the total line time is 800
            // clk_25 cycles. We can just wait for 800 clk_25 cycles per line.
            // But we need to be synchronized.
            // Alternative: use the fact that after reset, we can count lines
            // by waiting for VGA_VS edges? No, VGA_VS changes only at frame boundaries.
            // Let's just use time-based waiting: each line is 800 * 40ns = 32us.
            // We can wait for VGA_HS falling edge, then wait for the line to complete.
            // The vc increments at the very end of the line.
            // We'll wait for VGA_HS falling edge, then wait for VGA_HS to rise,
            // then wait for the next VGA_HS falling edge minus some time?
            // This is getting complicated. Let's use a simpler method:
            // We'll just wait for the exact number of clk_25 cycles to advance lines.
            // Since we can't see clk_25, we'll use clk_50 cycles.
            // Each line = 800 clk_25 = 1600 clk_50 cycles.
            // We'll wait for 1600 clk_50 cycles per line.
            // But we need to be in phase. After reset, we are at the start of a frame.
            // We'll just wait for the appropriate number of cycles.
            // However, this is fragile. Let's use VGA_HS as a sync marker.
            // We'll wait for a VGA_HS falling edge, then we know we are at hc=656.
            // From there, vc will increment when hc wraps at 800.
            // We can wait for the next VGA_HS falling edge, which indicates the
            // next line's sync pulse. At that point, vc has already incremented.
            // So: wait for VGA_HS falling edge, then vc has incremented to the next line.
            // But we need to ensure we don't miss the first edge.
            // Let's just use the negedge of VGA_HS as the line boundary.
            // After negedge, vc is the new line number.
            // We'll update exp_vc on each negedge.
            // But we need to know when vc wraps at 523.
            // We'll just count negedges and wrap at 523.
            // This assumes we start at vc=0 after reset.
            // Wait for the first negedge to start counting.
        end
    endtask

    // Instead of the complex advance_to_vc, we'll use a simpler method:
    // We'll track the expected vc by counting VGA_HS falling edges.
    // We'll sample VGA_VS at appropriate times and compare with expected.

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50   = 1'b0;
        reset_n  = 1'b1;
        SW       = 9'b0;
        pixel    = 3'b0;
        read_data = 3'b0;
        exp_vc   = 0;

        // Apply reset
        apply_reset();

        // After reset, vc should be 0.
        // We need to verify VGA_VS behavior across all vc values.
        // We'll monitor VGA_VS at each line and compare with expected.

        // We'll run through multiple frames to ensure consistency.
        // We'll check VGA_VS at specific vc values:
        // - visible region: vc < 480 (e.g., vc=0, vc=479)
        // - front porch: 480 <= vc < 491 (e.g., vc=480, vc=490)
        // - sync pulse: 491 <= vc < 493 (e.g., vc=491, vc=492)
        // - back porch: 493 <= vc < 524 (e.g., vc=493, vc=523)
        // - frame end: vc=523 resets to 0

        // We'll use a state machine to track vc by counting VGA_HS pulses.
        // VGA_HS goes low once per line during horizontal sync.
        // We'll detect negedge of VGA_HS and increment vc, wrapping at 524.

        // First, let's synchronize to the start of a frame.
        // We can detect the start of a frame by looking for vc=0.
        // vc=0 occurs after vc=523. We can detect the transition by
        // monitoring VGA_VS: it goes from high (back porch) to high (visible)
        // but that's not a change. Instead, we can just count lines from reset.
        // After reset, vc=0. We'll assume we are at vc=0.

        // Let's verify the initial state after reset.
        // Wait a few cycles for stability.
        wait_clk25_cycles(10);

        // Check VGA_VS at vc=0 (visible region)
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (visible region)");
        end

        // Now we'll track vc by counting VGA_HS falling edges.
        // We need to be careful: VGA_HS falling edge occurs during horizontal sync,
        // which is at hc=656. vc increments at hc=799->0.
        // So the negedge of VGA_HS happens before vc increments.
        // We should increment our expected vc at the end of the line.
        // To be safe, we'll sample VGA_VS just after the negedge of VGA_HS,
        // which corresponds to the same vc (since vc hasn't incremented yet).
        // Actually, let's think: hc counts 0..799.
        // VGA_HS is low for hc=656..751.
        // vc increments when hc wraps from 799 to 0.
        // So during the entire line, vc is constant.
        // The negedge of VGA_HS occurs at hc=656, vc is still the current line.
        // The posedge of VGA_HS occurs at hc=752, vc is still the current line.
        // vc increments at hc=799->0.
        // So if we sample VGA_VS at any point during the line, it reflects the current vc.
        // We can sample VGA_VS just after VGA_HS negedge, and it will be the vc for that line.
        // Then we increment vc after the line ends.
        // To detect line end, we can wait for the next VGA_HS negedge.
        // But we need to know when vc wraps.
        // Let's just sample VGA_VS at the negedge of VGA_HS, check it, then increment vc.

        // We'll run for 2 full frames to check all vc values.
        integer frame_count;
        for (frame_count = 0; frame_count < 2; frame_count++) begin
            integer line_in_frame;
            for (line_in_frame = 0; line_in_frame < 524; line_in_frame++) begin
                // Wait for VGA_HS falling edge (start of horizontal sync)
                @(negedge VGA_HS);

                // Now we are at hc=656, vc = line_in_frame (if we are tracking correctly)
                // Check VGA_VS
                exp_vs = compute_exp_vs(line_in_frame);
                if (VGA_VS !== exp_vs) begin
                    $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS mismatch at vc=%0d. Expected %b, got %b",
                           line_in_frame, exp_vs, VGA_VS);
                end

                // Wait for the line to complete before next iteration.
                // We need to wait until the next VGA_HS negedge, but we are already at one.
                // We'll just loop and the next iteration will wait for the next negedge.
                // However, we need to ensure we don't miss the negedge if we are too slow.
                // The testbench runs in zero-time after the edge, so we are fine.
            end
        end

        // Additional specific checks for corner cases:

        // Check visible region: vc=0 and vc=479
        // Already covered in the loop above.

        // Check front porch: vc=480 to 490
        // Already covered.

        // Check sync pulse: vc=491 and vc=492
        // Already covered.

        // Check back porch: vc=493 to 523
        // Already covered.

        // Check frame end: vc=523 resets to 0
        // We can verify by checking that after vc=523, the next line is vc=0.
        // This is implicitly checked by the loop running for 524 lines and wrapping.

        // Additional check: ensure VGA_VS is stable during the entire line.
        // We'll spot-check a few lines by sampling at different points.
        // Sample at VGA_HS posedge as well.
        // We'll do this for a few representative vc values.
        begin
            integer test_vc;
            // We need to get to a specific vc. We'll use the same method.
            // Since we just finished the loop, we are at some unknown vc.
            // Let's reset and check specific lines.
            apply_reset();
            wait_clk25_cycles(10);

            // Check vc=0 (visible)
            @(negedge VGA_HS); // vc=0
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0");
            // Check stability during the line: sample at posedge VGA_HS
            @(posedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (posedge)");

            // Advance to vc=480 (front porch start)
            // We'll wait for 480 lines
            repeat (480) @(negedge VGA_HS);
            // Now at vc=480
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (front porch)");
            @(posedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (posedge)");

            // Advance to vc=490 (front porch end)
            repeat (10) @(negedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=490 (front porch)");

            // Advance to vc=491 (sync pulse start)
            @(negedge VGA_HS);
            if (VGA_VS !== 1'b0) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (sync pulse)");
            @(posedge VGA_HS);
            if (VGA_VS !== 1'b0) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (posedge)");

            // Advance to vc=492 (sync pulse end)
            @(negedge VGA_HS);
            if (VGA_VS !== 1'b0) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=492 (sync pulse)");

            // Advance to vc=493 (back porch start)
            @(negedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (back porch)");
            @(posedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (posedge)");

            // Advance to vc=523 (last back porch count)
            repeat (30) @(negedge VGA_HS); // 493 + 30 = 523
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (last back porch)");
            @(posedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (posedge)");

            // Next line should be vc=0 (frame end, reset to 0)
            @(negedge VGA_HS);
            if (VGA_VS !== 1'b1) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 after wrap");
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

endmodule
