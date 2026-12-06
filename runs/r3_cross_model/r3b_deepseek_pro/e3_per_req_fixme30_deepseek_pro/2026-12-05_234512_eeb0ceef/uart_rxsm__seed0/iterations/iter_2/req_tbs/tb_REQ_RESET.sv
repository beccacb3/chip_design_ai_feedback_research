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

    // CE_16x generation: pulse every 16 clock cycles (period 160 time units)
    // This provides the clock enable needed for the DUT state machine to operate
    integer ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            ce_counter <= 0;
            CE_16x     <= 1'b0;
        end else begin
            if (ce_counter == 15) begin
                ce_counter <= 0;
                CE_16x     <= 1'b1;
            end else begin
                ce_counter <= ce_counter + 1;
                CE_16x     <= 1'b0;
            end
        end
    end

    // Task to apply reset and check that outputs are initialized
    task automatic check_reset_asserted();
        // Apply reset
        Rst    = 1'b1;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;  // idle line

        // Wait a few clock cycles for reset to take effect
        repeat(5) @(posedge Clk);

        // Check outputs after reset assertion
        // Specification requires: RD, WE_RHR initialized to zero
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero during reset (got %h)", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero during reset (got %b)", WE_RHR);
        end

        // Check that error and active-state signals are deasserted during reset
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStart asserted during reset (got %b)", RxStart);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxShift asserted during reset (got %b)", RxShift);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxParity asserted during reset (got %b)", RxParity);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStop asserted during reset (got %b)", RxStop);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxError asserted during reset (got %b)", RxError);
        end
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;

        // Wait enough clock cycles for the state machine to receive CE_16x pulses
        // and settle into the idle/wait state. 32 cycles ensures at least two
        // CE_16x pulses occur, giving the DUT time to sample the idle RxD line.
        repeat(32) @(posedge Clk);

        // After reset release, receiver should be in idle/wait state
        // RD and WE_RHR should remain zero
        if (RD !== 9'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release (got %h)", RD);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release (got %b)", WE_RHR);
        end

        // After reset release, receiver should be waiting for start bit (idle/wait)
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] RxWait not asserted after reset release (got %b)", RxWait);
        end
        if (RxIdle !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] RxIdle not asserted after reset release (got %b)", RxIdle);
        end

        // Active state signals should be deasserted
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStart asserted after reset release (got %b)", RxStart);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxShift asserted after reset release (got %b)", RxShift);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxParity asserted after reset release (got %b)", RxParity);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxStop asserted after reset release (got %b)", RxStop);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] RxError asserted after reset release (got %b)", RxError);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Test 1: Reset asserted - verify initialization of data and control signals
        check_reset_asserted();

        // Test 2: Reset released - verify transition to idle/wait state
        check_reset_released();

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
