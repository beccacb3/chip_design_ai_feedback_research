module tb_REQ_RECEIVE_TIMING;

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

    //--------------------------------------------------------------------------
    // Helper: drive all inputs to safe defaults
    //--------------------------------------------------------------------------
    task automatic init_inputs();
        Rst     = 1'b0;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
    endtask

    //--------------------------------------------------------------------------
    // Task: apply reset
    //--------------------------------------------------------------------------
    task automatic apply_reset();
        Rst     = 1'b1;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        repeat(5) @(posedge Clk);
        Rst     = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    //--------------------------------------------------------------------------
    // Task: generate a single CE_16x pulse (1 clock wide)
    //--------------------------------------------------------------------------
    task automatic pulse_ce();
        @(posedge Clk);
        CE_16x = 1'b1;
        @(posedge Clk);
        CE_16x = 1'b0;
    endtask

    //--------------------------------------------------------------------------
    // Task: generate N CE_16x pulses
    //--------------------------------------------------------------------------
    task automatic pulse_ce_n(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            pulse_ce();
        end
    endtask

    //--------------------------------------------------------------------------
    // Task: wait for a signal to become 1 with timeout
    //--------------------------------------------------------------------------
    task automatic wait_signal_high(input string sig_name, input int max_cycles);
        int cnt;
        cnt = 0;
        while (cnt < max_cycles) begin
            @(posedge Clk);
            #1;
            case (sig_name)
                "WE_RHR":  if (WE_RHR  === 1'b1) return;
                "RxIdle":  if (RxIdle  === 1'b1) return;
                "RxWait":  if (RxWait  === 1'b1) return;
                "RxStart": if (RxStart === 1'b1) return;
                "RxShift": if (RxShift === 1'b1) return;
                "RxParity":if (RxParity=== 1'b1) return;
                "RxStop":  if (RxStop  === 1'b1) return;
                "RxError": if (RxError === 1'b1) return;
                default: $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unknown signal in wait_signal_high: %s", sig_name);
            endcase
            cnt = cnt + 1;
        end
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Timeout waiting for %s to go high", sig_name);
    endtask

    //--------------------------------------------------------------------------
    // Task: drive a complete UART frame (no parity, 1 stop bit, 8 data bits)
    //       Bit time = 16 CE_16x pulses
    //--------------------------------------------------------------------------
    task automatic drive_frame_8n1(input [7:0] data);
        int i;
        // Start bit
        RxD = 1'b0;
        pulse_ce_n(16);

        // 8 data bits, LSB first
        for (i = 0; i < 8; i++) begin
            RxD = data[i];
            pulse_ce_n(16);
        end

        // Stop bit
        RxD = 1'b1;
        pulse_ce_n(16);
    endtask

    //--------------------------------------------------------------------------
    // Task: check that FSM is in a specific state by observing output flags
    //--------------------------------------------------------------------------
    task automatic check_state(input string state_name);
        // Sample after a small delay to allow outputs to settle
        @(posedge Clk);
        #1;
        case (state_name)
            "IDLE": begin
                if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxIdle=1, got %b", RxIdle);
                if (RxWait !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxWait=0 in IDLE, got %b", RxWait);
            end
            "WAIT": begin
                if (RxWait !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxWait=1, got %b", RxWait);
                if (RxIdle !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxIdle=0 in WAIT, got %b", RxIdle);
            end
            "START": begin
                if (RxStart !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxStart=1, got %b", RxStart);
            end
            "SHIFT": begin
                if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxShift=1, got %b", RxShift);
            end
            "PARITY": begin
                if (RxParity !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxParity=1, got %b", RxParity);
            end
            "STOP": begin
                if (RxStop !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxStop=1, got %b", RxStop);
            end
            "ERROR": begin
                if (RxError !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxError=1, got %b", RxError);
            end
            default: $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unknown state check: %s", state_name);
        endcase
    endtask

    //--------------------------------------------------------------------------
    // Test: sampling_enabled
    // Verify that when CE_16x is active, the FSM advances through states.
    //--------------------------------------------------------------------------
    task automatic test_sampling_enabled();
        $display("Running test_sampling_enabled...");
        apply_reset();
        // Configure: 8 data bits, no parity, 1 stop bit
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        // After reset, should be in IDLE
        check_state("IDLE");

        // Start bit: drive low
        RxD = 1'b0;
        // Apply one CE_16x pulse to sample the start bit edge
        pulse_ce();
        @(posedge Clk);
        // FSM should have left IDLE
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after start bit with CE_16x");

        // Drive a full frame and monitor WE_RHR
        apply_reset();
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        drive_frame_8n1(8'h5A);
        wait_signal_high("WE_RHR", 200);
        $display("WE_RHR asserted as expected.");
        $display("PASS: test_sampling_enabled");
    endtask

    //--------------------------------------------------------------------------
    // Test: sampling_disabled
    // Verify that without CE_16x, the FSM does not advance.
    //--------------------------------------------------------------------------
    task automatic test_sampling_disabled();
        $display("Running test_sampling_disabled...");
        apply_reset();
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        // Ensure we are in IDLE
        check_state("IDLE");

        // Drive start bit but do NOT pulse CE_16x
        RxD = 1'b0;
        repeat(10) @(posedge Clk);
        // FSM should still be in IDLE because CE_16x was not active
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM left IDLE without CE_16x (RxIdle=%b)", RxIdle);

        // Now apply CE_16x and see it leave IDLE
        pulse_ce();
        @(posedge Clk);
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after CE_16x pulse");

        $display("PASS: test_sampling_disabled");
    endtask

    //--------------------------------------------------------------------------
    // Test: terminal_count
    // Verify that the bit counter reaches terminal count and triggers state
    // transitions.
    //--------------------------------------------------------------------------
    task automatic test_terminal_count();
        int i;
        $display("Running test_terminal_count...");
        apply_reset();
        // 7 data bits, no parity, 1 stop bit
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        check_state("IDLE");

        // Start bit
        RxD = 1'b0;
        pulse_ce();
        @(posedge Clk);
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE");

        // Provide enough CE_16x pulses to move through start detection into SHIFT
        pulse_ce_n(30);
        @(posedge Clk);
        #1;
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter SHIFT state after start bit sampling (RxShift=%b)", RxShift);

        // Shift in 7 data bits (0x55, LSB first: 1010101)
        for (i = 0; i < 7; i++) begin
            RxD = (8'h55 >> i) & 1'b1;
            pulse_ce_n(16);
        end
        @(posedge Clk);
        #1;
        // After 7 bits, if no parity, should go to STOP state
        if (RxStop !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter STOP state after 7 data bits (no parity). RxStop=%b", RxStop);

        // Provide stop bit sampling
        RxD = 1'b1;
        pulse_ce_n(16);
        @(posedge Clk);
        #1;

        // Wait for WE_RHR
        wait_signal_high("WE_RHR", 200);
        $display("WE_RHR asserted after 7-bit frame.");

        $display("PASS: test_terminal_count");
    endtask

    //--------------------------------------------------------------------------
    // Test: fsm_enabled
    // Verify that the FSM clock enable (CE_RxSM) controls state advancement.
    // CE_RxSM is derived from CE_16x and BCnt.
    //--------------------------------------------------------------------------
    task automatic test_fsm_enabled();
        int i;
        $display("Running test_fsm_enabled...");
        apply_reset();
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        // Verify IDLE
        check_state("IDLE");

        // Drive start bit, no CE_16x
        RxD = 1'b0;
        repeat(30) @(posedge Clk);
        // FSM must still be in IDLE
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x (FSM enable)");

        // Now pulse CE_16x once
        pulse_ce();
        @(posedge Clk);
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance with CE_16x pulse");

        // Now freeze FSM mid-reception by stopping CE_16x
        apply_reset();
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        @(posedge Clk);

        // Start bit + move to SHIFT
        RxD = 1'b0;
        pulse_ce_n(16);
        @(posedge Clk);
        #1;
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Not in SHIFT state after start bit");

        // Drive first 4 data bits with CE_16x
        for (i = 0; i < 4; i++) begin
            RxD = 1'b0;
            pulse_ce_n(16);
        end
        @(posedge Clk);
        #1;
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Left SHIFT state prematurely");

        // Stop CE_16x and wait many cycles
        RxD = 1'b1;
        repeat(50) @(posedge Clk);
        // FSM should still be in SHIFT (frozen)
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x during SHIFT");

        // Resume CE_16x and complete the frame
        for (i = 4; i < 8; i++) begin
            RxD = 1'b0;
            pulse_ce_n(16);
        end
        // Stop bit
        RxD = 1'b1;
        pulse_ce_n(16);
        @(posedge Clk);
        #1;

        // Should complete and assert WE_RHR
        wait_signal_high("WE_RHR", 200);
        $display("WE_RHR asserted after resuming CE_16x.");

        $display("PASS: test_fsm_enabled");
    endtask

    //--------------------------------------------------------------------------
    // Additional corner case: CE_16x during reset
    //--------------------------------------------------------------------------
    task automatic test_ce_during_reset();
        $display("Running test_ce_during_reset...");
        // Apply reset with CE_16x active
        Rst     = 1'b1;
        CE_16x  = 1'b1;
        Clk     = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        repeat(5) @(posedge Clk);
        // FSM should be in IDLE despite CE_16x
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted during reset with CE_16x active");
        Rst     = 1'b0;
        CE_16x  = 1'b0;
        @(posedge Clk);
        // Should remain in IDLE
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted after reset release");
        $display("PASS: test_ce_during_reset");
    endtask

    //--------------------------------------------------------------------------
    // Main test sequence
    //--------------------------------------------------------------------------
    initial begin
        Clk     = 1'b0;
        Rst     = 1'b1;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        repeat(2) @(posedge Clk);

        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        test_ce_during_reset();

        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
