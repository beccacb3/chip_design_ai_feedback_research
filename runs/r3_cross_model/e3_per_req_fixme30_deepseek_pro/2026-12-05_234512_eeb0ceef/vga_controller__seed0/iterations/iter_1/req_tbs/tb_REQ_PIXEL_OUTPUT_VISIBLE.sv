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

    // Model signals
    reg        clk_25_model;
    reg [9:0]  hc_model;
    reg [9:0]  vc_model;
    reg        vsenable_model;
    reg        vidon_model;
    reg        in_test_pattern_model;

    // VGA timing constants (standard 640x480@60Hz)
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

    // Generate clk_25_model from clk_50
    initial clk_25_model = 0;
    always @(posedge clk_50) begin
        clk_25_model <= ~clk_25_model;
    end

    // Model counters on posedge clk_25_model
    always @(posedge clk_25_model or negedge reset_n) begin
        if (!reset_n) begin
            hc_model <= 0;
            vc_model <= 0;
            vsenable_model <= 0;
        end else begin
            // hc counter
            if (hc_model == H_TOTAL - 1) begin
                hc_model <= 0;
                vsenable_model <= 1;
            end else begin
                hc_model <= hc_model + 1;
                vsenable_model <= 0;
            end

            // vc counter
            if (vsenable_model) begin
                if (vc_model == V_TOTAL - 1) begin
                    vc_model <= 0;
                end else begin
                    vc_model <= vc_model + 1;
                end
            end
        end
    end

    // vidon and test pattern area flags
    always @(*) begin
        vidon_model = (hc_model < H_VISIBLE) && (vc_model < V_VISIBLE);
        in_test_pattern_model = (hc_model < TP_H_MAX) && (vc_model < TP_V_MAX);
    end

    // Task to wait for a specific hc, vc position
    task automatic wait_for_position;
        input integer h_target;
        input integer v_target;
        reg done;
        begin
            done = 0;
            while (!done) begin
                @(posedge clk_25_model);
                if (hc_model == h_target && vc_model == v_target) begin
                    done = 1;
                end
            end
            // Allow DUT outputs to settle after the clock edge
            #1;
        end
    endtask

    // Task to wait for N clk_25 cycles
    task automatic wait_clk25;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_25_model);
            end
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

    // Main test sequence
    initial begin
        // Initialize
        clk_50 = 0;
        reset_n = 0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;
        errors = 0;

        // Apply reset
        #100;
        reset_n = 1;
        #100;

        // Wait for a few cycles to stabilize
        wait_clk25(10);

        $display("INFO: Starting REQ_PIXEL_OUTPUT_VISIBLE tests...");

        // Test 1: Check that RGB outputs are zero outside visible region (vidon=0)
        $display("INFO: Test 1 - RGB outputs outside visible region");
        wait_for_position(700, 0);
        if (vidon_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: vidon should be 0 at hc=700, vc=0");
        end
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 outside visible region. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Test 1 PASSED");

        // Test 2: Check that RGB outputs are zero in visible region but outside test pattern area
        $display("INFO: Test 2 - RGB outputs in visible but outside test pattern area");
        wait_for_position(500, 0);
        if (vidon_model !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: vidon should be 1 at hc=500, vc=0");
        end
        if (in_test_pattern_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: in_test_pattern should be 0 at hc=500, vc=0");
        end
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (500,0)");
        end
        $display("INFO: Test 2 PASSED");

        // Test 3: Check RGB outputs inside test pattern area
        $display("INFO: Test 3 - RGB outputs inside test pattern area");

        // Wait for frame start (0,0)
        wait_for_position(0, 0);
        if (vidon_model !== 1'b1 || in_test_pattern_model !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be in test pattern at (0,0)");
        end
        R00 = VGA_R;
        G00 = VGA_G;
        B00 = VGA_B;
        $display("INFO: RGB at (0,0): R=%h G=%h B=%h", R00, G00, B00);

        // Wait for (100,50)
        wait_for_position(100, 50);
        if (vidon_model !== 1'b1 || in_test_pattern_model !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be in test pattern at (100,50)");
        end
        R100_50 = VGA_R;
        G100_50 = VGA_G;
        B100_50 = VGA_B;
        $display("INFO: RGB at (100,50): R=%h G=%h B=%h", R100_50, G100_50, B100_50);

        // Wait for (479,399)
        wait_for_position(479, 399);
        if (vidon_model !== 1'b1 || in_test_pattern_model !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be in test pattern at (479,399)");
        end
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
        wait_for_position(0, 0);
        if (VGA_R !== R00 || VGA_G !== G00 || VGA_B !== B00) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB at (0,0) inconsistent across frames. First: R=%h G=%h B=%h, Second: R=%h G=%h B=%h",
                   R00, G00, B00, VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Consistency check at (0,0) PASSED");

        // Test 4: Boundary check at hc=480 (horizontal edge of test pattern)
        $display("INFO: Test 4 - Boundary check at hc=480");
        wait_for_position(479, 399);
        R479_399 = VGA_R;
        G479_399 = VGA_G;
        B479_399 = VGA_B;
        wait_for_position(480, 399);
        if (vidon_model !== 1'b1 || in_test_pattern_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be outside test pattern at (480,399)");
        end
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (480,399)");
        end
        $display("INFO: Boundary check at hc=480 PASSED");

        // Test 5: Boundary check at vc=400 (vertical edge of test pattern)
        $display("INFO: Test 5 - Boundary check at vc=400");
        wait_for_position(100, 399);
        if (in_test_pattern_model !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be inside test pattern at (100,399)");
        end
        wait_for_position(100, 400);
        if (vidon_model !== 1'b1 || in_test_pattern_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: should be outside test pattern at (100,400)");
        end
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X at (100,400)");
        end
        $display("INFO: Boundary check at vc=400 PASSED");

        // Test 6: Vertical blanking check
        $display("INFO: Test 6 - Vertical blanking check");
        wait_for_position(100, 490);
        if (vidon_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: vidon should be 0 at vc=490");
        end
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during vertical blanking. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Vertical blanking check PASSED");

        // Test 7: Horizontal blanking check
        $display("INFO: Test 7 - Horizontal blanking check");
        wait_for_position(650, 100);
        if (vidon_model !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Model error: vidon should be 0 at hc=650");
        end
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during horizontal blanking. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        $display("INFO: Horizontal blanking check PASSED");

        // Test 8: Input influence on RGB outputs
        $display("INFO: Test 8 - Input influence on RGB outputs");
        wait_for_position(200, 200);
        R_def = VGA_R;
        G_def = VGA_G;
        B_def = VGA_B;

        // Change SW
        SW = 9'h1FF;
        wait_for_position(200, 200);
        // SW may or may not affect vid_data; we just verify no X
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X after SW change");
        end

        // Change pixel
        pixel = 3'h7;
        wait_for_position(200, 200);
        if (VGA_R === 4'hx || VGA_G === 4'hx || VGA_B === 4'hx) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs have X after pixel change");
        end

        // Change read_data
        read_data = 3'h7;
        wait_for_position(200, 200);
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
                wait_for_position(x, y);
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
        #100;
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be 0 during reset. Got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        reset_n = 1;
        #100;
        $display("INFO: Test 10 PASSED");

        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Timeout: simulation did not complete in time.");
    end

endmodule
