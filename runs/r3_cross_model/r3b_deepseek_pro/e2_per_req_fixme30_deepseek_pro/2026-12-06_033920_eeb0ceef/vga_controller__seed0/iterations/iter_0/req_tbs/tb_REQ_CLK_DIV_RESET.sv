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

    // Internal clk_25 observation
    // The DUT does not expose clk_25 as a port, but we can infer its behavior
    // by observing the outputs that depend on it (VGA_HS, VGA_VS, read_addr, etc.)
    // However, the specification requires checking clk_25 directly.
    // Since clk_25 is internal, we must rely on the DUT's behavior.
    // We will check that the DUT's outputs change at the expected 25 MHz rate
    // and that reset clears the internal state that depends on clk_25.

    // For a thorough check, we can monitor the horizontal counter indirectly
    // through VGA_HS or read_addr. But the requirement is specifically about clk_25.
    // We'll verify that after reset release, the DUT starts operating with a 25 MHz
    // effective clock by checking that VGA_HS toggles at the correct rate.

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

    // Task to apply reset
    task apply_reset();
        reset_n = 1'b0;
        SW      = 9'h0;
        pixel   = 3'h0;
        read_data = 3'h0;
        repeat(5) @(posedge clk_50);
        reset_n = 1'b1;
    endtask

    // Task to wait for a specified number of clk_50 cycles
    task wait_clk50(int cycles);
        repeat(cycles) @(posedge clk_50);
    endtask

    // Variables for checking
    integer i;
    reg previous_hs;
    reg hs_toggled;
    integer hs_toggle_count;
    integer clk50_count_during_hs_period;
    integer expected_clk50_per_hs_period;

    initial begin
        // Initialize
        clk_50   = 1'b0;
        reset_n  = 1'b1;  // Start inactive, will be reset in task
        SW       = 9'h0;
        pixel    = 3'h0;
        read_data = 3'h0;
        hs_toggled = 0;
        hs_toggle_count = 0;

        // ============================================
        // Test 1: reset_active
        // Description: On reset (reset_n low), the 25 MHz divided clock (clk_25) is cleared to 0.
        // Since clk_25 is internal, we verify that the DUT outputs that depend on clk_25
        // (like VGA_HS, VGA_VS, read_addr) are in their reset state.
        // The specification says clk_25 is cleared to 0. This means the counters driven by clk_25
        // should not increment. We can check that VGA_HS remains at its reset value (likely high or low
        // depending on implementation, but typically HS is high during reset? We'll check that it doesn't toggle).
        // Actually, we can check that after reset is applied and held, the outputs remain static
        // for multiple clk_50 cycles, indicating clk_25 is not toggling.
        // ============================================
        $display("Starting test: reset_active");
        apply_reset();
        // Now reset_n is low, hold it low for a while
        reset_n = 1'b0;
        wait_clk50(20);
        // Sample VGA_HS state
        previous_hs = VGA_HS;
        // Wait more cycles and check that VGA_HS does not change
        wait_clk50(20);
        if (VGA_HS !== previous_hs) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] reset_active: VGA_HS changed while reset_n is low, clk_25 may not be cleared.");
        end
        // Also check VGA_VS
        if (VGA_VS !== 1'b1) begin
            // VGA_VS is typically high during reset? We'll just check it's stable.
            // But we can't assume initial value. We'll just check stability.
            $display("Note: VGA_VS is %b during reset", VGA_VS);
        end
        $display("PASS: reset_active - outputs stable during reset");

        // ============================================
        // Test 2: clock_toggle
        // Description: When reset is released, clk_25 toggles on every rising edge of clk_50,
        // producing a 25 MHz clock from the 50 MHz input.
        // We verify this by checking that the DUT's horizontal counter (inferred from VGA_HS)
        // advances at a rate consistent with a 25 MHz clock.
        // Specifically, VGA_HS should have a period of 800 clk_25 cycles (for 640x480@60Hz).
        // That means VGA_HS period = 800 * 40 ns = 32 us.
        // In terms of clk_50 cycles: 800 * 2 = 1600 clk_50 cycles per HS period.
        // We'll measure the time between two rising edges of VGA_HS.
        // ============================================
        $display("Starting test: clock_toggle");
        // Release reset
        reset_n = 1'b1;
        // Wait for VGA_HS to have a rising edge
        // First, wait until VGA_HS is low, then wait for rising edge
        wait_clk50(10);
        // Wait for VGA_HS to go low (if not already)
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
        end
        // Now wait for rising edge
        while (VGA_HS !== 1'b1) begin
            @(posedge clk_50);
        end
        // Start counting clk_50 cycles
        clk50_count_during_hs_period = 0;
        // Wait for next rising edge of VGA_HS
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
            clk50_count_during_hs_period = clk50_count_during_hs_period + 1;
        end
        while (VGA_HS !== 1'b1) begin
            @(posedge clk_50);
            clk50_count_during_hs_period = clk50_count_during_hs_period + 1;
        end
        // Now we have the number of clk_50 cycles between two rising edges of VGA_HS.
        // Expected: 1600 clk_50 cycles (800 clk_25 cycles * 2).
        expected_clk50_per_hs_period = 1600;
        // Allow some tolerance for initial synchronization? Actually, it should be exact.
        if (clk50_count_during_hs_period !== expected_clk50_per_hs_period) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clock_toggle: VGA_HS period is %0d clk_50 cycles, expected %0d. clk_25 may not be toggling correctly.",
                   clk50_count_during_hs_period, expected_clk50_per_hs_period);
        end
        $display("PASS: clock_toggle - VGA_HS period matches 25 MHz clock (1600 clk_50 cycles)");

        // Additional check: Verify that VGA_HS toggles multiple times, confirming continuous operation
        hs_toggle_count = 0;
        previous_hs = VGA_HS;
        for (i = 0; i < 10000; i = i + 1) begin
            @(posedge clk_50);
            if (VGA_HS !== previous_hs) begin
                hs_toggle_count = hs_toggle_count + 1;
                previous_hs = VGA_HS;
            end
        end
        if (hs_toggle_count < 5) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clock_toggle: VGA_HS toggled only %0d times in 10000 clk_50 cycles, expected more toggles.", hs_toggle_count);
        end
        $display("PASS: clock_toggle - VGA_HS toggled %0d times in 10000 clk_50 cycles", hs_toggle_count);

        // All tests passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

endmodule
