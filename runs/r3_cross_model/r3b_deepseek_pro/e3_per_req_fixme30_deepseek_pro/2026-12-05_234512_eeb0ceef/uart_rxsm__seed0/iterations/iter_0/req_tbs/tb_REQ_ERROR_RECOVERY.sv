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
    task automatic apply_reset();
        Rst    = 1'b1;
        RxD    = 1'b1;  // idle line
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: wait for RxWait state (receiver ready for start bit)
    task automatic wait_for_rxwait();
        integer timeout;
        timeout = 0;
        while (!RxWait && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for RxWait");
        end
    endtask

    // Task: send a complete UART frame
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_bit: parity bit value (ignored if ParEn=0)
    // stop_bits: number of stop bits (1 or 2)
    // inject_parity_error: if 1, flip the parity bit
    // inject_frame_error: if 1, send 0 instead of 1 for stop bit(s)
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] stop_bits,
        input       inject_parity_error,
        input       inject_frame_error
    );
        integer i;
        reg [7:0] data_to_send;
        reg       par_to_send;
        reg       stop_val;

        data_to_send = data_bits;
        par_to_send  = parity_bit;
        if (inject_parity_error)
            par_to_send = ~par_to_send;

        // Start bit
        RxD = 1'b0;
        repeat(16) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end

        // Data bits (LSB first)
        for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
            RxD = data_to_send[i];
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Parity bit (if enabled)
        if (ParEn) begin
            RxD = par_to_send;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Stop bit(s)
        stop_val = inject_frame_error ? 1'b0 : 1'b1;
        for (i = 0; i < stop_bits; i = i + 1) begin
            RxD = stop_val;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Return to idle
        RxD = 1'b1;
    endtask

    // Task: compute expected parity
    function automatic bit compute_parity(
        input [7:0] data,
        input       len,      // 0:7bits, 1:8bits
        input [1:0] par_type  // 00:odd, 01:even, 10/11:stick
    );
        reg [7:0] masked_data;
        reg       parity;
        integer   i;
        masked_data = len ? data : {1'b0, data[6:0]};
        parity = 1'b0;
        for (i = 0; i < 8; i = i + 1)
            parity = parity ^ masked_data[i];
        case (par_type)
            2'b00: compute_parity = ~parity;  // odd
            2'b01: compute_parity = parity;   // even
            default: compute_parity = 1'b1;   // stick parity (assume mark=1)
        endcase
    endfunction

    // Task: verify error state and recovery
    task automatic verify_error_recovery(
        input [7:0] data,
        input       len_val,
        input       num_stop_val,
        input       par_en_val,
        input [1:0] par_type,
        input       inject_par_err,
        input       inject_frame_err
    );
        reg       expected_par;
        reg [1:0] stop_bits_count;
        reg [8:0] expected_rd;
        reg       error_expected;

        // Configure DUT
        Len    = len_val;
        NumStop= num_stop_val;
        ParEn  = par_en_val;
        Par    = par_type;

        // Wait for receiver to be ready
        wait_for_rxwait();

        // Compute expected parity
        expected_par = compute_parity(data, len_val, par_type);
        stop_bits_count = num_stop_val ? 2 : 1;

        // Determine if error is expected
        error_expected = (par_en_val && inject_par_err) || inject_frame_err;

        // Send frame
        send_frame(data, expected_par, stop_bits_count, inject_par_err, inject_frame_err);

        // Wait a few cycles for state machine to process
        repeat(5) @(posedge Clk);

        // Check error state and outputs
        if (error_expected) begin
            // RxError should be asserted at some point
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted when error expected");
            end
            // WE_RHR should NOT be asserted on error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted during error condition");
            end
            // RD[8] (error bit) should be set if WE_RHR is asserted
            // (WE_RHR should not be asserted, but check anyway)
            if (WE_RHR && !RD[8]) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD[8] not set when WE_RHR asserted during error");
            end
        end else begin
            // No error expected: WE_RHR should be asserted
            // Wait for WE_RHR
            integer timeout;
            timeout = 0;
            while (!WE_RHR && timeout < 200) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame");
            end
            // Check received data
            expected_rd = {1'b0, data};
            if (RD[7:0] !== expected_rd[7:0]) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Received data mismatch. Expected: %h, Got: %h",
                       expected_rd[7:0], RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for valid frame");
            end
        end

        // After error, receiver should recover to waiting state
        // Wait for RxWait to be asserted again
        wait_for_rxwait();

        // Verify we can receive a valid frame after error
        // Send a valid frame
        send_frame(data, expected_par, stop_bits_count, 1'b0, 1'b0);

        // Wait for WE_RHR
        begin
            integer timeout2;
            timeout2 = 0;
            while (!WE_RHR && timeout2 < 200) begin
                @(posedge Clk);
                timeout2 = timeout2 + 1;
            end
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame after error recovery");
            end
            expected_rd = {1'b0, data};
            if (RD[7:0] !== expected_rd[7:0]) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after recovery. Expected: %h, Got: %h",
                       expected_rd[7:0], RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for valid frame after recovery");
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b0;
        RxD    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;

        // Apply reset
        apply_reset();

        // Wait for initial RxWait
        wait_for_rxwait();

        $display("INFO: Starting REQ_ERROR_RECOVERY tests");

        // Test 1: Parity error with 8-bit data, odd parity, 1 stop bit
        $display("INFO: Test 1 - Parity error, 8-bit, odd parity, 1 stop bit");
        verify_error_recovery(8'hA5, 1'b1, 1'b0, 1'b1, 2'b00, 1'b1, 1'b0);

        // Test 2: Parity error with 7-bit data, even parity, 2 stop bits
        $display("INFO: Test 2 - Parity error, 7-bit, even parity, 2 stop bits");
        verify_error_recovery(8'h33, 1'b0, 1'b1, 1'b1, 2'b01, 1'b1, 1'b0);

        // Test 3: Frame error (bad stop bit) with 8-bit data, no parity, 1 stop bit
        $display("INFO: Test 3 - Frame error, 8-bit, no parity, 1 stop bit");
        verify_error_recovery(8'hC3, 1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 1'b1);

        // Test 4: Frame error with 7-bit data, stick parity, 2 stop bits
        $display("INFO: Test 4 - Frame error, 7-bit, stick parity, 2 stop bits");
        verify_error_recovery(8'h1E, 1'b0, 1'b1, 1'b1, 2'b10, 1'b0, 1'b1);

        // Test 5: Both parity and frame error simultaneously
        $display("INFO: Test 5 - Both parity and frame error, 8-bit, odd parity, 1 stop bit");
        verify_error_recovery(8'hFF, 1'b1, 1'b0, 1'b1, 2'b00, 1'b1, 1'b1);

        // Test 6: Parity error with stick parity (mark)
        $display("INFO: Test 6 - Parity error, 8-bit, stick parity (mark), 2 stop bits");
        verify_error_recovery(8'h00, 1'b1, 1'b1, 1'b1, 2'b10, 1'b1, 1'b0);

        // Test 7: Frame error on second stop bit (2 stop bits configured)
        // Send first stop bit correctly, second stop bit incorrectly
        $display("INFO: Test 7 - Frame error on second stop bit only");
        begin
            reg [7:0] test_data;
            reg       exp_par;
            reg [1:0] stop_cnt;
            integer   i;

            test_data = 8'h5A;
            Len    = 1'b1;
            NumStop= 1'b1;  // 2 stop bits
            ParEn  = 1'b0;
            Par    = 2'b00;
            exp_par = 1'b0;
            stop_cnt = 2;

            wait_for_rxwait();

            // Start bit
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end

            // Data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = test_data[i];
                repeat(16) begin
                    @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
                end
            end

            // First stop bit (correct)
            RxD = 1'b1;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end

            // Second stop bit (incorrect)
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end

            // Return to idle
            RxD = 1'b1;

            repeat(5) @(posedge Clk);

            // Check error
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted for frame error on second stop bit");
            end
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted during frame error on second stop bit");
            end

            // Recovery
            wait_for_rxwait();

            // Send valid frame to confirm recovery
            send_frame(test_data, exp_par, stop_cnt, 1'b0, 1'b0);
            begin
                integer timeout3;
                timeout3 = 0;
                while (!WE_RHR && timeout3 < 200) begin
                    @(posedge Clk);
                    timeout3 = timeout3 + 1;
                end
                if (!WE_RHR) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after recovery from second stop bit error");
                end
            end
        end

        // Test 8: Multiple consecutive errors and recovery
        $display("INFO: Test 8 - Multiple consecutive errors and recovery");
        begin
            reg [7:0] test_data;
            reg       exp_par;
            reg [1:0] stop_cnt;
            integer   err_idx;

            test_data = 8'h77;
            Len    = 1'b1;
            NumStop= 1'b0;
            ParEn  = 1'b1;
            Par    = 2'b01;  // even parity
            exp_par = compute_parity(test_data, 1'b1, 2'b01);
            stop_cnt = 1;

            // Send 3 consecutive frames with errors, then a valid frame
            for (err_idx = 0; err_idx < 3; err_idx = err_idx + 1) begin
                wait_for_rxwait();
                send_frame(test_data, exp_par, stop_cnt, 1'b1, 1'b0);  // parity error
                repeat(5) @(posedge Clk);
                if (!RxError) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted for consecutive error %0d", err_idx);
                end
            end

            // Now send valid frame
            wait_for_rxwait();
            send_frame(test_data, exp_par, stop_cnt, 1'b0, 1'b0);
            begin
                integer timeout4;
                timeout4 = 0;
                while (!WE_RHR && timeout4 < 200) begin
                    @(posedge Clk);
                    timeout4 = timeout4 + 1;
                end
                if (!WE_RHR) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after multiple consecutive errors");
                end
                if (RD[7:0] !== test_data) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after multiple errors. Expected: %h, Got: %h",
                           test_data, RD[7:0]);
                end
            end
        end

        // Test 9: Error state outputs verification
        $display("INFO: Test 9 - Error state output verification");
        begin
            reg [7:0] test_data;
            reg       exp_par;
            reg [1:0] stop_cnt;

            test_data = 8'h42;
            Len    = 1'b1;
            NumStop= 1'b0;
            ParEn  = 1'b1;
            Par    = 2'b00;  // odd parity
            exp_par = compute_parity(test_data, 1'b1, 2'b00);
            stop_cnt = 1;

            wait_for_rxwait();
            send_frame(test_data, exp_par, stop_cnt, 1'b1, 1'b0);  // parity error

            // Wait for error state
            repeat(10) @(posedge Clk);

            // In error state, RxError should be high
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not high in error state");
            end

            // Other state outputs should reflect error state
            // RxIdle, RxStart, RxShift, RxParity, RxStop should be low in error state
            // (or at least not indicating normal operation)
            // We just check that we eventually get back to RxWait
            wait_for_rxwait();
            if (!RxWait) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Did not return to RxWait after error");
            end
        end

        // Test 10: Frame error with no parity, verify recovery
        $display("INFO: Test 10 - Frame error, no parity, 7-bit data, 1 stop bit, verify recovery");
        verify_error_recovery(8'h15, 1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 1'b1);

        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end

endmodule
