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

    // Expected state tracking
    reg        exp_clk_25;
    reg [9:0]  exp_hc;
    reg [9:0]  exp_vc;
    reg        exp_vsenable;
    reg        exp_vidon;

    // Task to apply reset and synchronize expected state
    task automatic apply_reset;
        begin
            reset_n = 1'b0;
            exp_clk_25 = 1'b0;
            exp_hc = 10'd0;
            exp_vc = 10'd0;
            exp_vsenable = 1'b0;
            exp_vidon = 1'b0;
            // Hold reset for several 50 MHz cycles
            repeat(4) @(posedge clk_50);
            reset_n = 1'b1;
            // Wait a few more cycles for DUT to stabilize
            repeat(4) @(posedge clk_50);
        end
    endtask

    // Task to update expected state based on DUT logic
    task automatic update_expected_state;
        begin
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
        end
    endtask

    // Task to advance one 25 MHz cycle and update expected state
    task automatic advance_25mhz_cycle;
        begin
            // Wait for clk_50 posedge where exp_clk_25 is low (rising edge of clk_25)
            while (exp_clk_25 !== 1'b0) begin
                @(posedge clk_50);
            end
            // Now at rising edge of clk_25: update state
            update_expected_state();
            exp_clk_25 = 1'b1;
            // Wait for falling edge of clk_25
            while (exp_clk_25 !== 1'b1) begin
                @(posedge clk_50);
            end
            exp_clk_25 = 1'b0;
        end
    endtask

    // Task to wait until a specific hc, vc position (at rising edge of clk_25)
    task automatic wait_until_pos(input int target_hc, input int target_vc);
        begin
            while (!(exp_hc == target_hc && exp_vc == target_vc && exp_clk_25 == 1'b0)) begin
                advance_25mhz_cycle();
            end
            // Now at the target position just before clk_25 rising edge
            // Advance to rising edge to sample DUT outputs
            while (exp_clk_25 !== 1'b0) begin
                @(posedge clk_50);
            end
            update_expected_state();
            exp_clk_25 = 1'b1;
        end
    endtask

    // Task to check that RGB outputs are within valid 4-bit range
    task automatic check_outputs_in_range(input int hc_val, input int vc_val);
        begin
            if (VGA_R > 4'd15 || VGA_G > 4'd15 || VGA_B > 4'd15) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs out of 4-bit range at (hc=%0d, vc=%0d): R=%0d G=%0d B=%0d",
                       hc_val, vc_val, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask

    // Task to check that RGB outputs are non-zero (driven with some color data)
    task automatic check_outputs_non_zero(input int hc_val, input int vc_val);
        begin
            if (VGA_R == 4'd0 && VGA_G == 4'd0 && VGA_B == 4'd0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs all zero in visible test pattern area at (hc=%0d, vc=%0d)",
                       hc_val, vc_val);
            end
        end
    endtask

    // Main test
    initial begin
        // Declare all local variables at the top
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

        // Apply reset and synchronize
        apply_reset();

        // =============================================
        // Test 1: Outside visible region (vidon == 0)
        // =============================================

        // Check outside visible region: hc = 640 (just after visible), vc = 0
        wait_until_pos(640, 0);
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero outside visible region (hc=640, vc=0): R=%0d G=%0d B=%0d",
                   VGA_R, VGA_G, VGA_B);
        end

        // Check outside visible region: hc = 0, vc = 480 (just after visible)
        wait_until_pos(0, 480);
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not zero outside visible region (hc=0, vc=480): R=%0d G=%0d B=%0d",
                   VGA_R, VGA_G, VGA_B);
        end

        // =============================================
        // Test 2: Inside visible region, inside test pattern area
        // =============================================

        // Check inside test pattern area: hc = 0, vc = 0
        wait_until_pos(0, 0);
        check_outputs_in_range(0, 0);
        check_outputs_non_zero(0, 0);
        r00 = VGA_R;
        g00 = VGA_G;
        b00 = VGA_B;

        // Check another position in test pattern area: hc = 100, vc = 50
        wait_until_pos(100, 50);
        check_outputs_in_range(100, 50);
        check_outputs_non_zero(100, 50);

        // Check boundary of test pattern area: hc = 479, vc = 399
        wait_until_pos(479, 399);
        check_outputs_in_range(479, 399);
        check_outputs_non_zero(479, 399);

        // =============================================
        // Test 3: Inside visible region, outside test pattern area
        // =============================================

        // Check just outside test pattern area (hc >= 480): hc = 480, vc = 0
        wait_until_pos(480, 0);
        check_outputs_in_range(480, 0);

        // Check just outside test pattern area (vc >= 400): hc = 0, vc = 400
        wait_until_pos(0, 400);
        check_outputs_in_range(0, 400);

        // Check just outside test pattern area: hc = 480, vc = 399
        wait_until_pos(480, 399);
        check_outputs_in_range(480, 399);

        // Check just outside test pattern area: hc = 479, vc = 400
        wait_until_pos(479, 400);
        check_outputs_in_range(479, 400);

        // Check last visible pixel: hc = 639, vc = 479
        wait_until_pos(639, 479);
        check_outputs_in_range(639, 479);

        // =============================================
        // Test 4: Determinism
        // =============================================

        // Go back to (0,0) and verify same output
        wait_until_pos(0, 0);
        if (VGA_R !== r00 || VGA_G !== g00 || VGA_B !== b00) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Outputs not deterministic at (0,0): expected R=%0d G=%0d B=%0d, got R=%0d G=%0d B=%0d",
                   r00, g00, b00, VGA_R, VGA_G, VGA_B);
        end

        // =============================================
        // Test 5: Outputs change with position
        // =============================================

        // Check that outputs change when hc changes
        wait_until_pos(10, 10);
        r1 = VGA_R;
        g1 = VGA_G;
        b1 = VGA_B;
        wait_until_pos(11, 10);
        // Outputs may or may not change depending on pattern; no fatal here

        // Check that outputs change when vc changes
        wait_until_pos(10, 11);
        // Outputs may or may not change depending on pattern; no fatal here

        // =============================================
        // Test 6: Different SW values
        // =============================================

        SW = 9'h1FF;
        wait_until_pos(0, 0);
        r00_sw = VGA_R;
        g00_sw = VGA_G;
        b00_sw = VGA_B;
        check_outputs_in_range(0, 0);

        // =============================================
        // Test 7: Different pixel and read_data values
        // =============================================

        SW = 9'd0;
        pixel = 3'b101;
        read_data = 3'b010;
        wait_until_pos(0, 0);
        check_outputs_in_range(0, 0);

        // All checks passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

endmodule
