module tb_REQ_PIXEL_OUTPUT_BLANKING;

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

    // VGA timing constants (based on 640x480 @ 60Hz with 25 MHz pixel clock)
    // Horizontal timing (in 25 MHz pixel clocks)
    localparam H_VISIBLE      = 640;
    localparam H_FRONT_PORCH  = 16;
    localparam H_SYNC_PULSE   = 96;
    localparam H_BACK_PORCH   = 48;
    localparam H_TOTAL        = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // Vertical timing (in horizontal lines)
    localparam V_VISIBLE      = 480;
    localparam V_FRONT_PORCH  = 10;
    localparam V_SYNC_PULSE   = 2;
    localparam V_BACK_PORCH   = 33;
    localparam V_TOTAL        = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 525

    // Helper: wait for a given number of 50 MHz clock cycles
    task automatic wait_clk50;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i = i + 1) begin
                @(posedge clk_50);
            end
        end
    endtask

    // Helper: wait for a given number of 25 MHz clock cycles
    // Since clk_25 is internal, we approximate by waiting 2 * count 50 MHz cycles
    task automatic wait_clk25;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count * 2; i = i + 1) begin
                @(posedge clk_50);
            end
        end
    endtask

    // Helper: apply reset
    task automatic apply_reset;
        begin
            reset_n = 1'b0;
            wait_clk50(4);
            reset_n = 1'b1;
            wait_clk50(4);
        end
    endtask

    // Helper: check RGB outputs are zero
    task automatic check_rgb_zero;
        input [8*80:1] context;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during %0s. VGA_R=%h, VGA_G=%h, VGA_B=%h",
                       context, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask

    // Helper: check RGB outputs are non-zero (for visible region)
    task automatic check_rgb_nonzero;
        input [8*80:1] context;
        begin
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs unexpectedly zero during %0s", context);
            end
        end
    endtask

    // Helper: advance to a specific horizontal position (hc) and vertical position (vc)
    // by counting clock cycles from reset. This relies on deterministic DUT behavior.
    task automatic advance_to_position;
        input integer target_hc;
        input integer target_vc;
        integer total_cycles;
        begin
            // Calculate total 25 MHz cycles needed from start of frame
            total_cycles = target_vc * H_TOTAL + target_hc;
            // Wait for that many 25 MHz cycles (each is 2 50 MHz cycles)
            wait_clk25(total_cycles);
        end
    endtask

    // Main test procedure
    initial begin
        integer hc, vc;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Apply reset
        apply_reset();

        // Set some non-zero pixel data to ensure visible region would show color
        pixel     = 3'b111;
        read_data = 3'b111;
        SW        = 9'h1FF; // All switches on

        // =============================================
        // Test 1: Horizontal blanking (front porch)
        // =============================================
        // After visible region ends at hc=639, hc goes to 640..655 (front porch)
        // vidon should be 0, RGB should be 0
        advance_to_position(H_VISIBLE, 0); // hc=640, vc=0 (first line, front porch start)
        wait_clk25(1); // Let signals settle
        check_rgb_zero("horizontal front porch (hc=640)");

        advance_to_position(H_VISIBLE + H_FRONT_PORCH - 1, 0); // hc=655, end of front porch
        wait_clk25(1);
        check_rgb_zero("horizontal front porch (hc=655)");

        // =============================================
        // Test 2: Horizontal sync pulse
        // =============================================
        advance_to_position(H_VISIBLE + H_FRONT_PORCH, 0); // hc=656, sync start
        wait_clk25(1);
        check_rgb_zero("horizontal sync pulse (hc=656)");

        advance_to_position(H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE - 1, 0); // hc=751, sync end
        wait_clk25(1);
        check_rgb_zero("horizontal sync pulse (hc=751)");

        // =============================================
        // Test 3: Horizontal back porch
        // =============================================
        advance_to_position(H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE, 0); // hc=752, back porch start
        wait_clk25(1);
        check_rgb_zero("horizontal back porch (hc=752)");

        advance_to_position(H_TOTAL - 1, 0); // hc=799, end of back porch
        wait_clk25(1);
        check_rgb_zero("horizontal back porch (hc=799)");

        // =============================================
        // Test 4: Vertical blanking (front porch)
        // =============================================
        // After visible region ends at vc=479, vc goes to 480..489 (front porch)
        // Pick a line in vertical front porch, e.g., vc=480, and a visible hc
        advance_to_position(100, V_VISIBLE); // vc=480, hc=100 (within horizontal visible)
        wait_clk25(1);
        check_rgb_zero("vertical front porch (vc=480)");

        advance_to_position(100, V_VISIBLE + V_FRONT_PORCH - 1); // vc=489
        wait_clk25(1);
        check_rgb_zero("vertical front porch (vc=489)");

        // =============================================
        // Test 5: Vertical sync pulse
        // =============================================
        advance_to_position(100, V_VISIBLE + V_FRONT_PORCH); // vc=490
        wait_clk25(1);
        check_rgb_zero("vertical sync pulse (vc=490)");

        advance_to_position(100, V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE - 1); // vc=491
        wait_clk25(1);
        check_rgb_zero("vertical sync pulse (vc=491)");

        // =============================================
        // Test 6: Vertical back porch
        // =============================================
        advance_to_position(100, V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE); // vc=492
        wait_clk25(1);
        check_rgb_zero("vertical back porch (vc=492)");

        advance_to_position(100, V_TOTAL - 1); // vc=524
        wait_clk25(1);
        check_rgb_zero("vertical back porch (vc=524)");

        // =============================================
        // Test 7: Visible region - verify RGB is NOT zero
        // (sanity check to ensure our test infrastructure works)
        // =============================================
        advance_to_position(100, 100); // well within visible region
        wait_clk25(1);
        check_rgb_nonzero("visible region (hc=100, vc=100)");

        // =============================================
        // Test 8: Corner case - transition from visible to blanking
        // =============================================
        // Last visible pixel: hc=639, vc=479
        advance_to_position(H_VISIBLE - 1, V_VISIBLE - 1); // hc=639, vc=479
        wait_clk25(1);
        check_rgb_nonzero("last visible pixel (hc=639, vc=479)");

        // First blanking pixel after last visible: hc=640, vc=479
        advance_to_position(H_VISIBLE, V_VISIBLE - 1); // hc=640, vc=479
        wait_clk25(1);
        check_rgb_zero("first horizontal blanking after visible (hc=640, vc=479)");

        // =============================================
        // Test 9: Corner case - transition from blanking to visible
        // =============================================
        // Last blanking pixel before visible: hc=799, vc=0 (end of back porch)
        advance_to_position(H_TOTAL - 1, 0); // hc=799, vc=0
        wait_clk25(1);
        check_rgb_zero("last blanking before visible (hc=799, vc=0)");

        // First visible pixel: hc=0, vc=0
        advance_to_position(0, 0); // hc=0, vc=0
        wait_clk25(1);
        check_rgb_nonzero("first visible pixel (hc=0, vc=0)");

        // =============================================
        // Test 10: Entire frame scan - verify blanking regions
        // =============================================
        // Reset and start from beginning of frame
        apply_reset();
        pixel     = 3'b111;
        read_data = 3'b111;

        // Scan through all positions in one frame
        for (vc = 0; vc < V_TOTAL; vc = vc + 1) begin
            for (hc = 0; hc < H_TOTAL; hc = hc + 1) begin
                // Wait for one 25 MHz cycle (2 50 MHz cycles)
                @(posedge clk_50);
                @(posedge clk_50);

                if (hc < H_VISIBLE && vc < V_VISIBLE) begin
                    // Visible region
                    if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB zero in visible region at hc=%0d, vc=%0d", hc, vc);
                    end
                end else begin
                    // Blanking region
                    if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB non-zero in blanking region at hc=%0d, vc=%0d. VGA_R=%h, VGA_G=%h, VGA_B=%h",
                               hc, vc, VGA_R, VGA_G, VGA_B);
                    end
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end

endmodule
