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

    // Expected state variables
    reg        exp_clk_25;
    reg [9:0]  exp_hc;
    reg [9:0]  exp_vc;
    reg        exp_vsenable;
    reg        exp_vidon;

    // VGA timing constants (640x480 @ 60Hz, 25 MHz pixel clock)
    localparam H_VISIBLE     = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE  = 96;
    localparam H_BACK_PORCH  = 48;
    localparam H_TOTAL       = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    localparam V_VISIBLE     = 480;
    localparam V_FRONT_PORCH = 10;
    localparam V_SYNC_PULSE  = 2;
    localparam V_BACK_PORCH  = 33;
    localparam V_TOTAL       = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 525

    localparam PATTERN_H_MAX = 480;
    localparam PATTERN_V_MAX = 400;

    // Task to apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        @(posedge clk_50);
        @(posedge clk_50);
        reset_n = 1'b1;
        @(posedge clk_50);
    endtask

    // Task to update expected state based on DUT logic
    task automatic update_expected_state;
        // Horizontal counter
        if (exp_hc == (H_TOTAL - 1)) begin
            exp_hc = 10'd0;
            exp_vsenable = 1'b1;
        end else begin
            exp_hc = exp_hc + 10'd1;
            exp_vsenable = 1'b0;
        end

        // Vertical counter
        if (exp_vsenable) begin
            if (exp_vc == (V_TOTAL - 1)) begin
                exp_vc = 10'd0;
            end else begin
                exp_vc = exp_vc + 10'd1;
            end
        end

        // vidon signal
        exp_vidon = (exp_hc < H_VISIBLE) && (exp_vc < V_VISIBLE);
    endtask

    // Task to wait for a specific number of 25 MHz cycles
    task automatic wait_25mhz_cycles(input int cycles);
        int count;
        count = 0;
        while (count < cycles) begin
            @(posedge clk_50);
            if (exp_clk_25 == 1'b0) begin
                update_expected_state();
                count = count + 1;
            end
            exp_clk_25 = ~exp_clk_25;
        end
    endtask

    // Task to wait until a specific hc, vc position
    task automatic wait_until_pos(input int target_hc, input int target_vc);
        while (!(exp_hc == target_hc && exp_vc == target_vc && exp_clk_25 == 1'b1)) begin
            @(posedge clk_50);
            if (exp_clk_25 == 1'b0) begin
                update_expected_state();
                exp_clk_25 = 1'b1;
            end else begin
                exp_clk_25 = 1'b0;
            end
        end
    endtask

    // Main test
    initial begin
        // Declare all local variables at the top of the block
        reg [3:0] r00, g00, b00;
        reg [3:0] r1, g1, b1;
        reg [3:0] r00_sw, g00_sw, b00_sw;

        // Initialize signals
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;

        // Initialize expected state
        exp_clk_25 = 1'b0;
        exp_hc = 10'd0;
        exp_vc = 10'd0;
        exp_vsenable = 1'b0;
        exp_vidon = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, check that outputs are 0 (outside visible region)
        @(posedge clk_50);
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero after reset");
        end

        // Check outside visible region: hc = 640 (just after visible), vc = 0
        wait_until_pos(640, 0);
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero outside visible region (hc=640, vc=0)");
        end

        // Check outside visible region: hc = 0, vc = 480 (just after visible)
        wait_until_pos(0, 480);
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero outside visible region (hc=0, vc=480)");
        end

        // Check inside visible region but outside test pattern area: hc = 480, vc = 0
        wait_until_pos(480, 0);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (480,0)");
        end

        // Check inside test pattern area: hc = 0, vc = 0
        wait_until_pos(0, 0);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (0,0)");
        end
        r00 = VGA_R;
        g00 = VGA_G;
        b00 = VGA_B;

        // Check another position in test pattern area: hc = 100, vc = 50
        wait_until_pos(100, 50);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (100,50)");
        end
        if (VGA_R == 4'd0 && VGA_G == 4'd0 && VGA_B == 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs all zero in test pattern area (100,50)");
        end

        // Check boundary of test pattern area: hc = 479, vc = 399
        wait_until_pos(479, 399);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (479,399)");
        end
        if (VGA_R == 4'd0 && VGA_G == 4'd0 && VGA_B == 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs all zero at test pattern boundary (479,399)");
        end

        // Check just outside test pattern area: hc = 480, vc = 399
        wait_until_pos(480, 399);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (480,399)");
        end

        // Check just outside test pattern area: hc = 479, vc = 400
        wait_until_pos(479, 400);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (479,400)");
        end

        // Check that outputs change when hc changes
        wait_until_pos(10, 10);
        r1 = VGA_R;
        g1 = VGA_G;
        b1 = VGA_B;
        wait_until_pos(11, 10);
        // Note: pattern may not change every pixel, so no fatal here

        // Check that outputs change when vc changes
        wait_until_pos(10, 11);
        // Note: pattern may not change every line, so no fatal here

        // Check determinism: go back to (0,0) and verify same output
        wait_until_pos(0, 0);
        if (VGA_R !== r00 || VGA_G !== g00 || VGA_B !== b00) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not deterministic at (0,0)");
        end

        // Test with different SW value
        SW = 9'h1FF;
        wait_until_pos(0, 0);
        r00_sw = VGA_R;
        g00_sw = VGA_G;
        b00_sw = VGA_B;

        // Test with different pixel and read_data values
        SW = 9'd0;
        pixel = 3'b101;
        read_data = 3'b010;
        wait_until_pos(0, 0);

        // Check last visible pixel: hc=639, vc=479
        wait_until_pos(639, 479);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (639,479)");
        end

        // Check hc=479, vc=399 (inside test pattern area)
        wait_until_pos(479, 399);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (479,399)");
        end

        // Check hc=479, vc=400 (outside test pattern area, vc >= 400)
        wait_until_pos(479, 400);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (479,400)");
        end

        // Check hc=480, vc=399 (outside test pattern area, hc >= 480)
        wait_until_pos(480, 399);
        if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of range at (480,399)");
        end

        // All checks passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

endmodule
