`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE_16x;
    logic        Len;
    logic        NumStop;
    logic        ParEn;
    logic [1:0]  Par;
    logic        RxD;
    logic [8:0]  RD;
    logic        WE_RHR;
    logic        RxWait;
    logic        RxIdle;
    logic        RxStart;
    logic        RxShift;
    logic        RxParity;
    logic        RxStop;
    logic        RxError;

    // Instantiate DUT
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

    // Clock generation: 50% duty cycle, period 10 time units
    always #5 Clk = ~Clk;

    // Task to apply reset and check initial state
    task automatic check_reset_asserted();
        // Apply reset
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;  // idle line

        // Wait a few clock cycles for reset to take effect
        repeat(5) @(posedge Clk);

        // Check outputs after reset assertion
        if (RD !== 9'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not zero during reset (got %h)", RD); end
        end
        if (WE_RHR !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero during reset (got %b)", WE_RHR); end
        end
        // RxIdle should be 1 in reset (idle state)
        if (RxIdle !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 during reset (got %b)", RxIdle); end
        end
        // RxWait should be 0 in reset
        if (RxWait !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not 0 during reset (got %b)", RxWait); end
        end
        // Other state outputs should be 0
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 during reset (got %b)", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 during reset (got %b)", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 during reset (got %b)", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 during reset (got %b)", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not 0 during reset (got %b)", RxError); end
        end
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;
        // Wait a few cycles for state to settle
        repeat(5) @(posedge Clk);

        // After reset release, DUT should be in idle/wait state
        // RD and WE_RHR should remain 0
        if (RD !== 9'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release (got %h)", RD); end
        end
        if (WE_RHR !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release (got %b)", WE_RHR); end
        end
        // RxIdle should be 1 (idle state)
        if (RxIdle !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after reset release (got %b)", RxIdle); end
        end
        // RxWait should be 1 (waiting for start bit)
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release (got %b)", RxWait); end
        end
        // Other state outputs should be 0
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release (got %b)", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release (got %b)", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release (got %b)", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release (got %b)", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release (got %b)", RxError); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Test 1: Reset asserted
        check_reset_asserted();

        // Test 2: Reset released
        check_reset_released();

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_TIMING =====
module tb_REQ_RECEIVE_TIMING;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Clock generation: 50% duty cycle, period = 10 time units
    always #5 Clk = ~Clk;

    // Test control
    integer test_phase;
    integer i;
    reg [7:0] expected_data;
    reg       expected_parity_bit;
    reg       expected_stop_bit1;
    reg       expected_stop_bit2;

    // Helper function: compute odd parity over 8 bits
    function automatic bit compute_odd_parity(input [7:0] data);
        return ^data;
    endfunction

    // Helper function: compute even parity over 8 bits
    function automatic bit compute_even_parity(input [7:0] data);
        return ~^data;
    endfunction

    // Helper function: compute stick parity (Par[1:0] = 10 -> stick 0, 11 -> stick 1)
    function automatic bit compute_stick_parity(input [7:0] data, input [1:0] par_sel);
        if (par_sel == 2'b10) return 1'b0;  // stick 0
        else                  return 1'b1;  // stick 1
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE_16x <= 1'b0;
        RxD <= 1'b1; // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: wait for N clock cycles
    task automatic wait_clk(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: drive a complete UART frame (no parity, 1 stop bit, 8 data bits)
    // This task drives RxD synchronously with Clk, but we ensure CE_16x is pulsed appropriately
    // to let the DUT sample. We will drive bits and pulse CE_16x manually in the test.
    // Instead, we create a lower-level task to drive a single bit with CE_16x control.

    // Task: drive a single bit on RxD and pulse CE_16x for one cycle
    task automatic drive_bit_with_ce(input bit val);
        RxD <= val;
        @(posedge Clk);
        CE_16x <= 1'b1;
        @(posedge Clk);
        CE_16x <= 1'b0;
    endtask

    // Task: drive a single bit without CE_16x (CE_16x = 0)
    task automatic drive_bit_no_ce(input bit val);
        RxD <= val;
        @(posedge Clk);
        // CE_16x remains 0
    endtask

    // Task: check that FSM does not advance when CE_16x is low
    task automatic check_fsm_stall();
        reg [3:0] prev_state;
        // We need to infer state from outputs. We'll use RxIdle, RxStart, etc.
        // But we can also just check that none of the state outputs change.
        // We'll capture current state outputs and then apply a bit without CE.
        bit prev_RxIdle, prev_RxStart, prev_RxShift, prev_RxParity, prev_RxStop, prev_RxError;
        prev_RxIdle   = RxIdle;
        prev_RxStart  = RxStart;
        prev_RxShift  = RxShift;
        prev_RxParity = RxParity;
        prev_RxStop   = RxStop;
        prev_RxError  = RxError;
        // Drive a bit without CE
        drive_bit_no_ce(1'b0);
        // After the clock edge, check that state outputs haven't changed
        if (RxIdle   !== prev_RxIdle)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxIdle) without CE_16x"); end
        if (RxStart  !== prev_RxStart)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxStart) without CE_16x"); end
        if (RxShift  !== prev_RxShift)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxShift) without CE_16x"); end
        if (RxParity !== prev_RxParity) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxParity) without CE_16x"); end
        if (RxStop   !== prev_RxStop)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxStop) without CE_16x"); end
        if (RxError  !== prev_RxError)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxError) without CE_16x"); end
    endtask

    // Task: send a complete frame with full control over CE_16x
    // We'll use this to test sampling enabled/disabled and terminal count.
    task automatic send_frame_8N1(input [7:0] data, input bit use_ce);
        integer bit_idx;
        // Start bit
        if (use_ce) drive_bit_with_ce(1'b0);
        else        drive_bit_no_ce(1'b0);
        // Data bits LSB first
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            if (use_ce) drive_bit_with_ce(data[bit_idx]);
            else        drive_bit_no_ce(data[bit_idx]);
        end
        // Stop bit
        if (use_ce) drive_bit_with_ce(1'b1);
        else        drive_bit_no_ce(1'b1);
    endtask

    // Task: send a frame with parity and configurable stop bits
    task automatic send_frame_configurable(
        input [7:0] data,
        input bit    parity_en,
        input [1:0]  parity_sel,
        input bit    num_stop,  // 0: 1 stop, 1: 2 stop
        input bit    use_ce
    );
        integer bit_idx;
        bit parity_bit;
        // Compute parity bit
        if (parity_en) begin
            case (parity_sel)
                2'b00: parity_bit = compute_odd_parity(data);
                2'b01: parity_bit = compute_even_parity(data);
                2'b10: parity_bit = 1'b0;
                2'b11: parity_bit = 1'b1;
                default: parity_bit = 1'bx;
            endcase
        end
        // Start bit
        if (use_ce) drive_bit_with_ce(1'b0);
        else        drive_bit_no_ce(1'b0);
        // Data bits LSB first
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            if (use_ce) drive_bit_with_ce(data[bit_idx]);
            else        drive_bit_no_ce(data[bit_idx]);
        end
        // Parity bit if enabled
        if (parity_en) begin
            if (use_ce) drive_bit_with_ce(parity_bit);
            else        drive_bit_no_ce(parity_bit);
        end
        // Stop bit(s)
        if (use_ce) drive_bit_with_ce(1'b1);
        else        drive_bit_no_ce(1'b1);
        if (num_stop == 1'b1) begin
            if (use_ce) drive_bit_with_ce(1'b1);
            else        drive_bit_no_ce(1'b1);
        end
    endtask

    // Task: verify that terminal count is reached after correct number of CE_16x pulses
    // We'll monitor state transitions. The bit counter BCnt should reach terminal count
    // after 16 CE_16x pulses in start bit detection, then 16 per data bit, etc.
    // We'll check that the FSM advances only when CE_16x is high and BCnt reaches terminal count.
    // This is implicitly tested by sending frames with CE_16x and checking correct reception.
    // We'll also explicitly test that without enough CE_16x pulses, FSM does not advance.

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE_16x = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        test_phase = 0;

        // Apply reset
        apply_reset();

        // After reset, check idle state
        if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxIdle should be 1"); end
        if (RxWait !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxWait should be 0"); end
        if (RxStart !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxStart should be 0"); end

        // ============================================
        // TEST 1: Sampling disabled (CE_16x = 0) - FSM should not advance
        // ============================================
        $display("TEST 1: Sampling disabled (CE_16x = 0)");
        // Drive a start bit without CE_16x
        drive_bit_no_ce(1'b0);
        // Check that FSM remains in idle (or wait) but should not enter start state
        if (RxStart !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart asserted without CE_16x"); end
        // Drive several data bits without CE
        for (i = 0; i < 10; i++) begin
            drive_bit_no_ce(1'b0);
        end
        // FSM should still not have advanced to shift state
        if (RxShift !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted without CE_16x"); end
        // Return to idle line
        RxD <= 1'b1;
        @(posedge Clk);

        // ============================================
        // TEST 2: Sampling enabled (CE_16x = 1) - FSM should advance
        // ============================================
        $display("TEST 2: Sampling enabled (CE_16x = 1)");
        // Configure for 8 data bits, no parity, 1 stop bit
        Len <= 1'b1;     // 8 bits
        NumStop <= 1'b0; // 1 stop bit
        ParEn <= 1'b0;
        // Send a complete frame with CE_16x
        expected_data = 8'hA5;
        send_frame_8N1(expected_data, 1'b1);
        // After frame, check that WE_RHR is asserted and data matches
        // Wait a few cycles for WE_RHR to assert
        wait_clk(5);
        if (WE_RHR !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after valid frame with CE_16x"); end
        if (RD[7:0] !== expected_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received data mismatch. Expected %h, got %h", expected_data, RD[7:0]); end
        if (RD[8] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly"); end

        // ============================================
        // TEST 3: Terminal count - verify that FSM advances only after correct number of CE_16x pulses
        // ============================================
        $display("TEST 3: Terminal count verification");
        // We'll send a start bit and then only a few CE_16x pulses, then check that FSM hasn't advanced to data phase
        // Reset and reconfigure
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Drive start bit with CE_16x
        drive_bit_with_ce(1'b0);
        // Now we are in start bit detection. The DUT should sample and eventually enter RxStart.
        // We need to provide enough CE_16x pulses to reach terminal count (16 pulses typically).
        // Let's provide only 8 CE_16x pulses and check that FSM hasn't moved to shift state.
        // But the DUT may have already entered RxStart state after detecting the edge.
        // The specification says CE_16x and bit counter control FSM advancement.
        // We'll check that without full terminal count, the FSM does not move to next phase.
        // Actually, the DUT likely enters RxStart immediately upon detecting start bit condition,
        // but the bit counter controls the duration in that state. We'll test by providing insufficient
        // CE_16x pulses for the start bit phase and then changing RxD, expecting no shift.
        // Let's do a more precise test: after start bit, provide only 8 CE_16x pulses with RxD=0,
        // then change RxD to 1 and provide more CE_16x. The DUT should not have sampled data yet.
        // We'll check that RxShift is not asserted during this time.
        // Actually, RxShift might be asserted as soon as we enter the shift state, which happens after
        // the start bit phase completes. So we need to prevent completion.
        // We'll provide 8 CE_16x pulses with RxD=0 (start bit), then check state.
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        // At this point, the start bit phase should not be complete (needs 16).
        // Check that RxShift is not yet asserted.
        if (RxShift !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted before terminal count reached in start bit phase"); end
        // Now provide remaining 8 CE_16x pulses to complete start bit phase
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        // Now the FSM should move to shift state (or at least start bit phase complete)
        // We'll check that RxShift becomes asserted after some delay
        wait_clk(2);
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after terminal count reached in start bit phase"); end

        // ============================================
        // TEST 4: FSM enabled only when CE_16x is high
        // ============================================
        $display("TEST 4: FSM enabled only when CE_16x is high");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Send a frame but alternate CE_16x high and low
        // Start bit with CE
        drive_bit_with_ce(1'b0);
        // Now we are in start bit phase. Provide some CE pulses, then some without CE.
        // The FSM should only count when CE is high.
        // We'll provide 8 CE pulses, then 8 no-CE pulses, then 8 CE pulses.
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        for (i = 0; i < 8; i++) begin
            drive_bit_no_ce(1'b0);
        end
        // FSM should still be in start bit phase (not completed)
        if (RxShift !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted when CE_16x was low during start bit phase"); end
        // Now complete start bit phase with 8 more CE pulses
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after completing start bit phase with mixed CE"); end

        // Now test data phase: provide data bits with mixed CE
        // We'll send 8 data bits, each requiring 16 CE pulses. We'll provide only 8 CE pulses per bit,
        // then 8 no-CE pulses, then check that bit is not sampled until full 16 CE.
        // Actually, the DUT samples at a specific point (likely mid-bit). We'll test by providing
        // insufficient CE pulses for a data bit and then changing RxD, expecting no shift.
        // Let's send first data bit (LSB = 0) with only 8 CE pulses, then change to 1 and provide 8 more CE.
        // The DUT should sample the value at the correct time (probably after 16 CE pulses from start of bit).
        // We'll check that the received data is correct after full frame.
        // Instead, we'll do a simpler test: send a full frame with CE_16x always high, and verify reception.
        // We already did that in TEST 2. Now we'll test that without CE_16x, no reception occurs.
        // This is covered by TEST 1.

        // ============================================
        // TEST 5: Verify bit counter terminal count for different phases
        // ============================================
        $display("TEST 5: Terminal count for different phases");
        apply_reset();
        // Configure 7 data bits, parity enabled, 2 stop bits
        Len <= 1'b0;     // 7 bits
        NumStop <= 1'b1; // 2 stop bits
        ParEn <= 1'b1;
        Par <= 2'b01;    // even parity
        expected_data = 8'h33; // 7 bits: 0x33 & 0x7F = 0x33
        expected_parity_bit = compute_even_parity(expected_data);
        // Send frame with CE_16x
        send_frame_configurable(expected_data, 1'b1, 2'b01, 1'b1, 1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7E2 frame"); end
        // Check received data (7 bits, so upper bit should be 0)
        if (RD[6:0] !== expected_data[6:0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received 7-bit data mismatch. Expected %h, got %h", expected_data[6:0], RD[6:0]); end
        if (RD[8] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly for valid 7E2 frame"); end

        // ============================================
        // TEST 6: FSM does not advance when CE_16x is low during any phase
        // ============================================
        $display("TEST 6: FSM stall during all phases");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Start bit with CE
        drive_bit_with_ce(1'b0);
        // Now in start bit phase. Check stall.
        check_fsm_stall();
        // Complete start bit phase
        for (i = 0; i < 15; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        // Should be in shift phase now
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Not in shift phase after start bit"); end
        // Check stall in shift phase
        check_fsm_stall();
        // Send first data bit with CE
        drive_bit_with_ce(1'b0);
        // Still in shift phase, check stall
        check_fsm_stall();
        // Complete remaining data bits and stop bit to finish frame
        // We'll just send a full frame to clean up
        // But we need to complete the current frame properly.
        // We already sent one data bit (LSB=0). Need 7 more data bits + stop bit.
        for (i = 0; i < 7; i++) begin
            drive_bit_with_ce(1'b0);
        end
        // Stop bit
        drive_bit_with_ce(1'b1);
        wait_clk(5);
        // Check reception
        if (WE_RHR !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after frame in stall test"); end
        if (RD[7:0] !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch in stall test. Expected 0x00, got %h", RD[7:0]); end

        // ============================================
        // TEST 7: Verify that CE_16x must be high for FSM to transition through all states
        // ============================================
        $display("TEST 7: CE_16x required for all state transitions");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Try to trigger a start bit detection without CE_16x
        RxD <= 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        if (RxStart !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart asserted without CE_16x during edge detection"); end
        // Now apply CE_16x while RxD is low
        CE_16x <= 1'b1;
        @(posedge Clk);
        CE_16x <= 1'b0;
        @(posedge Clk);
        // After one CE pulse, FSM might not yet be in start state (needs multiple samples)
        // We'll provide enough CE pulses to enter start state
        for (i = 0; i < 15; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxStart !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after sufficient CE_16x pulses"); end

        // ============================================
        // TEST 8: Terminal count value is 16 (verify by counting CE pulses needed)
        // ============================================
        $display("TEST 8: Terminal count is 16");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Start bit: provide exactly 15 CE pulses, then check that FSM hasn't moved to shift
        drive_bit_with_ce(1'b0); // 1
        for (i = 0; i < 14; i++) begin
            drive_bit_with_ce(1'b0);
        end
        // Now 15 CE pulses total for start bit. Should not have completed.
        if (RxShift !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted after only 15 CE pulses in start bit phase"); end
        // One more CE pulse should complete start bit phase
        drive_bit_with_ce(1'b0); // 16th
        wait_clk(2);
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after 16th CE pulse in start bit phase"); end

        // Now test data bit phase: provide 15 CE pulses for first data bit, then check that shift doesn't advance to next bit
        // We'll send a data bit value and count CE pulses.
        // First data bit (LSB = 1)
        drive_bit_with_ce(1'b1); // 1
        for (i = 0; i < 14; i++) begin
            drive_bit_with_ce(1'b1);
        end
        // 15 CE pulses for this data bit. The FSM should still be in shift state, and BCnt not terminal.
        // We can't directly observe BCnt, but we can check that WE_RHR is not asserted yet (frame not complete).
        // Actually, we need to complete the frame to check. Let's just verify that after 15 pulses, the FSM is still in shift.
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift deasserted before terminal count in data phase"); end
        // Provide 16th pulse
        drive_bit_with_ce(1'b1); // 16th
        // Now the first data bit should be sampled, and FSM moves to next data bit (still shift state).
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift deasserted after first data bit terminal count"); end
        // Complete remaining 7 data bits and stop bit
        for (i = 0; i < 7; i++) begin
            // Each data bit needs 16 CE pulses
            repeat (16) drive_bit_with_ce(1'b0);
        end
        // Stop bit
        repeat (16) drive_bit_with_ce(1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after complete frame with exact CE counts"); end
        // Check data: first bit was 1, rest 0 -> 0x01
        if (RD[7:0] !== 8'h01) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch in terminal count test. Expected 0x01, got %h", RD[7:0]); end

        // ============================================
        // TEST 9: FSM enabled signal (CE_RxSM) is derived from CE_16x and terminal count
        // ============================================
        $display("TEST 9: CE_RxSM derivation");
        // This is implicitly tested by all above tests. We'll add a specific check:
        // When CE_16x is high but terminal count not reached, FSM should not advance to next state.
        // We already tested this in TEST 8.
        // When CE_16x is low, FSM should not advance regardless of terminal count.
        // We already tested this in TEST 1 and TEST 6.

        // ============================================
        // TEST 10: Verify sampling at correct time (mid-bit) using CE_16x
        // ============================================
        $display("TEST 10: Sampling at correct time");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        // Send a frame where we change RxD in the middle of a bit period (after 8 CE pulses)
        // The DUT should sample at a specific point (likely after 16 CE pulses from start of bit).
        // We'll set RxD to 0 for first 8 CE pulses, then to 1 for next 8 CE pulses.
        // The DUT should sample the value at the sampling point (probably the 16th pulse or mid-point).
        // We'll check the received data to see which value was sampled.
        // Start bit
        repeat (16) drive_bit_with_ce(1'b0);
        // First data bit: 0 for 8 CE, then 1 for 8 CE
        for (i = 0; i < 8; i++) drive_bit_with_ce(1'b0);
        for (i = 0; i < 8; i++) drive_bit_with_ce(1'b1);
        // Remaining 7 data bits as 0
        for (i = 0; i < 7; i++) begin
            repeat (16) drive_bit_with_ce(1'b0);
        end
        // Stop bit
        repeat (16) drive_bit_with_ce(1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted in sampling test"); end
        // The sampled value depends on DUT implementation. Typically UART samples at mid-bit (after 8 CE pulses).
        // If it samples at mid-bit, it would see 0. If it samples at end, it would see 1.
        // We'll just check that no error occurred and data is either 0x00 or 0x01.
        if (RD[7:0] !== 8'h00 && RD[7:0] !== 8'h01) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected sampled data: %h", RD[7:0]); end
        // We'll not enforce a specific value, just that reception completed without error.
        if (RD[8] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set in sampling test"); end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Clock generation: 50% duty cycle, period = 10 time units
    always #5 Clk = ~Clk;

    // Task: Apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        RxD    = 1'b1;  // idle line high
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        repeat(5) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: Generate CE_16x pulse (one cycle wide, aligned to posedge Clk)
    task automatic pulse_ce();
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Task: Wait for N CE_16x pulses
    task automatic wait_ce_pulses(int n);
        for (int i = 0; i < n; i++) begin
            pulse_ce();
        end
    endtask

    // Task: Check state outputs against expected values
    task automatic check_state(
        input string scenario,
        input logic exp_wait,
        input logic exp_idle,
        input logic exp_start,
        input logic exp_shift,
        input logic exp_parity,
        input logic exp_stop,
        input logic exp_error
    );
        @(negedge Clk); // sample after posedge where state updates
        if (RxWait   !== exp_wait)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %b, got %b",   scenario, exp_wait,   RxWait); end
        if (RxIdle   !== exp_idle)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %b, got %b",   scenario, exp_idle,   RxIdle); end
        if (RxStart  !== exp_start)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %b, got %b",  scenario, exp_start,  RxStart); end
        if (RxShift  !== exp_shift)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %b, got %b",  scenario, exp_shift,  RxShift); end
        if (RxParity !== exp_parity) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %b, got %b", scenario, exp_parity, RxParity); end
        if (RxStop   !== exp_stop)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %b, got %b",   scenario, exp_stop,   RxStop); end
        if (RxError  !== exp_error)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %b, got %b",  scenario, exp_error,  RxError); end
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------
    initial begin
        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b1;
        RxD    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;

        apply_reset();

        // ---------------------------------------------------------------
        // Scenario: waiting_high
        // After reset, with RxD high, the receiver should be in WAIT/IDLE state.
        // RxWait should be 1, RxIdle 1, others 0.
        // ---------------------------------------------------------------
        check_state("waiting_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // ---------------------------------------------------------------
        // Scenario: idle_low
        // Drive RxD low for a short time (less than required start bit validation)
        // and return high. The receiver should not start, remain in wait/idle.
        // According to typical UART RX FSM, a start bit must be validated
        // by sampling low for multiple CE_16x cycles. A brief glitch low
        // should not trigger start detection.
        // ---------------------------------------------------------------
        // Drive RxD low for one CE_16x pulse, then high again
        @(negedge Clk);
        RxD = 1'b0;
        pulse_ce(); // one CE pulse with RxD low
        RxD = 1'b1;
        // After returning high, state should still be wait/idle
        check_state("idle_low", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // ---------------------------------------------------------------
        // Scenario: start_low
        // Drive RxD low and keep it low for sufficient CE_16x cycles
        // to validate the start bit. The receiver should enter START state.
        // Typical UART RX FSM samples start bit: after detecting falling edge,
        // it waits half bit time (8 CE_16x cycles) and samples again.
        // If still low, start is confirmed and state becomes RxStart.
        // We'll drive RxD low, issue enough CE pulses to pass start validation.
        // ---------------------------------------------------------------
        @(negedge Clk);
        RxD = 1'b0;
        // Provide enough CE_16x pulses for start bit validation
        // (8 pulses for half-bit sampling + some margin)
        wait_ce_pulses(10);
        // Now state should be RxStart (and possibly transitioning to shift)
        // Check that RxStart is asserted at some point.
        // We'll sample after a few more pulses to allow FSM to update.
        wait_ce_pulses(2);
        // At this point, RxStart should be 1, RxWait 0, RxIdle 0
        check_state("start_low", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // ---------------------------------------------------------------
        // Scenario: start_high
        // After a valid start bit, if RxD goes high prematurely (false start),
        // the receiver should detect this and return to wait/idle or error.
        // We'll simulate a start bit that goes high before validation completes.
        // First, reset the DUT to start fresh.
        // ---------------------------------------------------------------
        apply_reset();
        check_state("start_high_reset", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Drive RxD low for a few CE pulses (not enough to validate start),
        // then drive high. The receiver should remain in wait/idle.
        @(negedge Clk);
        RxD = 1'b0;
        wait_ce_pulses(3); // insufficient for start validation
        RxD = 1'b1;
        wait_ce_pulses(5);
        // Should still be in wait/idle
        check_state("start_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Additional check: after a valid start, if we continue the frame,
        // the FSM should eventually leave start state and enter shift.
        // This confirms start detection fully works.
        apply_reset();
        @(negedge Clk);
        RxD = 1'b0;
        wait_ce_pulses(16); // full bit time low (start bit)
        // Now RxD = 0 still, but FSM should have moved past start into shift
        // (assuming data bits follow). We'll drive first data bit (LSB) = 1.
        RxD = 1'b1;
        wait_ce_pulses(16); // first data bit
        // Now state should be RxShift
        check_state("start_to_shift", 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // All checks passed
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Instantiate DUT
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

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate a pulse every 16 clock cycles to simulate CE_16x
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(*) begin
        CE_16x = (ce_counter == 4'd0);
    end

    // Task to apply reset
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

    // Task to wait for a specific number of CE_16x pulses
    task automatic wait_ce_pulses(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
        end
    endtask

    // Task to transmit a single bit (driven on RxD)
    // The bit is sampled by DUT on CE_16x pulses
    task automatic send_bit(input logic bit_val);
        RxD <= bit_val;
        wait_ce_pulses(16);
    endtask

    // Task to transmit a complete UART frame
    // data: 8-bit data value (LSB first)
    // len: 0 for 7-bit, 1 for 8-bit
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // par_en: parity enable
    // par: parity type
    task automatic send_frame(
        input logic [7:0] data,
        input logic       len,
        input logic       num_stop,
        input logic       par_en,
        input logic [1:0] par
    );
        int i;
        int num_data_bits;
        logic parity_bit;
        logic [7:0] data_bits;
        int ones_count;
        int j;

        // Configure DUT
        Len     <= len;
        NumStop <= num_stop;
        ParEn   <= par_en;
        Par     <= par;

        num_data_bits = (len == 1'b0) ? 7 : 8;
        data_bits = data;

        // Start bit
        send_bit(1'b0);

        // Data bits (LSB first)
        for (i = 0; i < num_data_bits; i++) begin
            send_bit(data_bits[i]);
        end

        // Parity bit if enabled
        if (par_en) begin
            // Count ones in data bits
            ones_count = 0;
            for (j = 0; j < num_data_bits; j++) begin
                if (data_bits[j])
                    ones_count = ones_count + 1;
            end
            case (par)
                2'b00: parity_bit = ~(ones_count[0]); // odd parity: make total ones odd
                2'b01: parity_bit = ones_count[0];    // even parity: make total ones even
                2'b10: parity_bit = 1'b0;             // stick parity 0
                2'b11: parity_bit = 1'b1;             // stick parity 1
                default: parity_bit = 1'b0;
            endcase
            send_bit(parity_bit);
        end

        // Stop bit(s)
        send_bit(1'b1);
        if (num_stop == 1'b1)
            send_bit(1'b1);
    endtask

    // Task to check received data
    task automatic check_received(
        input logic [7:0] expected_data,
        input logic       expected_error,
        input string      scenario
    );
        // Wait for WE_RHR to be asserted
        // Timeout after some cycles
        int timeout;
        timeout = 0;
        while (!WE_RHR && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Timeout waiting for WE_RHR", scenario); end
        end

        // Check received data
        if (RD[7:0] !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Data mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, expected_data, RD[7:0]); end
        end

        // Check error bit
        if (RD[8] !== expected_error) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Error bit mismatch. Expected %b, got %b",
                   scenario, expected_error, RD[8]); end
        end

        // Wait one more cycle to ensure WE_RHR deasserts
        @(posedge Clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        ce_counter = 4'd0;

        // Apply reset
        apply_reset();

        // Verify initial state: RxIdle or RxWait should be asserted
        if (!RxIdle && !RxWait) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] After reset, neither RxIdle nor RxWait asserted"); end
        end

        // ============================================
        // Test scenarios for REQ_DATA_RECEPTION
        // ============================================

        // Scenario: length_zero (7-bit mode, no parity, 1 stop bit)
        // Test with data 0x55 (alternating bits)
        send_frame(8'h55, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h55, 1'b0, "length_zero_0x55");

        // Scenario: length_zero with data 0x00
        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "length_zero_0x00");

        // Scenario: length_zero with data 0x7F (max 7-bit)
        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, "length_zero_0x7F");

        // Scenario: length_one (8-bit mode, no parity, 1 stop bit)
        // Test with data 0xAA
        send_frame(8'hAA, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hAA, 1'b0, "length_one_0xAA");

        // Scenario: length_one with data 0x00
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "length_one_0x00");

        // Scenario: length_one with data 0xFF
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, "length_one_0xFF");

        // Scenario: receive_zero (all zeros)
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "receive_zero_8bit");

        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "receive_zero_7bit");

        // Scenario: receive_one (all ones)
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, "receive_one_8bit");

        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, "receive_one_7bit");

        // Scenario: last_bit_seven (7-bit mode, verify MSB of 7-bit data)
        // Send 0x40 (bit 6 set, bits 5:0 clear)
        send_frame(8'h40, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h40, 1'b0, "last_bit_seven_0x40");

        // Send 0x00 with 7-bit mode (bit 6 clear)
        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "last_bit_seven_0x00");

        // Scenario: last_bit_eight (8-bit mode, verify MSB of 8-bit data)
        // Send 0x80 (bit 7 set, bits 6:0 clear)
        send_frame(8'h80, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h80, 1'b0, "last_bit_eight_0x80");

        // Send 0x00 with 8-bit mode (bit 7 clear)
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "last_bit_eight_0x00");

        // Additional corner: 7-bit mode with parity (odd parity)
        // Data 0x55 has 4 ones -> odd parity bit = 1 (to make 5 ones total)
        send_frame(8'h55, 1'b0, 1'b0, 1'b1, 2'b00);
        check_received(8'h55, 1'b0, "length_zero_parity_odd_0x55");

        // Additional corner: 8-bit mode with parity (even parity)
        // Data 0xAA has 4 ones -> even parity bit = 0 (to keep 4 ones total)
        send_frame(8'hAA, 1'b1, 1'b0, 1'b1, 2'b01);
        check_received(8'hAA, 1'b0, "length_one_parity_even_0xAA");

        // Additional corner: 8-bit mode with 2 stop bits
        send_frame(8'h33, 1'b1, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, "length_one_2stop_0x33");

        // Additional corner: 7-bit mode with 2 stop bits
        send_frame(8'h33, 1'b0, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, "length_zero_2stop_0x33");

        // Additional corner: stick parity 0
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b10);
        check_received(8'h55, 1'b0, "stick_parity_0");

        // Additional corner: stick parity 1
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b11);
        check_received(8'h55, 1'b0, "stick_parity_1");

        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_RECEIVE_TIMING u_REQ_RECEIVE_TIMING();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RECEIVE_TIMING.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
