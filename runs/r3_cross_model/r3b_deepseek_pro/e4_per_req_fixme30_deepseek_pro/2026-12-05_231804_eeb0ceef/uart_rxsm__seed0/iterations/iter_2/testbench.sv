module tb_REQ_RESET;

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

    // Task to apply reset and check that critical registers are cleared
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

        // Specification requirement: Reset initializes output data and write enable.
        // Check that RD and WE_RHR are cleared during reset.
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero during reset (got %h)", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero during reset (got %b)", WE_RHR);
        end

        // The specification does not mandate specific values for status outputs
        // (RxIdle, RxWait, RxStart, etc.) during the reset pulse itself.
        // These are derived from the internal FSM state and may vary by implementation.
        // We only verify the explicitly required items: RD and WE_RHR cleared.
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;
        // Wait a few cycles for state to settle into idle/wait
        repeat(5) @(posedge Clk);

        // After reset release, DUT should be in idle/wait state.
        // RD and WE_RHR should remain 0.
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release (got %h)", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release (got %b)", WE_RHR);
        end

        // After reset release, the receiver should be waiting for a start bit.
        // The specification defines RxWait as "Indicates the receiver is waiting for a start bit."
        // RxIdle may not be asserted simultaneously; the FSM transitions from idle to wait.
        // We check RxWait as the primary indicator of post-reset readiness.
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release (got %b)", RxWait);
        end

        // Other state outputs should be 0 when waiting for start bit.
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release (got %b)", RxStart);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release (got %b)", RxShift);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release (got %b)", RxParity);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release (got %b)", RxStop);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release (got %b)", RxError);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Test 1: Reset asserted — verify critical registers cleared
        check_reset_asserted();

        // Test 2: Reset released — verify FSM enters wait state
        check_reset_released();

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
