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

    // Task to apply reset and wait for deassertion
    task automatic apply_reset();
        RST = 1'b1;
        @(posedge CLK);
        #1;  // Allow reset to propagate
        RST = 1'b0;
        @(posedge CLK);
        #1;  // Allow deassertion to settle
    endtask

    // Task to drive a single bit with enable high, wait for update, and sample CRC
    task automatic drive_and_sample(
        input       bitval_in,
        input       enable_in,
        output reg [6:0] sampled_crc
    );
        begin
            BITVAL = bitval_in;
            Enable = enable_in;
            @(posedge CLK);
            #1;  // Allow DUT non-blocking assignments to settle
            sampled_crc = CRC;
        end
    endtask

    // Main test sequence
    initial begin
        reg [6:0] captured_crc;

        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Wait for clock stabilization
        #2;

        // Apply reset first
        apply_reset();

        // Verify reset value: CRC should be 0
        captured_crc = CRC;
        if (captured_crc !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, expected CRC=7'b0000000, got %b", captured_crc);
        end

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0 (after reset), BITVAL=0 -> inv = 0 ^ 0 = 0
        // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
        //          = {0, 0, 0, 0^0, 0, 0, 0} = 7'b0000000
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected CRC=7'b0000000, got %b", captured_crc);
        end

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_zero_bitval_one
        // CRC[6]=0 (still 0 from previous), BITVAL=1 -> inv = 1 ^ 0 = 1
        // CRC_next = {1, 0, 0, 0^1, 0, 0, 0} = 7'b1001000
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b1, captured_crc);
        if (captured_crc !== 7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=7'b1001000, got %b", captured_crc);
        end

        // Now CRC = 7'b1001000, so CRC[6]=1

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 -> inv = 0 ^ 1 = 1
        // CRC = 7'b1001000
        // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
        //          = {1, 1, 0, 0^1, 1, 0, 0} = 7'b1101100
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b1101100) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: Expected CRC=7'b1101100, got %b", captured_crc);
        end

        // Now CRC = 7'b1101100, CRC[6]=1

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 -> inv = 1 ^ 1 = 0
        // CRC_next = {0, CRC[6], CRC[5], CRC[4]^0, CRC[3], CRC[2], CRC[1]}
        //          = {0, 1, 1, 0, 1, 1, 0} = 7'b0110110
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b1, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: Expected CRC=7'b0110110, got %b", captured_crc);
        end

        // ---------------------------------------------------------------
        // Additional check: Enable=0 should hold state
        // CRC = 7'b0110110, apply BITVAL=1 with Enable=0
        // CRC should remain unchanged
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b0, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable low should hold state, but CRC changed from 7'b0110110 to %b", captured_crc);
        end

        // ---------------------------------------------------------------
        // Additional check: Re-enable and verify feedback continues
        // CRC = 7'b0110110, CRC[6]=0, BITVAL=0 -> inv = 0 ^ 0 = 0
        // CRC_next = {0, 1, 1, 0^0, 1, 1, 0} = 7'b0110110 (no change)
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Re-enabled feedback with inv=0: Expected CRC=7'b0110110, got %b", captured_crc);
        end

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
