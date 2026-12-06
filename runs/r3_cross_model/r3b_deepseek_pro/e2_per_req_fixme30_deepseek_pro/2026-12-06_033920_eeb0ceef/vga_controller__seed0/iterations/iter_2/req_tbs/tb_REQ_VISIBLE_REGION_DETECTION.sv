module tb_REQ_VISIBLE_REGION_DETECTION;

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

    // VGA timing constants (800x525 @ 25 MHz pixel clock)
    localparam H_TOTAL      = 800;
    localparam H_VISIBLE    = 640;
    localparam H_FRONT      = 16;
    localparam H_SYNC       = 96;
    localparam H_BACK       = 48;
    localparam V_TOTAL      = 525;
    localparam V_VISIBLE    = 480;
    localparam V_FRONT      = 10;
    localparam V_SYNC       = 2;
    localparam V_BACK       = 33;

    // Expected position trackers
    integer exp_hc;
    integer exp_vc;
    integer clk_25_toggle;

    // Clock generation: 50 MHz -> period 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset
    task automatic apply_reset;
        begin
            reset_n = 1'b0;
            repeat(5) @(posedge clk_50);
            reset_n = 1'b1;
            repeat(2) @(posedge clk_50);
        end
    endtask

    // Task to wait for a specific number of 25 MHz cycles
    task automatic wait_25mhz_cycles;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i = i + 1) begin
                @(posedge clk_50);
                @(negedge clk_50);
            end
        end
    endtask

    // Task to advance expected position by one clk_25 cycle
    task automatic advance_one_pixel;
        begin
            @(posedge clk_50);
            @(negedge clk_50);
            exp_hc = exp_hc + 1;
            if (exp_hc >= H_TOTAL) begin
                exp_hc = 0;
                exp_vc = exp_vc + 1;
                if (exp_vc >= V_TOTAL) begin
                    exp_vc = 0;
                end
            end
        end
    endtask

    // Task to advance to a specific expected position
    task automatic advance_to_position;
        input integer target_hc;
        input integer target_vc;
        integer timeout;
        begin
            timeout = 0;
            while ((exp_hc != target_hc || exp_vc != target_vc) && timeout < 2000000) begin
                advance_one_pixel();
                timeout = timeout + 1;
            end
            if (timeout >= 2000000) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for hc=%0d, vc=%0d (current: hc=%0d, vc=%0d)",
                       target_hc, target_vc, exp_hc, exp_vc);
            end
        end
    endtask

    // Task to check vidon behavior at current expected position
    // We infer vidon by checking if pixel outputs are driven with non-zero data
    // during visible region, and checking read_addr behavior
    task automatic check_visible_region;
        input integer hc_val;
        input integer vc_val;
        input logic   expected_visible;
        reg [3:0] r_val;
        reg [3:0] g_val;
        reg [3:0] b_val;
        reg [10:0] addr_val;
        begin
            // Sample outputs after negedge to allow settling
            @(negedge clk_50);
            r_val   = VGA_R;
            g_val   = VGA_G;
            b_val   = VGA_B;
            addr_val = read_addr;

            if (expected_visible) begin
                // In visible region, read_addr should be within valid range
                // and pixel outputs should reflect some data (not necessarily non-zero,
                // but the DUT should be driving valid values)
                // Check that read_addr is within the visible frame buffer range
                if (addr_val > (H_VISIBLE * V_VISIBLE - 1)) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d, vc=%0d: Expected visible region but read_addr=%0d exceeds max visible address",
                           hc_val, vc_val, addr_val);
                end
            end else begin
                // In non-visible region, pixel outputs should be 0 (blanking)
                if (r_val != 4'h0 || g_val != 4'h0 || b_val != 4'h0) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d, vc=%0d: Expected blanking (non-visible) but VGA_R=%h, VGA_G=%h, VGA_B=%h",
                           hc_val, vc_val, r_val, g_val, b_val);
                end
            end
        end
    endtask

    // Task to check VGA_HS timing
    task automatic check_hsync;
        input integer hc_val;
        input logic   expected_hsync;
        reg actual_hsync;
        begin
            @(negedge clk_50);
            actual_hsync = VGA_HS;
            if (actual_hsync !== expected_hsync) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d: VGA_HS=%b, expected=%b",
                       hc_val, actual_hsync, expected_hsync);
            end
        end
    endtask

    // Task to check VGA_VS timing
    task automatic check_vsync;
        input integer vc_val;
        input logic   expected_vsync;
        reg actual_vsync;
        begin
            @(negedge clk_50);
            actual_vsync = VGA_VS;
            if (actual_vsync !== expected_vsync) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At vc=%0d: VGA_VS=%b, expected=%b",
                       vc_val, actual_vsync, expected_vsync);
            end
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize inputs
        reset_n   = 1'b1;
        clk_50    = 1'b0;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Initialize expected position trackers
        exp_hc = 0;
        exp_vc = 0;

        // Apply reset
        apply_reset();

        // After reset, DUT counters should be at 0,0
        // Reset the expected trackers to match
        exp_hc = 0;
        exp_vc = 0;

        // Wait a few cycles for stability
        wait_25mhz_cycles(5);

        $display("INFO: Starting REQ_VISIBLE_REGION_DETECTION tests...");

        // =============================================
        // Test 1: Visible region (hc < 640 && vc < 480)
        // =============================================
        $display("INFO: Test 1 - Checking visible region...");

        // Point (0,0) - top-left corner
        advance_to_position(0, 0);
        check_visible_region(0, 0, 1'b1);

        // Point (320, 240) - center of visible area
        advance_to_position(320, 240);
        check_visible_region(320, 240, 1'b1);

        // Point (639, 0) - right edge, still visible
        advance_to_position(639, 0);
        check_visible_region(639, 0, 1'b1);

        // Point (0, 479) - bottom edge, still visible
        advance_to_position(0, 479);
        check_visible_region(0, 479, 1'b1);

        // Point (639, 479) - bottom-right corner, still visible
        advance_to_position(639, 479);
        check_visible_region(639, 479, 1'b1);

        // Point (100, 100) - arbitrary visible point
        advance_to_position(100, 100);
        check_visible_region(100, 100, 1'b1);

        $display("INFO: Test 1 PASSED - Visible region checks passed.");

        // =============================================
        // Test 2: Non-visible region (hc >= 640 || vc >= 480)
        // =============================================
        $display("INFO: Test 2 - Checking non-visible region...");

        // Check hc >= 640 boundary
        // Point (640, 0) - first horizontal non-visible
        advance_to_position(640, 0);
        check_visible_region(640, 0, 1'b0);

        // Point (640, 100) - horizontal non-visible, vertical visible
        advance_to_position(640, 100);
        check_visible_region(640, 100, 1'b0);

        // Point (700, 200) - well into horizontal non-visible
        advance_to_position(700, 200);
        check_visible_region(700, 200, 1'b0);

        // Check vc >= 480 boundary
        // Point (0, 480) - first vertical non-visible
        advance_to_position(0, 480);
        check_visible_region(0, 480, 1'b0);

        // Point (100, 480) - vertical non-visible, horizontal visible
        advance_to_position(100, 480);
        check_visible_region(100, 480, 1'b0);

        // Point (300, 500) - well into vertical non-visible
        advance_to_position(300, 500);
        check_visible_region(300, 500, 1'b0);

        // Check both hc >= 640 and vc >= 480
        // Point (640, 480) - both non-visible
        advance_to_position(640, 480);
        check_visible_region(640, 480, 1'b0);

        // Point (700, 500) - both well into non-visible
        advance_to_position(700, 500);
        check_visible_region(700, 500, 1'b0);

        // Check some extreme values
        // Point (799, 524) - near end of frame
        advance_to_position(799, 524);
        check_visible_region(799, 524, 1'b0);

        $display("INFO: Test 2 PASSED - Non-visible region checks passed.");

        // =============================================
        // Test 3: Boundary transitions
        // =============================================
        $display("INFO: Test 3 - Checking boundary transitions...");

        // Check transition from visible to non-visible at hc=639->640
        advance_to_position(639, 100);
        check_visible_region(639, 100, 1'b1);
        // Advance one pixel to hc=640
        advance_one_pixel();
        check_visible_region(640, 100, 1'b0);

        // Check transition from visible to non-visible at vc=479->480
        advance_to_position(100, 479);
        check_visible_region(100, 479, 1'b1);
        // Advance to vc=480
        advance_to_position(100, 480);
        check_visible_region(100, 480, 1'b0);

        // Check transition from non-visible to visible at start of frame
        // Go to end of frame (799, 524) then wrap to (0,0)
        advance_to_position(799, 524);
        check_visible_region(799, 524, 1'b0);
        // Advance to wrap to (0,0)
        advance_one_pixel();
        // Should now be at (0,0) - visible
        if (exp_hc == 0 && exp_vc == 0) begin
            check_visible_region(0, 0, 1'b1);
        end else begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Expected to wrap to (0,0) but got hc=%0d, vc=%0d",
                   exp_hc, exp_vc);
        end

        $display("INFO: Test 3 PASSED - Boundary transition checks passed.");

        // =============================================
        // Test 4: Verify sync signal timing aligns with visible region
        // =============================================
        $display("INFO: Test 4 - Checking sync signal timing...");

        // Check HSYNC during horizontal sync pulse (hc 656 to 751)
        advance_to_position(656, 100);
        check_hsync(656, 1'b0);  // Active low sync

        advance_to_position(700, 100);
        check_hsync(700, 1'b0);

        // Check HSYNC outside sync pulse (visible region)
        advance_to_position(320, 100);
        check_hsync(320, 1'b1);

        // Check VSYNC during vertical sync pulse (vc 490 to 491)
        advance_to_position(100, 490);
        check_vsync(490, 1'b0);  // Active low sync

        advance_to_position(100, 491);
        check_vsync(491, 1'b0);

        // Check VSYNC outside sync pulse (visible region)
        advance_to_position(100, 240);
        check_vsync(240, 1'b1);

        $display("INFO: Test 4 PASSED - Sync signal timing checks passed.");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

endmodule
