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

        // Test case 1: Sampling enabled
        CE_16x = 1;
        #(CE_16x_PERIOD * 2); // Wait for two CE_16x cycles

        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD); // Wait for one CE_16x cycle
        RxD = 1; // Data bit 0
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 1
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 2
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 3
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 4
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 5
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 6
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 7
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD * 2); // Wait for additional cycles to allow processing

        // Check if WE_RHR is asserted
        if (!WE_RHR) 
            $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after receiving data.");

        // Check received data
        if (RD !== 9'b000000001) // Expected data for this test
            $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received data mismatch.");

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CLK_PERIOD); // Wait for a clock cycle

        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD); // Wait for one CE_16x cycle
        RxD = 1; // Data bit 0
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 1
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 2
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 3
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 4
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 5
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 6
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 7
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD * 2); // Wait for additional cycles to allow processing

        // Check if WE_RHR is not asserted
        if (WE_RHR) 
            $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR asserted when sampling is disabled.");

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 8); // Wait for 8 CE_16x cycles

        // Check if the FSM has advanced
        if (!RxShift) 
            $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance to RxShift state after terminal count.");

        // End of tests
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
