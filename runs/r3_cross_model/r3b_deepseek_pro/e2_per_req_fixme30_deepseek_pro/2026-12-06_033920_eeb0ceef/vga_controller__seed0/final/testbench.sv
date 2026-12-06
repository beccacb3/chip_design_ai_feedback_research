`timescale 1ns/1ps

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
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

    // Task to apply reset and check initial conditions
    task automatic check_reset_active();
        begin
            // Apply reset
            reset_n = 1'b0;
            SW      = 9'h0;
            pixel   = 3'h0;
            read_data = 3'h0;

            // Wait a few clock cycles to ensure reset propagates
            repeat(5) @(posedge clk_50);

            // Check VGA_HS is deasserted (high)
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS is not deasserted (expected 1, got %b)", VGA_HS); end
            end

            // Check vsenable is cleared to 0.
            // vsenable is an internal signal. According to the specification,
            // vsenable enables the increment of vc when hc completes a full cycle.
            // We can infer vsenable state by observing vc behavior:
            // If vsenable is 0, vc should not increment even if hc wraps.
            // We will check this indirectly by toggling clock while reset is active
            // and verifying vc does not change from its reset value.
            // However, the specification explicitly says "vsenable is cleared to 0"
            // on reset. We need to verify this.
            // Since vsenable is internal, we can only check its effect on vc.
            // But vc is also internal. We can observe read_addr which depends on hc and vc.
            // read_addr is calculated based on hc and vc. If hc is 0 and vc is 0,
            // read_addr should be 0 (or some known value).
            // We'll check that after reset, read_addr is consistent with hc=0, vc=0.
            // Also, we can check that VGA_VS is deasserted (high) as vc=0 is not in sync pulse.

            // Check VGA_VS is deasserted (high) when vc=0
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is not deasserted (expected 1, got %b)", VGA_VS); end
            end

            // Check read_addr is consistent with hc=0, vc=0
            // According to specification, read_addr is calculated based on hc and vc.
            // With hc=0 and vc=0, read_addr should be 0.
            if (read_addr !== 11'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr is not 0 after reset (got %h)", read_addr); end
            end

            // Now, while reset is still active, apply several clock cycles
            // and verify that VGA_HS remains deasserted and read_addr remains 0
            // (indicating hc is not incrementing).
            repeat(10) @(posedge clk_50);

            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS changed while reset active (got %b)", VGA_HS); end
            end

            if (read_addr !== 11'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr changed while reset active (got %h)", read_addr); end
            end

            // Release reset
            reset_n = 1'b1;
            @(posedge clk_50);

            // After reset release, hc should start incrementing.
            // We'll verify that VGA_HS eventually goes low (sync pulse) as hc increments.
            // This confirms that hc was indeed cleared to 0 and is now counting.
            // Wait for a few cycles and check that VGA_HS changes (indicating hc is counting).
            // According to VGA timing, hc goes from 0 to some max value.
            // VGA_HS is low during sync pulse (hc in a specific range).
            // We'll just check that after reset release, the system is alive.
            // But the requirement is specifically about reset behavior, not post-reset.
            // We have already verified the reset state.

            $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Wait for initial stabilization
        repeat(2) @(posedge clk_50);

        // Run the reset test
        check_reset_active();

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

    // Task to apply reset and verify VGA_VS is deasserted
    task automatic check_reset_deasserts_vs();
        begin
            // Apply reset
            reset_n = 1'b0;
            // Wait a few clock cycles for reset to propagate
            repeat(5) @(posedge clk_50);

            // Check: VGA_VS must be deasserted (1) during reset
            // Per spec: "On reset (reset_n low), the vertical counter (vc)
            // is cleared to 0 and VGA_VS is deasserted (set to 1)."
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset. Got %b", VGA_VS); end
            end

            // Release reset
            reset_n = 1'b1;
            @(posedge clk_50);

            // After reset release, vc=0, so VGA_VS should remain deasserted (1)
            // because vertical sync pulse occurs at vc=490-491, not at vc=0.
            // Wait a few clock cycles to allow any potential glitches to settle
            repeat(10) @(posedge clk_50);

            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) after reset release (vc=0). Got %b", VGA_VS); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Wait for initial clock edges to stabilize
        repeat(2) @(posedge clk_50);

        // --- Test 1: Reset from unknown/initial state ---
        // Apply reset and verify VGA_VS is deasserted
        check_reset_deasserts_vs();

        // --- Test 2: Let the DUT run until VGA_VS becomes active (low),
        //     then apply reset and verify VGA_VS returns to deasserted ---
        // Wait for VGA_VS to go low (vertical sync pulse, vc=490-491)
        // This confirms the DUT is operating and vc is non-zero
        wait(VGA_VS === 1'b0);

        // Now apply reset while vc is in the sync region (non-zero)
        check_reset_deasserts_vs();

        // --- Test 3: Let the DUT run until VGA_VS is deasserted again,
        //     then apply reset and verify VGA_VS remains deasserted ---
        // Wait for VGA_VS to go high (end of sync pulse, vc=492+)
        wait(VGA_VS === 1'b1);

        // Wait a bit more to ensure we are well into the visible area
        repeat(100) @(posedge clk_50);

        // Apply reset while vc is in the visible area (non-zero)
        check_reset_deasserts_vs();

        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
