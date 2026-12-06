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
    reg previous_vs;
    integer hs_toggle_count;
    integer clk50_count_during_hs_period;
    integer expected_clk50_per_hs_period;
    reg hs_prev;
    reg hs_curr;
    reg vs_prev;
    reg vs_curr;

    initial begin
        // Initialize
        clk_50   = 1'b0;
        reset_n  = 1'b1;  // Start inactive, will be reset in task
        SW       = 9'h0;
        pixel    = 3'h0;
        read_data = 3'h0;
        hs_toggle_count = 0;

        // ============================================
        // Test 1: reset_active
        // Description: On reset (reset_n low), the 25 MHz divided clock (clk_25)
        // is cleared to 0. Since clk_25 is internal, we verify that the DUT
        // outputs that depend on clk_25 (VGA_HS, VGA_VS) remain static while
        // reset is held low, indicating clk_25 is not toggling.
        // ============================================
        $display("Starting test: reset_active");
        apply_reset();
        // Now hold reset_n low
        reset_n = 1'b0;
        wait_clk50(20);
        // Sample VGA_HS and VGA_VS state
        previous_hs = VGA_HS;
        previous_vs = VGA_VS;
        // Wait more cycles and check that outputs do not change
        wait_clk50(20);
        if (VGA_HS !== previous_hs) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] reset_active: VGA_HS changed while reset_n is low, clk_25 may not be cleared.");
        end
        if (VGA_VS !== previous_vs) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] reset_active: VGA_VS changed while reset_n is low, clk_25 may not be cleared.");
        end
        $display("PASS: reset_active - outputs stable during reset");

        // ============================================
        // Test 2: clock_toggle
        // Description: When reset is released, clk_25 toggles on every rising
        // edge of clk_50, producing a 25 MHz clock from the 50 MHz input.
        // We verify this by measuring the VGA_HS period in clk_50 cycles.
        // For standard VGA 640x480@60Hz, horizontal total = 800 clk_25 cycles,
        // which equals 1600 clk_50 cycles.
        // ============================================
        $display("Starting test: clock_toggle");
        // Release reset
        reset_n = 1'b1;
        // Wait for DUT to stabilize after reset
        wait_clk50(50);

        // Measure VGA_HS period: time between two consecutive rising edges
        // First, synchronize to a rising edge of VGA_HS
        // Wait until VGA_HS is low, then wait for rising edge
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
        end
        while (VGA_HS !== 1'b1) begin
            @(posedge clk_50);
        end
        // Now at a rising edge. Start counting from the next clk_50 cycle.
        clk50_count_during_hs_period = 0;
        // Wait for VGA_HS to go low, then high again
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
            clk50_count_during_hs_period = clk50_count_during_hs_period + 1;
        end
        while (VGA_HS !== 1'b1) begin
            @(posedge clk_50);
            clk50_count_during_hs_period = clk50_count_during_hs_period + 1;
        end
        // Now we have the number of clk_50 cycles between two rising edges.
        expected_clk50_per_hs_period = 1600;
        if (clk50_count_during_hs_period !== expected_clk50_per_hs_period) begin
            $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clock_toggle: VGA_HS period is %0d clk_50 cycles, expected %0d. clk_25 may not be toggling correctly.",
                   clk50_count_during_hs_period, expected_clk50_per_hs_period);
        end
        $display("PASS: clock_toggle - VGA_HS period matches 25 MHz clock (1600 clk_50 cycles)");

        // Additional check: Verify that VGA_HS toggles multiple times,
        // confirming continuous operation of clk_25
        hs_toggle_count = 0;
        hs_prev = VGA_HS;
        for (i = 0; i < 10000; i = i + 1) begin
            @(posedge clk_50);
            hs_curr = VGA_HS;
            if (hs_curr !== hs_prev) begin
                hs_toggle_count = hs_toggle_count + 1;
                hs_prev = hs_curr;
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
