module tb_REQ_HORIZONTAL_SYNC_TIMING;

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

    // Internal expected state tracking
    integer hc_expected;
    integer cycle_count;

    // Task to apply reset
    task apply_reset();
        begin
            reset_n = 1'b0;
            SW      = 9'd0;
            pixel   = 3'd0;
            read_data = 3'd0;
            @(posedge clk_50);
            @(posedge clk_50);
            reset_n = 1'b1;
            @(posedge clk_50);
        end
    endtask

    // Function to compute expected VGA_HS for a given hc value
    function automatic logic expected_vga_hs(input integer hc);
        begin
            // Visible region: 0..639
            // Front porch: 640..655
            // Sync pulse: 656..751
            // Back porch: 752..799
            if ((hc >= 0 && hc < 640) ||
                (hc >= 640 && hc < 656) ||
                (hc >= 752 && hc < 800)) begin
                expected_vga_hs = 1'b1;
            end else if (hc >= 656 && hc < 752) begin
                expected_vga_hs = 1'b0;
            end else begin
                expected_vga_hs = 1'bx;
            end
        end
    endfunction

    // Task to advance one 25 MHz cycle (two 50 MHz cycles)
    // Checks DUT output based on CURRENT hc_expected, then updates hc_expected
    task advance_and_check(input integer expected_hc);
        logic exp_hs;
        begin
            // Wait for the 25 MHz cycle to complete (two posedge clk_50)
            @(posedge clk_50);
            @(posedge clk_50);

            // After the clock edge, DUT outputs reflect the state for expected_hc
            // Check VGA_HS against the expected value for this hc
            exp_hs = expected_vga_hs(expected_hc);
            if (VGA_HS !== exp_hs) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d. Expected %b, got %b",
                       expected_hc, exp_hs, VGA_HS);
            end

            // Update hc_expected for the next cycle
            if (expected_hc == 799) begin
                hc_expected = 0;
            end else begin
                hc_expected = expected_hc + 1;
            end
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize signals
        clk_50   = 1'b0;
        reset_n  = 1'b1;
        SW       = 9'd0;
        pixel    = 3'd0;
        read_data = 3'd0;

        // Apply reset
        apply_reset();

        // After reset, hc should be 0
        hc_expected = 0;

        // Check initial state after reset (hc=0, visible region, VGA_HS high)
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After reset, VGA_HS should be high (visible region). Got %b", VGA_HS);
        end

        // Test scenario: visible_region (hc 0 to 639)
        $display("Testing visible region (hc 0..639)...");
        for (cycle_count = 0; cycle_count < 640; cycle_count = cycle_count + 1) begin
            advance_and_check(cycle_count);
        end

        // Test scenario: front_porch (hc 640 to 655)
        $display("Testing front porch (hc 640..655)...");
        for (cycle_count = 640; cycle_count < 656; cycle_count = cycle_count + 1) begin
            advance_and_check(cycle_count);
        end

        // Test scenario: sync_pulse (hc 656 to 751)
        $display("Testing sync pulse (hc 656..751)...");
        for (cycle_count = 656; cycle_count < 752; cycle_count = cycle_count + 1) begin
            advance_and_check(cycle_count);
        end

        // Test scenario: back_porch (hc 752 to 799)
        $display("Testing back porch (hc 752..799)...");
        for (cycle_count = 752; cycle_count < 800; cycle_count = cycle_count + 1) begin
            advance_and_check(cycle_count);
        end

        // Test scenario: line_end (hc=799 -> hc=0 transition)
        $display("Testing line end (hc=799 -> 0)...");
        // At this point, hc_expected should be 0 (wrapped around after hc=799)
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After line end, expected hc=0, but hc_expected=%0d", hc_expected);
        end
        // Verify VGA_HS is high at hc=0 (visible region)
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After line end, VGA_HS should be high (visible region). Got %b", VGA_HS);
        end

        // Test scenario: last_back_porch_count (hc=799 explicitly)
        // Run another full line to verify hc=799 behavior
        $display("Testing last back porch count (hc=799) explicitly...");
        for (cycle_count = 0; cycle_count < 799; cycle_count = cycle_count + 1) begin
            advance_and_check(cycle_count);
        end
        // Now advance through hc=799
        advance_and_check(799);
        // After hc=799, hc_expected should be 0
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After hc=799, expected hc=0, but got %0d", hc_expected);
        end
        // VGA_HS should be high at hc=0
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After hc=799, VGA_HS should be high (visible). Got %b", VGA_HS);
        end

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
