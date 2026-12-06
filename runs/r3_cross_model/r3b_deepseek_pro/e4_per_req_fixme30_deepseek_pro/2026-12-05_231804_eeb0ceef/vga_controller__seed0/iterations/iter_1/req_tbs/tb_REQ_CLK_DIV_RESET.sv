module tb_REQ_CLK_DIV_RESET;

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

    // Instantiate DUT
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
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

    // Task to apply reset and hold for specified number of clk_50 cycles
    task apply_reset;
        input integer hold_cycles;
        integer i;
        begin
            reset_n = 1'b0;
            for (i = 0; i < hold_cycles; i = i + 1) begin
                @(posedge clk_50);
            end
            reset_n = 1'b1;
        end
    endtask

    // Task to wait for a specific number of clk_50 cycles
    task wait_clk50;
        input integer cycles;
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge clk_50);
            end
        end
    endtask

    // Task to check that a signal equals an expected value
    task check_signal;
        input integer actual;
        input integer expected;
        input string reason;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] %s - Expected %0d, got %0d",
                       reason, expected, actual);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Variables for tracking expected behavior
        reg        prev_hs;
        reg        prev_vs;
        reg [10:0] prev_read_addr;
        reg        hc_changed;
        reg        vc_changed;
        reg        addr_changed;
        integer    i;

        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Wait a few cycles before starting tests
        wait_clk50(2);

        // =============================================
        // Test 1: reset_active
        // Description: On reset (reset_n low), clk_25 is cleared to 0.
        // Since clk_25 is internal, we verify that signals clocked by
        // clk_25 (VGA_HS, VGA_VS, read_addr) are frozen during reset.
        // =============================================
        $display("Running test: reset_active");

        // Apply reset
        reset_n = 1'b0;
        wait_clk50(3); // Wait a few cycles while reset is active

        // Sample outputs during reset
        prev_hs        = VGA_HS;
        prev_vs        = VGA_VS;
        prev_read_addr = read_addr;

        // Wait more cycles while reset is still active
        wait_clk50(5);

        // Check that outputs have not changed (clk_25 is frozen at 0)
        check_signal(VGA_HS, prev_hs, "reset_active: VGA_HS should be frozen during reset");
        check_signal(VGA_VS, prev_vs, "reset_active: VGA_VS should be frozen during reset");
        check_signal(read_addr, prev_read_addr, "reset_active: read_addr should be frozen during reset");

        // =============================================
        // Test 2: clock_toggle
        // Description: When reset is released, clk_25 toggles on every
        // rising edge of clk_50, producing a 25 MHz clock.
        // We verify this by checking that signals clocked by clk_25
        // (VGA_HS, VGA_VS, read_addr) update on every second clk_50
        // rising edge after reset release.
        // =============================================
        $display("Running test: clock_toggle");

        // Release reset
        reset_n = 1'b1;

        // Wait for the first posedge of clk_50 after reset release
        @(posedge clk_50);
        #1; // Allow DUT to settle

        // Sample initial values after reset release
        prev_hs        = VGA_HS;
        prev_vs        = VGA_VS;
        prev_read_addr = read_addr;

        // Now check that outputs change only on every second clk_50 posedge
        // (i.e., on clk_25 rising edges)
        for (i = 0; i < 10; i = i + 1) begin
            // Wait for one clk_50 posedge
            @(posedge clk_50);
            #1;

            // On odd clk_50 edges (clk_25 rising edge), outputs may change
            // On even clk_50 edges (clk_25 falling edge), outputs should be stable
            if (i % 2 == 0) begin
                // This is a clk_25 falling edge (even clk_50 edge after reset release)
                // Outputs should remain stable
                check_signal(VGA_HS, prev_hs, "clock_toggle: VGA_HS should be stable on clk_25 falling edge");
                check_signal(VGA_VS, prev_vs, "clock_toggle: VGA_VS should be stable on clk_25 falling edge");
                check_signal(read_addr, prev_read_addr, "clock_toggle: read_addr should be stable on clk_25 falling edge");
            end else begin
                // This is a clk_25 rising edge (odd clk_50 edge)
                // Outputs may change; update expected values for next check
                prev_hs        = VGA_HS;
                prev_vs        = VGA_VS;
                prev_read_addr = read_addr;
            end
        end

        // ==============================================
        // Test 3: reset_active_again
        // Verify that re-applying reset clears clk_25 to 0 again
        // ==============================================
        $display("Running test: reset_active_again");

        // Apply reset again
        reset_n = 1'b0;
        wait_clk50(3);

        // Sample outputs during second reset
        prev_hs        = VGA_HS;
        prev_vs        = VGA_VS;
        prev_read_addr = read_addr;

        // Wait more cycles while reset is active
        wait_clk50(5);

        // Check that outputs are frozen (clk_25 is 0)
        check_signal(VGA_HS, prev_hs, "reset_active_again: VGA_HS should be frozen during second reset");
        check_signal(VGA_VS, prev_vs, "reset_active_again: VGA_VS should be frozen during second reset");
        check_signal(read_addr, prev_read_addr, "reset_active_again: read_addr should be frozen during second reset");

        // Release reset and verify toggling resumes
        reset_n = 1'b1;
        @(posegde clk_50);
        #1;

        prev_hs        = VGA_HS;
        prev_vs        = VGA_VS;
        prev_read_addr = read_addr;

        // Verify toggling pattern resumes correctly
        for (i = 0; i < 6; i = i + 1) begin
            @(posegde clk_50);
            #1;

            if (i % 2 == 0) begin
                check_signal(VGA_HS, prev_hs, "clock_toggle_after_second_reset: VGA_HS should be stable on clk_25 falling edge");
                check_signal(VGA_VS, prev_vs, "clock_toggle_after_second_reset: VGA_VS should be stable on clk_25 falling edge");
                check_signal(read_addr, prev_read_addr, "clock_toggle_after_second_reset: read_addr should be stable on clk_25 falling edge");
            end else begin
                prev_hs        = VGA_HS;
                prev_vs        = VGA_VS;
                prev_read_addr = read_addr;
            end
        end

        // All checks passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

endmodule
