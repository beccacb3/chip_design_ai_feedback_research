module tb_REQ_PIXEL_OUTPUT_VISIBLE;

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

    // VGA timing constants (standard 640x480@60Hz)
    // Each clk_25 cycle = 2 clk_50 cycles = 40 ns
    localparam H_VISIBLE    = 640;
    localparam H_FRONT      = 16;
    localparam H_SYNC       = 96;
    localparam H_BACK       = 48;
    localparam H_TOTAL      = H_VISIBLE + H_FRONT + H_SYNC + H_BACK; // 800

    localparam V_VISIBLE    = 480;
    localparam V_FRONT      = 10;
    localparam V_SYNC       = 2;
    localparam V_BACK       = 33;
    localparam V_TOTAL      = V_VISIBLE + V_FRONT + V_SYNC + V_BACK; // 525

    // Test pattern area
    localparam TP_H_MAX     = 480;
    localparam TP_V_MAX     = 400;

    // Total clk_50 cycles per frame = H_TOTAL * V_TOTAL * 2
    localparam integer CLK50_PER_FRAME = H_TOTAL * V_TOTAL * 2;

    // Task: wait for N clk_50 cycles
    task automatic wait_clk50;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_50);
            end
        end
    endtask

    // Task: wait until we are at a specific (hc, vc) position
    // by counting clk_50 cycles from the start of a frame.
    // We detect frame start by monitoring VGA_VS falling edge
    // (end of vsync pulse) or by counting from reset.
    // Strategy: after reset, wait for first VGA_VS negedge to
    // synchronize, then count cycles.
    task automatic wait_for_position;
        input integer h_target;
        input integer v_target;
        reg          synced;
        integer      cycle_count;
        integer      target_cycle;
        begin
            // Wait for a VGA_VS falling edge to sync to frame start
            synced = 0;
            while (!synced) begin
                @(posedge clk_50);
                // Detect falling edge on VGA_VS (end of vsync = start of frame)
                // VGA_VS is active low during sync pulse
                // We look for VGA_VS transitioning from 0 to 1 (end of vsync)
                // Actually, frame starts after vsync ends. Let's detect
                // VGA_VS rising edge (0->1) which marks end of vertical sync.
                // But we need to sample carefully.
            end
        end
    endtask

    // Better approach: count clk_50 cycles from a known reference.
    // After reset, the DUT initializes hc=0, vc=0 at the first clk_25 edge.
    // We can count clk_50 cycles from reset release to track position.
    // Each clk_25 cycle = 2 clk_50 cycles.
    // hc increments every 2 clk_50 cycles.
    // vc increments every H_TOTAL * 2 clk_50 cycles.

    // Task: wait until a specific (hc, vc) by counting from reset
    task automatic wait_for_position_from_reset;
        input integer h_target;
        input integer v_target;
        integer      total_clk25;
        integer      total_clk50;
        integer      i;
        begin
            // Calculate total clk_25 cycles to reach (h_target, v_target)
            total_clk25 = v_target * H_TOTAL + h_target;
            total_clk50 = total_clk25 * 2;
            // We need to account for the fact that after reset,
            // the first clk_25 edge may occur 0 or 1 clk_50 cycles later.
            // To be safe, we add a small margin and then fine-tune.
            // Actually, we'll just count from a known sync point.
        end
    endtask

    // Most reliable: use VGA_VS and VGA_HS to detect frame/line boundaries
    // and count from there.

    // Detect falling edge on a signal
    function automatic logic detect_falling_edge;
        input logic sig;
        input logic prev_sig;
        begin
            detect_falling_edge = (prev_sig == 1'b1) && (sig == 1'b0);
        end
    endfunction

    // Detect rising edge on a signal
    function automatic logic detect_rising_edge;
        input logic sig;
        input logic prev_sig;
        begin
            detect_rising_edge = (prev_sig == 1'b0) && (sig == 1'b1);
        end
    endfunction

    // Task: wait for a specific (hc, vc) position using sync signals
    task automatic wait_for_position_sync;
        input integer h_target;
        input integer v_target;
        reg          prev_vs;
        reg          prev_hs;
        integer      line_count;
        integer      pixel_count;
        integer      clk25_count;
        reg          done;
        begin
            // First, wait for the start of a frame.
            // VGA_VS is active low during vertical sync (2 lines = 1600 clk_25).
            // Frame starts after vertical back porch.
            // We'll detect VGA_VS rising edge (end of vsync pulse) and then
            // count V_BACK lines to reach vc=0.
            // Actually, let's just wait for VGA_VS to be high (not in vsync)
            // and then count lines using VGA_HS.

            // Wait until we are not in vertical sync
            while (VGA_VS == 1'b0) begin
                @(posedge clk_50);
            end

            // Now wait for VGA_VS falling edge to detect start of vsync
            // Then wait for rising edge to detect end of vsync
            // After vsync ends, vc = 0 after V_BACK lines.

            // Simpler: detect VGA_VS rising edge (end of vsync)
            prev_vs = VGA_VS;
            while (1) begin
                @(posedge clk_50);
                if (detect_rising_edge(VGA_VS, prev_vs)) begin
                    // End of vsync detected.
                    // Now we are at the beginning of vertical back porch.
                    // vc will be 0 after V_BACK lines.
                    break;
                end
                prev_vs = VGA_VS;
            end

            // Now count lines using VGA_HS falling edges
            // VGA_HS is active low during horizontal sync.
            // Each falling edge of VGA_HS marks the end of a line.
            line_count = 0;
            prev_hs = VGA_HS;
            while (line_count < (V_BACK + v_target)) begin
                @(posedge clk_50);
                if (detect_falling_edge(VGA_HS, prev_hs)) begin
                    line_count = line_count + 1;
                end
                prev_hs = VGA_HS;
            end

            // Now we are at the start of the target line (hc=0).
            // Count h_target pixels using clk_50 cycles (2 per pixel).
            // Actually, after HS falling edge, hc resets to 0 after H_BACK pixels.
            // Wait for H_BACK + h_target pixels.
            // Each pixel = 2 clk_50 cycles.
            clk25_count = 0;
            while (clk25_count < (H_BACK + h_target)) begin
                @(posedge clk_50);
                // Count every 2 clk_50 cycles as one clk_25 cycle
                // We'll use a toggle to track clk_25 edges
                clk25_count = clk25_count + 1;
            end

            // Now we should be at (h_target, v_target)
            // Add a small delay for output settling
            #1;
        end
    endtask

    // Variables for checking
    reg [3:0]  R00, G00, B00;
    reg [3:0]  R100_50, G100_50, B100_50;
    reg [3:0]  R479_399, G479_399, B479_399;
    reg [3:0]  R_def, G_def, B_def;
    reg [3:0]  min_R, max_R, min_G, max_G, min_B, max_B;
    integer    x, y;
    integer    errors;
    integer    i;

    // Main test sequence
    initial begin
        // Initialize
        clk_50 = 0;
        reset_n = 0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;
        errors = 0;

        // Apply reset for sufficient time
        repeat (20) @(posedge clk_50);
        reset_n = 1;
        // Wait for DUT to stabilize after reset
        repeat (100) @(posedge clk_50);

        $display("INFO: Starting REQ_PIXEL_OUTPUT_VISIBLE tests...");

        // Test 1: Check that RGB outputs are zero outside visible region (vidon=0)
        // We'll check during horizontal blanking (hc > 639)
        $display("INFO: Test 1 - RGB outputs outside visible region");
        // Wait for a position in horizontal blanking area
        // Use sync-based positioning
        wait_for_position_sync(700, 10);
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 outside visible region. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Test 1 PASSED");

        // Test 2: Check that RGB outputs are zero in visible region but outside test pattern area
        $display("INFO: Test 2 - RGB outputs in visible but outside test pattern area");
        wait_for_position_sync(500, 10);
        // At (500,10), we are in visible region (hc<640, vc<480) but outside test pattern (hc>=480)
        // The spec says RGB outputs are driven from vid_data when vidon=1 and in test pattern area.
        // Outside test pattern but in visible, behavior is not explicitly specified for RGB.
        // We just check that outputs are not X.
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (500,10)");
        end
        $display("INFO: Test 2 PASSED");

        // Test 3: Check RGB outputs inside test pattern area
        $display("INFO: Test 3 - RGB outputs inside test pattern area");

        // Sample at (0,0)
        wait_for_position_sync(0, 0);
        R00 = VGA_R;
        G00 = VGA_G;
        B00 = VGA_B;
        $display("INFO: RGB at (0,0): R=%h G=%h B=%h", R00, G00, B00);

        // Sample at (100,50)
        wait_for_position_sync(100, 50);
        R100_50 = VGA_R;
        G100_50 = VGA_G;
        B100_50 = VGA_B;
        $display("INFO: RGB at (100,50): R=%h G=%h B=%h", R100_50, G100_50, B100_50);

        // Sample at (479,399)
        wait_for_position_sync(479, 399);
        R479_399 = VGA_R;
        G479_399 = VGA_G;
        B479_399 = VGA_B;
        $display("INFO: RGB at (479,399): R=%h G=%h B=%h", R479_399, G479_399, B479_399);

        // Check that RGB outputs are not all zero (they should be driven by vid_data)
        if (R00 == 4'h0 && G00 == 4'h0 && B00 == 4'h0 &&
            R100_50 == 4'h0 && G100_50 == 4'h0 && B100_50 == 4'h0 &&
            R479_399 == 4'h0 && G479_399 == 4'h0 && B479_399 == 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs are all zero in test pattern area. Expected vid_data driven values.");
        end

        // Check consistency across frames: sample (0,0) again in next frame
        wait_for_position_sync(0, 0);
        if (VGA_R !== R00 || VGA_G !== G00 || VGA_B !== B00) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB at (0,0) inconsistent across frames. First: R=%h G=%h B=%h, Second: R=%h G=%h B=%h",
                   R00, G00, B00, VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Consistency check at (0,0) PASSED");

        // Test 4: Boundary check at hc=480 (horizontal edge of test pattern)
        $display("INFO: Test 4 - Boundary check at hc=480");
        wait_for_position_sync(479, 399);
        R479_399 = VGA_R;
        G479_399 = VGA_G;
        B479_399 = VGA_B;
        wait_for_position_sync(480, 399);
        // At (480,399), we are outside test pattern area (hc=480, not <480)
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (480,399)");
        end
        $display("INFO: Boundary check at hc=480 PASSED");

        // Test 5: Boundary check at vc=400 (vertical edge of test pattern)
        $display("INFO: Test 5 - Boundary check at vc=400");
        wait_for_position_sync(100, 399);
        // At (100,399), we are inside test pattern area
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (100,399)");
        end
        wait_for_position_sync(100, 400);
        // At (100,400), we are outside test pattern area (vc=400, not <400)
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (100,400)");
        end
        $display("INFO: Boundary check at vc=400 PASSED");

        // Test 6: Vertical blanking check
        $display("INFO: Test 6 - Vertical blanking check");
        wait_for_position_sync(100, 490);
        // At vc=490, we are outside visible region (vc >= 480)
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during vertical blanking. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Vertical blanking check PASSED");

        // Test 7: Horizontal blanking check
        $display("INFO: Test 7 - Horizontal blanking check");
        wait_for_position_sync(650, 100);
        // At hc=650, we are outside visible region (hc >= 640)
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during horizontal blanking. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Horizontal blanking check PASSED");

        // Test 8: Input influence on RGB outputs
        $display("INFO: Test 8 - Input influence on RGB outputs");
        wait_for_position_sync(200, 200);
        R_def = VGA_R;
        G_def = VGA_G;
        B_def = VGA_B;

        // Change SW
        SW = 9'h1FF;
        wait_for_position_sync(200, 200);
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X after SW change");
        end

        // Change pixel
        pixel = 3'h7;
        wait_for_position_sync(200, 200);
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X after pixel change");
        end

        // Change read_data
        read_data = 3'h7;
        wait_for_position_sync(200, 200);
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X after read_data change");
        end
        $display("INFO: Test 8 PASSED");

        // Test 9: Bit toggling check across test pattern area
        $display("INFO: Test 9 - Bit toggling check");
        min_R = 4'hF; max_R = 4'h0;
        min_G = 4'hF; max_G = 4'h0;
        min_B = 4'hF; max_B = 4'h0;

        for (y = 0; y < 400; y = y + 40) begin
            for (x = 0; x < 480; x = x + 40) begin
                wait_for_position_sync(x, y);
                if (VGA_R < min_R) min_R = VGA_R;
                if (VGA_R > max_R) max_R = VGA_R;
                if (VGA_G < min_G) min_G = VGA_G;
                if (VGA_G > max_G) max_G = VGA_G;
                if (VGA_B < min_B) min_B = VGA_B;
                if (VGA_B > max_B) max_B = VGA_B;
            end
        end

        $display("INFO: R range: %h to %h", min_R, max_R);
        $display("INFO: G range: %h to %h", min_G, max_G);
        $display("INFO: B range: %h to %h", min_B, max_B);

        if (min_R == max_R && min_G == max_G && min_B == max_B) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs show no variation across test pattern area.");
        end
        $display("INFO: Test 9 PASSED");

        // Test 10: Reset behavior
        $display("INFO: Test 10 - Reset behavior");
        reset_n = 0;
        repeat (20) @(posedge clk_50);
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during reset. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        reset_n = 1;
        repeat (20) @(posedge clk_50);
        $display("INFO: Test 10 PASSED");

        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Timeout watchdog - allow enough time for all tests
    // Each frame = 800*525*2 = 840,000 clk_50 cycles = 16.8 ms
    // We need multiple frames for all tests, so set timeout to 100 ms
    initial begin
        #100000000; // 100 ms
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Timeout: simulation did not complete in time.");
    end

endmodule
