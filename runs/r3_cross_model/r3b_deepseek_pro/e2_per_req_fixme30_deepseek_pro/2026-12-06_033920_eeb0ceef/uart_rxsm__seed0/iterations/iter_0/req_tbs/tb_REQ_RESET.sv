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

        // Wait a few clock cycles with reset active
        repeat(5) @(posedge Clk);

        // Check outputs during reset
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero during reset. Got %h", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero during reset. Got %b", WE_RHR);
        end
        // RxIdle should be 1 during reset (idle state)
        if (RxIdle !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 during reset. Got %b", RxIdle);
        end
        // RxWait should be 0 during reset (not waiting, in idle)
        if (RxWait !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxWait not 0 during reset. Got %b", RxWait);
        end
        // Other state outputs should be 0
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 during reset. Got %b", RxStart);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 during reset. Got %b", RxShift);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 during reset. Got %b", RxParity);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 during reset. Got %b", RxStop);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxError not 0 during reset. Got %b", RxError);
        end
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;
        // Wait a few clock cycles for state to settle
        repeat(5) @(posedge Clk);

        // After reset release, should be in idle/wait state
        // RD and WE_RHR should remain 0
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release. Got %h", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release. Got %b", WE_RHR);
        end
        // Should be in idle state (RxIdle=1) or waiting for start (RxWait=1)
        // According to spec, RxIdle indicates idle, RxWait indicates waiting for start bit.
        // After reset, the receiver should be idle and then transition to waiting.
        // We check that at least one of these is true and no other state is active.
        if (!(RxIdle || RxWait)) begin
            $fatal(1, "FAIL: [REQ_RESET] Neither RxIdle nor RxWait active after reset release. RxIdle=%b RxWait=%b", RxIdle, RxWait);
        end
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release. Got %b", RxStart);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release. Got %b", RxShift);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release. Got %b", RxParity);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release. Got %b", RxStop);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release. Got %b", RxError);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Initialize inputs to known values
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Wait a few clock cycles before starting tests
        repeat(2) @(posedge Clk);

        // Test 1: Reset asserted
        $display("Running check_reset_asserted...");
        check_reset_asserted();

        // Test 2: Reset released
        $display("Running check_reset_released...");
        check_reset_released();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
