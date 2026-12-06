module tb_REQ_VISIBLE_REGION_DETECTION;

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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Internal DUT state access via hierarchical paths
    wire        clk_25_dut = dut.clk_25;
    wire [9:0]  hc_dut     = dut.hc;
    wire [9:0]  vc_dut     = dut.vc;
    wire        vidon_dut  = dut.vidon;

    // Timeout counter for wait loops
    integer timeout_count;

    // Task to apply reset
    task apply_reset;
        begin
            reset_n = 1'b0;
            repeat(8) @(posedge clk_50);
            reset_n = 1'b1;
            repeat(8) @(posedge clk_50);
        end
    endtask

    // Task to wait for a specific hc,vc position
    // Samples on posedge clk_25 to align with DUT state updates
    task wait_for_position;
        input [9:0] target_hc;
        input [9:0] target_vc;
        begin
            timeout_count = 0;
            while (!(hc_dut == target_hc && vc_dut == target_vc)) begin
                @(posedge clk_25_dut);
                timeout_count = timeout_count + 1;
                if (timeout_count > 2000000) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for position (hc=%0d, vc=%0d). Current (hc=%0d, vc=%0d)",
                           target_hc, target_vc, hc_dut, vc_dut);
                end
            end
        end
    endtask

    // Task to advance N clk_25 cycles
    task advance_clk25;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge clk_25_dut);
            end
        end
    endtask

    // Task to check vidon and report failure if mismatch
    task check_vidon;
        input expected;
        input [1024*8:1] context;
        begin
            if (vidon_dut !== expected) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be %0d at %0s (hc=%0d, vc=%0d), got %0d",
                       expected, context, hc_dut, vc_dut, vidon_dut);
            end
        end
    endtask

    // ================================================
    // Test procedure
    // ================================================
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Apply reset
        apply_reset;

        // Wait for a few clk_25 cycles after reset to stabilize
        advance_clk25(4);

        // Check initial visible region (hc=0, vc=0)
        check_vidon(1'b1, "initial position (0,0)");

        // Test visible region corners
        // (639, 0) - last visible horizontal, first line
        wait_for_position(10'd639, 10'd0);
        check_vidon(1'b1, "corner (639,0)");

        // (0, 479) - first visible horizontal, last visible vertical
        wait_for_position(10'd0, 10'd479);
        check_vidon(1'b1, "corner (0,479)");

        // (639, 479) - last visible pixel
        wait_for_position(10'd639, 10'd479);
        check_vidon(1'b1, "corner (639,479)");

        // Test non-visible region: hc >= 640
        wait_for_position(10'd640, 10'd0);
        check_vidon(1'b0, "non-visible (640,0)");

        // Test non-visible region: vc >= 480
        wait_for_position(10'd0, 10'd480);
        check_vidon(1'b0, "non-visible (0,480)");

        // Test non-visible region: both hc>=640 and vc>=480
        wait_for_position(10'd640, 10'd480);
        check_vidon(1'b0, "non-visible (640,480)");

        // Test non-visible positions in horizontal blanking
        wait_for_position(10'd799, 10'd0);
        check_vidon(1'b0, "non-visible (799,0)");

        // Test non-visible positions in vertical blanking
        wait_for_position(10'd0, 10'd524);
        check_vidon(1'b0, "non-visible (0,524)");

        // Test transition from visible to non-visible at hc boundary
        wait_for_position(10'd639, 10'd100);
        check_vidon(1'b1, "before hc transition (639,100)");
        advance_clk25(1);
        check_vidon(1'b0, "after hc transition to (640,100)");

        // Test transition from visible to non-visible at vc boundary
        wait_for_position(10'd100, 10'd479);
        check_vidon(1'b1, "before vc transition (100,479)");
        wait_for_position(10'd100, 10'd480);
        check_vidon(1'b0, "after vc transition to (100,480)");

        // Test that vidon stays 0 throughout non-visible region
        wait_for_position(10'd700, 10'd200);
        check_vidon(1'b0, "non-visible (700,200)");

        wait_for_position(10'd300, 10'd500);
        check_vidon(1'b0, "non-visible (300,500)");

        // Test that vidon returns to 1 at start of next frame
        wait_for_position(10'd0, 10'd0);
        check_vidon(1'b1, "start of new frame (0,0)");

        // All checks passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

endmodule
