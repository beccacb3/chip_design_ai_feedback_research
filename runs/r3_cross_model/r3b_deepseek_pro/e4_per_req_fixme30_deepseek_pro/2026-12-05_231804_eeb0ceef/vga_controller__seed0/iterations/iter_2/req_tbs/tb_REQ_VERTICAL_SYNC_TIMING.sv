module tb_REQ_VERTICAL_SYNC_TIMING;

    // DUT interface signals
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

    // VGA vertical timing parameters (from specification)
    localparam V_VISIBLE     = 480;
    localparam V_FRONT_PORCH = 11;   // lines 480 to 490
    localparam V_SYNC_PULSE  = 2;    // lines 491 to 492
    localparam V_BACK_PORCH  = 31;   // lines 493 to 523
    localparam V_TOTAL       = 524;  // lines 0 to 523

    // Expected VGA_VS based on vertical line count
    function automatic logic expected_vs(integer vc);
        if (vc >= 491 && vc <= 492)
            return 1'b0;  // sync pulse active low
        else
            return 1'b1;
    endfunction

    // Task: Wait for a falling edge on a given signal
    // Uses blocking assignments to avoid race conditions
    task automatic wait_falling_edge(input logic sig, inout logic prev);
        begin
            prev = sig;
            @(negedge clk_50);
            while (sig !== 1'b0 || prev !== 1'b1) begin
                prev = sig;
                @(negedge clk_50);
            end
            prev = sig;
        end
    endtask

    // Task: Wait for a rising edge on a given signal
    task automatic wait_rising_edge(input logic sig, inout logic prev);
        begin
            prev = sig;
            @(negedge clk_50);
            while (sig !== 1'b1 || prev !== 1'b0) begin
                prev = sig;
                @(negedge clk_50);
            end
            prev = sig;
        end
    endtask

    // Task: Wait for next VGA_HS falling edge (end of horizontal line)
    task automatic wait_next_hs_falling(inout logic prev_hs);
        begin
            wait_falling_edge(VGA_HS, prev_hs);
        end
    endtask

    // Task: Check VGA_VS at a given line count
    task automatic check_vs_at_line(integer vc, logic actual_vs);
        logic expected;
        expected = expected_vs(vc);
        if (actual_vs !== expected) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] vc=%0d: expected VGA_VS=%b, got %b",
                   vc, expected, actual_vs);
        end
    endtask

    // Main test variables
    logic      prev_vs;
    logic      prev_hs;
    integer    line_count;
    integer    test_line;

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 0;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset for several clock cycles
        repeat(20) @(posedge clk_50);
        reset_n = 1;
        @(posedge clk_50);

        // Wait for DUT to stabilize after reset
        repeat(100) @(posedge clk_50);

        // Initialize edge detection signals
        prev_vs = VGA_VS;
        prev_hs = VGA_HS;
        line_count = 0;

        $display("Starting VGA_VS timing verification...");

        // Strategy: Detect the vertical sync pulse (VGA_VS falling edge) to
        // synchronize our line counter. After the sync pulse ends (VGA_VS rising
        // edge), we are at the start of the back porch. Count VGA_HS falling edges
        // to track vertical line numbers.

        // Wait for the first VGA_VS falling edge (start of vertical sync pulse)
        $display("Waiting for vertical sync pulse...");
        wait_falling_edge(VGA_VS, prev_vs);
        $display("Vertical sync pulse started.");

        // Now wait for VGA_VS rising edge (end of vertical sync pulse)
        // At this point, vc should be 493 (first line of back porch)
        wait_rising_edge(VGA_VS, prev_vs);
        $display("Vertical sync pulse ended. Back porch begins.");

        // We are now at vc = 493 (first back porch line).
        line_count = 493;

        // Verify VGA_VS is high at vc=493 (back porch)
        check_vs_at_line(line_count, VGA_VS);

        // Now track VGA_HS falling edges to count lines through the rest of the frame
        // and into the next frame.
        // We will verify VGA_VS for every line in one complete frame.

        // First, complete the current frame from vc=493 to vc=523,
        // then vc wraps to 0 through 492 of the next frame.

        $display("Tracking lines through back porch (493 to 523)...");
        // Back porch: vc 493 to 523
        for (test_line = 494; test_line < 524; test_line = test_line + 1) begin
            wait_next_hs_falling(prev_hs);
            line_count = test_line;
            check_vs_at_line(line_count, VGA_VS);
        end

        // Now we are at the end of vc=523. The next VGA_HS falling edge
        // should take us to vc=0 (visible region start).
        $display("Testing frame end: vc 523 -> 0...");
        wait_next_hs_falling(prev_hs);
        line_count = 0;
        check_vs_at_line(line_count, VGA_VS);

        // Visible region: vc 0 to 479
        $display("Testing visible region (vc 0 to 479)...");
        for (test_line = 1; test_line < 480; test_line = test_line + 1) begin
            wait_next_hs_falling(prev_hs);
            line_count = test_line;
            check_vs_at_line(line_count, VGA_VS);
        end

        // Front porch: vc 480 to 490
        $display("Testing front porch (vc 480 to 490)...");
        for (test_line = 480; test_line < 491; test_line = test_line + 1) begin
            wait_next_hs_falling(prev_hs);
            line_count = test_line;
            check_vs_at_line(line_count, VGA_VS);
        end

        // Sync pulse: vc 491 to 492
        $display("Testing sync pulse (vc 491 to 492)...");
        for (test_line = 491; test_line < 493; test_line = test_line + 1) begin
            wait_next_hs_falling(prev_hs);
            line_count = test_line;
            check_vs_at_line(line_count, VGA_VS);
        end

        // Verify that VGA_VS is low during the entire sync pulse by checking
        // that it was low when we entered this region and remains low.
        // (Already verified per-line above.)

        // Additional check: verify VGA_VS transitions correctly at sync pulse boundaries.
        // We already verified vc=490 (front porch, VS high) and vc=491 (sync, VS low).
        // Now verify vc=492 (sync, VS low) and vc=493 (back porch, VS high) in the next frame.

        // Wait for vc=493 of the next frame
        wait_next_hs_falling(prev_hs);
        line_count = 493;
        check_vs_at_line(line_count, VGA_VS);

        // Verify the last back porch count (vc=523) in this second frame
        $display("Testing last back porch count (vc=523) in second frame...");
        for (test_line = 494; test_line < 524; test_line = test_line + 1) begin
            wait_next_hs_falling(prev_hs);
            line_count = test_line;
            check_vs_at_line(line_count, VGA_VS);
        end

        // Verify vc=523 specifically
        if (line_count != 523) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=523, got %0d", line_count);
        end
        check_vs_at_line(523, VGA_VS);

        // Verify frame wrap to vc=0
        wait_next_hs_falling(prev_hs);
        line_count = 0;
        check_vs_at_line(line_count, VGA_VS);

        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout
        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Simulation timeout");
    end

endmodule
