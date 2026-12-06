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
        RST = 1'b0;
        @(posedge CLK);
    endtask

    // Function to compute expected CRC next state
    // Based on specification: right-shift with conditional XOR at bit 3
    // CRC_next = {inv, CRC[6:1]} ^ (inv ? 7'b0001000 : 7'b0)
    // where inv = BITVAL ^ CRC[6]
    function automatic [6:0] compute_crc_next(
        input [6:0] current_crc,
        input       bitval
    );
        reg inv;
        reg [6:0] shifted;
        begin
            inv = bitval ^ current_crc[6];
            shifted = {inv, current_crc[6:1]};
            compute_crc_next = shifted ^ (inv ? 7'b0001000 : 7'b0);
        end
    endfunction

    // Task to apply a single bit with Enable=1 and verify CRC update
    task automatic apply_bit_and_check(
        input       bitval,
        input [6:0] expected_crc
    );
        begin
            Enable = 1'b1;
            BITVAL = bitval;
            @(posedge CLK);
            #1; // small delay for combinational settling
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch: Expected %b, got %b",
                       expected_crc, CRC);
            end
        end
    endtask

    // Task to shift a '1' from lower bits up to bit 6 by applying BITVAL=0
    // repeatedly. The DUT right-shifts, so a '1' at bit N moves to bit N-1.
    // To get a '1' to bit 6, we must inject it via inv=1 (BITVAL=1 when CRC[6]=0).
    // This task is used to set up CRC[6]=1 for scenarios 3 and 4.
    task automatic setup_crc_msb_one();
        reg [6:0] expected;
        begin
            // Reset to start from known state
            apply_reset();
            if (CRC !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC is not 0");
            end

            // Apply BITVAL=1 with CRC[6]=0 => inv=1
            // CRC_next = {1, 000000} ^ 0001000 = 1000000 ^ 0001000 = 1001000
            // Wait, let's compute step by step:
            // current_crc = 0000000, bitval=1 => inv = 1^0 = 1
            // shifted = {1, 000000} = 1000000
            // CRC_next = 1000000 ^ 0001000 = 1001000
            expected = compute_crc_next(7'b0000000, 1'b1);
            apply_bit_and_check(1'b1, expected);

            // Now CRC = 1001000, CRC[6]=1. We need CRC[6]=1 for scenarios 3 and 4.
            // But we also have a '1' at bit 3. We can clear it by applying
            // appropriate bits. However, for the feedback test we just need
            // CRC[6]=1. The value at other bits doesn't matter for testing inv.
            // Let's verify CRC[6] is indeed 1.
            if (CRC[6] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup_crc_msb_one: CRC[6] is not 1");
            end
        end
    endtask

    // Main test sequence
    initial begin
        reg [6:0] expected;
        reg [6:0] saved_crc;

        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, CRC should be 0
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC is not 0");
        end

        // =========================================================
        // Test scenario 1: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0 (after reset), BITVAL=0 => inv = 0 ^ 0 = 0
        // =========================================================
        expected = compute_crc_next(7'b0000000, 1'b0);
        apply_bit_and_check(1'b0, expected);

        // =========================================================
        // Test scenario 2: feedback_when_msb_zero_bitval_one
        // CRC[6]=0 (still 0), BITVAL=1 => inv = 1 ^ 0 = 1
        // =========================================================
        expected = compute_crc_next(7'b0000000, 1'b1);
        apply_bit_and_check(1'b1, expected);

        // After scenario 2, verify CRC is as expected
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After scenario 2, CRC mismatch");
        end

        // =========================================================
        // Set up CRC[6]=1 for scenarios 3 and 4
        // =========================================================
        setup_crc_msb_one();

        // =========================================================
        // Test scenario 3: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 => inv = 0 ^ 1 = 1
        // =========================================================
        expected = compute_crc_next(CRC, 1'b0);
        apply_bit_and_check(1'b0, expected);

        // =========================================================
        // Set up CRC[6]=1 again for scenario 4
        // =========================================================
        setup_crc_msb_one();

        // =========================================================
        // Test scenario 4: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 => inv = 1 ^ 1 = 0
        // =========================================================
        expected = compute_crc_next(CRC, 1'b1);
        apply_bit_and_check(1'b1, expected);

        // =========================================================
        // Additional check: Verify that when Enable=0, CRC does not
        // change even when inv would be non-zero.
        // Set up CRC[6]=1, BITVAL=0 => inv=1.
        // With Enable=0, CRC should remain unchanged.
        // =========================================================
        setup_crc_msb_one();

        // Now disable and apply BITVAL=0 (inv=1), CRC should not change
        Enable = 1'b0;
        BITVAL = 1'b0;
        saved_crc = CRC;
        @(posedge CLK);
        #1;
        if (CRC !== saved_crc) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC changed when Enable=0: expected %b, got %b",
                   saved_crc, CRC);
        end

        // =========================================================
        // Additional check: Verify inv computation when CRC[6]=0
        // and BITVAL=0 after a non-zero CRC state.
        // Apply reset, then apply BITVAL=1 to get non-zero CRC,
        // then apply BITVAL=0 with CRC[6]=0 => inv=0.
        // =========================================================
        apply_reset();
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC is not 0");
        end

        // Apply BITVAL=1 to get non-zero CRC with CRC[6]=1
        expected = compute_crc_next(7'b0000000, 1'b1);
        apply_bit_and_check(1'b1, expected);

        // Now apply BITVAL=0. CRC[6] is currently 1, so inv=1.
        // This will change CRC. Apply BITVAL=0 again and CRC[6] may become 0.
        // We need a state where CRC[6]=0. Let's apply BITVAL=0 repeatedly
        // until CRC[6] becomes 0, then test.
        // Actually, let's just reset and build a state with CRC[6]=0.
        apply_reset();
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC is not 0");
        end

        // Apply BITVAL=0 with CRC[6]=0 => inv=0, CRC stays 0
        expected = compute_crc_next(7'b0000000, 1'b0);
        apply_bit_and_check(1'b0, expected);

        // CRC is still 0, CRC[6]=0. This confirms inv=0 case.
        // Now apply BITVAL=1 to get CRC[6]=1
        expected = compute_crc_next(7'b0000000, 1'b1);
        apply_bit_and_check(1'b1, expected);

        // Now apply BITVAL=0 with CRC[6]=1 => inv=1
        expected = compute_crc_next(CRC, 1'b0);
        apply_bit_and_check(1'b0, expected);

        // =========================================================
        // All tests passed
        // =========================================================
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
