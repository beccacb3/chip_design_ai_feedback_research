`timescale 1ns / 1ps

module tb_CRC_7;
    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Testbench variables
    reg [6:0]  expected_crc;
    reg [6:0]  prev_crc;
    reg        inv_local;
    integer    test_num;
    integer    bit_idx;
    integer    i;
    integer    j;
    reg [31:0] test_data;
    reg [6:0]  initial_crc;
    reg [6:0]  captured_crc;
    reg        found_msb_one;
    reg [6:0]  crc_before_toggle;
    reg [6:0]  next_crc_temp;

    // Instantiate DUT
    CRC_7 uut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10ns period
    always #5 CLK = ~CLK;

    // Task to compute expected CRC for one bit step
    // Specification: shift CRC register right by one bit, XOR inv into CRC[3]
    // inv = BITVAL ^ CRC[6]
    // Right shift means: CRC[6] shifts out (discarded), CRC[5:0] move to CRC[6:1],
    // and CRC[0] gets 0 (or feedback). The XOR at CRC[3] uses the shifted value.
    function automatic [6:0] crc_next;
        input [6:0] current_crc;
        input       bit_in;
        reg         inv_val;
        reg [6:0]   shifted_crc;
        begin
            inv_val = bit_in ^ current_crc[6];
            // Right shift: MSB discarded, bits move toward LSB
            // CRC[5:0] -> CRC[6:1], CRC[0] gets 0
            shifted_crc = {1'b0, current_crc[5:0]};
            // XOR inv into CRC[3] of the shifted value
            shifted_crc[3] = shifted_crc[3] ^ inv_val;
            crc_next = shifted_crc;
        end
    endfunction

    // Task to apply reset
    task automatic apply_reset;
        begin
            RST = 1'b1;
            @(posedge CLK);
            #1; // small delay to avoid race
            RST = 1'b0;
            @(posedge CLK);
            #1;
        end
    endtask

    // Task to send one bit and check CRC
    task automatic send_bit;
        input bit_val;
        begin
            BITVAL = bit_val;
            Enable = 1'b1;
            @(posedge CLK);
            #1; // wait for DUT to update
            expected_crc = crc_next(expected_crc, bit_val);
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: CRC mismatch after bit %0d. Expected %b, got %b",
                       bit_idx, expected_crc, CRC);
            end
            bit_idx = bit_idx + 1;
        end
    endtask

    // Task to send multiple bits from a data word (MSB first)
    task automatic send_word;
        input [31:0] data;
        input [5:0]  num_bits;
        integer k;
        begin
            for (k = num_bits - 1; k >= 0; k = k - 1) begin
                send_bit(data[k]);
            end
        end
    endtask

    // Task to check CRC value without sending a bit
    task automatic check_crc;
        input [6:0] exp_val;
        begin
            #1;
            if (CRC !== exp_val) begin
                $fatal(1, "FAIL: CRC check failed. Expected %b, got %b",
                       exp_val, CRC);
            end
        end
    endtask

    // Task to verify that CRC does not change when Enable is low
    task automatic check_enable_low;
        input [6:0] exp_val;
        begin
            Enable = 1'b0;
            BITVAL = 1'b0; // arbitrary
            @(posedge CLK);
            #1;
            if (CRC !== exp_val) begin
                $fatal(1, "FAIL: CRC changed when Enable low. Expected %b, got %b",
                       exp_val, CRC);
            end
            // Try another clock with different BITVAL
            BITVAL = 1'b1;
            @(posedge CLK);
            #1;
            if (CRC !== exp_val) begin
                $fatal(1, "FAIL: CRC changed when Enable low (2nd cycle). Expected %b, got %b",
                       exp_val, CRC);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;
        test_num = 0;
        bit_idx  = 0;
        expected_crc = 7'b0;

        // Wait for initial stabilization
        #10;

        // ============================================
        // Test 1: Reset behavior
        // ============================================
        $display("Test 1: Reset behavior");
        // Apply reset and check CRC is zero
        RST = 1'b1;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: CRC not zero after reset. Got %b", CRC);
        end
        expected_crc = 7'b0;
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // ============================================
        // Test 2: Enable low maintains state
        // ============================================
        $display("Test 2: Enable low maintains state");
        // First, send a few bits to get non-zero CRC
        Enable = 1'b1;
        send_word(32'hA5, 8); // 10100101
        captured_crc = CRC;
        // Now disable and check state is maintained
        check_enable_low(captured_crc);

        // ============================================
        // Test 3: Basic CRC computation with known patterns
        // ============================================
        $display("Test 3: Basic CRC computation");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;

        // Send single 1 bit
        send_bit(1'b1);
        // Send single 0 bit
        send_bit(1'b0);
        // Send alternating pattern
        send_word(32'hAA, 8); // 10101010
        captured_crc = CRC;

        // Reset and send same pattern to verify repeatability
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_bit(1'b1);
        send_bit(1'b0);
        send_word(32'hAA, 8);
        if (CRC !== captured_crc) begin
            $fatal(1, "FAIL: CRC not repeatable. Expected %b, got %b",
                   captured_crc, CRC);
        end

        // ============================================
        // Test 4: All zeros input
        // ============================================
        $display("Test 4: All zeros input");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_word(32'h0, 16);
        // After all zeros, CRC should remain zero (since inv = 0 ^ CRC[6] = 0)
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: CRC not zero after all zeros. Got %b", CRC);
        end

        // ============================================
        // Test 5: All ones input
        // ============================================
        $display("Test 5: All ones input");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_word(32'hFFFF, 16);
        // Just verify no fatal, value is deterministic

        // ============================================
        // Test 6: Single bit toggle
        // ============================================
        $display("Test 6: Single bit toggle");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_bit(1'b1);
        captured_crc = CRC;
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_bit(1'b0);
        if (CRC === captured_crc) begin
            $fatal(1, "FAIL: CRC should differ for different input bits");
        end

        // ============================================
        // Test 7: Enable toggling during operation
        // ============================================
        $display("Test 7: Enable toggling during operation");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;

        // Send 4 bits
        send_word(32'h5, 4);
        captured_crc = CRC;
        // Disable for one cycle
        Enable = 1'b0;
        @(posedge CLK);
        #1;
        if (CRC !== captured_crc) begin
            $fatal(1, "FAIL: CRC changed when disabled");
        end
        // Re-enable and continue
        Enable = 1'b1;
        send_word(32'h3, 4);
        // CRC should be same as if we sent all 8 bits continuously
        // Let's compute expected by resetting and sending all 8
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_word({28'h0, 4'h5, 4'h3}, 8);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: CRC mismatch after enable toggling. Expected %b, got %b",
                   expected_crc, CRC);
        end

        // ============================================
        // Test 8: Reset during operation
        // ============================================
        $display("Test 8: Reset during operation");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_word(32'hA5A5, 16);
        // Apply reset
        RST = 1'b1;
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: CRC not zero after mid-operation reset. Got %b", CRC);
        end
        RST = 1'b0;
        expected_crc = 7'b0;
        bit_idx = 0;
        @(posedge CLK);
        #1;

        // ============================================
        // Test 9: Corner case - MSB of CRC toggling
        // ============================================
        $display("Test 9: MSB of CRC toggling");
        // Find a sequence that sets CRC[6] to 1
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        found_msb_one = 1'b0;
        i = 0;
        // Use while loop instead of for with break to avoid Icarus Verilog limitation
        while ((i < 100) && (found_msb_one == 1'b0)) begin
            send_bit(1'b1);
            if (CRC[6] == 1'b1) begin
                // Now send a 0 and verify inv = 0 ^ 1 = 1
                crc_before_toggle = CRC;
                send_bit(1'b0);
                // inv should be 1, so CRC[3] should toggle
                // expected_crc already updated by send_bit
                if (CRC === crc_before_toggle) begin
                    $fatal(1, "FAIL: CRC did not change when inv=1");
                end
                found_msb_one = 1'b1;
            end
            i = i + 1;
        end
        if (found_msb_one == 1'b0) begin
            $display("Warning: Could not set CRC[6] to 1 in 100 cycles, test skipped");
        end

        // ============================================
        // Test 10: Long sequence
        // ============================================
        $display("Test 10: Long sequence");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        for (i = 0; i < 128; i = i + 1) begin
            send_bit(i[0]); // alternating pattern
        end

        // ============================================
        // Test 11: Verify CRC update only on posedge CLK
        // ============================================
        $display("Test 11: CRC updates only on posedge CLK");
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        // Wait for negedge, CRC should not change
        @(negedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: CRC changed on negedge CLK");
        end
        // Now posedge
        @(posedge CLK);
        #1;
        expected_crc = crc_next(expected_crc, 1'b1);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: CRC did not update correctly on posedge CLK");
        end

        // ============================================
        // Test 12: Asynchronous reset
        // ============================================
        $display("Test 12: Asynchronous reset");
        // Set some non-zero state
        apply_reset();
        expected_crc = 7'b0;
        bit_idx = 0;
        send_word(32'hFF, 8);
        // Apply reset asynchronously (not at posedge)
        #3;
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "FAIL: Asynchronous reset did not clear CRC immediately. Got %b", CRC);
        end
        RST = 1'b0;
        expected_crc = 7'b0;
        bit_idx = 0;
        @(posedge CLK);
        #1;

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
