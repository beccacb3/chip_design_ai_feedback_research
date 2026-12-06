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
    // The DUT uses clk_25 internally (clk_50 divided by 2)
    // One clk_25 cycle = two clk_50 cycles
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

    // Task to advance to a specific hc,vc position
    // We advance by toggling clk_50 and letting DUT counters run
    task automatic advance_to_position;
        input integer target_hc;
        input integer target_vc;
        integer timeout;
        integer current_hc;
        integer current_vc;
        reg done;
        begin
            timeout = 0;
            done = 1'b0;
            // Wait until we reach the target position or timeout
            while (!done && timeout < 2000000) begin
                // Sample hc and vc from DUT hierarchy
                current_hc = dut.hc;
                current_vc = dut.vc;
                if (current_hc == target_hc && current_vc == target_vc)
                    done = 1'b1;
                else begin
                    @(posedge clk_50);
                    timeout = timeout + 1;
                end
            end
            if (timeout >= 2000000) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for hc=%0d, vc=%0d", target_hc, target_vc);
            end
        end
    endtask

    // Check vidon at current position
    task automatic check_vidon;
        input integer hc_val;
        input integer vc_val;
        input logic   expected;
        logic actual;
        begin
            // Sample after a small delay to allow combinational logic to settle
            @(negedge clk_50);
            actual = dut.vidon;
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d, vc=%0d: vidon=%b, expected=%b",
                       hc_val, vc_val, actual, expected);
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

        // Apply reset
        apply_reset();

        // Wait a few cycles for stability
        wait_25mhz_cycles(10);

        $display("INFO: Starting REQ_VISIBLE_REGION_DETECTION tests...");

        // =============================================
        // Test 1: Visible region (hc < 640 && vc < 480)
        // =============================================
        $display("INFO: Test 1 - Checking visible region...");

        // Check several points within visible region
        // Point (0,0) - top-left corner
        advance_to_position(0, 0);
        check_vidon(0, 0, 1'b1);

        // Point (320, 240) - center of visible area
        advance_to_position(320, 240);
        check_vidon(320, 240, 1'b1);

        // Point (639, 0) - right edge, still visible
        advance_to_position(639, 0);
        check_vidon(639, 0, 1'b1);

        // Point (0, 479) - bottom edge, still visible
        advance_to_position(0, 479);
        check_vidon(0, 479, 1'b1);

        // Point (639, 479) - bottom-right corner, still visible
        advance_to_position(639, 479);
        check_vidon(639, 479, 1'b1);

        // Point (100, 100) - arbitrary visible point
        advance_to_position(100, 100);
        check_vidon(100, 100, 1'b1);

        $display("INFO: Test 1 PASSED - Visible region checks passed.");

        // =============================================
        // Test 2: Non-visible region (hc >= 640 || vc >= 480)
        // =============================================
        $display("INFO: Test 2 - Checking non-visible region...");

        // Check hc >= 640 boundary
        // Point (640, 0) - first horizontal non-visible
        advance_to_position(640, 0);
        check_vidon(640, 0, 1'b0);

        // Point (640, 100) - horizontal non-visible, vertical visible
        advance_to_position(640, 100);
        check_vidon(640, 100, 1'b0);

        // Point (700, 200) - well into horizontal non-visible
        advance_to_position(700, 200);
        check_vidon(700, 200, 1'b0);

        // Check vc >= 480 boundary
        // Point (0, 480) - first vertical non-visible
        advance_to_position(0, 480);
        check_vidon(0, 480, 1'b0);

        // Point (100, 480) - vertical non-visible, horizontal visible
        advance_to_position(100, 480);
        check_vidon(100, 480, 1'b0);

        // Point (300, 500) - well into vertical non-visible
        advance_to_position(300, 500);
        check_vidon(300, 500, 1'b0);

        // Check both hc >= 640 and vc >= 480
        // Point (640, 480) - both non-visible
        advance_to_position(640, 480);
        check_vidon(640, 480, 1'b0);

        // Point (700, 500) - both well into non-visible
        advance_to_position(700, 500);
        check_vidon(700, 500, 1'b0);

        // Check some extreme values
        // Point (799, 524) - near end of frame (typical VGA 800x525 total)
        advance_to_position(799, 524);
        check_vidon(799, 524, 1'b0);

        $display("INFO: Test 2 PASSED - Non-visible region checks passed.");

        // =============================================
        // Test 3: Boundary transitions
        // =============================================
        $display("INFO: Test 3 - Checking boundary transitions...");

        // Check transition from visible to non-visible at hc=639->640
        advance_to_position(639, 100);
        check_vidon(639, 100, 1'b1);
        // Advance one clk_25 cycle to hc=640
        wait_25mhz_cycles(1);
        check_vidon(640, 100, 1'b0);

        // Check transition from visible to non-visible at vc=479->480
        advance_to_position(100, 479);
        check_vidon(100, 479, 1'b1);
        // Advance to vc=480
        advance_to_position(100, 480);
        check_vidon(100, 480, 1'b0);

        // Check transition from non-visible to visible at start of frame
        // After reset, we should be at (0,0) which is visible
        apply_reset();
        wait_25mhz_cycles(5);
        // Should be at or near (0,0)
        if (dut.hc < 640 && dut.vc < 480) begin
            if (dut.vidon !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] After reset, in visible region but vidon=%b", dut.vidon);
            end
        end

        $display("INFO: Test 3 PASSED - Boundary transition checks passed.");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

endmodule
