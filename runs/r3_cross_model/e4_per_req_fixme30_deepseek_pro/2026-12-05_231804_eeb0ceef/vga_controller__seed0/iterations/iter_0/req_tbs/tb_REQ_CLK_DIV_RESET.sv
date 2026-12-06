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
    // The DUT does not expose clk_25 directly, but we can infer it from
    // the behavior of hc and other signals that are clocked by clk_25.
    // However, the specification requires checking clk_25 directly.
    // Since clk_25 is internal, we need to access it via hierarchical path.
    // Icarus Verilog supports hierarchical access.
    wire clk_25_internal;
    assign clk_25_internal = tb_REQ_CLK_DIV_RESET.dut.clk_25;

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
    task apply_reset;
        begin
            reset_n = 1'b0;
            repeat(5) @(posedge clk_50);
            reset_n = 1'b1;
        end
    endtask

    // Task to check clk_25 value
    task check_clk_25_value;
        input logic expected;
        input string reason;
        begin
            if (clk_25_internal !== expected) begin
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] %s - Expected clk_25 = %b, got %b",
                       reason, expected, clk_25_internal);
            end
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

    // Main test sequence
    initial begin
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
        // =============================================
        $display("Running test: reset_active");

        // Apply reset
        reset_n = 1'b0;
        wait_clk50(3); // Wait a few cycles while reset is active

        // Check that clk_25 is 0 during reset
        check_clk_25_value(1'b0, "reset_active: clk_25 should be 0 during reset");

        // =============================================
        // Test 2: clock_toggle
        // Description: When reset is released, clk_25 toggles on every
        // rising edge of clk_50, producing a 25 MHz clock.
        // =============================================
        $display("Running test: clock_toggle");

        // Release reset
        reset_n = 1'b1;

        // After reset release, clk_25 should start toggling.
        // It toggles on every rising edge of clk_50.
        // Let's sample clk_25 just after each rising edge of clk_50
        // to verify the toggle pattern.

        // Wait for the first rising edge of clk_50 after reset release
        @(posedge clk_50);
        // At this point, clk_25 should have toggled to 1 (since it was 0 during reset)
        // But we need to allow a small delta delay for the DUT to update.
        #1;
        check_clk_25_value(1'b1, "clock_toggle: clk_25 should be 1 after first posedge clk_50 post-reset");

        // Now check the next few toggles
        // clk_25 should toggle on every posedge clk_50
        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b0, "clock_toggle: clk_25 should be 0 after second posedge clk_50");

        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b1, "clock_toggle: clk_25 should be 1 after third posedge clk_50");

        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b0, "clock_toggle: clk_25 should be 0 after fourth posedge clk_50");

        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b1, "clock_toggle: clk_25 should be 1 after fifth posedge clk_50");

        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b0, "clock_toggle: clk_25 should be 0 after sixth posedge clk_50");

        // Additional check: Verify that clk_25 does not toggle on negedge clk_50
        // Wait for a negedge and check that clk_25 remains stable
        @(negedge clk_50);
        #1;
        // clk_25 should still be 0 (unchanged from previous posedge)
        check_clk_25_value(1'b0, "clock_toggle: clk_25 should remain 0 after negedge clk_50");

        // Now apply reset again and verify clk_25 goes to 0
        $display("Running test: reset_active_again");
        reset_n = 1'b0;
        wait_clk50(2);
        check_clk_25_value(1'b0, "reset_active_again: clk_25 should be 0 during second reset");

        // Release reset and verify toggling resumes correctly
        reset_n = 1'b1;
        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b1, "clock_toggle_after_second_reset: clk_25 should be 1 after first posedge clk_50");

        @(posedge clk_50);
        #1;
        check_clk_25_value(1'b0, "clock_toggle_after_second_reset: clk_25 should be 0 after second posedge clk_50");

        // All checks passed
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

endmodule
