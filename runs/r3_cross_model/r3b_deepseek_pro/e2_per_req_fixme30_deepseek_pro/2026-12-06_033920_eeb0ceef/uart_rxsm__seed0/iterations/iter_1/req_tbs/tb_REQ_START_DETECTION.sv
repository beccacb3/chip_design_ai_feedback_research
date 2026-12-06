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

    // Clock generation: period = 10 time units
    always #5 Clk = ~Clk;

    // Task: apply reset and bring DUT to stable WAIT state
    task automatic apply_reset();
        Rst    = 1'b1;
        RxD    = 1'b1;  // idle line high
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
        // Issue one CE_16x pulse to clock the state machine into WAIT state
        pulse_ce();
    endtask

    // Task: drive a CE_16x pulse (one clock cycle wide)
    task automatic pulse_ce();
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Task: wait for N CE_16x pulses
    task automatic wait_ce_pulses(int n);
        for (int i = 0; i < n; i++) begin
            pulse_ce();
        end
    endtask

    // Task: check state outputs against expected values
    // Sample at posedge Clk to align with DUT state register updates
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
        @(posedge Clk);
        if (RxWait   !== exp_wait)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %b, got %b",   scenario, exp_wait,   RxWait);
        if (RxIdle   !== exp_idle)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %b, got %b",   scenario, exp_idle,   RxIdle);
        if (RxStart  !== exp_start)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %b, got %b",  scenario, exp_start,  RxStart);
        if (RxShift  !== exp_shift)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %b, got %b",  scenario, exp_shift,  RxShift);
        if (RxParity !== exp_parity) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %b, got %b", scenario, exp_parity, RxParity);
        if (RxStop   !== exp_stop)   $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %b, got %b",   scenario, exp_stop,   RxStop);
        if (RxError  !== exp_error)  $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %b, got %b",  scenario, exp_error,  RxError);
    endtask

    // --------------------------------------------------------
    // Test scenarios
    // --------------------------------------------------------
    initial begin
        Clk = 1'b0;
        apply_reset();

        // After reset and one CE_16x pulse, should be in WAIT state (idle, waiting for start)
        check_state("after_reset", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: waiting_high
        // Description: While RxD remains high and CE_16x pulses occur,
        // the receiver stays in WAIT state.
        // --------------------------------------------------------
        RxD = 1'b1;
        repeat(10) begin
            pulse_ce();
            check_state("waiting_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // --------------------------------------------------------
        // Scenario: idle_low
        // Description: A low on RxD without CE_16x should not trigger
        // start detection. The state machine only samples on CE_16x.
        // --------------------------------------------------------
        RxD = 1'b0;
        // No CE_16x pulse, just clock edges
        repeat(5) @(posedge Clk);
        check_state("idle_low_no_ce", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Return RxD high
        RxD = 1'b1;
        pulse_ce();
        check_state("idle_low_return_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: start_low
        // Description: When RxD is low and a CE_16x pulse occurs,
        // the receiver should detect the start bit and transition
        // to START state.
        // --------------------------------------------------------
        RxD = 1'b0;
        pulse_ce(); // This should trigger start detection
        // After detection, state should be START (not WAIT, not IDLE)
        check_state("start_low", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: start_high
        // Description: After detecting a start bit (low), if RxD
        // returns high before the start bit is validated (mid-bit
        // sampling), the receiver should treat it as a false start
        // and return to WAIT state.
        //
        // To test this, we need to let the state machine advance
        // through the start validation phase. The typical UART
        // receiver samples at the middle of the bit period.
        // With 16x oversampling, after detecting the falling edge,
        // it waits 8 CE_16x pulses to sample the start bit again.
        // If RxD is high at that sample, it's a false start.
        // --------------------------------------------------------

        // First, reset to get back to WAIT
        apply_reset();
        check_state("after_reset2", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Drive start bit low
        RxD = 1'b0;
        pulse_ce(); // detect falling edge -> START state
        check_state("start_low2", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Now drive RxD high before the mid-bit sample
        RxD = 1'b1;
        // Wait for 7 more CE_16x pulses (total 8 from start detection)
        // The 8th pulse is the mid-bit sample
        wait_ce_pulses(7);
        // The next CE_16x pulse will sample the start bit (now high)
        pulse_ce();
        // This should be detected as a false start, returning to WAIT
        check_state("start_high_false_start", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Verify we can detect a real start afterwards
        RxD = 1'b0;
        pulse_ce();
        check_state("start_low_after_false", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // All checks passed
        // --------------------------------------------------------
        $display("PASS: [REQ_START_DETECTION]");
        $finish;
    end

endmodule
