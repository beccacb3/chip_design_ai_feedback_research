`timescale 1ns / 1ps

module tb_UART_RXSM;
    // DUT ports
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Helper: compute expected parity for a given data byte and parity config
    function automatic logic compute_expected_parity(input [7:0] data, input [1:0] par_mode);
        logic parity_bit;
        // XOR all data bits
        parity_bit = ^data;
        case (par_mode)
            2'b00:   compute_expected_parity = ~parity_bit; // odd
            2'b01:   compute_expected_parity =  parity_bit; // even
            2'b10:   compute_expected_parity = 1'b0;        // stick 0
            2'b11:   compute_expected_parity = 1'b1;        // stick 1
            default: compute_expected_parity = 1'bx;
        endcase
    endfunction

    // Helper: compute expected RD[8] error bit
    function automatic logic compute_expected_error(
        input logic parity_error,
        input logic frame_error
    );
        return parity_error || frame_error;
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        Rst    <= 1'b1;
        CE_16x <= 1'b0;
        RxD    <= 1'b1; // idle line
        @(posedge Clk);
        @(posedge Clk);
        Rst    <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: wait for N CE_16x cycles (each CE_16x pulse is one baud-rate tick)
    // We drive CE_16x high for one clock cycle, then low for 15 cycles (16x oversampling)
    task automatic wait_baud_ticks(input int num_ticks);
        int i;
        for (i = 0; i < num_ticks; i++) begin
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
            // Wait remaining 15 clocks of the 16x period
            repeat (15) @(posedge Clk);
        end
    endtask

    // Task: transmit a complete UART frame and check results
    // data_byte: 8-bit data (only lower 7 bits used if Len==0)
    // Returns: nothing, but performs self-checks
    task automatic transmit_frame(
        input [7:0] data_byte,
        input       len,
        input       num_stop,
        input       par_en,
        input [1:0] par_mode,
        input       inject_parity_error,  // if 1, flip expected parity bit
        input       inject_frame_error    // if 1, drive stop bit(s) low
    );
        reg [7:0]  expected_data;
        reg        expected_parity_bit;
        reg        parity_error_expected;
        reg        frame_error_expected;
        reg        expected_error_bit;
        reg [8:0]  expected_RD;
        int        data_bits;
        int        i;
        reg        bit_val;

        // Determine number of data bits
        data_bits = (len == 1'b0) ? 7 : 8;
        expected_data = data_byte & ((1 << data_bits) - 1);

        // Compute expected parity
        expected_parity_bit = compute_expected_parity(expected_data, par_mode);

        // Determine expected errors
        parity_error_expected = 1'b0;
        frame_error_expected  = 1'b0;
        if (par_en) begin
            if (inject_parity_error)
                parity_error_expected = 1'b1;
        end
        if (inject_frame_error)
            frame_error_expected = 1'b1;

        expected_error_bit = compute_expected_error(parity_error_expected, frame_error_expected);
        expected_RD = {expected_error_bit, expected_data};

        // --- Start bit ---
        // Ensure line is idle first
        RxD <= 1'b1;
        wait_baud_ticks(1);
        // Drive start bit (low)
        RxD <= 1'b0;
        wait_baud_ticks(1);

        // --- Data bits (LSB first) ---
        for (i = 0; i < data_bits; i++) begin
            bit_val = expected_data[i];
            RxD <= bit_val;
            wait_baud_ticks(1);
        end

        // --- Parity bit (if enabled) ---
        if (par_en) begin
            if (inject_parity_error)
                RxD <= ~expected_parity_bit;
            else
                RxD <= expected_parity_bit;
            wait_baud_ticks(1);
        end

        // --- Stop bit(s) ---
        // First stop bit
        if (inject_frame_error)
            RxD <= 1'b0;  // invalid stop
        else
            RxD <= 1'b1;
        wait_baud_ticks(1);

        // Second stop bit (if NumStop==1)
        if (num_stop == 1'b1) begin
            // For two stop bits, second stop bit also must be high unless frame error
            if (inject_frame_error)
                RxD <= 1'b0;
            else
                RxD <= 1'b1;
            wait_baud_ticks(1);
        end

        // Return line to idle
        RxD <= 1'b1;

        // Wait for WE_RHR to be asserted (output should appear)
        // The DUT asserts WE_RHR for one clock cycle when data is ready.
        // We wait a few baud ticks to capture it.
        fork
            begin
                // Wait up to 5 baud ticks for WE_RHR
                repeat (5) begin
                    @(posedge Clk);
                    if (WE_RHR) begin
                        // Check RD value
                        if (RD !== expected_RD) begin
                            $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: RD mismatch. Expected 9'h%02X, got 9'h%02X",
                                   expected_RD, RD);
                        end
                        // Disable fork and continue
                        disable transmit_frame_wait;
                    end
                end
                // If we reach here, WE_RHR was not asserted
                $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR not asserted within timeout");
            end
            begin
                // Timeout after 100 baud ticks (safety)
                repeat (100) wait_baud_ticks(1);
                $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: Global timeout waiting for WE_RHR");
            end
        join_any
        disable fork;

        // After WE_RHR, check that error outputs match
        if (RxError !== expected_error_bit) begin
            $fatal(1, "FAIL [REQ_ERROR_RECOVERY]: RxError mismatch. Expected %b, got %b",
                   expected_error_bit, RxError);
        end

        // Wait a bit to ensure state machine returns to waiting/idle
        wait_baud_ticks(2);
    endtask

    // Task: check reset state
    task automatic check_reset_state();
        // After reset, should be in wait/idle state
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET]: RxWait not asserted after reset");
        end
        if (RxIdle !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET]: RxIdle not asserted after reset");
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL [REQ_RESET]: WE_RHR not deasserted after reset");
        end
        // RD should be 0 after reset (spec says reset initializes output data)
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL [REQ_RESET]: RD not zero after reset. Got 9'h%02X", RD);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop = 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Apply reset
        apply_reset();

        // [REQ_RESET] Check reset state
        check_reset_state();

        // [REQ_START_DETECTION] Check RxWait and RxIdle are high after reset
        if (RxWait !== 1'b1) $fatal(1, "FAIL [REQ_START_DETECTION]: RxWait not high in idle");
        if (RxIdle !== 1'b1) $fatal(1, "FAIL [REQ_START_DETECTION]: RxIdle not high in idle");

        // =========================================================================
        // [REQ_DATA_RECEPTION] Test 7-bit mode (Len=0) without parity, 1 stop bit
        // =========================================================================
        Len    = 1'b0;
        NumStop = 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // 7-bit: 0x55
        transmit_frame(8'h00, Len, NumStop, ParEn, Par, 0, 0);
        transmit_frame(8'h7F, Len, NumStop, ParEn, Par, 0, 0);

        // [REQ_DATA_RECEPTION] Test 8-bit mode (Len=1) without parity, 1 stop bit
        Len    = 1'b1;
        transmit_frame(8'hAA, Len, NumStop, ParEn, Par, 0, 0);
        transmit_frame(8'h00, Len, NumStop, ParEn, Par, 0, 0);
        transmit_frame(8'hFF, Len, NumStop, ParEn, Par, 0, 0);

        // =========================================================================
        // [REQ_PARITY] Test parity modes
        // =========================================================================
        // Odd parity (Par=00)
        ParEn = 1'b1;
        Par   = 2'b00;
        // 8-bit data 0x55 (01010101) has 4 ones -> even number -> odd parity bit = 1
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0);
        // 8-bit data 0x56 (01010110) has 4 ones -> even -> odd parity bit = 1
        transmit_frame(8'h56, Len, NumStop, ParEn, Par, 0, 0);
        // 8-bit data 0x00 -> 0 ones -> even -> odd parity bit = 1
        transmit_frame(8'h00, Len, NumStop, ParEn, Par, 0, 0);
        // 8-bit data 0xFF -> 8 ones -> even -> odd parity bit = 1
        transmit_frame(8'hFF, Len, NumStop, ParEn, Par, 0, 0);
        // 8-bit data 0x01 -> 1 one -> odd -> odd parity bit = 0
        transmit_frame(8'h01, Len, NumStop, ParEn, Par, 0, 0);

        // Even parity (Par=01)
        Par = 2'b01;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // even parity bit = 0
        transmit_frame(8'h01, Len, NumStop, ParEn, Par, 0, 0); // odd number -> even parity bit = 1
        transmit_frame(8'h00, Len, NumStop, ParEn, Par, 0, 0); // even parity bit = 0
        transmit_frame(8'hFF, Len, NumStop, ParEn, Par, 0, 0); // even parity bit = 0

        // Stick parity 0 (Par=10)
        Par = 2'b10;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // parity bit always 0
        transmit_frame(8'hAA, Len, NumStop, ParEn, Par, 0, 0);

        // Stick parity 1 (Par=11)
        Par = 2'b11;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // parity bit always 1
        transmit_frame(8'hAA, Len, NumStop, ParEn, Par, 0, 0);

        // =========================================================================
        // [REQ_PARITY] Parity error injection
        // =========================================================================
        ParEn = 1'b1;
        Par   = 2'b00; // odd parity
        // Inject parity error: expected odd parity bit for 0x55 is 1, we send 0
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 1, 0);

        Par = 2'b01; // even parity
        // Inject parity error: expected even parity bit for 0x01 is 1, we send 0
        transmit_frame(8'h01, Len, NumStop, ParEn, Par, 1, 0);

        // Stick 0: inject error by sending 1
        Par = 2'b10;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 1, 0);

        // Stick 1: inject error by sending 0
        Par = 2'b11;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 1, 0);

        // =========================================================================
        // [REQ_STOP_BITS] Test stop bit configurations
        // =========================================================================
        // One stop bit, no parity
        ParEn = 1'b0;
        NumStop = 1'b0;
        transmit_frame(8'h33, Len, NumStop, ParEn, Par, 0, 0);

        // Two stop bits, no parity
        NumStop = 1'b1;
        transmit_frame(8'h33, Len, NumStop, ParEn, Par, 0, 0);

        // Two stop bits with parity
        ParEn = 1'b1;
        Par   = 2'b00;
        transmit_frame(8'h33, Len, NumStop, ParEn, Par, 0, 0);

        // =========================================================================
        // [REQ_STOP_BITS] Frame error (invalid stop bit)
        // =========================================================================
        // One stop bit, inject frame error
        NumStop = 1'b0;
        ParEn   = 1'b0;
        transmit_frame(8'h33, Len, NumStop, ParEn, Par, 0, 1);

        // Two stop bits, inject frame error on first stop bit
        NumStop = 1'b1;
        transmit_frame(8'h33, Len, NumStop, ParEn, Par, 0, 1);

        // =========================================================================
        // [REQ_ERROR_RECOVERY] After error, receiver should recover and accept next frame
        // =========================================================================
        // Send a frame with parity error, then a good frame
        ParEn = 1'b1;
        Par   = 2'b00; // odd
        NumStop = 1'b0;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 1, 0); // error
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // good

        // Send a frame with frame error, then a good frame
        ParEn = 1'b0;
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 1); // error
        transmit_frame(8'h55, Len, NumStop, ParEn, Par, 0, 0); // good

        // =========================================================================
        // [REQ_RECEIVE_TIMING] Verify CE_16x gating
        // =========================================================================
        // Without CE_16x pulses, state machine should not advance.
        // Start a frame but do not provide CE_16x after start bit.
        RxD <= 1'b1;
        wait_baud_ticks(1);
        RxD <= 1'b0; // start bit
        @(posedge Clk);
        // Do not pulse CE_16x; state should remain in start or not advance to shift
        // Wait a few clocks and check that RxShift is not asserted
        repeat (20) @(posedge Clk);
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL [REQ_RECEIVE_TIMING]: RxShift asserted without CE_16x");
        end
        // Abort this frame by resetting
        apply_reset();

        // =========================================================================
        // [REQ_START_DETECTION] Start bit validation
        // =========================================================================
        // False start: bring RxD low then high before sampling point
        RxD <= 1'b1;
        wait_baud_ticks(1);
        RxD <= 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        RxD <= 1'b1; // return high quickly
        // Provide CE_16x pulses; DUT should reject this as valid start
        wait_baud_ticks(2);
        // Should still be in wait/idle
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL [REQ_START_DETECTION]: False start not rejected");
        end
        apply_reset();

        // =========================================================================
        // [REQ_RECEIVE_OUTPUT] Check that WE_RHR is pulsed only once per frame
        // =========================================================================
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        transmit_frame(8'h5A, Len, NumStop, ParEn, Par, 0, 0);
        // After transmit_frame returns, WE_RHR should be low again
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR not deasserted after frame");
        end

        // =========================================================================
        // [REQ_RECEIVE_OUTPUT] Check RD error bit is set correctly on parity+frame error
        // =========================================================================
        ParEn = 1'b1;
        Par   = 2'b00;
        NumStop = 1'b0;
        // Both parity and frame error (inject both)
        // We'll inject parity error and frame error simultaneously
        // Note: transmit_frame only supports one injection at a time.
        // We'll manually create a frame with both errors.
        begin
            reg [7:0] data_byte = 8'h55;
            reg [7:0] expected_data = data_byte;
            reg       expected_parity_bit;
            reg       parity_error_expected;
            reg       frame_error_expected;
            reg       expected_error_bit;
            reg [8:0] expected_RD;
            int       i;
            reg       bit_val;

            expected_parity_bit = compute_expected_parity(expected_data, Par);
            parity_error_expected = 1'b1;
            frame_error_expected  = 1'b1;
            expected_error_bit = 1'b1;
            expected_RD = {expected_error_bit, expected_data};

            RxD <= 1'b1;
            wait_baud_ticks(1);
            RxD <= 1'b0; // start
            wait_baud_ticks(1);

            for (i = 0; i < 8; i++) begin
                bit_val = expected_data[i];
                RxD <= bit_val;
                wait_baud_ticks(1);
            end

            // Parity bit: inject error
            RxD <= ~expected_parity_bit;
            wait_baud_ticks(1);

            // Stop bit: inject error
            RxD <= 1'b0;
            wait_baud_ticks(1);

            RxD <= 1'b1;

            // Wait for WE_RHR
            fork
                begin
                    repeat (5) begin
                        @(posedge Clk);
                        if (WE_RHR) begin
                            if (RD !== expected_RD) begin
                                $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: RD mismatch on dual error. Expected 9'h%02X, got 9'h%02X",
                                       expected_RD, RD);
                            end
                            disable dual_error_wait;
                        end
                    end
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR not asserted for dual error frame");
                end
                begin
                    repeat (100) wait_baud_ticks(1);
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: Timeout dual error frame");
                end
            join_any
            disable fork;
        end

        // =========================================================================
        // [REQ_RESET] Reset during reception
        // =========================================================================
        // Start a frame, then reset mid-way
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        RxD <= 1'b1;
        wait_baud_ticks(1);
        RxD <= 1'b0; // start
        wait_baud_ticks(1);
        // Send a few data bits
        RxD <= 1'b1;
        wait_baud_ticks(1);
        RxD <= 1'b0;
        wait_baud_ticks(1);
        // Assert reset
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        check_reset_state();

        // =========================================================================
        // All tests passed
        // =========================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Watchdog timer to prevent infinite simulation
    initial begin
        #1000000; // 1 ms timeout
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
