`timescale 1ns / 1ps

module tb_REQ_FEEDBACK_COMPUTATION;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Instantiate DUT
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10ns period
    always #5 CLK = ~CLK;

    // Task to apply reset and wait for clean deassertion
    task automatic apply_reset();
        begin
            @(negedge CLK);
            RST    = 1'b1;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);
            // Deassert reset on negedge to avoid race with sampling edge
            @(negedge CLK);
            RST = 1'b0;
            @(posedge CLK);
        end
    endtask

    // Function to compute next CRC (software model matching DUT behavior)
    function automatic [6:0] compute_next_crc(
        input [6:0] current_crc,
        input       bitval
    );
        reg inv;
        reg [6:0] next_crc;
        begin
            inv = bitval ^ current_crc[6];
            next_crc[6] = inv;
            next_crc[5] = current_crc[6];
            next_crc[4] = current_crc[5];
            next_crc[3] = current_crc[4] ^ inv;
            next_crc[2] = current_crc[3];
            next_crc[1] = current_crc[2];
            next_crc[0] = current_crc[1];
            compute_next_crc = next_crc;
        end
    endfunction

    // Task to apply a single enabled bit and check resulting CRC
    task automatic apply_bit_and_check(
        input       bitval,
        input [6:0] expected_crc
    );
        begin
            // Drive stimulus on negedge to guarantee setup time before posedge
            @(negedge CLK);
            BITVAL = bitval;
            Enable = 1'b1;
            @(posedge CLK);  // DUT samples cleanly
            // Deassert Enable on negedge
            @(negedge CLK);
            Enable = 1'b0;
            // Check after output has settled
            @(posedge CLK);
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Expected CRC=%b, got %b",
                       expected_crc, CRC);
            end
        end
    endtask

    // Main test sequence
    initial begin
        reg [6:0] expected_crc;

        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset and verify initial state
        apply_reset();

        // Verify reset state
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        // ============================================================
        // Scenario 1: feedback_when_msb_zero_bitval_zero
        // CRC=0 (MSB=0), apply BITVAL=0
        // inv = 0 ^ 0 = 0
        // CRC_next = {0, 0, 0, 0^0, 0, 0, 0} = 0000000
        // ============================================================
        $display("Test: feedback_when_msb_zero_bitval_zero");
        apply_bit_and_check(1'b0, 7'b0000000);
        $display("  PASS");

        // ============================================================
        // Scenario 2: feedback_when_msb_zero_bitval_one
        // CRC=0 (MSB=0), apply BITVAL=1
        // inv = 1 ^ 0 = 1
        // CRC_next = {1, 0, 0, 0^1, 0, 0, 0} = 1001000
        // ============================================================
        // Reset to get back to CRC=0
        apply_reset();
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        $display("Test: feedback_when_msb_zero_bitval_one");
        apply_bit_and_check(1'b1, 7'b1001000);
        $display("  PASS");

        // ============================================================
        // Scenario 3: feedback_when_msb_one_bitval_zero
        // Need CRC with MSB=1. From reset, apply BITVAL=1 to get CRC=1001000.
        // Then apply BITVAL=0.
        // Current CRC=1001000 (MSB=1), BITVAL=0
        // inv = 0 ^ 1 = 1
        // CRC_next[6] = 1
        // CRC_next[5] = CRC[6] = 1
        // CRC_next[4] = CRC[5] = 0
        // CRC_next[3] = CRC[4] ^ inv = 0 ^ 1 = 1
        // CRC_next[2] = CRC[3] = 1
        // CRC_next[1] = CRC[2] = 0
        // CRC_next[0] = CRC[1] = 0
        // CRC_next = 1101100
        // ============================================================
        apply_reset();
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        // First, apply BITVAL=1 to reach CRC=1001000 (MSB=1)
        $display("Test: feedback_when_msb_one_bitval_zero (setup)");
        apply_bit_and_check(1'b1, 7'b1001000);
        $display("  Setup PASS");

        // Now apply BITVAL=0 with MSB=1
        $display("Test: feedback_when_msb_one_bitval_zero");
        apply_bit_and_check(1'b0,7'b1101100);
        $display("  PASS");

        // ============================================================
        // Scenario 4: feedback_when_msb_one_bitval_one
        // Need CRC with MSB=1 again. Reset and apply BITVAL=1.
        // Then apply BITVAL=1.
        // Current CRC=1001000 (MSB=1), BITVAL=1
        // inv = 1 ^ 1 = 0
        // CRC_next[6] = 0
        // CRC_next[5] = CRC[6] = 1
        // CRC_next[4] = CRC[5] = 0
        // CRC_next[3] = CRC[4] ^ inv = 0 ^ 0 = 0
        // CRC_next[2] = CRC[3] = 1
        // CRC_next[1] = CRC[2] = 0
        // CRC_next[0] = CRC[1] = 0
        // CRC_next = 0100100
        // =============================================================
        apply_reset();
        if (CRC !==7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        // First, apply BITVAL=1 to reach CRC=1001000 (MSB=1)
        $display("Test: feedback_when_msb_one_bitval_one (setup)");
        apply_bit_and_check(1'b1,7'b1001000);
        $display("  Setup PASS");

        // Now apply BITVAL=1 with MSB=1
        $display("Test: feedback_when_msb_one_bitval_one");
        apply_bit_and_check(1'b1,7'b0100100);
        $display("  PASS");

        // =============================================================
        // Additional test: Enable=0 preserves CRC state
        // =============================================================
        apply_reset();
        if (CRC !==7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        // Set CRC to known state
        @(negedge CLK);
        BITVAL =1'b1;
        Enable =1'b1;
        @(posedg CLK);
        @(negedge CLK);
        Enable =1'b0;
        @(posedg CLK);
        if (CRC !==7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Setup for Enable=0 test failed. Expected CRC=1001000, got %b", CRC);
        end

        // Disable and change BITVAL — CRC should not change
        @(negedge CLK);
        Enable =1'b0;
        BITVAL =1'b0;
        @(posedg CLK);
        @(posedg CLK);
        if (CRC !==7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC changed when Enable=0. Expected 1001000, got %b", CRC);
        end
        $display("Test: Enable=0 preserves CRC state - PASS");

        // =============================================================
        // Sequential feedback verification using software model
        // =============================================================
        apply_reset();
        if (CRC !==7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        $display("Test: Sequential feedback verification");
        expected_crc =7'b0000000;

        // Apply BITVAL=1
        @(negedge CLK);
        BITVAL =1'b1;
        Enable =1'b1;
        expected_crc = compute_next_crc(expected_crc,1'b1);
        @(posedg CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected_crc, CRC);
        end

        // Apply BITVAL=0
        @(negedge CLK);
        BITVAL =1'b0;
        expected_crc = compute_next_crc(expected_crc,1'b0);
        @(posedg CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=0. Expected %b, got %b", expected_crc, CRC);
        end

        // Apply BITVAL=1
        @(negedge CLK);
        BITVAL =1'b1;
        expected_crc = compute_next_crc(expected_crc,1'b1);
        @(posedg CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected_crc, CRC);
        end

        // Apply BITVAL=1
        @(negedge CLK);
        BITVAL =1'b1;
        expected_crc = compute_next_crc(expected_crc,1'b1);
        @(posedg CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected_crc, CRC);
        end

        // Apply BITVAL=0
        @(negedge CLK);
        BITVAL =1'b0;
        expected_crc = compute_next_crc(expected_crc,1'b0);
        @(posedg CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=0. Expected %b, got %b", expected_crc, CRC);
        end

        @(negedge CLK);
        Enable =1'b0;
        @(posedg CLK);
        $display("  PASS");

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
