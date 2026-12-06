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

    // Internal DUT state tracking
    // The DUT uses a 25 MHz clock derived from clk_50 by toggling.
    // Horizontal counter (hc) increments on each 25 MHz cycle.
    // Vertical counter (vc) increments when hc completes a full line and vsenable is high.
    // We need to model the expected VGA_VS behavior based on vc.

    // VGA timing parameters (from specification)
    localparam H_TOTAL = 800;  // typical 800 for 640x480 @ 60Hz
    localparam V_VISIBLE = 480;
    localparam V_FRONT_PORCH = 11;  // 480 to 490 inclusive (11 lines)
    localparam V_SYNC_PULSE = 2;    // 491 to 492 inclusive (2 lines)
    localparam V_BACK_PORCH = 31;   // 493 to 523 inclusive (31 lines)
    localparam V_TOTAL = 524;       // 0 to 523

    // Expected VGA_VS based on vc
    function automatic logic expected_vs(int vc);
        if (vc >= 491 && vc <= 492)
            return 1'b0;  // sync pulse active low
        else
            return 1'b1;
    endfunction

    // Task to wait for a specific number of 25 MHz cycles (DUT internal clock)
    // The DUT toggles clk_25 on every posedge of clk_50.
    // We can detect clk_25 edges by monitoring hc changes or by modeling it.
    // Since we don't have direct access to clk_25, we'll use a behavioral model:
    // The DUT's hc increments on posedge of clk_25, which occurs every 2 clk_50 cycles.
    // We'll wait for hc to change to detect 25 MHz cycles.
    // However, we need to track vc. We'll monitor VGA_VS and hc indirectly.
    // Better approach: We'll model the expected vc based on time and known DUT behavior.
    // But to be robust, we'll drive the DUT and sample VGA_VS at appropriate times.

    // Since we cannot directly observe hc and vc, we must infer vc from VGA_VS behavior
    // and the known timing. We'll track the expected vc by counting 25 MHz cycles
    // after reset.

    // Internal model of DUT state
    integer model_hc;
    integer model_vc;
    reg    model_clk_25;
    reg    prev_clk_50;

    // Initialize model
    initial begin
        model_hc = 0;
        model_vc = 0;
        model_clk_25 = 0;
        prev_clk_50 = 0;
    end

    // Model clk_25 generation (same as DUT: toggle on posedge clk_50)
    always @(posedge clk_50) begin
        model_clk_25 <= ~model_clk_25;
    end

    // Model hc and vc counters based on clk_25
    always @(posedge model_clk_25 or negedge reset_n) begin
        if (!reset_n) begin
            model_hc <= 0;
            model_vc <= 0;
        end else begin
            if (model_hc == H_TOTAL - 1) begin
                model_hc <= 0;
                // vsenable is high when hc reaches end of line (simplified)
                if (model_vc == V_TOTAL - 1)
                    model_vc <= 0;
                else
                    model_vc <= model_vc + 1;
            end else begin
                model_hc <= model_hc + 1;
            end
        end
    end

    // Test variables
    integer test_vc;
    integer cycle_count;
    reg    vs_expected;
    reg    error_found;

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50 = 0;
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        error_found = 0;

        // Apply reset
        repeat(10) @(posedge clk_50);
        reset_n = 1;
        @(posedge clk_50);

        // Wait for DUT to stabilize and start normal operation
        // We need to wait until we can observe VGA_VS transitions
        // Let's wait for a few 25 MHz cycles
        repeat(100) @(posedge model_clk_25);

        // Now we'll monitor VGA_VS over a full frame to verify all regions
        $display("Starting VGA_VS timing verification...");

        // We'll sample VGA_VS at the posedge of clk_25 (model) to avoid races
        // Actually, we should sample just after the DUT updates its outputs.
        // The DUT updates VGA_VS on posedge clk_25. We'll sample on negedge of model_clk_25
        // to ensure outputs are stable.

        // Wait for the start of a new frame (vc = 0)
        // We'll detect this by observing VGA_VS going high after sync pulse
        // But easier: we'll just wait for model_vc to become 0
        while (model_vc != 0) begin
            @(negedge model_clk_25);
        end

        // Now model_vc is 0, we are at the start of visible region
        $display("Frame start detected at model_vc = %0d", model_vc);

        // Test visible region: vc from 0 to 479
        $display("Testing visible region (vc 0 to 479)...");
        for (test_vc = 0; test_vc < 480; test_vc = test_vc + 1) begin
            @(negedge model_clk_25);
            vs_expected = expected_vs(model_vc);
            if (VGA_VS !== vs_expected) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Visible region: vc=%0d, expected VGA_VS=%b, got %b",
                       model_vc, vs_expected, VGA_VS);
            end
            // Check that we are at the expected vc
            if (model_vc != test_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Model vc mismatch: expected %0d, got %0d",
                       test_vc, model_vc);
            end
        end

        // Test front porch: vc from 480 to 490
        $display("Testing front porch (vc 480 to 490)...");
        for (test_vc = 480; test_vc < 491; test_vc = test_vc + 1) begin
            @(negedge model_clk_25);
            vs_expected = expected_vs(model_vc);
            if (VGA_VS !== vs_expected) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Front porch: vc=%0d, expected VGA_VS=%b, got %b",
                       model_vc, vs_expected, VGA_VS);
            end
            if (model_vc != test_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Model vc mismatch: expected %0d, got %0d",
                       test_vc, model_vc);
            end
        end

        // Test sync pulse: vc from 491 to 492
        $display("Testing sync pulse (vc 491 to 492)...");
        for (test_vc = 491; test_vc < 493; test_vc = test_vc + 1) begin
            @(negedge model_clk_25);
            vs_expected = expected_vs(model_vc);
            if (VGA_VS !== vs_expected) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Sync pulse: vc=%0d, expected VGA_VS=%b, got %b",
                       model_vc, vs_expected, VGA_VS);
            end
            if (model_vc != test_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Model vc mismatch: expected %0d, got %0d",
                       test_vc, model_vc);
            end
        end

        // Test back porch: vc from 493 to 523
        $display("Testing back porch (vc 493 to 523)...");
        for (test_vc = 493; test_vc < 524; test_vc = test_vc + 1) begin
            @(negedge model_clk_25);
            vs_expected = expected_vs(model_vc);
            if (VGA_VS !== vs_expected) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Back porch: vc=%0d, expected VGA_VS=%b, got %b",
                       model_vc, vs_expected, VGA_VS);
            end
            if (model_vc != test_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Model vc mismatch: expected %0d, got %0d",
                       test_vc, model_vc);
            end
        end

        // Test frame end: vc should reset to 0 after 523
        $display("Testing frame end (vc 523 -> 0)...");
        // At this point, model_vc should be 523 (last back porch count)
        if (model_vc != 523) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=523 before frame reset, got %0d", model_vc);
        end
        // Check VGA_VS at vc=523 (should be high, back porch)
        vs_expected = expected_vs(523);
        if (VGA_VS !== vs_expected) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Last back porch count vc=523: expected VGA_VS=%b, got %b",
                   vs_expected, VGA_VS);
        end

        // Now wait for the next clk_25 cycle where vc should become 0
        @(negedge model_clk_25);
        if (model_vc != 0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame end: vc did not reset to 0, got %0d", model_vc);
        end
        // Check VGA_VS at vc=0 (should be high, visible region)
        vs_expected = expected_vs(0);
        if (VGA_VS !== vs_expected) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] After frame reset vc=0: expected VGA_VS=%b, got %b",
                   vs_expected, VGA_VS);
        end

        // Additional corner case: Verify that VGA_VS is low exactly during sync pulse
        // and high otherwise over multiple frames
        $display("Testing over multiple frames for consistency...");
        repeat(2) begin
            // Wait for next frame start
            while (model_vc != 0) begin
                @(negedge model_clk_25);
            end
            // Check entire frame
            for (test_vc = 0; test_vc < 524; test_vc = test_vc + 1) begin
                @(negedge model_clk_25);
                vs_expected = expected_vs(model_vc);
                if (VGA_VS !== vs_expected) begin
                    $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Multi-frame check: vc=%0d, expected VGA_VS=%b, got %b",
                           model_vc, vs_expected, VGA_VS);
                end
            end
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
