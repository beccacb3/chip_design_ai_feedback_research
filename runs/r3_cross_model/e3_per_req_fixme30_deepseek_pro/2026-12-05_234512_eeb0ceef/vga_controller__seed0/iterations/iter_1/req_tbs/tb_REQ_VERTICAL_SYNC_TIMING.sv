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

    // Helper: compute expected VGA_VS from vc value
    function automatic logic compute_exp_vs(input integer vc);
        // VGA_VS is low during sync pulse: 491 <= vc < 493
        // VGA_VS is high otherwise (visible, front porch, back porch)
        if (vc >= 491 && vc < 493)
            return 1'b0;
        else
            return 1'b1;
    endfunction

    // Task: wait for N posedge of clk_25 (the internal pixel clock)
    // The DUT toggles clk_25 on every posedge of clk_50.
    // We wait for 2*N posedge of clk_50 to approximate N clk_25 cycles.
    task automatic wait_clk25_cycles(input integer n);
        integer i;
        for (i = 0; i < n * 2; i++) begin
            @(posedge clk_50);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        wait_clk25_cycles(5);
        reset_n = 1'b1;
        wait_clk25_cycles(2);
    endtask

    // Task: wait for a single VGA_HS falling edge
    task automatic wait_hs_falling;
        @(negedge VGA_HS);
    endtask

    // Task: wait for a single VGA_HS rising edge
    task automatic wait_hs_rising;
        @(posedge VGA_HS);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        integer       frame_count;
        integer       line_in_frame;
        logic         exp_vs;
        integer       i;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset;

        // Wait a few cycles for stability after reset
        wait_clk25_cycles(10);

        // Check VGA_VS at vc=0 (visible region) immediately after reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (visible region)");
        end

        // Run through 2 full frames to check all vc values.
        // Each frame has 524 lines (vc = 0 to 523).
        // We track vc by counting VGA_HS falling edges.
        // VGA_HS falling edge occurs at hc=656 during horizontal sync.
        // vc is constant throughout the line and increments at hc=799->0.
        // Sampling VGA_VS at VGA_HS falling edge gives the correct vc for that line.
        for (frame_count = 0; frame_count < 2; frame_count++) begin
            for (line_in_frame = 0; line_in_frame < 524; line_in_frame++) begin
                // Wait for VGA_HS falling edge (start of horizontal sync)
                wait_hs_falling;

                // Now we are at hc=656, vc = line_in_frame
                // Check VGA_VS against expected value
                exp_vs = compute_exp_vs(line_in_frame);
                if (VGA_VS !== exp_vs) begin
                    $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS mismatch at vc=%0d. Expected %b, got %b",
                           line_in_frame, exp_vs, VGA_VS);
                end
            end
        end

        // Additional specific checks for corner cases with stability verification
        // Reset and check specific lines at both negedge and posedge of VGA_HS
        apply_reset;
        wait_clk25_cycles(10);

        // Check vc=0 (visible region) at both edges
        wait_hs_falling;  // vc=0
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (negedge)");
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 (posedge)");
        end

        // Advance to vc=480 (front porch start): 480 lines from vc=0
        for (i = 0; i < 480; i++) begin
            wait_hs_falling;
        end
        // Now at vc=480
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (front porch, negedge)");
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=480 (front porch, posedge)");
        end

        // Advance to vc=490 (front porch end): 10 more lines
        for (i = 0; i < 10; i++) begin
            wait_hs_falling;
        end
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=490 (front porch)");
        end

        // Advance to vc=491 (sync pulse start)
        wait_hs_falling;
        if (VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (sync pulse, negedge)");
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=491 (sync pulse, posedge)");
        end

        // Advance to vc=492 (sync pulse end)
        wait_hs_falling;
        if (VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at vc=492 (sync pulse)");
        end

        // Advance to vc=493 (back porch start)
        wait_hs_falling;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (back porch, negedge)");
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=493 (back porch, posedge)");
        end

        // Advance to vc=523 (last back porch count): 30 more lines (493 + 30 = 523)
        for (i = 0; i < 30; i++) begin
            wait_hs_falling;
        end
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (last back porch, negedge)");
        end
        wait_hs_rising;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=523 (last back porch, posedge)");
        end

        // Next line should be vc=0 (frame end, reset to 0)
        wait_hs_falling;
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high at vc=0 after wrap");
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

endmodule
