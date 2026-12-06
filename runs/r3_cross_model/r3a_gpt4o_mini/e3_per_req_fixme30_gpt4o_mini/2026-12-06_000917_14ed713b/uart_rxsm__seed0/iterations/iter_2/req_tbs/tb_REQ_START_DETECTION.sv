module tb_REQ_START_DETECTION;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RESET_TIME = 40; // Reset time in ns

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

        // Apply reset
        #(RESET_TIME);
        Rst = 0;

        // Test scenarios
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();

        // End simulation
        $display("PASS: [REQ_START_DETECTION]");
        $finish;
    end

    // Test waiting_high scenario
    task test_waiting_high();
        // Wait for a start bit while RxD is high
        @(posedge Clk);
        if (!RxWait) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high during waiting_high.");
    endtask

    // Test idle_low scenario
    task test_idle_low();
        // Simulate idle low condition
        @(posedge Clk);
        RxD = 0; // Start bit detected
        @(posedge Clk); // Wait for the next clock cycle
        @(posedge Clk); // Allow DUT to process the start bit
        if (!RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during idle_low.");
        RxD = 1; // Return to idle
    endtask

    // Test start_low scenario
    task test_start_low();
        // Simulate start bit detection
        @(posedge Clk);
        RxD = 0; // Start bit
        @(posedge Clk); // Wait for the next clock cycle
        if (!RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during start_low.");
        RxD = 1; // End of start bit
    endtask

    // Test start_high scenario
    task test_start_high();
        // Simulate start bit followed by high
        @(posedge Clk);
        RxD = 0; // Start bit
        @(posedge Clk); // Wait for the next clock cycle
        if (!RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during start_high.");
        @(posedge Clk);
        RxD = 1; // End of start bit
        @(posedge Clk); // Wait for the next clock cycle
        if (RxWait) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be low after start_high.");
    endtask

endmodule
