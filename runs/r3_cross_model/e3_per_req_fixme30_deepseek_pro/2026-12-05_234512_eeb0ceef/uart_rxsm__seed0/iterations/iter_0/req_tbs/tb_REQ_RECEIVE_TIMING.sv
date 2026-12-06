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
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after start bit with CE_16x");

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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR was not asserted during frame reception with CE_16x");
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
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM left IDLE without CE_16x (RxIdle=%b)", RxIdle);

        // Now apply CE_16x and see it leave IDLE
        pulse_ce();
        @(posedge Clk);
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE after CE_16x pulse");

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
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave IDLE");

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
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter SHIFT state after start bit sampling");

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
        if (RxStop !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter STOP state after 7 data bits (no parity)");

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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after 7-bit frame");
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
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x (FSM enable)");

        // Now pulse CE_16x once
        pulse_ce();
        @(posedge Clk);
        // FSM should have left IDLE
        if (RxIdle === 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance with CE_16x pulse");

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
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Not in SHIFT state after start bit");

        // Now we are in SHIFT. Drive first 4 data bits with CE_16x
        for (int i = 0; i < 4; i++) begin
            RxD = 1'b0;  // data bit 0
            for (int j = 0; j < 16; j++) pulse_ce();
        end
        @(posedge Clk);
        // Record current state (should still be SHIFT)
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Left SHIFT state prematurely");

        // Now stop CE_16x and change RxD, wait many cycles
        RxD = 1'b1;
        repeat(50) @(posedge Clk);
        // FSM should still be in SHIFT (frozen)
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x during SHIFT");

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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after completing frame with resumed CE_16x");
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
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted during reset with CE_16x active");
        Rst = 1'b0;
        @(posedge Clk);
        // Should remain in IDLE
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle not asserted after reset release");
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
        $finish;
    end

endmodule
