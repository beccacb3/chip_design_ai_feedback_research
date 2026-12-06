// Testbench for UART_RXSM - REQ_START_DETECTION
// Verifies start bit detection behavior: waiting_high, idle_low, start_low, start_high

`timescale 1ns / 1ps

module tb_REQ_START_DETECTION;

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
    // Generate CE_16x as a single-cycle pulse every 16 clock cycles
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
    //              RxWait state (waiting for start bit). RxStart should be low.
    //              The specification defines RxIdle as "receiver is idle" and
    //              RxWait as "waiting for a start bit". These may both be
    //              asserted when the line is idle and the receiver is waiting.
    //              We verify RxWait=1 and RxStart=0 as the primary indicators.
    // =========================================================================
    task automatic test_waiting_high();
        $display("Running test: waiting_high");
        apply_reset();

        // After reset, RxD is high (idle). Wait a few CE_16x pulses.
        wait_ce_pulses(5);

        // Check: RxWait should be asserted (waiting for start bit)
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxWait=1, got %b", RxWait);
        end

        // Check: RxStart should be deasserted
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxStart=0, got %b", RxStart);
        end

        // Check: RxShift should be deasserted (not yet receiving data)
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxShift=0, got %b", RxShift);
        end

        // Check: RxError should be deasserted
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: Expected RxError=0, got %b", RxError);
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

        // Verify initial wait state
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Initial state not wait, RxWait=%b", RxWait);
        end

        // Drive RxD low for one CE_16x pulse, then back high
        drive_rxd_with_ce(1'b0);
        drive_rxd_with_ce(1'b1);

        // Wait a few more CE_16x pulses for FSM to settle
        wait_ce_pulses(5);

        // Check: Should still be in wait state (not started)
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Expected RxWait=1 after glitch, got %b", RxWait);
        end

        // Check: RxStart should not have been asserted
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Expected RxStart=0 after glitch, got %b", RxStart);
        end

        // Check: RxShift should not have been asserted
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: Expected RxShift=0 after glitch, got %b", RxShift);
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
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Initial state not wait, RxWait=%b", RxWait);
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
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Expected RxStart=1 or RxShift=1, got RxStart=%b, RxShift=%b",
                   RxStart, RxShift);
        end

        // Check: RxWait should be deasserted once start is detected
        if (RxWait !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: Expected RxWait=0 after start detection, got %b", RxWait);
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

        // Verify initial wait state
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_high: Initial state not wait, RxWait=%b", RxWait);
        end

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
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_high: Expected RxWait=1 or RxError=1 after premature high, got RxWait=%b, RxError=%b",
                   RxWait, RxError);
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

        // Wait for WE_RHR to be asserted and FSM to return to wait
        wait_ce_pulses(10);

        // Now the receiver should be back in wait state
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_after_frame: Expected RxWait=1 after frame, got %b", RxWait);
        end

        // Now send another start bit and verify detection
        @(negedge Clk);
        RxD <= 1'b0;
        wait_ce_pulses(20);

        if (RxStart !== 1'b1 && RxShift !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_after_frame: Expected new start detection, got RxStart=%b, RxShift=%b",
                   RxStart, RxShift);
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
        $finish;
    end

endmodule
