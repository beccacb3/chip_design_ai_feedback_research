module tb_REQ_ERROR_RECOVERY;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: period 10 time units
    always #5 Clk = ~Clk;

    // Task: apply reset
    task automatic apply_reset;
        Rst    = 1'b1;
        CE_16x = 1'b0;
        RxD    = 1'b1;  // idle line
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: wait for RxWait state (receiver ready for start bit)
    task automatic wait_for_rxwait;
        int timeout;
        timeout = 0;
        while (!RxWait && timeout < 200) begin
            @(posedge Clk);
            timeout++;
        end
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for RxWait after reset");
        end
    endtask

    // Task: generate a CE_16x pulse (one clock cycle wide)
    task automatic pulse_ce;
        CE_16x = 1'b1;
        @(posedge Clk);
        CE_16x = 1'b0;
    endtask

    // Task: send a complete UART frame with given data, parity config, stop bits, and optionally inject error
    // data_bits: 7 or 8 bits of data (packed in LSBs)
    // inject_parity_error: if 1, flip the expected parity bit
    // inject_stop_error: if 1, send 0 instead of 1 for the first stop bit
    task automatic send_frame(
        input [7:0] data_bits,
        input       inject_parity_error,
        input       inject_stop_error
    );
        integer i;
        reg parity_bit;
        reg [7:0] bits_to_send;
        integer num_data_bits;
        integer num_stop_bits;
        reg expected_parity;

        num_data_bits = Len ? 8 : 7;
        num_stop_bits = NumStop ? 2 : 1;

        // Start bit
        RxD = 1'b0;
        pulse_ce();

        // Data bits (LSB first)
        // Mask to actual data width for 7-bit mode
        bits_to_send = data_bits & ((1 << num_data_bits) - 1);
        for (i = 0; i < num_data_bits; i++) begin
            RxD = bits_to_send[0];
            bits_to_send = bits_to_send >> 1;
            pulse_ce();
        end

        // Parity bit (if enabled)
        if (ParEn) begin
            // Reconstruct the masked data word for parity calculation
            // bits_to_send has been shifted out, so use the original masked value
            // Calculate expected parity based on Par setting over the actual data bits
            // Par: 00=odd, 01=even, 10=stick0, 11=stick1
            case (Par)
                2'b00: expected_parity = ~(^(data_bits & ((1 << num_data_bits) - 1)));  // odd
                2'b01: expected_parity =  ^(data_bits & ((1 << num_data_bits) - 1));   // even
                2'b10: expected_parity = 1'b0;                                          // stick parity 0
                2'b11: expected_parity = 1'b1;                                          // stick parity 1
                default: expected_parity = 1'b0;
            endcase

            parity_bit = expected_parity;
            if (inject_parity_error)
                parity_bit = ~parity_bit;

            RxD = parity_bit;
            pulse_ce();
        end

        // Stop bits
        for (i = 0; i < num_stop_bits; i++) begin
            if (i == 0 && inject_stop_error)
                RxD = 1'b0;  // framing error on first stop bit
            else
                RxD = 1'b1;
            pulse_ce();
        end

        // Return line to idle
        RxD = 1'b1;
    endtask

    // Task: wait until WE_RHR is asserted (valid data received) or RxError asserted
    // Returns 1 if WE_RHR seen, 0 if RxError seen, -1 on timeout
    task automatic wait_for_result(output int result);
        int timeout;
        timeout = 0;
        result = -1;
        while (timeout < 500 && result == -1) begin
            @(posedge Clk);
            if (WE_RHR) begin
                result = 1;
            end else if (RxError) begin
                result = 0;
            end
            timeout++;
        end
    endtask

    // Task: verify that after an error, the FSM returns to RxWait and can receive a valid frame
    task automatic check_error_recovery(
        input [7:0] error_data,
        input       parity_error_inject,
        input       stop_error_inject,
        input [7:0] valid_data
    );
        int result;
        reg [8:0] expected_rd;
        integer num_data_bits;

        num_data_bits = Len ? 8 : 7;

        // Send frame with error
        send_frame(error_data, parity_error_inject, stop_error_inject);

        // Wait for error or data
        wait_for_result(result);
        if (result != 0) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError but got WE_RHR or timeout");
        end

        // Verify RxError is asserted
        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after error injection");
        end

        // After error, the FSM should eventually return to RxWait
        // Wait a few cycles for state transition
        repeat(5) @(posedge Clk);

        // Now send a valid frame and check it is received correctly
        send_frame(valid_data, 1'b0, 1'b0);

        wait_for_result(result);
        if (result != 1) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] After error, valid frame was not received (no WE_RHR)");
        end

        // Check received data (mask to actual data width)
        expected_rd = {1'b0, valid_data & ((1 << num_data_bits) - 1)};
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Received data mismatch after recovery. Expected %b, got %b",
                   expected_rd, RD);
        end

        // Verify RxWait is asserted after reception (ready for next frame)
        // Wait a few cycles
        repeat(5) @(posedge Clk);
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not asserted after successful reception following error");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b1;      // 8 data bits
        NumStop = 1'b0;     // 1 stop bit
        ParEn  = 1'b1;      // parity enabled
        Par    = 2'b01;     // even parity
        RxD    = 1'b1;

        repeat(5) @(posedge Clk);
        apply_reset();
        wait_for_rxwait();

        // Test 1: Parity error recovery
        $display("Test 1: Parity error recovery");
        check_error_recovery(8'hA5, 1'b1, 1'b0, 8'h5A);

        // Test 2: Framing error recovery (stop bit error)
        $display("Test 2: Framing error recovery");
        check_error_recovery(8'h3C, 1'b0, 1'b1, 8'hC3);

        // Test 3: Both parity and framing error
        $display("Test 3: Parity and framing error recovery");
        check_error_recovery(8'h0F, 1'b1, 1'b1, 8'hF0);

        // Test 4: Error recovery with different configuration (7 bits, odd parity, 2 stop bits)
        $display("Test 4: Error recovery with 7-bit, odd parity, 2 stop bits");
        // Reconfigure
        Rst = 1'b1;
        repeat(2) @(posedge Clk);
        Len    = 1'b0;      // 7 data bits
        NumStop = 1'b1;     // 2 stop bits
        ParEn  = 1'b1;
        Par    = 2'b00;     // odd parity
        Rst = 1'b0;
        repeat(2) @(posedge Clk);
        wait_for_rxwait();

        // Send frame with parity error (7-bit data: 0x55 & 0x7F = 0x55)
        send_frame(8'h55, 1'b1, 1'b0);
        begin
            int result;
            wait_for_result(result);
            if (result != 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test4: Expected RxError for parity error");
            end
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test4: RxError not asserted");
            end
        end

        // Wait for recovery to RxWait
        repeat(10) @(posedge Clk);
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test4: RxWait not asserted after error");
        end

        // Send valid frame (7-bit data: 0x2A)
        send_frame(8'h2A, 1'b0, 1'b0);
        begin
            int result;
            wait_for_result(result);
            if (result != 1) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test4: Valid frame not received after error");
            end
            // Check data (7 bits: 0x2A)
            if (RD[6:0] !== 7'h2A) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test4: Data mismatch. Expected 0x2A, got %h", RD[6:0]);
            end
        end

        // Test 5: Multiple consecutive errors then valid frame
        $display("Test 5: Multiple consecutive errors then valid frame");
        Rst = 1'b1;
        repeat(2) @(posedge Clk);
        Len    = 1'b1;
        NumStop = 1'b0;
        ParEn  = 1'b1;
        Par    = 2'b01;     // even parity
        Rst = 1'b0;
        repeat(2) @(posedge Clk);
        wait_for_rxwait();

        // Send two error frames
        send_frame(8'h11, 1'b1, 1'b0);  // parity error
        begin
            int result;
            wait_for_result(result);
            if (result != 0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test5: Expected RxError on first error frame");
        end
        repeat(5) @(posedge Clk);

        send_frame(8'h22, 1'b0, 1'b1);  // framing error
        begin
            int result;
            wait_for_result(result);
            if (result != 0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test5: Expected RxError on second error frame");
        end
        repeat(5) @(posedge Clk);

        // Now valid frame
        send_frame(8'h33, 1'b0, 1'b0);
        begin
            int result;
            wait_for_result(result);
            if (result != 1) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test5: Valid frame not received after multiple errors");
            if (RD[7:0] !== 8'h33) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test5: Data mismatch. Expected 0x33, got %h", RD[7:0]);
        end

        // Test 6: Error state output verification
        $display("Test 6: Error state output verification");
        Rst = 1'b1;
        repeat(2) @(posedge Clk);
        Len    = 1'b1;
        NumStop = 1'b0;
        ParEn  = 1'b1;
        Par    = 2'b01;
        Rst = 1'b0;
        repeat(2) @(posedge Clk);
        wait_for_rxwait();

        // Send frame with parity error
        send_frame(8'h44, 1'b1, 1'b0);
        begin
            int result;
            wait_for_result(result);
            if (result != 0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test6: Expected RxError");
        end

        // Check that RxError is high and other state outputs are consistent
        if (!RxError) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test6: RxError not high during error state");
        // RxWait should be low during error
        if (RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test6: RxWait high during error state");
        // After some cycles, should return to RxWait
        repeat(20) @(posedge Clk);
        if (!RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test6: Did not return to RxWait after error");

        // Test 7: Error with parity disabled (only framing error possible)
        $display("Test 7: Framing error with parity disabled");
        Rst = 1'b1;
        repeat(2) @(posedge Clk);
        ParEn = 1'b0;  // parity disabled
        Rst = 1'b0;
        repeat(2) @(posedge Clk);
        wait_for_rxwait();

        send_frame(8'h55, 1'b0, 1'b1);  // framing error only
        begin
            int result;
            wait_for_result(result);
            if (result != 0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test7: Expected RxError for framing error");
        end
        if (!RxError) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test7: RxError not asserted");
        repeat(10) @(posedge Clk);
        if (!RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test7: Did not return to RxWait after framing error");

        // Test 8: Verify RD error bit is set on error
        $display("Test 8: RD error bit on parity error");
        Rst = 1'b1;
        repeat(2) @(posedge Clk);
        ParEn = 1'b1;
        Par   = 2'b01;  // even parity
        Rst = 1'b0;
        repeat(2) @(posedge Clk);
        wait_for_rxwait();

        send_frame(8'h66, 1'b1, 1'b0);  // parity error
        begin
            int result;
            wait_for_result(result);
            if (result != 0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test8: Expected RxError");
        end
        // RD[8] should be error bit (1 indicates error)
        if (RD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Test8: RD error bit not set. RD[8]=%b", RD[8]);

        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end

endmodule
