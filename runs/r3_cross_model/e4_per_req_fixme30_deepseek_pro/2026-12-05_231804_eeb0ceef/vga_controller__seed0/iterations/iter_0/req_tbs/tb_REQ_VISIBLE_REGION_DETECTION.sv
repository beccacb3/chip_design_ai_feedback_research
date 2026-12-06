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

    // Clock generation: 50 MHz -> period 20 ns
    always #10 clk_50 = ~clk_50;

    // Internal DUT signals we need to observe.
    // We access them via hierarchical paths.
    // According to the specification:
    //   clk_25 is a divided clock (25 MHz)
    //   hc is the horizontal counter
    //   vc is the vertical counter
    //   vidon is the visibility signal
    //   vsenable is the vertical counter enable
    //
    // We will use these to check vidon behavior.
    wire        clk_25   = dut.clk_25;
    wire [9:0]  hc       = dut.hc;
    wire [9:0]  vc       = dut.vc;
    wire        vidon    = dut.vidon;
    wire        vsenable = dut.vsenable;

    // Task to apply reset
    task automatic apply_reset();
        reset_n = 1'b0;
        SW      = 9'd0;
        pixel   = 3'd0;
        read_data = 3'd0;
        repeat(4) @(posedge clk_50);
        reset_n = 1'b1;
        @(posedge clk_50);
    endtask

    // Task to wait for a specific (hc, vc) coordinate.
    // We advance the 25 MHz clock by toggling clk_50 appropriately.
    // The DUT updates hc/vc on posedge clk_25, which is generated
    // from clk_50. We wait for the target state by monitoring
    // hc and vc after each clk_25 edge.
    task automatic wait_for_coordinate(input [9:0] target_hc, input [9:0] target_vc);
        // We wait until we see the target (hc, vc) after a clk_25 posedge.
        // To avoid infinite loops, we set a timeout.
        integer timeout;
        timeout = 0;
        while (!(hc == target_hc && vc == target_vc)) begin
            @(posedge clk_25);
            timeout = timeout + 1;
            if (timeout > 2000000) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for hc=%0d, vc=%0d", target_hc, target_vc);
            end
        end
    endtask

    // Task to check vidon at current coordinate
    task automatic check_vidon(input logic expected);
        if (vidon !== expected) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d, vc=%0d, vidon=%b, expected %b",
                   hc, vc, vidon, expected);
        end
    endtask

    // Main test sequence
    initial begin
        clk_50 = 1'b0;
        apply_reset();

        // Wait a few cycles for stability
        repeat(10) @(posedge clk_25);

        // ------------------------------------------------------------
        // Test visible region: hc < 640 and vc < 480
        // We sample several points inside the visible area.
        // ------------------------------------------------------------
        // (0,0)
        wait_for_coordinate(10'd0, 10'd0);
        check_vidon(1'b1);

        // (319, 239) - middle of visible area
        wait_for_coordinate(10'd319, 10'd239);
        check_vidon(1'b1);

        // (639, 0) - rightmost visible column, top row
        wait_for_coordinate(10'd639, 10'd0);
        check_vidon(1'b1);

        // (0, 479) - leftmost column, bottom visible row
        wait_for_coordinate(10'd0, 10'd479);
        check_vidon(1'b1);

        // (639, 479) - bottom-right corner of visible area
        wait_for_coordinate(10'd639, 10'd479);
        check_vidon(1'b1);

        // ------------------------------------------------------------
        // Test non-visible region: hc >= 640 or vc >= 480
        // We sample points just outside the visible boundaries.
        // ------------------------------------------------------------
        // hc = 640, vc = 0 (first non-visible column)
        wait_for_coordinate(10'd640, 10'd0);
        check_vidon(1'b0);

        // hc = 0, vc = 480 (first non-visible row)
        wait_for_coordinate(10'd0, 10'd480);
        check_vidon(1'b0);

        // hc = 640, vc = 480 (both outside)
        wait_for_coordinate(10'd640, 10'd480);
        check_vidon(1'b0);

        // hc = 799 (typical end of line for 800-pixel total), vc = 0
        wait_for_coordinate(10'd799, 10'd0);
        check_vidon(1'b0);

        // hc = 0, vc = 524 (typical end of frame for 525-line total)
        wait_for_coordinate(10'd0, 10'd524);
        check_vidon(1'b0);

        // hc = 799, vc = 524
        wait_for_coordinate(10'd799, 10'd524);
        check_vidon(1'b0);

        // Additional corner: hc = 639, vc = 480 (hc valid, vc invalid)
        wait_for_coordinate(10'd639, 10'd480);
        check_vidon(1'b0);

        // hc = 640, vc = 479 (hc invalid, vc valid)
        wait_for_coordinate(10'd640, 10'd479);
        check_vidon(1'b0);

        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

endmodule
