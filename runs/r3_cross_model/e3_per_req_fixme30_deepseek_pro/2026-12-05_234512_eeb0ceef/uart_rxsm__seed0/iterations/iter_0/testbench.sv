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
        // RxWait should be high in idle/wait state (state encoding dependent, but typically wait state)
        // According to spec: RxWait indicates receiver is waiting for start bit.
        // After reset, receiver should be in wait/idle state.
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not asserted during reset (got %b)", RxWait); end
        end
        if (RxIdle !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not asserted during reset (got %b)", RxIdle); end
        end
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart asserted during reset (got %b)", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift asserted during reset (got %b)", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity asserted during reset (got %b)", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop asserted during reset (got %b)", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError asserted during reset (got %b)", RxError); end
        end
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;

        // Wait a few clock cycles for state to settle
        repeat(5) @(posedge Clk);

        // After reset release, receiver should be in idle/wait state
        // RD and WE_RHR should remain zero
        if (RD !== 9'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release (got %h)", RD); end
        end
        if (WE_RHR !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release (got %b)", WE_RHR); end
        end
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not asserted after reset release (got %b)", RxWait); end
        end
        if (RxIdle !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not asserted after reset release (got %b)", RxIdle); end
        end
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart asserted after reset release (got %b)", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift asserted after reset release (got %b)", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity asserted after reset release (got %b)", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop asserted after reset release (got %b)", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError asserted after reset release (got %b)", RxError); end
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

    // Clock generation: 50% duty cycle, period = 10 time units
    always #5 Clk = ~Clk;

    // Task: apply reset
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
    endtask

    // Task: wait for specific number of clock cycles
    task automatic wait_clks(int n);
        repeat(n) @(posedge Clk);
    endtask

    // Task: drive a complete UART frame (no parity, 1 stop bit, 8 data bits)
    // This is used to observe FSM advancement with CE_16x.
    // Bit time = 16 CE_16x pulses (or 16 clocks when CE_16x=1)
    task automatic drive_frame_8n1(input [7:0] data);
        // Start bit
        RxD = 1'b0;
        // Wait 16 CE_16x cycles
        repeat(16) begin
            @(posedge Clk);
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
        end
        // 8 data bits, LSB first
        for (int i = 0; i < 8; i++) begin
            RxD = data[i];
            repeat(16) begin
                @(posedge Clk);
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
            end
        end
        // Stop bit
        RxD = 1'b1;
        repeat(16) begin
            @(posedge Clk);
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
        end
    endtask

    // Task: generate a single CE_16x pulse
    task automatic pulse_ce();
        @(posedge Clk);
        CE_16x <= 1'b1;
        @(posedge Clk);
        CE_16x <= 1'b0;
    endtask

    // Task: check that FSM is in a specific state by observing output flags
    // We cannot directly access RxSM, so we use the output status signals.
    task automatic check_state(input string state_name);
        case (state_name)
            "IDLE": begin
                if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxIdle=1, got %b", RxIdle); end
                if (RxWait !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxWait=0 in IDLE, got %b", RxWait); end
            end
            "WAIT": begin
                if (RxWait !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxWait=1, got %b", RxWait); end
                if (RxIdle !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxIdle=0 in WAIT, got %b", RxIdle); end
            end
            "START": begin
                if (RxStart !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxStart=1, got %b", RxStart); end
            end
            "SHIFT": begin
                if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxShift=1, got %b", RxShift); end
            end
            "PARITY": begin
                if (RxParity !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxParity=1, got %b", RxParity); end
            end
            "STOP": begin
                if (RxStop !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxStop=1, got %b", RxStop); end
            end
            "ERROR": begin
                if (RxError !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxError=1, got %b", RxError); end
            end
            default: begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unknown state check: %s", state_name); end
        endcase
    endtask

    // -----------------------------------------------------------------------
    // Test: sampling_enabled
    // Verify that when CE_16x is active, the FSM advances through states.
    // -----------------------------------------------------------------------
    task automatic test_sampling_enabled();
        $display("Running test_sampling_enabled...");
        apply_reset();
        // Configure: 8 data bits, no parity, 1 stop bit
        Len    = 1'b1;  // 8 bits
        NumStop= 1'b0;  // 1 stop bit
        ParEn  = 1'b0;  // no parity
        Par    = 2'b00;
        RxD    = 1'b1;  // idle

        // After reset, should be in IDLE
        check_state("IDLE");

        // Start bit: drive low
        RxD = 1'b0;
        // Apply one CE_16x pulse to sample the start bit edge
        pulse_ce();
        // FSM should transition to WAIT or START depending on implementation
        // According to spec, it looks for falling edge and then goes to start detection.
        // We'll observe that with CE_16x, the FSM moves.
        // Wait a few cycles for FSM to settle
        @(posedge Clk);
        // The FSM should now be in WAIT or START state. Let's check if it left IDLE.
        if (RxIdle === 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after start bit with CE_16x"); end

        // Continue with CE_16x pulses to advance through the frame
        // We'll drive a full frame and check that WE_RHR eventually asserts
        drive_frame_8n1(8'hA5);
        // After a complete frame, WE_RHR should be asserted at some point
        // Wait a few cycles to capture WE_RHR
        repeat(5) @(posedge Clk);
        // WE_RHR is a pulse, we may have missed it. Let's check if we can capture it.
        // Instead, we'll drive another frame and monitor WE_RHR.
        // Reset and redo with monitoring
        apply_reset();
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        @(posedge Clk);

        fork
            begin
                // Monitor WE_RHR
                wait(WE_RHR === 1'b1);
                $display("WE_RHR asserted as expected.");
            end
            begin
                // Drive frame
                drive_frame_8n1(8'h5A);
                repeat(20) @(posedge Clk);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR was not asserted during frame reception with CE_16x"); end
            end
        join_any
        disable fork;
        $display("PASS: test_sampling_enabled");
    endtask

    // -----------------------------------------------------------------------
    // Test: sampling_disabled
    // Verify that without CE_16x, the FSM does not advance.
    // -----------------------------------------------------------------------
    task automatic test_sampling_disabled();
        $display("Running test_sampling_disabled...");
        apply_reset();
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        @(posedge Clk);

        // Ensure we are in IDLE
        check_state("IDLE");

        // Drive start bit but do NOT pulse CE_16x
        RxD = 1'b0;
        repeat(10) @(posedge Clk);
        // FSM should still be in IDLE because CE_16x was not active
        if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM left IDLE without CE_16x (RxIdle=%b)", RxIdle); end

        // Now apply CE_16x and see it leave IDLE
        pulse_ce();
        @(posedge Clk);
        if (RxIdle === 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after CE_16x pulse"); end

        $display("PASS: test_sampling_disabled");
    endtask

    // -----------------------------------------------------------------------
    // Test: terminal_count
    // Verify that the bit counter reaches terminal count and triggers state
    // transitions. We can infer this by observing state changes after the
    // correct number of CE_16x pulses.
    // -----------------------------------------------------------------------
    task automatic test_terminal_count();
        $display("Running test_terminal_count...");
        apply_reset();
        // 7 data bits, no parity, 1 stop bit
        Len    = 1'b0;  // 7 bits
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        @(posedge Clk);

        check_state("IDLE");

        // Start bit
        RxD = 1'b0;
        pulse_ce();
        @(posedge Clk);
        // Should now be in WAIT or START
        if (RxIdle === 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE"); end

        // Now we need to advance through the start bit sampling.
        // The FSM uses BCnt to count 16 CE_16x pulses for start bit validation.
        // We'll provide 16 CE_16x pulses and check that it moves to SHIFT state.
        // First, let's get past the start detection phase.
        // The FSM typically samples at the middle of the bit (after 8 pulses).
        // We'll just provide enough pulses to move to SHIFT.
        for (int i = 0; i < 20; i++) begin
            pulse_ce();
        end
        @(posedge Clk);
        // Check if we are in SHIFT state
        if (RxShift !== 1'b1) begin
            // Maybe still in START, provide more pulses
            for (int i = 0; i < 20; i++) pulse_ce();
            @(posedge Clk);
        end
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter SHIFT state after start bit sampling"); end

        // Now we are in SHIFT. We need to shift in 7 data bits.
        // Each bit requires 16 CE_16x pulses.
        // Drive data bits and provide CE_16x pulses.
        // Data: 0x55 (0101_0101) but only 7 bits: 101_0101 (0x55 & 0x7F)
        for (int i = 0; i < 7; i++) begin
            RxD = (8'h55 >> i) & 1'b1;
            for (int j = 0; j < 16; j++) pulse_ce();
        end
        @(posedge Clk);
        // After 7 bits, if no parity, should go to STOP state
        if (RxStop !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter STOP state after 7 data bits (no parity)"); end

        // Provide stop bit sampling
        RxD = 1'b1;
        for (int i = 0; i < 16; i++) pulse_ce();
        @(posedge Clk);
        // Should eventually assert WE_RHR and return to IDLE or WAIT
        // Wait for WE_RHR
        fork
            begin
                wait(WE_RHR === 1'b1);
                $display("WE_RHR asserted after 7-bit frame.");
            end
            begin
                repeat(50) @(posedge Clk);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after 7-bit frame"); end
            end
        join_any
        disable fork;

        $display("PASS: test_terminal_count");
    endtask

    // -----------------------------------------------------------------------
    // Test: fsm_enabled
    // Verify that the FSM clock enable (CE_RxSM) controls state advancement.
    // CE_RxSM is derived from CE_16x and BCnt. We test that without CE_16x,
    // the FSM does not advance even if other conditions are met.
    // -----------------------------------------------------------------------
    task automatic test_fsm_enabled();
        $display("Running test_fsm_enabled...");
        apply_reset();
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        @(posedge Clk);

        // Verify IDLE
        check_state("IDLE");

        // Drive start bit
        RxD = 1'b0;
        // Do NOT pulse CE_16x, wait many cycles
        repeat(30) @(posedge Clk);
        // FSM must still be in IDLE
        if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x (FSM enable)"); end

        // Now pulse CE_16x once
        pulse_ce();
        @(posedge Clk);
        // FSM should have left IDLE
        if (RxIdle === 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance with CE_16x pulse"); end

        // Now, while in the middle of reception, stop CE_16x and verify FSM freezes
        // We need to get into SHIFT state first
        // Drive a full frame but stop CE_16x in the middle
        apply_reset();
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        @(posedge Clk);

        // Start bit
        RxD = 1'b0;
        for (int i = 0; i < 16; i++) pulse_ce();
        @(posedge Clk);
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Not in SHIFT state after start bit"); end

        // Now we are in SHIFT. Drive first 4 data bits with CE_16x
        for (int i = 0; i < 4; i++) begin
            RxD = 1'b0;  // data bit 0
            for (int j = 0; j < 16; j++) pulse_ce();
        end
        @(posedge Clk);
        // Record current state (should still be SHIFT)
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Left SHIFT state prematurely"); end

        // Now stop CE_16x and change RxD, wait many cycles
        RxD = 1'b1;
        repeat(50) @(posedge Clk);
        // FSM should still be in SHIFT (frozen)
        if (RxShift !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x during SHIFT"); end

        // Resume CE_16x and complete the frame
        for (int i = 4; i < 8; i++) begin
            RxD = 1'b0;
            for (int j = 0; j < 16; j++) pulse_ce();
        end
        // Stop bit
        RxD = 1'b1;
        for (int i = 0; i < 16; i++) pulse_ce();
        @(posedge Clk);
        // Should complete and assert WE_RHR
        fork
            begin
                wait(WE_RHR === 1'b1);
                $display("WE_RHR asserted after resuming CE_16x.");
            end
            begin
                repeat(50) @(posedge Clk);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after completing frame with resumed CE_16x"); end
            end
        join_any
        disable fork;

        $display("PASS: test_fsm_enabled");
    endtask

    // -----------------------------------------------------------------------
    // Additional corner case: CE_16x during reset
    // -----------------------------------------------------------------------
    task automatic test_ce_during_reset();
        $display("Running test_ce_during_reset...");
        // Apply reset with CE_16x active
        Rst    = 1'b1;
        CE_16x = 1'b1;
        Clk    = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        repeat(5) @(posedge Clk);
        // FSM should be in IDLE despite CE_16x
        if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted during reset with CE_16x active"); end
        Rst = 1'b0;
        @(posedge Clk);
        // Should remain in IDLE
        if (RxIdle !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted after reset release"); end
        $display("PASS: test_ce_during_reset");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        repeat(2) @(posedge Clk);

        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        test_ce_during_reset();

        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
// Testbench for UART_RXSM - REQ_START_DETECTION
// Verifies start bit detection behavior: waiting_high, idle_low, start_low, start_high

module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;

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

    // Clock generation: 50 MHz (20 ns period)
    always #10 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate CE_16x as a single-cycle pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            ce_counter <= 4'd0;
            CE_16x     <= 1'b0;
        end else begin
            if (ce_counter == 4'd15) begin
                ce_counter <= 4'd0;
                CE_16x     <= 1'b1;
            end else begin
                ce_counter <= ce_counter + 4'd1;
                CE_16x     <= 1'b0;
            end
        end
    end

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        RxD <= 1'b1;  // Idle line high
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for N CE_16x pulses (sampling events)
    task automatic wait_ce_pulses(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            while (CE_16x !== 1'b1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: Drive RxD and wait for one CE_16x pulse
    task automatic drive_rxd_with_ce(input logic val);
        // Drive RxD away from sampling edge (just after posedge Clk)
        @(negedge Clk);
        RxD <= val;
        // Wait for next CE_16x pulse
        @(posedge Clk);
        while (CE_16x !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // =========================================================================
    // Test: waiting_high
    // Description: After reset, with RxD high, the receiver should be in
    //              RxWait state (waiting for start bit). RxIdle should be
    //              asserted (or RxWait depending on implementation).
    //              Check that RxWait is high and RxStart is low.
    // =========================================================================
    task automatic test_waiting_high();
        $display("Running test: waiting_high");
        apply_reset();

        // After reset, RxD is high (idle). Wait a few CE_16x pulses.
        wait_ce_pulses(5);

        // Check: RxWait should be asserted (waiting for start bit)
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxWait=1, got %b", RxWait); end
        end

        // Check: RxStart should be deasserted
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxStart=0, got %b", RxStart); end
        end

        // Check: RxIdle should be deasserted (we are waiting, not idle)
        // Note: Based on typical UART FSM, RxWait and RxIdle may be mutually exclusive.
        // We check that RxIdle is 0 when waiting.
        if (RxIdle !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxIdle=0, got %b", RxIdle); end
        end

        $display("PASS: waiting_high");
    endtask

    // =========================================================================
    // Test: idle_low
    // Description: When RxD is low but no valid start bit condition is met
    //              (e.g., glitch), the receiver should eventually return to
    //              waiting state. We test a brief low pulse that does not
    //              satisfy the start bit validation.
    //              The DUT samples at CE_16x rate. A valid start bit requires
    //              multiple samples low. A single low sample should not trigger
    //              a start condition.
    // =========================================================================
    task automatic test_idle_low();
        $display("Running test: idle_low");
        apply_reset();

        // Wait a few CE_16x pulses to ensure we are in wait state
        wait_ce_pulses(3);

        // Drive RxD low for one CE_16x pulse, then back high
        drive_rxd_with_ce(1'b0);
        drive_rxd_with_ce(1'b1);

        // Wait a few more CE_16x pulses
        wait_ce_pulses(5);

        // Check: Should still be in wait state (not started)
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Expected RxWait=1 after glitch, got %b", RxWait); end
        end

        // Check: RxStart should not have been asserted
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Expected RxStart=0 after glitch, got %b", RxStart); end
        end

        $display("PASS: idle_low");
    endtask

    // =========================================================================
    // Test: start_low
    // Description: A valid start bit (sustained low for sufficient CE_16x
    //              samples) should cause the receiver to enter the start state.
    //              We drive RxD low and keep it low for multiple CE_16x pulses.
    //              The receiver should detect the start bit and assert RxStart.
    // =========================================================================
    task automatic test_start_low();
        $display("Running test: start_low");
        apply_reset();

        // Wait a few CE_16x pulses to ensure we are in wait state
        wait_ce_pulses(3);

        // Verify we are in wait state
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Initial state not wait, RxWait=%b", RxWait); end
        end

        // Drive start bit: RxD low for many CE_16x pulses
        // A typical UART samples at 16x baud rate. Start bit is confirmed
        // after sampling low at the center (typically after 8 samples).
        // We'll drive low for 20 CE_16x pulses to ensure detection.
        @(negedge Clk);
        RxD <= 1'b0;

        // Wait for CE_16x pulses while RxD is low
        wait_ce_pulses(20);

        // Check: RxStart should be asserted (or was asserted)
        // The start state may be brief; we check if RxStart is high or
        // if the FSM has moved to shift state (RxShift high).
        if (RxStart !== 1'b1 && RxShift !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Expected RxStart=1 or RxShift=1, got RxStart=%b, RxShift=%b",
                   RxStart, RxShift); end
        end

        // Check: RxWait should be deasserted once start is detected
        if (RxWait !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Expected RxWait=0 after start detection, got %b", RxWait); end
        end

        $display("PASS: start_low");
    endtask

    // =========================================================================
    // Test: start_high
    // Description: After a valid start bit is detected, if RxD goes high
    //              prematurely (before the full start bit duration), the
    //              receiver should treat this as a framing error or return
    //              to waiting state. We test that a start bit followed by
    //              an early high causes appropriate behavior (error or
    //              return to wait).
    // =========================================================================
    task automatic test_start_high();
        $display("Running test: start_high");
        apply_reset();

        // Wait a few CE_16x pulses to ensure we are in wait state
        wait_ce_pulses(3);

        // Drive start bit low for a few CE_16x pulses (enough to be detected)
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(10);

        // Now drive RxD high prematurely (before start bit should end)
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(10);

        // The receiver should either:
        // 1. Detect a start bit and then see a high when expecting low (error)
        // 2. Not fully validate the start bit and return to wait
        // We check that the receiver is not stuck in an unexpected state.
        // It should eventually return to wait state or be in error state.

        // Wait additional time for FSM to settle
        wait_ce_pulses(20);

        // Check: Should be in wait state or error state
        if (RxWait !== 1'b1 && RxError !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_high: Expected RxWait=1 or RxError=1 after premature high, got RxWait=%b, RxError=%b",
                   RxWait, RxError); end
        end

        $display("PASS: start_high");
    endtask

    // =========================================================================
    // Additional corner case: Verify that after a complete frame reception,
    // the receiver returns to wait state and can detect a new start bit.
    // This tests the cyclic nature of start detection.
    // =========================================================================
    task automatic test_start_after_frame();
        $display("Running test: start_after_frame (corner case)");
        apply_reset();

        // Configure for 8 data bits, 1 stop bit, no parity
        Len    <= 1'b1;   // 8 bits
        NumStop<= 1'b0;   // 1 stop bit
        ParEn  <= 1'b0;   // no parity
        Par    <= 2'b00;

        wait_ce_pulses(3);

        // Send a complete frame: start bit (low), 8 data bits (0x55 = 8'b01010101),
        // stop bit (high)
        // Start bit
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // Data bits: 0x55 = 01010101 (LSB first)
        // Bit 0: 1
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Bit 1: 0
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(16);
        // Bit 2: 1
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Bit 3: 0
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(16);
        // Bit 4: 1
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Bit 5: 0
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(16);
        // Bit 6: 1
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Bit 7: 0
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // Stop bit
        @(negedge Clk);
        RxD <= 1'b1;
        wait_ce_pulses(16);

        // Wait for WE_RHR to be asserted
        wait_ce_pulses(5);

        // Now the receiver should be back in wait state
        if (RxWait !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_after_frame: Expected RxWait=1 after frame, got %b", RxWait); end
        end

        // Now send another start bit and verify detection
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(20);

        if (RxStart !== 1'b1 && RxShift !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_after_frame: Expected new start detection, got RxStart=%b, RxShift=%b",
                   RxStart, RxShift); end
        end

        $display("PASS: start_after_frame");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b1;
        RxD     = 1'b1;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        CE_16x  = 1'b0;
        ce_counter = 4'd0;

        // Release reset after a few cycles
        repeat (5) @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        // Run all tests
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();
        test_start_after_frame();

        // All tests passed
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;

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

    // CE_16x generation: 16x baud rate, period = 16 * 10 ns = 160 ns
    // We'll generate a pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            CE_16x <= 1'b0;
        else
            CE_16x <= (ce_counter == 4'd15);
    end

    // Task: Apply reset
    task apply_reset();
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
    task wait_ce();
        @(posedge Clk);
        while (!CE_16x) @(posedge Clk);
    endtask

    // Task: Transmit a complete UART frame
    // data_bits: 7 or 8 bits of data
    // parity_en: 0 or 1
    // parity_type: 00=odd, 01=even, 10=stick0, 11=stick1
    // stop_bits: 1 or 2
    // inject_parity_error: if 1, flip the parity bit
    // inject_stop_error: if 1, make first stop bit 0
    task transmit_frame(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       inject_parity_error,
        input       inject_stop_error
    );
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [3:0] bit_count;
        begin
            // Start bit
            RxD <= 1'b0;
            wait_ce();
            // Data bits (LSB first)
            data_to_send = data_bits;
            bit_count = Len ? 4'd8 : 4'd7;
            for (i = 0; i < bit_count; i = i + 1) begin
                RxD <= data_to_send[0];
                data_to_send = data_to_send >> 1;
                wait_ce();
            end
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate expected parity
                parity_bit = 1'b0;
                case (parity_type)
                    2'b00: begin // odd parity
                        parity_bit = ^data_bits;
                        parity_bit = ~parity_bit; // odd: make total 1's odd
                    end
                    2'b01: begin // even parity
                        parity_bit = ^data_bits;
                    end
                    2'b10: begin // stick parity 0
                        parity_bit = 1'b0;
                    end
                    2'b11: begin // stick parity 1
                        parity_bit = 1'b1;
                    end
                endcase
                if (inject_parity_error)
                    parity_bit = ~parity_bit;
                RxD <= parity_bit;
                wait_ce();
            end
            // Stop bits
            for (i = 0; i < stop_bits; i = i + 1) begin
                if (i == 0 && inject_stop_error)
                    RxD <= 1'b0;
                else
                    RxD <= 1'b1;
                wait_ce();
            end
            // Return to idle
            RxD <= 1'b1;
        end
    endtask

    // Task: Wait until WE_RHR is asserted, then check RD and RxError
    task wait_and_check(
        input [7:0] expected_data,
        input       expected_error,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       inject_parity_error,
        input       inject_stop_error
    );
        begin
            // Wait for WE_RHR
            while (!WE_RHR) @(posedge Clk);
            // Check data
            if (RD[7:0] !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Data mismatch. Expected 0x%02h, got 0x%02h",
                       expected_data, RD[7:0]); end
            end
            // Check error bit
            if (RD[8] !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch. Expected %b, got %b",
                       expected_error, RD[8]); end
            end
            // Check RxError output
            if (RxError !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] RxError output mismatch. Expected %b, got %b",
                       expected_error, RxError); end
            end
            // Wait one more clock to let WE_RHR deassert
            @(posedge Clk);
        end
    endtask

    // Task: Check that no WE_RHR occurs within a timeout
    task check_no_we_rhr(input integer timeout_cycles);
        integer i;
        begin
            for (i = 0; i < timeout_cycles; i = i + 1) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Unexpected WE_RHR assertion"); end
                end
            end
        end
    endtask

    // Function: Calculate expected parity error
    function automatic bit calc_parity_error(
        input [7:0] data,
        input       parity_en,
        input [1:0] parity_type,
        input       inject_parity_error
    );
        reg parity_bit;
        reg expected_parity;
        begin
            if (!parity_en) begin
                calc_parity_error = 1'b0;
            end else begin
                case (parity_type)
                    2'b00: expected_parity = ~(^data); // odd
                    2'b01: expected_parity = ^data;    // even
                    2'b10: expected_parity = 1'b0;     // stick 0
                    2'b11: expected_parity = 1'b1;     // stick 1
                    default: expected_parity = 1'b0;
                endcase
                parity_bit = expected_parity;
                if (inject_parity_error)
                    parity_bit = ~parity_bit;
                calc_parity_error = (parity_bit !== expected_parity);
            end
        end
    endfunction

    // Function: Calculate expected stop error
    function automatic bit calc_stop_error(
        input inject_stop_error
    );
        begin
            calc_stop_error = inject_stop_error;
        end
    endfunction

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

        // Wait for idle state
        repeat(10) @(posedge Clk);

        // ============================================
        // Test 1: Parity disabled, 8-bit data, 1 stop bit
        // ============================================
        $display("Test 1: Parity disabled, 8-bit data, 1 stop bit");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'hA5, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 2: Parity disabled, 7-bit data, 1 stop bit
        // ============================================
        $display("Test 2: Parity disabled, 7-bit data, 1 stop bit");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'h55, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 3: Odd parity, no error, 8-bit data
        // ============================================
        $display("Test 3: Odd parity, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0xA5 = 10100101, has 4 ones, odd parity bit = 1
                transmit_frame(8'hA5, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 4: Odd parity, with error, 8-bit data
        // ============================================
        $display("Test 4: Odd parity, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 5: Even parity, no error, 8-bit data
        // ============================================
        $display("Test 5: Even parity, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xA5 = 10100101, has 4 ones, even parity bit = 0
                transmit_frame(8'hA5, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 6: Even parity, with error, 8-bit data
        // ============================================
        $display("Test 6: Even parity, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 7: Stick parity 0, no error, 8-bit data
        // ============================================
        $display("Test 7: Stick parity 0, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                // Stick 0: parity bit always 0
                transmit_frame(8'hA5, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 8: Stick parity 0, with error, 8-bit data
        // ============================================
        $display("Test 8: Stick parity 0, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b10, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b10, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 9: Stick parity 1, no error, 8-bit data
        // ============================================
        $display("Test 9: Stick parity 1, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                // Stick 1: parity bit always 1
                transmit_frame(8'hA5, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 10: Stick parity 1, with error, 8-bit data
        // ============================================
        $display("Test 10: Stick parity 1, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b11, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b11, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 11: Odd parity, 7-bit data, no error
        // ============================================
        $display("Test 11: Odd parity, 7-bit data, no error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x55 = 1010101 (7 bits), has 4 ones, odd parity bit = 1
                transmit_frame(8'h55, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 12: Odd parity, 7-bit data, with error
        // ============================================
        $display("Test 12: Odd parity, 7-bit data, with error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'h55, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 13: Even parity, 7-bit data, no error
        // ============================================
        $display("Test 13: Even parity, 7-bit data, no error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0x55 = 1010101 (7 bits), has 4 ones, even parity bit = 0
                transmit_frame(8'h55, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 14: Even parity, 7-bit data, with error
        // ============================================
        $display("Test 14: Even parity, 7-bit data, with error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'h55, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b1, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 15: Parity disabled, 2 stop bits, no error
        // ============================================
        $display("Test 15: Parity disabled, 2 stop bits, no error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'hC3, 1'b0, 2'b00, 2, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b0, 1'b0, 2'b00, 2, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 16: Parity enabled, 2 stop bits, no error
        // ============================================
        $display("Test 16: Parity enabled, 2 stop bits, no error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xC3 = 11000011, has 4 ones, even parity bit = 0
                transmit_frame(8'hC3, 1'b1, 2'b01, 2, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b0, 1'b1, 2'b01, 2, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 17: Parity error with 2 stop bits
        // ============================================
        $display("Test 17: Parity error with 2 stop bits");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'hC3, 1'b1, 2'b01, 2, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b1, 1'b1, 2'b01, 2, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 18: Stop error with parity disabled
        // ============================================
        $display("Test 18: Stop error with parity disabled");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'h3C, 1'b0, 2'b00, 1, 1'b0, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b0, 2'b00, 1, 1'b0, 1'b1);
            end
        join

        // ============================================
        // Test 19: Stop error with parity enabled
        // ============================================
        $display("Test 19: Stop error with parity enabled");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x3C = 00111100, has 4 ones, odd parity bit = 1
                transmit_frame(8'h3C, 1'b1, 2'b00, 1, 1'b0, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b1, 2'b00, 1, 1'b0, 1'b1);
            end
        join

        // ============================================
        // Test 20: Both parity and stop error
        // ============================================
        $display("Test 20: Both parity and stop error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'h3C, 1'b1, 2'b00, 1, 1'b1, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b1);
            end
        join

        // ============================================
        // Test 21: All zero data with odd parity
        // ============================================
        $display("Test 21: All zero data with odd parity");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x00 has 0 ones, odd parity bit = 1
                transmit_frame(8'h00, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h00, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 22: All ones data with even parity
        // ============================================
        $display("Test 22: All ones data with even parity");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xFF has 8 ones, even parity bit = 0
                transmit_frame(8'hFF, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hFF, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 23: Stick parity 0 with all ones data
        // ============================================
        $display("Test 23: Stick parity 0 with all ones data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                transmit_frame(8'hFF, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hFF, 1'b0, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 24: Stick parity 1 with all zeros data
        // ============================================
        $display("Test 24: Stick parity 1 with all zeros data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                transmit_frame(8'h00, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h00, 1'b0, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 25: Multiple frames back-to-back
        // ============================================
        $display("Test 25: Multiple frames back-to-back");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        // Frame 1: no error
        fork
            begin
                transmit_frame(8'h12, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h12, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join
        // Frame 2: parity error
        fork
            begin
                transmit_frame(8'h34, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h34, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join
        // Frame 3: no error
        fork
            begin
                transmit_frame(8'h56, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h56, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PARITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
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

    // Task to apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        CE_16x = 1'b0;
        RxD    = 1'b1;  // idle line
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to send a complete UART frame
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_en: 1 to include parity bit
    // parity_type: 2'b00=odd, 2'b01=even, 2'b10/2'b11=stick
    // stop_bits: 1 or 2
    // stop_value: value of stop bit(s) to send (1'b1 for valid, 1'b0 for invalid)
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       stop_value
    );
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [3:0] num_data_bits;

        // Determine number of data bits
        num_data_bits = Len ? 4'd8 : 4'd7;
        data_to_send  = data_bits;

        // Start bit
        RxD = 1'b0;
        // Wait for 16 CE_16x cycles (one bit period)
        repeat(16) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end

        // Data bits (LSB first)
        for (i = 0; i < num_data_bits; i = i + 1) begin
            RxD = data_to_send[i];
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Parity bit (if enabled)
        if (parity_en) begin
            parity_bit = calculate_parity(data_to_send, num_data_bits, parity_type);
            RxD = parity_bit;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Stop bit(s)
        for (i = 0; i < stop_bits; i = i + 1) begin
            RxD = stop_value;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Return to idle
        RxD = 1'b1;
        // Wait a few cycles for state machine to settle
        repeat(32) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end
    endtask

    // Function to calculate expected parity
    function automatic calculate_parity(
        input [7:0] data,
        input [3:0] num_bits,
        input [1:0] parity_type
    );
        reg parity;
        integer j;
        begin
            parity = 1'b0;
            for (j = 0; j < num_bits; j = j + 1) begin
                parity = parity ^ data[j];
            end
            case (parity_type)
                2'b00: calculate_parity = ~parity;  // odd parity
                2'b01: calculate_parity = parity;   // even parity
                2'b10: calculate_parity = 1'b0;     // stick parity 0
                2'b11: calculate_parity = 1'b1;     // stick parity 1
                default: calculate_parity = 1'bx;
            endcase
        end
    endfunction

    // Task to wait until a specific state output is asserted
    task automatic wait_for_state(input signal, input string state_name);
        integer timeout;
        timeout = 0;
        while (signal !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for state %s", state_name); end
        end
    endtask

    // Task to check that a state output is asserted
    task automatic check_state_asserted(input signal, input string state_name);
        if (signal !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected %s to be asserted, but it is not", state_name); end
        end
    endtask

    // Task to check that a state output is deasserted
    task automatic check_state_deasserted(input signal, input string state_name);
        if (signal !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected %s to be deasserted, but it is not", state_name); end
        end
    endtask

    // Task to check that WE_RHR is asserted and RD has expected value
    task automatic check_valid_reception(
        input [7:0] expected_data,
        input       expected_error_bit
    );
        // Wait for WE_RHR to be asserted
        wait_for_state(WE_RHR, "WE_RHR");
        @(posedge Clk); // Capture the output
        if (RD[7:0] !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RD data mismatch. Expected 0x%02h, got 0x%02h",
                   expected_data, RD[7:0]); end
        end
        if (RD[8] !== expected_error_bit) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RD error bit mismatch. Expected %b, got %b",
                   expected_error_bit, RD[8]); end
        end
        // Wait for WE_RHR to deassert
        repeat(10) @(posedge Clk);
    endtask

    // Task to check that RxError is asserted
    task automatic check_error_asserted();
        wait_for_state(RxError, "RxError");
        check_state_asserted(RxError, "RxError");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b1;  // 8 data bits
        NumStop = 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Apply reset
        apply_reset();

        // Verify initial state is idle/wait
        check_state_asserted(RxIdle, "RxIdle after reset");
        check_state_asserted(RxWait, "RxWait after reset");

        // =============================================
        // Test 1: one_stop_mode with valid stop bit
        // =============================================
        $display("Test 1: one_stop_mode with valid stop bit");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'hA5, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit = 1
        // Check that we go through stop state
        wait_for_state(RxStop, "RxStop");
        check_state_asserted(RxStop, "RxStop in one_stop_mode");
        // Check valid reception
        check_valid_reception(8'hA5, 1'b0);
        // Verify no error
        check_state_deasserted(RxError, "RxError after valid stop");
        $display("Test 1 PASSED");

        // =============================================
        // Test 2: two_stop_mode with valid stop bits
        // =============================================
        $display("Test 2: two_stop_mode with valid stop bits");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h3C, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        // Check that we go through stop state
        wait_for_state(RxStop, "RxStop");
        check_state_asserted(RxStop, "RxStop in two_stop_mode");
        // Check valid reception
        check_valid_reception(8'h3C, 1'b0);
        // Verify no error
        check_state_deasserted(RxError, "RxError after valid two stop bits");
        $display("Test 2 PASSED");

        // =============================================
        // Test 3: first_stop_state in two_stop_mode
        // =============================================
        $display("Test 3: first_stop_state in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // We need to observe the state machine during the first stop bit.
        // The RxStop signal should be asserted during both stop bits.
        // We'll send a frame and monitor RxStop during the stop bit period.
        fork
            begin
                // Monitor RxStop during the stop bit period
                // After data bits, we expect RxStop to be asserted
                wait(RxStop === 1'b1);
                $display("RxStop asserted during first stop bit");
                // Wait for it to deassert (after second stop bit)
                wait(RxStop === 1'b0);
                $display("RxStop deasserted after stop bits");
            end
            begin
                send_frame(8'h55, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        // Check valid reception
        check_valid_reception(8'h55, 1'b0);
        $display("Test 3 PASSED");

        // =============================================
        // Test 4: second_stop_state in two_stop_mode
        // =============================================
        $display("Test 4: second_stop_state in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send a frame and verify that RxStop remains asserted through both stop bits
        fork
            begin
                reg stop_asserted_first;
                stop_asserted_first = 1'b0;
                wait(RxStop === 1'b1);
                stop_asserted_first = 1'b1;
                // Wait for some time and check it's still asserted (second stop bit)
                repeat(20) @(posedge Clk);
                if (RxStop !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop deasserted prematurely during second stop bit"); end
                end
                $display("RxStop remains asserted during second stop bit");
            end
            begin
                send_frame(8'hAA, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        // Check valid reception
        check_valid_reception(8'hAA, 1'b0);
        $display("Test 4 PASSED");

        // =============================================
        // Test 5: valid_stop in one_stop_mode
        // =============================================
        $display("Test 5: valid_stop in one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'hFF, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'hFF, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop in one_stop_mode");
        $display("Test 5 PASSED");

        // =============================================
        // Test 6: valid_stop in two_stop_mode
        // =============================================
        $display("Test 6: valid_stop in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h00, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h00, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop in two_stop_mode");
        $display("Test 6 PASSED");

        // =============================================
        // Test 7: invalid_stop in one_stop_mode
        // =============================================
        $display("Test 7: invalid_stop in one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h12, 1'b0, 2'b00, 1, 1'b0);  // invalid stop bit = 0
        // Should detect error
        check_error_asserted();
        // Check that RD has error bit set
        wait_for_state(WE_RHR, "WE_RHR after invalid stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid stop in one_stop_mode"); end
        end
        $display("Test 7 PASSED");

        // =============================================
        // Test 8: invalid_stop in two_stop_mode (first stop bit invalid)
        // =============================================
        $display("Test 8: invalid_stop in two_stop_mode (first stop bit invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send frame with first stop bit invalid, second valid
        // We need to manually control the bits to send invalid first stop
        begin
            integer i;
            reg [7:0] data_to_send;
            data_to_send = 8'h34;
            // Start bit
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) begin
                    @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
                end
            end
            // First stop bit invalid
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Second stop bit valid
            RxD = 1'b1;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Return to idle
            RxD = 1'b1;
            repeat(32) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
        end
        // Should detect error on first stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid first stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid first stop in two_stop_mode"); end
        end
        $display("Test 8 PASSED");

        // =============================================
        // Test 9: invalid_stop in two_stop_mode (second stop bit invalid)
        // =============================================
        $display("Test 9: invalid_stop in two_stop_mode (second stop bit invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send frame with first stop bit valid, second invalid
        begin
            integer i;
            reg [7:0] data_to_send;
            data_to_send = 8'h56;
            // Start bit
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) begin
                    @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
                end
            end
            // First stop bit valid
            RxD = 1'b1;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Second stop bit invalid
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Return to idle
            RxD = 1'b1;
            repeat(32) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
        end
        // Should detect error on second stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid second stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid second stop in two_stop_mode"); end
        end
        $display("Test 9 PASSED");

        // =============================================
        // Test 10: invalid_stop in two_stop_mode (both stop bits invalid)
        // =============================================
        $display("Test 10: invalid_stop in two_stop_mode (both stop bits invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h78, 1'b0, 2'b00, 2, 1'b0);  // both stop bits invalid
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after both stops invalid");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after both stops invalid in two_stop_mode"); end
        end
        $display("Test 10 PASSED");

        // =============================================
        // Test 11: one_stop_mode with 7 data bits and valid stop
        // =============================================
        $display("Test 11: one_stop_mode with 7 data bits and valid stop");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b0;  // 7 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h55, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'h55, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop with 7 data bits");
        $display("Test 11 PASSED");

        // =============================================
        // Test 12: two_stop_mode with 7 data bits and valid stops
        // =============================================
        $display("Test 12: two_stop_mode with 7 data bits and valid stops");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b0;  // 7 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h7F, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h7F, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stops with 7 data bits");
        $display("Test 12 PASSED");

        // =============================================
        // Test 13: one_stop_mode with parity and valid stop
        // =============================================
        $display("Test 13: one_stop_mode with parity and valid stop");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b01; // even parity
        send_frame(8'h33, 1'b1, 2'b01, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'h33, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop with parity");
        $display("Test 13 PASSED");

        // =============================================
        // Test 14: two_stop_mode with parity and valid stops
        // =============================================
        $display("Test 14: two_stop_mode with parity and valid stops");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b00; // odd parity
        send_frame(8'h44, 1'b1, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h44, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stops with parity");
        $display("Test 14 PASSED");

        // =============================================
        // Test 15: invalid_stop with parity enabled
        // =============================================
        $display("Test 15: invalid_stop with parity enabled");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b00; // odd parity
        send_frame(8'h66, 1'b1, 2'b00, 1, 1'b0);  // invalid stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid stop with parity");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid stop with parity"); end
        end
        $display("Test 15 PASSED");

        // =============================================
        // Test 16: Verify RxStop is not asserted outside of stop phase
        // =============================================
        $display("Test 16: Verify RxStop is not asserted outside of stop phase");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Before sending frame, RxStop should be deasserted
        check_state_deasserted(RxStop, "RxStop before frame");
        // Send a valid frame
        send_frame(8'h11, 1'b0, 2'b00, 1, 1'b1);
        // After frame, RxStop should be deasserted
        check_state_deasserted(RxStop, "RxStop after frame");
        $display("Test 16 PASSED");

        // =============================================
        // Test 17: Verify state transitions through stop for one_stop_mode
        // =============================================
        $display("Test 17: Verify state transitions through stop for one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        fork
            begin
                // Monitor state sequence
                wait(RxShift === 1'b1);
                $display("RxShift asserted");
                wait(RxStop === 1'b1);
                $display("RxStop asserted after shift");
                wait(RxStop === 1'b0);
                $display("RxStop deasserted");
            end
            begin
                send_frame(8'h22, 1'b0, 2'b00, 1, 1'b1);
            end
        join
        check_valid_reception(8'h22, 1'b0);
        $display("Test 17 PASSED");

        // =============================================
        // Test 18: Verify state transitions through stop for two_stop_mode
        // =============================================
        $display("Test 18: Verify state transitions through stop for two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        fork
            begin
                reg stop_asserted_time;
                stop_asserted_time = 0;
                wait(RxShift === 1'b1);
                $display("RxShift asserted");
                wait(RxStop === 1'b1);
                $display("RxStop asserted after shift");
                // Count how long RxStop stays asserted (should be ~32 CE_16x cycles)
                repeat(30) @(posedge Clk);
                if (RxStop !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop deasserted too early in two_stop_mode"); end
                end
                $display("RxStop still asserted during second stop bit");
                wait(RxStop === 1'b0);
                $display("RxStop deasserted after both stop bits");
            end
            begin
                send_frame(8'h44, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        check_valid_reception(8'h44, 1'b0);
        $display("Test 18 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for RxWait"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted when error expected"); end
            end
            // WE_RHR should NOT be asserted on error
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted during error condition"); end
            end
            // RD[8] (error bit) should be set if WE_RHR is asserted
            // (WE_RHR should not be asserted, but check anyway)
            if (WE_RHR && !RD[8]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD[8] not set when WE_RHR asserted during error"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame"); end
            end
            // Check received data
            expected_rd = {1'b0, data};
            if (RD[7:0] !== expected_rd[7:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Received data mismatch. Expected: %h, Got: %h",
                       expected_rd[7:0], RD[7:0]); end
            end
            if (RD[8] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for valid frame"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame after error recovery"); end
            end
            expected_rd = {1'b0, data};
            if (RD[7:0] !== expected_rd[7:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after recovery. Expected: %h, Got: %h",
                       expected_rd[7:0], RD[7:0]); end
            end
            if (RD[8] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for valid frame after recovery"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted for frame error on second stop bit"); end
            end
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted during frame error on second stop bit"); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after recovery from second stop bit error"); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted for consecutive error %0d", err_idx); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after multiple consecutive errors"); end
                end
                if (RD[7:0] !== test_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after multiple errors. Expected: %h, Got: %h",
                           test_data, RD[7:0]); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not high in error state"); end
            end

            // Other state outputs should reflect error state
            // RxIdle, RxStart, RxShift, RxParity, RxStop should be low in error state
            // (or at least not indicating normal operation)
            // We just check that we eventually get back to RxWait
            wait_for_rxwait();
            if (!RxWait) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Did not return to RxWait after error"); end
            end
        end

        // Test 10: Frame error with no parity, verify recovery
        $display("INFO: Test 10 - Frame error, no parity, 7-bit data, 1 stop bit, verify recovery");
        verify_error_recovery(8'h15, 1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 1'b1);

        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_RECEIVE_TIMING u_REQ_RECEIVE_TIMING();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_STOP_BITS u_REQ_STOP_BITS();
    tb_REQ_ERROR_RECOVERY u_REQ_ERROR_RECOVERY();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RECEIVE_TIMING.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_ERROR_RECOVERY.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
