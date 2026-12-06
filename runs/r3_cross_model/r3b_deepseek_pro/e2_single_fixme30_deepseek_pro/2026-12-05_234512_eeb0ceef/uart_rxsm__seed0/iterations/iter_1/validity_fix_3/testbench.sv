`timescale 1ns / 1ps

module tb_UART_RXSM;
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Number of CE_16x pulses per bit period (16x oversampling)
    localparam int BIT_PERIOD_CE = 16;

    // Task: apply reset and initialize to known idle state
    task automatic apply_reset();
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;  // idle line high
        repeat(5) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
        // After reset, issue a full bit period of CE_16x pulses while RxD=1
        // so the DUT samples the idle-high condition and enters the wait state.
        drive_bit_period(1'b1);
    endtask

    // Task: generate a single CE_16x pulse (one clock cycle wide)
    // Drives CE_16x on negedge so it is stable before posedge sampling.
    task automatic pulse_ce();
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Task: drive a full bit period (BIT_PERIOD_CE pulses of CE_16x)
    // while holding RxD at the specified value.
    task automatic drive_bit_period(input bit value);
        RxD = value;
        for (int i = 0; i < BIT_PERIOD_CE; i++) begin
            pulse_ce();
        end
    endtask

    // Task: wait for N CE_16x pulses (used to advance FSM without changing RxD)
    task automatic wait_ce_pulses(input int n);
        for (int i = 0; i < n; i++) begin
            pulse_ce();
        end
    endtask

    // Task: wait for DUT to process the last CE_16x pulse and update outputs.
    // After driving stimulus, wait one posedge to allow DUT to sample,
    // then sample outputs on the following negedge to avoid races.
    task automatic wait_dut_update();
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task: send a complete UART frame
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_bit: value of parity bit (ignored if ParEn=0)
    // num_stop_bits: 1 or 2 stop bits (value 1)
    // Assumes line is already idle (RxD=1) and DUT has sampled idle state.
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] num_stop_bits
    );
        // Ensure line is idle and DUT samples it before start bit
        drive_bit_period(1'b1);

        // Start bit
        drive_bit_period(1'b0);

        // Data bits (LSB first)
        for (int i = 0; i < (Len ? 8 : 7); i++) begin
            drive_bit_period(data_bits[i]);
        end

        // Parity bit (if enabled)
        if (ParEn) begin
            drive_bit_period(parity_bit);
        end

        // Stop bits
        for (int i = 0; i < num_stop_bits; i++) begin
            drive_bit_period(1'b1);  // valid stop bit
        end

        // Return line to idle
        RxD = 1'b1;
    endtask

    // Function: compute expected parity
    function automatic bit compute_parity(
        input [7:0] data,
        input       len,      // 0:7bits, 1:8bits
        input [1:0] par_mode, // 00:odd, 01:even, 10:stick0, 11:stick1
        input       par_en
    );
        bit [7:0] masked_data;
        bit       parity;
        if (!par_en) begin
            return 1'b0;  // don't care
        end
        masked_data = len ? data : {1'b0, data[6:0]};
        parity = ^masked_data;  // even parity calculation
        case (par_mode)
            2'b00: return ~parity;  // odd
            2'b01: return parity;   // even
            2'b10: return 1'b0;     // stick 0
            2'b11: return 1'b1;     // stick 1
            default: return 1'b0;
        endcase
    endfunction

    // ====================================================================
    // Test procedures
    // ====================================================================
    integer test_id;
    reg [7:0] tx_data;
    reg       tx_parity;
    reg [8:0] expected_rd;
    reg       expected_we;

    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE_16x = 1'b0;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        RxD = 1'b1;
        test_id = 0;

        // Apply reset and check initial state
        apply_reset();
        test_id++;
        // [REQ_RESET] After reset, FSM should be in wait state.
        // RxWait indicates the receiver is waiting for a start bit.
        // RxIdle may also be asserted simultaneously; the spec does not
        // require them to be mutually exclusive.
        wait_dut_update();
        if (RxWait !== 1'b1)
            $fatal(1, "[REQ_RESET] FAIL: RxWait not asserted after reset. RxWait=%b", RxWait);
        if (RxStart !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: RxStart asserted after reset. RxStart=%b", RxStart);
        if (RxShift !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: RxShift asserted after reset. RxShift=%b", RxShift);
        if (RxParity !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: RxParity asserted after reset. RxParity=%b", RxParity);
        if (RxStop !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: RxStop asserted after reset. RxStop=%b", RxStop);
        if (RxError !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: RxError asserted after reset. RxError=%b", RxError);
        if (RD !== 9'b0 || WE_RHR !== 1'b0)
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear RD/WE_RHR. RD=%b WE_RHR=%b", RD, WE_RHR);

        // ================================================================
        // [REQ_START_DETECTION] Test start bit detection
        // ================================================================
        test_id++;
        // Scenario: waiting_high - RxWait asserted when line is high
        if (RxWait !== 1'b1)
            $fatal(1, "[REQ_START_DETECTION] FAIL: RxWait not asserted in idle.");

        // Scenario: idle_low - line goes low, FSM should detect start
        // First ensure DUT samples idle high
        drive_bit_period(1'b1);
        // Now drive start bit low
        drive_bit_period(1'b0);
        wait_dut_update();
        if (RxStart !== 1'b1)
            $fatal(1, "[REQ_START_DETECTION] FAIL: RxStart not asserted after start bit detected.");
        if (RxWait !== 1'b0)
            $fatal(1, "[REQ_START_DETECTION] FAIL: RxWait not deasserted after start bit.");

        // Return to idle for next test
        apply_reset();

        // Scenario: start_high - false start (glitch), line goes high again
        // Sample idle high first
        drive_bit_period(1'b1);
        // Drive start bit low
        drive_bit_period(1'b0);
        wait_dut_update();
        // Now drive high before next sampling (false start)
        drive_bit_period(1'b1);
        wait_dut_update();
        // After error, should eventually return to wait
        // We'll verify error recovery later; for now just check it doesn't hang
        // Apply reset to clean state
        apply_reset();

        // ================================================================
        // [REQ_RECEIVE_TIMING] Test CE_16x gating
        // ================================================================
        test_id++;
        // Without CE_16x, FSM should not advance
        // First sample idle high
        drive_bit_period(1'b1);
        // Drive start bit low but don't issue CE_16x
        RxD = 1'b0;
        repeat(5) @(posedge Clk);  // several clocks without CE
        wait_dut_update();
        if (RxStart !== 1'b0)
            $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: FSM advanced without CE_16x.");
        // Now apply CE_16x pulses
        drive_bit_period(1'b0);
        wait_dut_update();
        if (RxStart !== 1'b1)
            $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: FSM did not advance with CE_16x.");
        apply_reset();

        // ================================================================
        // [REQ_DATA_RECEPTION] Test 7-bit and 8-bit modes
        // ================================================================
        // Test 8-bit mode, no parity, 1 stop bit
        test_id++;
        Len = 1'b1;      // 8 bits
        NumStop = 1'b0;  // 1 stop bit
        ParEn = 1'b0;
        tx_data = 8'b10110010;
        // Expected: RD[7:0] = tx_data, RD[8] = 0 (no error)
        expected_rd = {1'b0, tx_data};
        expected_we = 1'b1;

        send_frame(tx_data, 1'b0, 2'b01);
        // Wait for WE_RHR
        wait_dut_update();
        if (WE_RHR !== expected_we)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not asserted after 8-bit frame. WE_RHR=%b", WE_RHR);
        if (RD !== expected_rd)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: RD mismatch in 8-bit mode. Got %b, expected %b", RD, expected_rd);
        // Check that WE_RHR is deasserted after one cycle
        @(posedge Clk);
        @(negedge Clk);
        if (WE_RHR !== 1'b0)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not deasserted after one cycle.");

        // Test 7-bit mode, no parity, 1 stop bit
        test_id++;
        apply_reset();
        Len = 1'b0;      // 7 bits
        NumStop = 1'b0;
        ParEn = 1'b0;
        tx_data = 8'b01010011;  // only lower 7 bits used: 7'b1010011
        expected_rd = {1'b0, tx_data[6:0]};  // RD[7] is 0 in 7-bit mode
        expected_we = 1'b1;

        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (WE_RHR !== expected_we)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not asserted after 7-bit frame.");
        // RD[7:0] should be {1'b0, data[6:0]} or just data[6:0] in lower 7 bits
        // We'll check that the received data matches the lower 7 bits
        if (RD[6:0] !== tx_data[6:0])
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: RD data mismatch in 7-bit mode. Got %b, expected %b", RD[6:0], tx_data[6:0]);
        if (RD[8] !== 1'b0)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit set in 7-bit mode with no error.");

        // Test receive all zeros and all ones
        test_id++;
        apply_reset();
        Len = 1'b1;
        tx_data = 8'h00;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD[7:0] !== 8'h00)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: All-zero data mismatch. Got %b", RD[7:0]);

        test_id++;
        apply_reset();
        Len = 1'b1;
        tx_data = 8'hFF;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD[7:0] !== 8'hFF)
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: All-one data mismatch. Got %b", RD[7:0]);

        // ================================================================
        // [REQ_PARITY] Test parity modes
        // ================================================================
        // Parity disabled already tested above.

        // Odd parity, no error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b00;  // odd
        tx_data = 8'b10110010;  // number of ones = 4 (even), odd parity bit = 1
        tx_parity = compute_parity(tx_data, Len, Par, ParEn);
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (WE_RHR !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: WE_RHR not asserted for odd parity frame.");
        if (RD !== expected_rd)
            $fatal(1, "[REQ_PARITY] FAIL: RD mismatch for odd parity. Got %b, expected %b", RD, expected_rd);

        // Odd parity, parity error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b00;
        tx_data = 8'b10110010;
        tx_parity = ~compute_parity(tx_data, Len, Par, ParEn);  // wrong parity
        expected_rd = {1'b1, tx_data};  // error bit set
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (WE_RHR !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: WE_RHR not asserted for parity error frame.");
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit not set for parity error. RD[8]=%b", RD[8]);
        if (RD[7:0] !== tx_data)
            $fatal(1, "[REQ_PARITY] FAIL: Data mismatch on parity error. Got %b", RD[7:0]);

        // Even parity, no error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b01;  // even
        tx_data = 8'b10110010;  // 4 ones -> even parity bit = 0
        tx_parity = compute_parity(tx_data, Len, Par, ParEn);
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD !== expected_rd)
            $fatal(1, "[REQ_PARITY] FAIL: RD mismatch for even parity. Got %b, expected %b", RD, expected_rd);

        // Even parity, parity error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b01;
        tx_data = 8'b10110010;
        tx_parity = ~compute_parity(tx_data, Len, Par, ParEn);
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit not set for even parity error.");

        // Stick parity 0, no error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b10;  // stick 0
        tx_data = 8'b10110010;
        tx_parity = 1'b0;  // must be 0
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD !== expected_rd)
            $fatal(1, "[REQ_PARITY] FAIL: RD mismatch for stick 0 parity. Got %b", RD);

        // Stick parity 0, error (parity bit = 1)
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b10;
        tx_data = 8'b10110010;
        tx_parity = 1'b1;  // wrong
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit not set for stick 0 parity error.");

        // Stick parity 1, no error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b11;  // stick 1
        tx_data = 8'b10110010;
        tx_parity = 1'b1;
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD !== expected_rd)
            $fatal(1, "[REQ_PARITY] FAIL: RD mismatch for stick 1 parity.");

        // Stick parity 1, error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b11;
        tx_data = 8'b10110010;
        tx_parity = 1'b0;
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit not set for stick 1 parity error.");

        // ================================================================
        // [REQ_STOP_BITS] Test stop bit validation
        // ================================================================
        // One stop bit, valid
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b0;  // 1 stop bit
        tx_data = 8'hA5;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD[8] !== 1'b0)
            $fatal(1, "[REQ_STOP_BITS] FAIL: Error bit set for valid 1 stop bit.");

        // One stop bit, invalid (stop bit = 0)
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b0;
        tx_data = 8'hA5;
        // Manually send frame with bad stop bit
        // First sample idle high
        drive_bit_period(1'b1);
        // Start bit
        drive_bit_period(1'b0);
        for (int i = 0; i < 8; i++) begin
            drive_bit_period(tx_data[i]);
        end
        // Bad stop bit
        drive_bit_period(1'b0);
        RxD = 1'b1;
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_STOP_BITS] FAIL: Error bit not set for invalid 1 stop bit.");

        // Two stop bits, both valid
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b1;  // 2 stop bits
        tx_data = 8'h5A;
        send_frame(tx_data, 1'b0, 2'b11);  // two stop bits
        wait_dut_update();
        if (RD[8] !== 1'b0)
            $fatal(1, "[REQ_STOP_BITS] FAIL: Error bit set for valid 2 stop bits.");

        // Two stop bits, first valid, second invalid
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b1;
        tx_data = 8'h5A;
        // Sample idle high
        drive_bit_period(1'b1);
        // Start bit
        drive_bit_period(1'b0);
        for (int i = 0; i < 8; i++) begin
            drive_bit_period(tx_data[i]);
        end
        // First stop bit valid
        drive_bit_period(1'b1);
        // Second stop bit invalid
        drive_bit_period(1'b0);
        RxD = 1'b1;
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_STOP_BITS] FAIL: Error bit not set for invalid 2nd stop bit.");

        // Two stop bits, first invalid
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b1;
        tx_data = 8'h5A;
        // Sample idle high
        drive_bit_period(1'b1);
        // Start bit
        drive_bit_period(1'b0);
        for (int i = 0; i < 8; i++) begin
            drive_bit_period(tx_data[i]);
        end
        drive_bit_period(1'b0);  // first stop invalid
        drive_bit_period(1'b1);  // second stop valid (but frame already errored)
        RxD = 1'b1;
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_STOP_BITS] FAIL: Error bit not set for invalid 1st stop bit in 2-stop mode.");

        // ================================================================
        // [REQ_ERROR_RECOVERY] Test error state and recovery
        // ================================================================
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b0;
        // Cause a frame error (invalid stop bit)
        // Sample idle high
        drive_bit_period(1'b1);
        // Start bit
        drive_bit_period(1'b0);
        for (int i = 0; i < 8; i++) begin
            drive_bit_period(1'b0);
        end
        drive_bit_period(1'b0);  // bad stop
        RxD = 1'b1;
        wait_dut_update();
        // Should be in error state
        if (RxError !== 1'b1)
            $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: RxError not asserted after frame error.");
        // After error, FSM should return to wait state
        // Send a few CE pulses to allow recovery
        wait_ce_pulses(BIT_PERIOD_CE * 3);
        wait_dut_update();
        if (RxWait !== 1'b1)
            $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Did not recover to wait state after error. RxWait=%b", RxWait);

        // Verify we can receive a valid frame after error
        test_id++;
        tx_data = 8'hCC;
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD !== expected_rd)
            $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Cannot receive valid frame after error recovery. Got %b", RD);

        // ================================================================
        // [REQ_RECEIVE_OUTPUT] Test output register behavior
        // ================================================================
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b0;
        // Verify WE_RHR is only asserted for one cycle
        tx_data = 8'h33;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (WE_RHR !== 1'b1)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not asserted.");
        @(posedge Clk);
        @(negedge Clk);
        if (WE_RHR !== 1'b0)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not deasserted after one cycle.");
        // RD should hold value
        if (RD[7:0] !== tx_data)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: RD did not hold data after WE_RHR.");

        // Test output with error
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b00;  // odd
        NumStop = 1'b0;
        tx_data = 8'h55;
        tx_parity = ~compute_parity(tx_data, Len, Par, ParEn);  // wrong parity
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (WE_RHR !== 1'b1)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not asserted for error frame.");
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error bit not set in output.");
        if (RD[7:0] !== tx_data)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Data mismatch in error output.");

        // ================================================================
        // Additional corner cases
        // ================================================================
        // Test 7-bit with parity
        test_id++;
        apply_reset();
        Len = 1'b0;      // 7 bits
        ParEn = 1'b1;
        Par = 2'b01;     // even
        NumStop = 1'b0;
        tx_data = 8'b01010011;  // 7 bits: 1010011 (4 ones) -> even parity = 0
        tx_parity = compute_parity(tx_data, Len, Par, ParEn);
        expected_rd = {1'b0, tx_data[6:0]};
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD[6:0] !== tx_data[6:0])
            $fatal(1, "[REQ_PARITY] FAIL: 7-bit with parity data mismatch.");
        if (RD[8] !== 1'b0)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit set in 7-bit valid parity.");

        // Test 7-bit with parity error
        test_id++;
        apply_reset();
        Len = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;
        NumStop = 1'b0;
        tx_data = 8'b01010011;
        tx_parity = ~compute_parity(tx_data, Len, Par, ParEn);
        send_frame(tx_data, tx_parity, 2'b01);
        wait_dut_update();
        if (RD[8] !== 1'b1)
            $fatal(1, "[REQ_PARITY] FAIL: Error bit not set for 7-bit parity error.");

        // Test 8-bit with 2 stop bits and parity
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b1;
        Par = 2'b00;  // odd
        NumStop = 1'b1;  // 2 stop bits
        tx_data = 8'h96;
        tx_parity = compute_parity(tx_data, Len, Par, ParEn);
        expected_rd = {1'b0, tx_data};
        send_frame(tx_data, tx_parity, 2'b11);
        wait_dut_update();
        if (RD !== expected_rd)
            $fatal(1, "[REQ_STOP_BITS] FAIL: 8-bit 2-stop with parity mismatch.");

        // Test back-to-back frames
        test_id++;
        apply_reset();
        Len = 1'b1;
        ParEn = 1'b0;
        NumStop = 1'b0;
        // First frame
        tx_data = 8'h11;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD[7:0] !== tx_data)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: First back-to-back frame mismatch.");
        // Second frame immediately after
        tx_data = 8'hEE;
        send_frame(tx_data, 1'b0, 2'b01);
        wait_dut_update();
        if (RD[7:0] !== tx_data)
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Second back-to-back frame mismatch.");

        // ================================================================
        // All tests passed
        // ================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
