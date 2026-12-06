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

    // VGA timing constants (based on typical 640x480 @ 60Hz)
    // Horizontal timing (in 25 MHz pixel clocks)
    localparam H_VISIBLE     = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE  = 96;
    localparam H_BACK_PORCH  = 48;
    localparam H_TOTAL       = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // Vertical timing (in horizontal lines)
    localparam V_VISIBLE     = 480;
    localparam V_FRONT_PORCH = 10;
    localparam V_SYNC_PULSE  = 2;
    localparam V_BACK_PORCH  = 33;
    localparam V_TOTAL       = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 525

    // Pre-computed integer values for task arguments
    integer half_h_front_porch;
    integer half_h_sync_pulse;
    integer half_h_back_porch;
    integer half_v_front_porch;
    integer half_v_sync_pulse;
    integer half_v_back_porch;
    integer rem_h_front_porch;
    integer rem_h_sync_pulse;
    integer rem_h_back_porch;
    integer rem_v_front_porch;
    integer rem_v_sync_pulse;
    integer rem_v_back_porch;
    integer visible_lines_remaining;
    integer lines_to_v_visible;
    integer lines_after_v_visible;
    integer h_total_times_50;
    integer h_total_times_10;
    integer h_total_times_v_visible;
    integer h_total_times_v_back_porch_half;
    integer h_total_times_v_back_porch_rem;
    integer h_total_times_v_front_porch_half;
    integer h_total_times_v_front_porch_rem;
    integer h_total_times_v_sync_pulse_half;
    integer h_total_times_v_sync_pulse_rem;
    integer h_total_times_remaining;
    integer h_total_times_479_minus_50;
    integer h_total_times_639_minus_100;

    // Helper: wait for a given number of 25 MHz cycles (i.e., clk_50 posedge pairs)
    // Since DUT divides clk_50 by 2 to get clk_25, we need to wait 2 clk_50 cycles per pixel clock.
    task automatic wait_pixel_clocks;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge clk_50);
                @(posedge clk_50);
            end
        end
    endtask

    // Helper: apply reset
    task automatic apply_reset;
        begin
            reset_n = 1'b0;
            repeat(4) @(posedge clk_50);
            reset_n = 1'b1;
            repeat(4) @(posedge clk_50);
        end
    endtask

    // Check RGB outputs are zero
    task automatic check_rgb_zero;
        input string context;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during %s. VGA_R=%h, VGA_G=%h, VGA_B=%h",
                       context, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask

    // Check RGB outputs are non-zero (for visible region)
    task automatic check_rgb_nonzero;
        input string context;
        begin
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs unexpectedly zero during %s. VGA_R=%h, VGA_G=%h, VGA_B=%h",
                       context, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize signals
        clk_50    = 1'b0;
        reset_n   = 1'b0;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Pre-compute all integer values to avoid expression issues in task calls
        half_h_front_porch = H_FRONT_PORCH / 2;
        half_h_sync_pulse  = H_SYNC_PULSE / 2;
        half_h_back_porch  = H_BACK_PORCH / 2;
        half_v_front_porch = V_FRONT_PORCH / 2;
        half_v_sync_pulse  = V_SYNC_PULSE / 2;
        half_v_back_porch  = V_BACK_PORCH / 2;
        rem_h_front_porch  = H_FRONT_PORCH - half_h_front_porch;
        rem_h_sync_pulse   = H_SYNC_PULSE - half_h_sync_pulse;
        rem_h_back_porch   = H_BACK_PORCH - half_h_back_porch;
        rem_v_front_porch  = V_FRONT_PORCH - half_v_front_porch;
        rem_v_sync_pulse   = V_SYNC_PULSE - half_v_sync_pulse;
        rem_v_back_porch   = V_BACK_PORCH - half_v_back_porch;
        h_total_times_10   = H_TOTAL * 10;
        h_total_times_50   = H_TOTAL * 50;
        h_total_times_v_visible = H_TOTAL * V_VISIBLE;
        h_total_times_v_back_porch_half = H_TOTAL * half_v_back_porch;
        h_total_times_v_back_porch_rem  = H_TOTAL * rem_v_back_porch;
        h_total_times_v_front_porch_half = H_TOTAL * half_v_front_porch;
        h_total_times_v_front_porch_rem  = H_TOTAL * rem_v_front_porch;
        h_total_times_v_sync_pulse_half  = H_TOTAL * half_v_sync_pulse;
        h_total_times_v_sync_pulse_rem   = H_TOTAL * rem_v_sync_pulse;
        visible_lines_remaining = V_VISIBLE - 11;
        h_total_times_remaining = H_TOTAL * visible_lines_remaining;
        lines_to_v_visible = V_TOTAL - V_VISIBLE - 1;
        h_total_times_479_minus_50 = H_TOTAL * (479 - 50);
        h_total_times_639_minus_100 = 639 - 100;

        // Apply reset
        apply_reset();

        // Set some non-zero pixel and read_data to ensure visible region produces non-zero output
        pixel     = 3'b111;
        read_data = 3'b111;
        SW        = 9'h1FF; // all ones

        // ============================================================
        // Test 1: Horizontal blanking periods
        // ============================================================
        $display("Test 1: Checking horizontal blanking periods...");

        // Navigate to a visible line (vc < V_VISIBLE) and then to horizontal blanking region
        // First, wait until we are in a visible line (vc < V_VISIBLE)
        // We'll wait for the first few lines to pass, then check horizontal blanking
        // Wait for the first frame to stabilize (skip first frame)
        wait_pixel_clocks(H_TOTAL * V_TOTAL);

        // Now we are at the start of a new frame (hc=0, vc=0)
        // Move to a visible line: vc = 10 (well within visible region)
        // Wait for 10 complete lines
        wait_pixel_clocks(h_total_times_10);

        // Now we are at hc=0, vc=10 (visible line)
        // Move to horizontal front porch: hc = H_VISIBLE to H_VISIBLE + H_FRONT_PORCH - 1
        wait_pixel_clocks(H_VISIBLE);
        // Now hc = H_VISIBLE (start of front porch, vidon should be 0)
        check_rgb_zero("horizontal front porch (start)");

        // Move to middle of front porch
        wait_pixel_clocks(half_h_front_porch);
        check_rgb_zero("horizontal front porch (middle)");

        // Move to horizontal sync pulse
        wait_pixel_clocks(rem_h_front_porch);
        // Now hc = H_VISIBLE + H_FRONT_PORCH (start of sync pulse)
        check_rgb_zero("horizontal sync pulse (start)");

        // Move to middle of sync pulse
        wait_pixel_clocks(half_h_sync_pulse);
        check_rgb_zero("horizontal sync pulse (middle)");

        // Move to horizontal back porch
        wait_pixel_clocks(rem_h_sync_pulse);
        // Now hc = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE (start of back porch)
        check_rgb_zero("horizontal back porch (start)");

        // Move to middle of back porch
        wait_pixel_clocks(half_h_back_porch);
        check_rgb_zero("horizontal back porch (middle)");

        // Move to end of back porch (just before visible region)
        wait_pixel_clocks(rem_h_back_porch);
        // Now hc = 0, vc = 11 (next visible line)
        // Check that we are now in visible region (vidon should be 1)
        check_rgb_nonzero("visible region after horizontal blanking");

        // ============================================================
        // Test 2: Vertical blanking periods
        // ============================================================
        $display("Test 2: Checking vertical blanking periods...");

        // Navigate to vertical blanking region
        // We are at hc=0, vc=11. We need to reach vc >= V_VISIBLE
        // Wait until we reach vc = V_VISIBLE (start of vertical front porch)
        // Remaining visible lines: V_VISIBLE - 11 = 469 lines
        wait_pixel_clocks(h_total_times_remaining);

        // Now hc=0, vc=V_VISIBLE (start of vertical front porch, vidon should be 0)
        check_rgb_zero("vertical front porch (start)");

        // Move a few lines into vertical front porch
        wait_pixel_clocks(h_total_times_v_front_porch_half);
        check_rgb_zero("vertical front porch (middle)");

        // Move to vertical sync pulse
        wait_pixel_clocks(h_total_times_v_front_porch_rem);
        // Now hc=0, vc=V_VISIBLE+V_FRONT_PORCH (start of vertical sync pulse)
        check_rgb_zero("vertical sync pulse (start)");

        // Move to middle of vertical sync pulse
        wait_pixel_clocks(h_total_times_v_sync_pulse_half);
        check_rgb_zero("vertical sync pulse (middle)");

        // Move to vertical back porch
        wait_pixel_clocks(h_total_times_v_sync_pulse_rem);
        // Now hc=0, vc=V_VISIBLE+V_FRONT_PORCH+V_SYNC_PULSE (start of vertical back porch)
        check_rgb_zero("vertical back porch (start)");

        // Move to middle of vertical back porch
        wait_pixel_clocks(h_total_times_v_back_porch_half);
        check_rgb_zero("vertical back porch (middle)");

        // Move to end of vertical back porch (just before visible region)
        wait_pixel_clocks(h_total_times_v_back_porch_rem);
        // Now hc=0, vc=0 (start of new frame, visible region)
        check_rgb_nonzero("visible region after vertical blanking");

        // ============================================================
        // Test 3: Combined horizontal and vertical blanking
        // ============================================================
        $display("Test 3: Checking combined horizontal and vertical blanking...");

        // Navigate to vertical blanking region and then to horizontal blanking within that region
        // We are at hc=0, vc=0. Move to vc=V_VISIBLE (start of vertical front porch)
        wait_pixel_clocks(h_total_times_v_visible);
        // Now hc=0, vc=V_VISIBLE (vertical blanking, vidon=0)
        // Move to horizontal blanking within this vertical blanking line
        wait_pixel_clocks(H_VISIBLE);
        // Now hc=H_VISIBLE, vc=V_VISIBLE (both horizontal and vertical blanking)
        check_rgb_zero("combined horizontal and vertical blanking (front porch)");

        // Move to horizontal sync pulse within vertical blanking
        wait_pixel_clocks(H_FRONT_PORCH);
        // Now hc=H_VISIBLE+H_FRONT_PORCH, vc=V_VISIBLE
        check_rgb_zero("combined horizontal sync and vertical blanking");

        // Move to horizontal back porch within vertical blanking
        wait_pixel_clocks(H_SYNC_PULSE);
        // Now hc=H_VISIBLE+H_FRONT_PORCH+H_SYNC_PULSE, vc=V_VISIBLE
        check_rgb_zero("combined horizontal back porch and vertical blanking");

        // ============================================================
        // Test 4: Visible region produces non-zero output
        // ============================================================
        $display("Test 4: Checking visible region produces non-zero output...");

        // Navigate to a known visible position
        // Wait for next frame start
        wait_pixel_clocks(H_BACK_PORCH); // finish current line
        // Wait for remaining vertical blanking lines
        wait_pixel_clocks(H_TOTAL * lines_to_v_visible);
        // Now we should be at hc=0, vc=0 (start of visible frame)
        // Check multiple positions within visible region
        // Position 1: (hc=0, vc=0)
        check_rgb_nonzero("visible region (0,0)");

        // Position 2: (hc=100, vc=50)
        wait_pixel_clocks(h_total_times_50 + 100);
        check_rgb_nonzero("visible region (100,50)");

        // Position 3: (hc=639, vc=479) - last visible pixel
        wait_pixel_clocks(h_total_times_479_minus_50 + h_total_times_639_minus_100);
        check_rgb_nonzero("visible region (639,479)");

        // ============================================================
        // Test 5: Verify blanking at frame boundaries
        // ============================================================
        $display("Test 5: Checking blanking at frame boundaries...");

        // From last visible pixel (639,479), move to first blanking pixel
        wait_pixel_clocks(1); // hc=640, vc=479 (horizontal front porch, still visible line)
        check_rgb_zero("horizontal blanking at end of last visible line");

        // Move through remaining horizontal blanking of last visible line
        wait_pixel_clocks(H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH - 1);
        // Now hc=0, vc=480 (start of vertical front porch)
        check_rgb_zero("vertical blanking start (vc=480)");

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end

endmodule
