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

    // Internal DUT signals accessed via hierarchical paths
    wire        clk_25   = dut.clk_25;
    wire [9:0]  hc       = dut.hc;
    wire [9:0]  vc       = dut.vc;
    wire        vidon    = dut.vidon;

    // Task to apply reset and wait for clk_25 to start toggling
    task automatic apply_reset;
        integer timeout;
        reg    clk_25_prev;
        reg    clk_25_toggled;

        reset_n   = 1'b0;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Hold reset low for several clk_50 cycles
        repeat(8) @(posedge clk_50);
        reset_n = 1'b1;

        // Wait for clk_25 to start toggling after reset release
        // The DUT divides clk_50 by 2 to generate clk_25.
        // clk_25 toggles on posedge clk_50 when reset_n is high.
        timeout         = 0;
        clk_25_toggled  = 1'b0;
        clk_25_prev     = clk_25;
        while (timeout < 100) begin
            @(posedge clk_50);
            if (clk_25 !== clk_25_prev) begin
                clk_25_toggled = 1'b1;
            end
            clk_25_prev = clk_25;
            timeout = timeout + 1;
        end
        if (!clk_25_toggled) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] clk_25 did not start toggling after reset");
        end

        // Wait one more clk_50 cycle to allow counters to settle
        @(posedge clk_50);
    endtask

    // Task to wait for a specific (hc, vc) coordinate.
    // We sample hc/vc after posedge clk_50 with a small delay
    // to allow clk_25 and counters to update.
    task automatic wait_for_coordinate(input [9:0] target_hc, input [9:0] target_vc);
        integer timeout;
        timeout = 0;
        while (!(hc == target_hc && vc == target_vc)) begin
            @(posedge clk_50);
            #1; // small delay for clk_25 and counters to settle
            timeout = timeout + 1;
            if (timeout > 2000000) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for hc=%0d, vc=%0d (current: hc=%0d, vc=%0d)",
                       target_hc, target_vc, hc, vc);
            end
        end
    endtask

    // Task to check vidon at current coordinate
    task automatic check_vidon(input logic expected);
        // Sample after a small delay to avoid race conditions
        #1;
        if (vidon !== expected) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] At hc=%0d, vc=%0d, vidon=%b, expected %b",
                   hc, vc, vidon, expected);
        end
    endtask

    // Main test sequence
    initial begin
        clk_50 = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test visible region: hc < 640 and vc < 480
        // Sample several points inside the visible area.
        // ------------------------------------------------------------

        // (0,0) - top-left corner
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
        // Sample points just outside the visible boundaries.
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
