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

    // Task to apply reset
    task automatic apply_reset();
        RST = 1'b1;
        @(posedge CLK);
        RST = 1'b0;
        @(posedge CLK);
    endtask

    // Task to drive a single bit with enable high and check feedback
    // The feedback signal 'inv' is internal, but its effect is visible
    // in the CRC update. We can verify the feedback computation by
    // observing the CRC update equation:
    // inv = BITVAL ^ CRC[6]
    // CRC_next[6] = inv
    // CRC_next[5] = CRC[6]
    // CRC_next[4] = CRC[5]
    // CRC_next[3] = CRC[4] ^ inv
    // CRC_next[2] = CRC[3]
    // CRC_next[1] = CRC[2]
    // CRC_next[0] = CRC[1]
    //
    // We set up a known CRC state, then apply BITVAL and check the
    // resulting CRC against the expected value computed from the
    // feedback equation.

    task automatic test_feedback(
        input [6:0] initial_crc,
        input       bitval_in,
        input [6:0] expected_crc
    );
        reg [6:0] captured_crc;
        begin
            // Reset to clear state
            RST = 1'b1;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);
            RST = 1'b0;
            @(posedge CLK);

            // We need to set the CRC to a known initial value.
            // Since we cannot directly write CRC, we must shift in bits
            // to achieve the desired state. However, for feedback testing,
            // we can use the fact that after reset, CRC=0, and we can
            // apply specific sequences to set CRC to a known value.
            // Alternatively, we can test the feedback by observing the
            // first update after reset with specific BITVAL, which gives
            // us known CRC[6]=0, then we can test all four combinations
            // by building up state.

            // Simpler approach: Use the DUT's own operation to set up state.
            // We'll apply a sequence of bits to reach the desired initial_crc,
            // then apply the test bitval and check the result.

            // But to keep it simple and direct, we can test the four
            // feedback scenarios by setting up CRC[6] and BITVAL
            // through controlled sequences.

            // Actually, we can test feedback directly by:
            // 1. Reset (CRC=0, so CRC[6]=0)
            // 2. Apply BITVAL=0 -> inv=0^0=0, check CRC update
            // 3. Apply BITVAL=1 -> inv=1^0=1, check CRC update
            // Then to get CRC[6]=1, we need to shift in a 1 when CRC[6]=0
            // which sets CRC[6]=inv=1. Then we can test with BITVAL=0 and 1.

            // Let's implement a clean method:
            // After reset, CRC=0.
            // Step A: Apply BITVAL=0 with Enable=1 -> inv=0, CRC becomes 0.
            // Step B: Apply BITVAL=1 with Enable=1 -> inv=1, CRC[6] becomes 1.
            // Now CRC[6]=1. We can then test BITVAL=0 and BITVAL=1.

            // But we need to know the full CRC after each step to verify.
            // Let's compute expected values manually based on the spec:
            // inv = BITVAL ^ CRC[6]
            // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}

            // We'll just directly test the four combinations by setting up
            // the required CRC[6] value through the DUT itself.

            // Test scenario: feedback_when_msb_zero_bitval_zero
            // CRC[6]=0, BITVAL=0 -> inv=0
            // Expected CRC_next = {0, CRC[6:4]^0, CRC[3:1]} = {0, CRC[6:1]}
            // Since CRC=0 initially, expected = 0
            RST = 1'b1;
            @(posedge CLK);
            RST = 1'b0;
            Enable = 1'b1;
            BITVAL = 1'b0;
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected CRC=7'b0000000, got %b", captured_crc);
            end

            // Test scenario: feedback_when_msb_zero_bitval_one
            // CRC[6]=0, BITVAL=1 -> inv=1
            // CRC_next = {1, 0, CRC[5:4]^1, CRC[3:1]} with CRC=0
            // = {1, 0, 0, 0^1, 0, 0, 0} = 7'b1001000
            BITVAL = 1'b1;
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b1001000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=7'b1001000, got %b", captured_crc);
            end

            // Now CRC = 7'b1001000, so CRC[6]=1
            // Test scenario: feedback_when_msb_one_bitval_zero
            // CRC[6]=1, BITVAL=0 -> inv=1
            // CRC = 7'b1001000
            // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
            // = {1, 1, 0, 0^1, 1, 0, 0} = 7'b1101100
            BITVAL = 1'b0;
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b1101100) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: Expected CRC=7'b1101100, got %b", captured_crc);
            end

            // Now CRC = 7'b1101100, CRC[6]=1
            // Test scenario: feedback_when_msb_one_bitval_one
            // CRC[6]=1, BITVAL=1 -> inv=0
            // CRC_next = {0, CRC[6], CRC[5], CRC[4]^0, CRC[3], CRC[2], CRC[1]}
            // = {0, 1, 1, 0, 1, 1, 0} = 7'b0110110
            BITVAL = 1'b1;
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b0110110) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: Expected CRC=7'b0110110, got %b", captured_crc);
            end

            // Additional verification: test with Enable=0 should not change CRC
            // This confirms feedback is only active when enabled
            Enable = 1'b0;
            BITVAL = 1'b1; // Try to change
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b0110110) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable low should hold state, but CRC changed from 7'b0110110 to %b", captured_crc);
            end

            // Re-enable and verify feedback continues correctly
            Enable = 1'b1;
            BITVAL = 1'b0;
            // CRC=7'b0110110, CRC[6]=0, BITVAL=0 -> inv=0
            // CRC_next = {0, 1, 1, 0^0, 1, 1, 0} = 7'b0110110 (no change since inv=0 and CRC[4]=0)
            @(posedge CLK);
            captured_crc = CRC;
            if (captured_crc !== 7'b0110110) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Re-enabled feedback with inv=0: Expected CRC=7'b0110110, got %b", captured_crc);
            end

        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Wait for clock stabilization
        #2;

        // Apply reset first
        apply_reset();

        // Run the feedback computation tests
        test_feedback(7'b0000000, 1'b0, 7'b0000000);

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
