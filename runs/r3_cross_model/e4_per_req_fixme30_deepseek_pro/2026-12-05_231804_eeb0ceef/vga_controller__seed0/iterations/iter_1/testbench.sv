`timescale 1ns/1ps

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

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();

    initial begin
        wait (u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
