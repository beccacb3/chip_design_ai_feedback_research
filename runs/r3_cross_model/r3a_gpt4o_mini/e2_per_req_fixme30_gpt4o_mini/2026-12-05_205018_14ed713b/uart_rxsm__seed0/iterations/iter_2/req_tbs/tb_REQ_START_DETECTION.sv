module tb_REQ_START_DETECTION;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RESET_TIME = 40; // Reset time in ns
    localparam STABILIZATION_TIME = 10; // Time for DUT to stabilize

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
        #(STABILIZATION_TIME); // Allow DUT to stabilize

        // Test scenarios
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();

        // End simulation
        $display("PASS: [REQ_START_DETECTION]");
        $finish;
    end

    // Test waiting high scenario
    task test_waiting_high();
        // Ensure RxD is high (idle state)
        RxD = 1; 
        #(CLK_PERIOD); // Wait for one clock cycle
        if (!RxWait) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high in waiting_high scenario");
        if (!RxIdle) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxIdle to be high in waiting_high scenario");
    endtask

    // Test idle low scenario
    task test_idle_low();
        // Simulate idle low condition
        RxD = 0; // Start bit detected
        #(CLK_PERIOD); // Wait for one clock cycle
        if (!RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high in idle_low scenario");

        // Return to idle
        RxD = 1; // Back to idle
        #(CLK_PERIOD); // Wait for one clock cycle
        if (!RxIdle) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxIdle to be high after returning to idle");
    endtask

    // Test start low scenario
    task test_start_low();
        // Simulate start bit detection
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for one clock cycle
        if (!RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high in start_low scenario");

        // Simulate receiving data bits
        CE_16x = 1; // Enable clock for data reception
        #(CLK_PERIOD * 8); // Wait for 8 data bits
        CE_16x = 0; // Disable clock
    endtask

    // Test start high scenario
    task test_start_high();
        // Simulate start bit detection
        RxD = 1; // No start bit
        #(CLK_PERIOD); // Wait for one clock cycle
        if (RxStart) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be low in start_high scenario");

        // Ensure RxWait is high
        if (!RxWait) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high in start_high scenario");
    endtask

endmodule
