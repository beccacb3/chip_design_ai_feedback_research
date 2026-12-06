module tb_REQ_RECEIVE_TIMING;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam CE_16x_PERIOD = CLK_PERIOD / 16; // CE_16x period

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
        Len = 0; // 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again
        #(CLK_PERIOD); // Wait for stabilization

        // Test case 1: Sampling enabled
        CE_16x = 1;
        #(CE_16x_PERIOD);
        if (!RxWait) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxWait should be high when sampling enabled.");

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CE_16x_PERIOD); // Allow time for DUT to process
        #(CLK_PERIOD); // Additional wait to ensure state update
        if (RxWait) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxWait should be low when sampling disabled.");

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 16); // Wait for 16 cycles
        if (!RxIdle) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle should be high after terminal count.");

        // Test case 4: FSM enabled
        CE_16x = 1;
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart should be high after detecting start bit.");

        // Complete the reception process
        // Simulate receiving 8 data bits (for simplicity, using a fixed pattern)
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Simulate stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStop should be high after receiving stop bit.");

        // Check for valid data reception
        #(CE_16x_PERIOD);
        if (!WE_RHR) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR should be high after valid data reception.");

        // End of tests
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
