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
    // (Icarus Verilog supports hierarchical references)
    wire        clk_25_dut = dut.clk_25;
    wire [9:0]  hc_dut     = dut.hc;
    wire [9:0]  vc_dut     = dut.vc;
    wire        vidon_dut  = dut.vidon;

    // Task to apply reset
    task apply_reset();
        reset_n = 1'b0;
        repeat(4) @(posedge clk_50);
        reset_n = 1'b1;
        repeat(2) @(posedge clk_50);
    endtask

    // Task to wait for a specific hc,vc position
    // We advance the 25 MHz clock by toggling clk_50 twice per clk_25 cycle.
    // The DUT divides clk_50 by 2 to get clk_25.
    // One clk_25 cycle = two clk_50 cycles.
    task wait_for_position(input [9:0] target_hc, input [9:0] target_vc);
        // Wait until we reach the target position
        // We sample on posedge clk_50, but DUT updates on posedge clk_25
        // which is aligned with posedge clk_50 when clk_25 toggles.
        // To avoid races, we wait for the condition after a posedge clk_50.
        while (!(hc_dut == target_hc && vc_dut == target_vc)) begin
            @(posedge clk_50);
        end
    endtask

    // Task to advance N clk_25 cycles
    task advance_clk25(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge clk_50);
            @(posedge clk_50);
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
        apply_reset();

        // After reset, hc and vc should be 0, vidon should be 1 (0<640, 0<480)
        // Wait a few cycles for reset to propagate
        repeat(4) @(posedge clk_50);

        // Check initial visible region (hc=0, vc=0)
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=0, vc=0)");
        end

        // Test visible region boundaries
        // hc from 0 to 639, vc from 0 to 479 should have vidon=1
        // Test corners: (0,0), (639,0), (0,479), (639,479)
        // We'll wait for specific positions

        // Wait for (639, 0) - last visible horizontal, first line
        wait_for_position(10'd639, 10'd0);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=639, vc=0)");
        end

        // Wait for (0, 479) - first visible horizontal, last visible vertical
        wait_for_position(10'd0, 10'd479);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=0, vc=479)");
        end

        // Wait for (639, 479) - last visible pixel
        wait_for_position(10'd639, 10'd479);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=639, vc=479)");
        end

        // Test non-visible region: hc >= 640
        // Wait for (640, 0)
        wait_for_position(10'd640, 10'd0);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=640, vc=0)");
        end

        // Test non-visible region: vc >= 480
        // Wait for (0, 480)
        wait_for_position(10'd0, 10'd480);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=0, vc=480)");
        end

        // Test non-visible region: both hc>=640 and vc>=480
        // Wait for (640, 480)
        wait_for_position(10'd640, 10'd480);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=640, vc=480)");
        end

        // Test some random non-visible positions
        // Wait for (799, 0) - typical end of horizontal line
        wait_for_position(10'd799, 10'd0);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=799, vc=0)");
        end

        // Wait for (0, 524) - typical end of vertical frame
        wait_for_position(10'd0, 10'd524);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=0, vc=524)");
        end

        // Test transition from visible to non-visible at hc boundary
        // Wait for (639, 100) then check next cycle
        wait_for_position(10'd639, 10'd100);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=639, vc=100)");
        end
        // Advance one clk_25 cycle to (640, 100)
        advance_clk25(1);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=640, vc=100) after transition");
        end

        // Test transition from visible to non-visible at vc boundary
        // Wait for (100, 479)
        wait_for_position(10'd100, 10'd479);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at (hc=100, vc=479)");
        end
        // We need to advance to (100, 480). This requires completing the line
        // and rolling over. Let's wait for the specific position.
        wait_for_position(10'd100, 10'd480);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=100, vc=480) after transition");
        end

        // Test that vidon stays 0 throughout non-visible region
        // Check a few positions in horizontal blanking
        wait_for_position(10'd700, 10'd200);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=700, vc=200)");
        end

        // Check a few positions in vertical blanking
        wait_for_position(10'd300, 10'd500);
        if (vidon_dut !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 0 at (hc=300, vc=500)");
        end

        // Test that vidon returns to 1 at start of next frame
        // Wait for frame to wrap around to (0,0)
        wait_for_position(10'd0, 10'd0);
        if (vidon_dut !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be 1 at start of new frame (0,0)");
        end

        // All checks passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

endmodule
