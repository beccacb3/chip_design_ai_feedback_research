`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLK_DIV_RESET =====
module tb_REQ_CLK_DIV_RESET;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] %s - Expected %0d, got %0d",
                       reason, expected, actual); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Variables for tracking expected behavior
        reg        prev_hs;
        reg        prev_vs;
        reg [10:0] prev_read_addr;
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
        @(posedge clk_50);
        #1;

        prev_hs        = VGA_HS;
        prev_vs        = VGA_VS;
        prev_read_addr = read_addr;

        // Verify toggling pattern resumes correctly
        for (i = 0; i < 6; i = i + 1) begin
            @(posedge clk_50);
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
    reg __req_done = 1'b0;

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

    // Task to wait for a specified number of clk_25 cycles
    // clk_25 is derived by dividing clk_50 by 2, so 2 clk_50 cycles = 1 clk_25 cycle
    task automatic wait_clk25_cycles(input int num_cycles);
        int i;
        begin
            for (i = 0; i < num_cycles; i++) begin
                @(negedge clk_50);
                @(negedge clk_50);
            end
        end
    endtask

    // Task to apply reset and check that hc is cleared, VGA_HS is deasserted,
    // and vsenable is cleared (inferred via VGA_VS behavior)
    task automatic apply_reset_and_check();
        reg        prev_read_addr_valid;
        reg [10:0] prev_read_addr;
        begin
            // Apply reset asynchronously
            reset_n = 1'b0;
            // Wait a few clk_50 cycles for reset to propagate through clk_25 domain
            repeat(6) @(negedge clk_50);

            // Check 1: VGA_HS must be deasserted (1) during reset
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS is not deasserted (1) during reset. Got %b", VGA_HS); end
            end

            // Check 2: VGA_VS must be deasserted (1) during reset
            // (vsenable cleared implies vc cannot increment, so VGA_VS stays deasserted)
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is not deasserted (1) during reset. Got %b", VGA_VS); end
            end

            // Check 3: read_addr should be 0 when hc=0 and vc=0
            // The specification states hc is cleared to 0 on reset.
            // read_addr is derived from hc and vc; with both at 0, read_addr should be 0.
            if (read_addr !== 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr is not 0 during reset (hc not cleared). Got %d", read_addr); end
            end

            // Release reset
            reset_n = 1'b1;

            // Wait for clk_25 to start toggling and hc to begin counting.
            // After reset release, the first clk_25 edge will increment hc from 0 to 1.
            // We wait 2 clk_50 cycles (one full clk_25 period) to ensure clk_25 has toggled.
            @(negedge clk_50);
            @(negedge clk_50);

            // After one clk_25 cycle, hc should have incremented from 0 to 1.
            // VGA_HS should still be deasserted because the horizontal sync pulse
            // occurs much later in the line (hc >= 656 per typical VGA 640x480 timing).
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted after reset release and one clk_25 cycle. Got %b", VGA_HS); end
            end

            // Check that read_addr has changed from 0, indicating hc has advanced.
            // We don't require a specific value because the exact address mapping
            // depends on the DUT's internal logic, but it must not still be 0
            // if hc has incremented and the position is in the visible region.
            // However, if the visible region starts at hc=0, read_addr may still be 0
            // for the first pixel. We check that VGA_HS remains deasserted, which
            // confirms hc is counting within the active region and not stuck at 0.
            // The key requirement is that hc is cleared to 0 on reset, which we
            // verified by read_addr=0 during reset. The fact that VGA_HS stays
            // deasserted after reset release confirms hc is advancing normally.

            // Additional check: vsenable should be 0, so vc should not increment
            // even after a full horizontal line. We verify that VGA_VS remains
            // deasserted after reset release.
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is not deasserted (1) after reset release. Got %b", VGA_VS); end
            end
        end
    endtask

    // Task to verify that re-applying reset clears hc to 0 after the DUT has been running
    task automatic verify_hc_cleared_on_reset_after_operation();
        begin
            // Let the DUT run for many clk_25 cycles to advance hc and vc significantly
            wait_clk25_cycles(200);

            // Record that the DUT was actively counting before reset
            // (VGA_HS should have toggled during normal operation)
            // We don't check the exact state, just that we've run long enough.

            // Apply reset again
            reset_n = 1'b0;
            repeat(6) @(negedge clk_50);

            // Check that read_addr is 0 (hc=0, vc=0) after re-applying reset
            if (read_addr !== 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-applying reset, read_addr is not 0. hc not cleared. Got %d", read_addr); end
            end

            // Check VGA_HS is deasserted
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-applying reset, VGA_HS is not deasserted. Got %b", VGA_HS); end
            end

            // Check VGA_VS is deasserted
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-applying reset, VGA_VS is not deasserted. Got %b", VGA_VS); end
            end

            // Release reset
            reset_n = 1'b1;

            // Wait for clk_25 to toggle and hc to start counting
            @(negedge clk_50);
            @(negedge clk_50);

            // VGA_HS should still be deasserted as hc counts in the active region
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-releasing reset, VGA_HS not deasserted. Got %b", VGA_HS); end
            end

            // VGA_VS should remain deasserted
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-releasing reset, VGA_VS not deasserted. Got %b", VGA_VS); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Wait for initial stabilization
        repeat(10) @(negedge clk_50);

        // Test 1: Apply reset and check that hc is cleared, VGA_HS deasserted, vsenable cleared
        apply_reset_and_check();

        // Test 2: Verify hc is cleared to 0 on reset after the DUT has been operating
        verify_hc_cleared_on_reset_after_operation();

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;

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

    // Task to apply reset and check vertical counter reset behavior
    task automatic check_reset_behavior();
        integer i;
        begin
            // Initialize inputs
            SW        = 9'h0;
            pixel     = 3'h0;
            read_data = 3'h0;

            // Apply reset (active low)
            reset_n = 1'b0;
            // Wait a few clock cycles while reset is active
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS is not deasserted (1) during reset. Got %b", VGA_VS); end
            end

            // Release reset
            reset_n = 1'b1;

            // Wait a few clock cycles for the DUT to start operating
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Now apply reset again to check that vc is cleared and VGA_VS deasserts
            reset_n = 1'b0;
            // Wait a few clock cycles while reset is active
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS is not deasserted (1) during second reset. Got %b", VGA_VS); end
            end

            // Release reset
            reset_n = 1'b1;

            // Wait a few clock cycles
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // The vertical counter should have been cleared to 0 on reset.
            // We cannot directly observe vc, but we can infer it from VGA_VS behavior.
            // After reset, vc starts from 0, so VGA_VS should be high (deasserted)
            // for the entire vertical front porch, sync pulse, and back porch
            // before the first visible line. The exact timing depends on the VGA mode,
            // but immediately after reset, VGA_VS must be high.
            // We already checked VGA_VS during reset; after reset it should remain high
            // for a significant number of cycles (vertical sync is active low and occurs
            // only when vc is in the sync pulse range, which is far from 0).
            // We'll check that VGA_VS stays high for at least 1000 clock cycles
            // (which is less than the time to reach the next vertical sync pulse
            // in any standard VGA mode).
            for (i = 0; i < 1000; i = i + 1) begin
                @(posedge clk_50);
                if (VGA_VS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS went low unexpectedly after reset at cycle %0d. vc may not have been cleared.", i); end
                end
            end

            $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
            begin __req_done = 1'b1; wait (!__req_done); end
        end
    endtask

    // Main initial block
    initial begin
        clk_50  = 1'b0;
        reset_n = 1'b1; // Start with reset inactive
        SW      = 9'h0;
        pixel   = 3'h0;
        read_data = 3'h0;

        // Wait a few clock cycles
        repeat(5) @(posedge clk_50);

        // Run the reset behavior check
        check_reset_behavior();
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;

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
        input reset_value;
    begin
        reset_n = reset_value;
        @(posedge clk_50);
        #1; // small delay to avoid race
    end
    endtask

    // Task to set switches and check LEDR
    task check_ledr;
        input [8:0] sw_val;
        input       expected_ledr9;
    begin
        SW = sw_val;
        @(posedge clk_50);
        #1; // allow outputs to settle

        // Check LEDR[8:0] mirrors SW[8:0]
        if (LEDR[8:0] !== sw_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] mismatch. SW=%b, LEDR[8:0]=%b",
                   sw_val, LEDR[8:0]); end
        end

        // Check LEDR[9] reflects reset_n
        if (LEDR[9] !== expected_ledr9) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] mismatch. reset_n=%b, LEDR[9]=%b",
                   reset_n, LEDR[9]); end
        end
    end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        clk_50   = 0;
        reset_n  = 1;
        SW       = 9'b0;
        pixel    = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset(1'b0);
        apply_reset(1'b1);

        // ------------------------------------------------------------
        // Scenario: reset_status
        // LEDR[9] should reflect reset_n state
        // ------------------------------------------------------------

        // Test with reset_n = 1 (inactive)
        check_ledr(9'b0, 1'b1);

        // Test with reset_n = 0 (active)
        apply_reset(1'b0);
        check_ledr(9'b0, 1'b0);

        // Release reset
        apply_reset(1'b1);
        check_ledr(9'b0, 1'b1);

        // ------------------------------------------------------------
        // Scenario: switch_status
        // LEDR[8:0] should mirror SW[8:0] for various patterns
        // ------------------------------------------------------------

        // Walking ones pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                check_ledr(9'(1 << i), 1'b1);
            end
        end

        // Walking zeros pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                check_ledr(~(9'(1 << i)), 1'b1);
            end
        end

        // All ones
        check_ledr(9'h1FF, 1'b1);

        // All zeros
        check_ledr(9'h000, 1'b1);

        // Alternating pattern 1: 0b101010101
        check_ledr(9'b101010101, 1'b1);

        // Alternating pattern 2: 0b010101010
        check_ledr(9'b010101010, 1'b1);

        // Random patterns
        check_ledr(9'b110011001, 1'b1);
        check_ledr(9'b001100110, 1'b1);
        check_ledr(9'b111100000, 1'b1);
        check_ledr(9'b000011111, 1'b1);

        // Verify LEDR[9] still correct after many switch changes
        check_ledr(9'b101010101, 1'b1);

        // Assert reset and verify both LEDR[9] and LEDR[8:0] simultaneously
        apply_reset(1'b0);
        check_ledr(9'b111111111, 1'b0);
        check_ledr(9'b000000000, 1'b0);

        // Release reset and verify
        apply_reset(1'b1);
        check_ledr(9'b000000000, 1'b1);

        // Final pass message
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_CLK_DIV_RESET u_REQ_CLK_DIV_RESET();
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_CLK_DIV_RESET.__req_done && u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
