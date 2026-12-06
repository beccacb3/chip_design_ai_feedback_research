module tb_REQ_VERTICAL_SYNC_TIMING;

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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // VGA vertical timing parameters (from specification)
    localparam V_VISIBLE     = 480;
    localparam V_FRONT_PORCH = 11;   // lines 480 to 490
    localparam V_SYNC_PULSE  = 2;    // lines 491 to 492
    localparam V_BACK_PORCH  = 31;   // lines 493 to 523
    localparam V_TOTAL       = 524;  // lines 0 to 523

    // Expected VGA_VS based on vertical line count
    function automatic logic expected_vs(integer vc);
        if (vc >= 491 && vc <= 492)
            return 1'b0;  // sync pulse active low
        else
            return 1'b1;
    endfunction

    // Detect a falling edge on VGA_HS to count horizontal lines
    // The DUT updates outputs on the internal 25 MHz clock.
    // We sample on negedge clk_50 to avoid races with posedge-driven DUT updates.
    // Each VGA_HS falling edge marks the end of one horizontal line.

    reg        prev_vs;
    reg        prev_hs;
    integer    line_count;
    integer    test_line;
    reg        frame_active;
    reg        vs_expected_val;
    reg        error_found;

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 0;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;
        error_found = 0;

        // Apply reset for several clock cycles
        repeat(20) @(posedge clk_50);
        reset_n = 1;
        @(posedge clk_50);

        // Wait for DUT to stabilize after reset
        repeat(100) @(posedge clk_50);

        // Initialize edge detection signals
        prev_vs = VGA_VS;
        prev_hs = VGA_HS;
        line_count = 0;
        frame_active = 0;

        $display("Starting VGA_VS timing verification...");

        // Strategy: Detect the vertical sync pulse (VGA_VS falling edge) to
        // synchronize our line counter. After the sync pulse ends (VGA_VS rising
        // edge), we are at the start of the back porch. Count VGA_HS falling edges
        // to track vertical line numbers.

        // Wait for the first VGA_VS falling edge (start of vertical sync pulse)
        $display("Waiting for vertical sync pulse...");
        while (VGA_VS !== 1'b0 || prev_vs !== 1'b1) begin
            prev_vs <= VGA_VS;
            @(negedge clk_50);
        end
        $display("Vertical sync pulse started.");

        // Now wait for VGA_VS rising edge (end of vertical sync pulse)
        // At this point, vc should be 493 (first line of back porch)
        while (VGA_VS !== 1'b1 || prev_vs !== 1'b0) begin
            prev_vs <= VGA_VS;
            @(negedge clk_50);
        end
        $display("Vertical sync pulse ended. Back porch begins.");

        // We are now at vc = 493 (first back porch line).
        // Initialize line_count to 493.
        line_count = 493;
        frame_active = 1;

        // Verify VGA_VS is high at vc=493 (back porch)
        vs_expected_val = expected_vs(line_count);
        if (VGA_VS !== vs_expected_val) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Back porch start vc=%0d: expected VGA_VS=%b, got %b",
                   line_count, vs_expected_val, VGA_VS);
        end

        // Now track VGA_HS falling edges to count lines through the rest of the frame
        // and into the next frame.
        // We will verify VGA_VS for every line in one complete frame.

        // First, complete the current frame from vc=493 to vc=523,
        // then vc wraps to 0 through 492 of the next frame.

        $display("Tracking lines through back porch (493 to 523)...");
        // Back porch: vc 493 to 523
        for (test_line = 494; test_line < 524; test_line = test_line + 1) begin
            // Wait for next VGA_HS falling edge (end of current line)
            while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
                prev_hs <= VGA_HS;
                @(negedge clk_50);
            end
            prev_hs <= VGA_HS;
            line_count = test_line;

            vs_expected_val = expected_vs(line_count);
            if (VGA_VS !== vs_expected_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Back porch vc=%0d: expected VGA_VS=%b, got %b",
                       line_count, vs_expected_val, VGA_VS);
            end
        end

        // Now we are at the end of vc=523. The next VGA_HS falling edge
        // should take us to vc=0 (visible region start).
        $display("Testing frame end: vc 523 -> 0...");
        while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
            prev_hs <= VGA_HS;
            @(negedge clk_50);
        end
        prev_hs <= VGA_HS;
        line_count = 0;

        vs_expected_val = expected_vs(line_count);
        if (VGA_VS !== vs_expected_val) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame reset vc=0: expected VGA_VS=%b, got %b",
                   vs_expected_val, VGA_VS);
        end

        // Visible region: vc 0 to 479
        $display("Testing visible region (vc 0 to 479)...");
        for (test_line = 1; test_line < 480; test_line = test_line + 1) begin
            while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
                prev_hs <= VGA_HS;
                @(negedge clk_50);
            end
            prev_hs <= VGA_HS;
            line_count = test_line;

            vs_expected_val = expected_vs(line_count);
            if (VGA_VS !== vs_expected_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Visible region vc=%0d: expected VGA_VS=%b, got %b",
                       line_count, vs_expected_val, VGA_VS);
            end
        end

        // Front porch: vc 480 to 490
        $display("Testing front porch (vc 480 to 490)...");
        for (test_line = 480; test_line < 491; test_line = test_line + 1) begin
            while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
                prev_hs <= VGA_HS;
                @(negedge clk_50);
            end
            prev_hs <= VGA_HS;
            line_count = test_line;

            vs_expected_val = expected_vs(line_count);
            if (VGA_VS !== vs_expected_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Front porch vc=%0d: expected VGA_VS=%b, got %b",
                       line_count, vs_expected_val, VGA_VS);
            end
        end

        // Sync pulse: vc 491 to 492
        $display("Testing sync pulse (vc 491 to 492)...");
        for (test_line = 491; test_line < 493; test_line = test_line + 1) begin
            while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
                prev_hs <= VGA_HS;
                @(negedge clk_50);
            end
            prev_hs <= VGA_HS;
            line_count = test_line;

            vs_expected_val = expected_vs(line_count);
            if (VGA_VS !== vs_expected_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Sync pulse vc=%0d: expected VGA_VS=%b, got %b",
                       line_count, vs_expected_val, VGA_VS);
            end
        end

        // Verify that VGA_VS is low during the entire sync pulse by checking
        // that it was low when we entered this region and remains low.
        // (Already verified per-line above.)

        // Additional check: verify VGA_VS transitions correctly at sync pulse boundaries.
        // We already verified vc=490 (front porch, VS high) and vc=491 (sync, VS low).
        // Now verify vc=492 (sync, VS low) and vc=493 (back porch, VS high) in the next frame.

        // Wait for vc=493 of the next frame
        while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
            prev_hs <= VGA_HS;
            @(negedge clk_50);
        end
        prev_hs <= VGA_HS;
        line_count = 493;

        vs_expected_val = expected_vs(line_count);
        if (VGA_VS !== vs_expected_val) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Next frame back porch vc=493: expected VGA_VS=%b, got %b",
                   vs_expected_val, VGA_VS);
        end

        // Verify the last back porch count (vc=523) in this second frame
        $display("Testing last back porch count (vc=523) in second frame...");
        for (test_line = 494; test_line < 524; test_line = test_line + 1) begin
            while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
                prev_hs <= VGA_HS;
                @(negedge clk_50);
            end
            prev_hs <= VGA_HS;
            line_count = test_line;

            vs_expected_val = expected_vs(line_count);
            if (VGA_VS !== vs_expected_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Second frame back porch vc=%0d: expected VGA_VS=%b, got %b",
                       line_count, vs_expected_val, VGA_VS);
            end
        end

        // Verify vc=523 specifically
        if (line_count != 523) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=523, got %0d", line_count);
        end
        vs_expected_val = expected_vs(523);
        if (VGA_VS !== vs_expected_val) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Last back porch vc=523: expected VGA_VS=%b, got %b",
                   vs_expected_val, VGA_VS);
        end

        // Verify frame wrap to vc=0
        while (VGA_HS !== 1'b0 || prev_hs !== 1'b1) begin
            prev_hs <= VGA_HS;
            @(negedge clk_50);
        end
        prev_hs <= VGA_HS;
        line_count = 0;

        vs_expected_val = expected_vs(line_count);
        if (VGA_VS !== vs_expected_val) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Second frame wrap vc=0: expected VGA_VS=%b, got %b",
                   vs_expected_val, VGA_VS);
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout
        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Simulation timeout");
    end

endmodule
