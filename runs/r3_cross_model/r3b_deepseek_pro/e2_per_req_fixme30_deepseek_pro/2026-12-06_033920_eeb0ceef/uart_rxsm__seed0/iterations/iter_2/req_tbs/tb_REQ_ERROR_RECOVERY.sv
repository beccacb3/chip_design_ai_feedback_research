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

    // Clock generation: 100MHz clock (10ns period)
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(*) begin
        CE_16x = (ce_counter == 4'd15);
    end

    // Track whether RxError was ever asserted during a frame reception
    // Sample on every posedge Clk (not gated by CE_16x) to avoid missing
    // the assertion window.
    reg rx_error_seen;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            rx_error_seen <= 1'b0;
        else if (RxError)
            rx_error_seen <= 1'b1;
    end

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        RxD <= 1'b1; // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: Wait for CE_16x pulse
    task automatic wait_ce();
        @(posedge Clk);
        while (!CE_16x)
            @(posedge Clk);
    endtask

    // Task: Wait for a specific number of CE_16x pulses
    task automatic wait_ce_pulses(input integer count);
        integer i;
        for (i = 0; i < count; i = i + 1)
            wait_ce();
    endtask

    // Task: Transmit a complete UART frame and return expected results
    task automatic transmit_frame(
        input  [7:0] data,
        input        parity_en,
        input  [1:0] parity_type,
        input        num_stop,
        input        len,       // 0: 7 bits, 1: 8 bits
        input        inject_parity_error,
        input        inject_stop_error,
        output [8:0] expected_rd,
        output       expect_error
    );
        reg [7:0] tx_data;
        reg       parity_bit;
        reg       calc_odd;
        reg       calc_even;
        reg       expect_par_err;
        reg       expect_frame_err;
        integer   i;
        integer   data_bits;
        reg [7:0] mask;

        data_bits = (len == 1'b0) ? 7 : 8;
        mask = (len == 1'b0) ? 8'h7F : 8'hFF;
        tx_data = data & mask;

        // Calculate expected parity
        calc_odd = ^tx_data;
        calc_even = ~calc_odd;

        case (parity_type)
            2'b00: parity_bit = calc_odd;   // odd parity
            2'b01: parity_bit = calc_even;  // even parity
            2'b10: parity_bit = 1'b0;       // stick parity 0
            2'b11: parity_bit = 1'b1;       // stick parity 1
            default: parity_bit = 1'b0;
        endcase

        // Determine expected error
        expect_par_err = 1'b0;
        expect_frame_err = 1'b0;

        if (parity_en) begin
            if (inject_parity_error) begin
                parity_bit = ~parity_bit;
                expect_par_err = 1'b1;
            end
        end

        if (inject_stop_error)
            expect_frame_err = 1'b1;

        // Expected RD: {error_bit, 8-bit data}
        expected_rd = {1'b0, tx_data};
        if (expect_par_err || expect_frame_err)
            expected_rd[8] = 1'b1;

        expect_error = expect_par_err || expect_frame_err;

        // Clear the error-seen flag before starting the frame
        @(posedge Clk);
        rx_error_seen <= 1'b0;

        // Drive start bit
        RxD <= 1'b0;
        wait_ce();

        // Drive data bits (LSB first)
        for (i = 0; i < data_bits; i = i + 1) begin
            RxD <= tx_data[i];
            wait_ce();
        end

        // Drive parity bit if enabled
        if (parity_en) begin
            RxD <= parity_bit;
            wait_ce();
        end

        // Drive stop bit(s)
        for (i = 0; i < (num_stop + 1); i = i + 1) begin
            if (inject_stop_error && i == 0)
                RxD <= 1'b0;  // bad stop bit
            else
                RxD <= 1'b1;  // good stop bit
            wait_ce();
        end

        // Return line to idle
        RxD <= 1'b1;

        // Wait enough CE_16x pulses for the DUT to finish processing
        // the frame, including any error state transitions and recovery
        // back to waiting state.
        wait_ce_pulses(6);
    endtask

    // Task: Wait until RxWait is asserted (receiver back to waiting state)
    task automatic wait_rxwait();
        integer timeout;
        timeout = 0;
        while (!RxWait && timeout < 2000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for RxWait");
    endtask

    // Task: Wait until WE_RHR is asserted
    task automatic wait_we_rhr();
        integer timeout;
        timeout = 0;
        while (!WE_RHR && timeout < 2000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for WE_RHR");
    endtask

    // Task: Check that receiver is in waiting state and ready for next frame
    task automatic check_waiting_state();
        if (!RxWait)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not asserted after error recovery");
        if (RxIdle)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should not be asserted in waiting state");
        if (RxError)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError should be deasserted in waiting state");
    endtask

    // Task: Check that an error was detected for the current frame
    // Uses the rx_error_seen flag which is set by the monitor block
    task automatic check_error_detected();
        // Wait additional time for the DUT to assert RxError
        // The error state may be entered after stop bit checking
        integer wait_cycles;
        wait_cycles = 0;
        while (!rx_error_seen && wait_cycles < 500) begin
            @(posedge Clk);
            wait_cycles = wait_cycles + 1;
        end
        if (!rx_error_seen)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError was not asserted when error expected");
    endtask

    // Task: Check that RD has the error bit set
    task automatic check_rd_error_bit();
        if (RD[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set on error. RD=%b", RD);
    endtask

    // Main test sequence
    initial begin
        reg [8:0] expected_rd;
        reg       expect_error;
        reg [7:0] test_data;

        Clk = 1'b0;
        Rst = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        ce_counter = 4'd0;
        rx_error_seen = 1'b0;

        // Apply reset
        apply_reset();

        // Verify initial waiting state
        if (!RxWait)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after reset");

        // ============================================
        // Test 1: Parity error detection and recovery
        // ============================================
        $display("Test 1: Parity error detection and recovery");
        Len <= 1'b1;      // 8 data bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity

        test_data = 8'hA5; // 10100101, 4 ones -> even -> odd parity should be 1
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        // Check that error was detected
        check_error_detected();

        // Check that RD has error bit set
        check_rd_error_bit();

        // Wait for recovery to waiting state
        wait_rxwait();
        check_waiting_state();

        // Verify we can receive a good frame after error
        $display("Test 1b: Receive good frame after parity error");
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after parity error recovery. Got %b, expected %b", RD, expected_rd);
        if (WE_RHR !== 1'b1)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for good frame after error");
        @(posedge Clk);
        if (WE_RHR !== 1'b0)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should be deasserted after one cycle");

        // ============================================
        // Test 2: Framing error detection and recovery
        // ============================================
        $display("Test 2: Framing error detection and recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;

        test_data = 8'h33;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);

        // Check that error was detected
        check_error_detected();

        // Check that RD has error bit set
        check_rd_error_bit();

        // Wait for recovery to waiting state
        wait_rxwait();
        check_waiting_state();

        // Verify we can receive a good frame after framing error
        $display("Test 2b: Receive good frame after framing error");
        test_data = 8'hCC;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after framing error recovery. Got %b, expected %b", RD, expected_rd);

        // ============================================
        // Test 3: Parity error with 7-bit data
        // ============================================
        $display("Test 3: Parity error with 7-bit data");
        Len <= 1'b0;      // 7 data bits
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b01;     // even parity

        test_data = 8'h55; // 7 bits: 1010101 (5 ones -> odd -> even parity should be 1)
        transmit_frame(test_data, 1'b1, 2'b01, 1'b0, 1'b0, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 3b: Receive good 7-bit frame after parity error");
        test_data = 8'h55;
        transmit_frame(test_data, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 7-bit frame after parity error");

        // ============================================
        // Test 4: Framing error with 2 stop bits
        // ============================================
        $display("Test 4: Framing error with 2 stop bits");
        Len <= 1'b1;
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b0;

        test_data = 8'h0F;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);

        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 4b: Receive good frame with 2 stop bits after framing error");
        test_data = 8'hF0;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 2 stop bit frame after error");

        // ============================================
        // Test 5: Stick parity error
        // ============================================
        $display("Test 5: Stick parity 0 error");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b10;     // stick parity 0

        test_data = 8'h00; // all zeros, stick parity 0 should be 0
        transmit_frame(test_data, 1'b1, 2'b10, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        $display("Test 5b: Stick parity 1 error");
        Par <= 2'b11;     // stick parity 1
        test_data = 8'hFF; // all ones, stick parity 1 should be 1
        transmit_frame(test_data, 1'b1, 2'b11, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // ============================================
        // Test 6: Multiple consecutive errors
        // ============================================
        $display("Test 6: Multiple consecutive errors and recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;     // odd parity

        // First error: parity error
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Second error: framing error
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);
        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Third error: parity error again
        test_data = 8'h33;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Finally receive good frame
        $display("Test 6b: Receive good frame after multiple errors");
        test_data = 8'hCC;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after multiple errors");
        if (RD[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for good frame after multiple errors");

        // ============================================
        // Test 7: Error with 7-bit data and 2 stop bits
        // ============================================
        $display("Test 7: Error with 7-bit data and 2 stop bits");
        Len <= 1'b0;
        NumStop <= 1'b1;
        ParEn <= 1'b1;
        Par <= 2'b00;     // odd parity

        test_data = 8'h7F; // 7 bits: 1111111 (7 ones -> odd -> odd parity = 0)
        transmit_frame(test_data, 1'b1, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1, expected_rd, expect_error);

        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 7b: Receive good 7-bit 2-stop frame after error");
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 7-bit 2-stop frame after error");

        // ============================================
        // Test 8: Verify RxError deasserts after recovery
        // ============================================
        $display("Test 8: Verify RxError deasserts after recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        // Cause error
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_detected();

        // Wait for recovery
        wait_rxwait();

        // Verify RxError is deasserted
        if (RxError)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError still asserted after recovery to waiting state");

        // Verify we are in waiting state
        check_waiting_state();

        // ============================================
        // Test 9: Error bit in RD is set correctly
        // ============================================
        $display("Test 9: Error bit in RD is set correctly on parity error");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_detected();

        // Check that RD has error bit set
        if (RD[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set on parity error. RD=%b", RD);

        wait_rxwait();

        $display("Test 9b: Error bit in RD is set correctly on framing error");
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);
        check_error_detected();

        if (RD[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set on framing error. RD=%b", RD);

        wait_rxwait();

        // ============================================
        // Test 10: No false error on good frames
        // ============================================
        $display("Test 10: No false error on good frames after error recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        // Send good frame
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] False error bit set on good frame. RD=%b", RD);
        if (rx_error_seen)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError asserted on good frame");

        // ============================================
        // Test 11: Verify recovery without parity (framing error only)
        // ============================================
        $display("Test 11: Framing error recovery without parity enabled");
        Len <= 1'b1;
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b0;

        // Send frame with bad first stop bit
        test_data = 8'h42;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);
        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Good frame after
        test_data = 8'h24;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after framing-only error recovery");

        // ============================================
        // Test 12: Both parity and framing error in same frame
        // ============================================
        $display("Test 12: Both parity and framing error in same frame");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;     // odd parity

        test_data = 8'hA5;
        // Inject both parity error and stop error
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b1, expected_rd, expect_error);
        check_error_detected();
        check_rd_error_bit();
        wait_rxwait();
        check_waiting_state();

        // Good frame after combined error
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after combined error recovery");

        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end

endmodule
