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
        #(CLK_PERIOD * 2) Rst = 0; // Assert reset for 2 clock cycles
        #(CLK_PERIOD) Rst = 1; // Deassert reset
        #(CLK_PERIOD * 2); // Wait for additional clock cycles for stabilization

        // Check if FSM is idle after reset
        if (!RxIdle) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should be idle after reset.");

        // Test case 1: Sampling enabled
        CE_16x = 1;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Start bit not detected.");

        // Simulate receiving data bits (e.g., '10101010' for 8 bits)
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Simulate receiving stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Stop bit not detected.");

        // Check if data is written
        if (!WE_RHR) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Write enable not asserted after reception.");

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Check if FSM is not advancing
        if (RxStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should not detect start bit when sampling is disabled.");

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Simulate receiving a start bit again
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Start bit not detected.");

        // Simulate receiving data bits
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Check terminal count
        #(CE_16x_PERIOD); // Wait for terminal count
        if (RxShift) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should not be in shift state after terminal count.");

        // Simulate receiving stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Stop bit not detected.");

        // Final checks
        if (RxError) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected reception error.");

        // All tests passed
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
