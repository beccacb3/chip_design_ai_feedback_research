module tb_REQ_VERTICAL_SYNC_TIMING;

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

    // Clock generation: 50 MHz, period 20 ns
    always #10 clk_50 = ~clk_50;

    // Task: wait for N posedge of clk_50
    task automatic wait_clk50_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge clk_50);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        wait_clk50_cycles(10);
        reset_n = 1'b1;
        wait_clk50_cycles(4);
    endtask

    // Task: sample VGA_VS at clk_25 rate (every 2 clk_50 cycles)
    // and count VGA_HS falling edges to track horizontal lines
    task automatic sample_frame(
        output logic [523:0] vs_pattern,
        output integer       total_lines
    );
        integer       line_count;
        logic         prev_hs;
        logic         vs_val;
        integer       cycle_count;
        integer       idx;

        line_count  = 0;
        prev_hs     = VGA_HS;
        cycle_count = 0;
        total_lines = 0;

        // Initialize pattern
        for (idx = 0; idx < 524; idx++) begin
            vs_pattern[idx] = 1'b0;
        end

        // Sample at clk_25 rate until we complete one full frame
        // A frame is 524 lines, each line is 800 clk_25 cycles
        // We detect line boundaries by VGA_HS falling edges
        while (line_count < 524) begin
            // Wait for 2 clk_50 cycles (1 clk_25 cycle)
            @(posedge clk_50);
            @(posedge clk_50);

            // Sample VGA_VS at this clk_25 cycle
            vs_val = VGA_VS;

            // Detect VGA_HS falling edge to mark line boundary
            if (prev_hs == 1'b1 && VGA_HS == 1'b0) begin
                // Record VGA_VS for this line
                if (line_count < 524) begin
                    vs_pattern[line_count] = vs_val;
                end
                line_count = line_count + 1;
            end

            prev_hs = VGA_HS;
            cycle_count = cycle_count + 1;

            // Safety timeout: prevent infinite loop
            if (cycle_count > 1000000) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Timeout waiting for frame completion");
            end
        end

        total_lines = line_count;
    endtask

    // Task: verify VGA_VS pattern against specification
    task automatic verify_vs_pattern(
        input logic [523:0] vs_pattern,
        input integer       frame_num
    );
        integer vc;
        logic   expected_vs;

        for (vc = 0; vc < 524; vc++) begin
            // Compute expected VGA_VS based on specification:
            // High: visible (0-479), front porch (480-490), back porch (493-523)
            // Low: sync pulse (491-492)
            if (vc >= 491 && vc <= 492) begin
                expected_vs = 1'b0;
            end else begin
                expected_vs = 1'b1;
            end

            if (vs_pattern[vc] !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: VGA_VS mismatch at vc=%0d. Expected %b, got %b",
                       frame_num, vc, expected_vs, vs_pattern[vc]);
            end
        end
    endtask

    // Task: verify specific regions in detail
    task automatic verify_regions(
        input logic [523:0] vs_pattern,
        input integer       frame_num
    );
        integer vc;

        // Verify visible region: vc 0 to 479, VGA_VS should be high
        for (vc = 0; vc < 480; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Visible region violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]);
            end
        end

        // Verify front porch: vc 480 to 490, VGA_VS should be high
        for (vc = 480; vc < 491; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Front porch violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]);
            end
        end

        // Verify sync pulse: vc 491 to 492, VGA_VS should be low
        for (vc = 491; vc < 493; vc++) begin
            if (vs_pattern[vc] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Sync pulse violation at vc=%0d. VGA_VS should be low, got %b",
                       frame_num, vc, vs_pattern[vc]);
            end
        end

        // Verify back porch: vc 493 to 523, VGA_VS should be high
        for (vc = 493; vc < 524; vc++) begin
            if (vs_pattern[vc] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame %0d: Back porch violation at vc=%0d. VGA_VS should be high, got %b",
                       frame_num, vc, vs_pattern[vc]);
            end
        end
    endtask

    // Task: verify frame-to-frame consistency
    task automatic verify_frame_consistency(
        input logic [523:0] vs_pattern1,
        input logic [523:0] vs_pattern2
    );
        integer vc;

        for (vc = 0; vc < 524; vc++) begin
            if (vs_pattern1[vc] !== vs_pattern2[vc]) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame inconsistency at vc=%0d. Frame1=%b, Frame2=%b",
                       vc, vs_pattern1[vc], vs_pattern2[vc]);
            end
        end
    endtask

    // Main test sequence
    initial begin
        logic [523:0] vs_pattern_frame1;
        logic [523:0] vs_pattern_frame2;
        integer       total_lines_frame1;
        integer       total_lines_frame2;
        integer       i;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset;

        // Wait for DUT to stabilize after reset
        wait_clk50_cycles(20);

        // Sample first complete frame
        $display("INFO: Sampling frame 1...");
        sample_frame(vs_pattern_frame1, total_lines_frame1);

        // Verify we captured exactly 524 lines
        if (total_lines_frame1 != 524) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: Expected 524 lines, got %0d", total_lines_frame1);
        end

        // Verify VGA_VS pattern for frame 1
        verify_vs_pattern(vs_pattern_frame1, 1);

        // Verify specific regions for frame 1
        verify_regions(vs_pattern_frame1, 1);

        // Sample second complete frame to verify consistency
        $display("INFO: Sampling frame 2...");
        sample_frame(vs_pattern_frame2, total_lines_frame2);

        // Verify we captured exactly 524 lines
        if (total_lines_frame2 != 524) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 2: Expected 524 lines, got %0d", total_lines_frame2);
        end

        // Verify VGA_VS pattern for frame 2
        verify_vs_pattern(vs_pattern_frame2, 2);

        // Verify specific regions for frame 2
        verify_regions(vs_pattern_frame2, 2);

        // Verify frame-to-frame consistency
        verify_frame_consistency(vs_pattern_frame1, vs_pattern_frame2);

        // Additional corner case: verify frame wrap behavior
        // Check that vc=523 (last back porch) is high and vc=0 (next frame start) is high
        if (vs_pattern_frame1[523] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=523 (last back porch) should be high");
        end
        if (vs_pattern_frame1[0] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=0 (visible start) should be high");
        end

        // Verify transition from sync pulse to back porch
        if (vs_pattern_frame1[492] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=492 (sync pulse end) should be low");
        end
        if (vs_pattern_frame1[493] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=493 (back porch start) should be high");
        end

        // Verify transition from front porch to sync pulse
        if (vs_pattern_frame1[490] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=490 (front porch end) should be high");
        end
        if (vs_pattern_frame1[491] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame 1: vc=491 (sync pulse start) should be low");
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

endmodule
