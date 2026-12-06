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
    integer vc_expected;
    integer cycle_count;
    reg    vsenable_expected;
    reg    vga_hs_expected;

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

    // Task to wait for N clk_50 cycles (posedge)
    task wait_clk50(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_50);
            end
        end
    endtask

    // Task to advance one 25 MHz cycle (two 50 MHz cycles)
    // and update expected state
    task advance_25mhz_cycle();
        begin
            // Wait for two posedge clk_50 to complete one clk_25 cycle
            @(posedge clk_50);
            @(posedge clk_50);

            // Update expected horizontal counter
            if (hc_expected == 799) begin
                hc_expected = 0;
                vsenable_expected = 1'b1;
            end else begin
                hc_expected = hc_expected + 1;
                vsenable_expected = 1'b0;
            end

            // Determine expected VGA_HS based on hc_expected
            // Visible region: 0..639
            // Front porch: 640..655
            // Sync pulse: 656..751
            // Back porch: 752..799
            if ((hc_expected >= 0 && hc_expected < 640) ||
                (hc_expected >= 640 && hc_expected < 656) ||
                (hc_expected >= 752 && hc_expected < 800)) begin
                vga_hs_expected = 1'b1;
            end else if (hc_expected >= 656 && hc_expected < 752) begin
                vga_hs_expected = 1'b0;
            end else begin
                vga_hs_expected = 1'bx; // should never happen
            end
        end
    endtask

    // Task to check VGA_HS against expected value
    task check_vga_hs(input integer hc_val);
        begin
            if (VGA_HS !== vga_hs_expected) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d. Expected %b, got %b",
                       hc_val, vga_hs_expected, VGA_HS);
            end
        end
    endtask

    // Task to check vsenable behavior indirectly through hc reset
    // We cannot directly observe vsenable, but we can observe that
    // after hc=799, the next cycle hc should be 0 (reset).
    // Also, we can check that VGA_HS follows the expected pattern
    // which indirectly confirms vsenable assertion at line end.
    // The specification says: "When hc reaches 799, it resets to 0
    // and vsenable is asserted to signal the end of a horizontal line."
    // We verify hc reset by checking VGA_HS pattern continuity.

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

        // After reset, hc should be 0, vsenable should be 0
        hc_expected = 0;
        vsenable_expected = 1'b0;
        vga_hs_expected = 1'b1; // hc=0 is in visible region

        // Check initial state after reset
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After reset, VGA_HS should be high (visible region). Got %b", VGA_HS);
        end

        // Test scenario: visible_region (hc 0 to 639)
        $display("Testing visible region (hc 0..639)...");
        for (cycle_count = 0; cycle_count < 640; cycle_count = cycle_count + 1) begin
            advance_25mhz_cycle();
            check_vga_hs(hc_expected);
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in visible region at hc=%0d", hc_expected);
            end
        end

        // Test scenario: front_porch (hc 640 to 655)
        $display("Testing front porch (hc 640..655)...");
        for (cycle_count = 640; cycle_count < 656; cycle_count = cycle_count + 1) begin
            advance_25mhz_cycle();
            check_vga_hs(hc_expected);
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in front porch at hc=%0d", hc_expected);
            end
        end

        // Test scenario: sync_pulse (hc 656 to 751)
        $display("Testing sync pulse (hc 656..751)...");
        for (cycle_count = 656; cycle_count < 752; cycle_count = cycle_count + 1) begin
            advance_25mhz_cycle();
            check_vga_hs(hc_expected);
            if (VGA_HS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low in sync pulse at hc=%0d", hc_expected);
            end
        end

        // Test scenario: back_porch (hc 752 to 799)
        $display("Testing back porch (hc 752..799)...");
        for (cycle_count = 752; cycle_count < 800; cycle_count = cycle_count + 1) begin
            advance_25mhz_cycle();
            check_vga_hs(hc_expected);
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high in back porch at hc=%0d", hc_expected);
            end
        end

        // Test scenario: line_end (hc=799 -> hc=0 transition)
        $display("Testing line end (hc=799 -> 0)...");
        // At this point, hc_expected should be 799 from the last back_porch cycle
        if (hc_expected != 799) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=799 before line end, but hc_expected=%0d", hc_expected);
        end
        // Advance one more cycle: hc should become 0
        advance_25mhz_cycle();
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After line end, expected hc=0, but hc_expected=%0d", hc_expected);
        end
        check_vga_hs(hc_expected);
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After line end, VGA_HS should be high (visible region). Got %b", VGA_HS);
        end

        // Test scenario: last_back_porch_count (hc=799 specifically)
        // We already covered hc=799 in the back_porch loop, but let's explicitly
        // verify that at hc=799, VGA_HS is high (back porch).
        // We'll run another full line to capture hc=799 again and check.
        $display("Testing last back porch count (hc=799) explicitly...");
        // We are now at hc=0. Run through the entire line until hc=799.
        for (cycle_count = 0; cycle_count < 799; cycle_count = cycle_count + 1) begin
            advance_25mhz_cycle();
            check_vga_hs(hc_expected);
        end
        // Now hc_expected should be 799
        if (hc_expected != 799) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=799, but got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] At hc=799 (back porch), VGA_HS should be high. Got %b", VGA_HS);
        end

        // Additional check: verify that after hc=799, the next cycle is hc=0
        // and VGA_HS is high (visible region).
        advance_25mhz_cycle();
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After hc=799, expected hc=0, but got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After hc=799, VGA_HS should be high (visible). Got %b", VGA_HS);
        end

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
