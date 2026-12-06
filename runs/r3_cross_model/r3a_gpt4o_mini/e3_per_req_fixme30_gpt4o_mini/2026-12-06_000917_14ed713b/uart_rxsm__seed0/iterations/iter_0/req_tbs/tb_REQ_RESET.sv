module tb_REQ_RESET;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE_16x;
    reg Len;
    reg NumStop;
    reg ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait;
    wire RxIdle;
    wire RxStart;
    wire RxShift;
    wire RxParity;
    wire RxStop;
    wire RxError;

    // Instantiate the DUT
    UART_RXSM dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE_16x(CE_16x),
        .Len(Len),
        .NumStop(NumStop),
        .ParEn(ParEn),
        .Par(Par),
        .RxD(RxD),
        .RD(RD),
        .WE_RHR(WE_RHR),
        .RxWait(RxWait),
        .RxIdle(RxIdle),
        .RxStart(RxStart),
        .RxShift(RxShift),
        .RxParity(RxParity),
        .RxStop(RxStop),
        .RxError(RxError)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE_16x = 0;
        Len = 0; // Default to 7 bits
        NumStop = 0; // Default to 1 stop bit
        ParEn = 0; // Default to no parity
        Par = 2'b00; // Default parity type
        RxD = 1; // Idle state for RxD

        // Assert reset
        @(posedge Clk);
        Rst = 1;

        // Check reset state
        @(posedge Clk);
        if (RD !== 9'b0) 
            $fatal(1, "FAIL: [REQ_RESET] RD should be 0 after reset");
        if (WE_RHR !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR should be 0 after reset");
        if (RxWait !== 1) 
            $fatal(1, "FAIL: [REQ_RESET] RxWait should be 1 after reset");
        if (RxIdle !== 1) 
            $fatal(1, "FAIL: [REQ_RESET] RxIdle should be 1 after reset");
        if (RxStart !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxStart should be 0 after reset");
        if (RxShift !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxShift should be 0 after reset");
        if (RxParity !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxParity should be 0 after reset");
        if (RxStop !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxStop should be 0 after reset");
        if (RxError !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxError should be 0 after reset");

        // Release reset
        @(posedge Clk);
        Rst = 0;

        // Check state after reset is released
        @(posedge Clk);
        if (RD !== 9'b0) 
            $fatal(1, "FAIL: [REQ_RESET] RD should still be 0 after reset released");
        if (WE_RHR !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR should still be 0 after reset released");
        if (RxWait !== 1) 
            $fatal(1, "FAIL: [REQ_RESET] RxWait should still be 1 after reset released");
        if (RxIdle !== 1) 
            $fatal(1, "FAIL: [REQ_RESET] RxIdle should still be 1 after reset released");
        if (RxStart !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxStart should still be 0 after reset released");
        if (RxShift !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxShift should still be 0 after reset released");
        if (RxParity !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxParity should still be 0 after reset released");
        if (RxStop !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxStop should still be 0 after reset released");
        if (RxError !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] RxError should still be 0 after reset released");

        // If all checks pass
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
