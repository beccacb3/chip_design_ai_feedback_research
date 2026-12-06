module tb_REQ_START_DETECTION;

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

    // Task: Apply reset and wait for DUT to settle into idle state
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
        // After reset deassertion, provide several CE_16x pulses to allow
        // the FSM to transition from reset state to idle/wait state.
        repeat(2) @(posedge Clk);
        // Issue CE_16x pulses to advance the FSM into idle
        pulse_ce();
        pulse_ce();
        pulse_ce();
        pulse_ce();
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
        if (RxWait   !== exp_wait)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %b, got %b",   scenario, exp_wait,   RxWait);
        if (RxIdle   !== exp_idle)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %b, got %b",   scenario, exp_idle,   RxIdle);
        if (RxStart  !== exp_start)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %b, got %b",  scenario, exp_start,  RxStart);
        if (RxShift  !== exp_shift)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %b, got %b",  scenario, exp_shift,  RxShift);
        if (RxParity !== exp_parity) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %b, got %b", scenario, exp_parity, RxParity);
        if (RxStop   !== exp_stop)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %b, got %b",   scenario, exp_stop,   RxStop);
        if (RxError  !== exp_error)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %b, got %b",  scenario, exp_error,  RxError);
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
        $finish;
    end

endmodule
