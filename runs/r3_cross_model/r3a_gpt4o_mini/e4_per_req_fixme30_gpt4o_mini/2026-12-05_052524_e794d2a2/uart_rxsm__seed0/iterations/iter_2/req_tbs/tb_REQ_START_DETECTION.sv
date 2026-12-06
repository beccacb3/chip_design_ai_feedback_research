module tb_REQ_START_DETECTION;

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

    // Clock enable generation
    initial begin
        CE_16x = 0;
        forever #(CE_16x_PERIOD / 2) CE_16x = ~CE_16x;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        Len = 1; // 8 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Wait for DUT to stabilize
        #(CLK_PERIOD * 2);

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
        // Wait for a start bit (RxD should be high)
        #(CLK_PERIOD * 10);
        if (RxWait !== 1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: RxWait should be high.");
        end
    endtask

    // Test idle_low scenario
    task test_idle_low();
        // Simulate idle low condition
        RxD = 0; // Start bit detected
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RxIdle !== 0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: RxIdle should be low.");
        end
        RxD = 1; // Return to idle
        #(CLK_PERIOD * 2); // Allow time for DUT to process
    endtask

    // Test start_low scenario
    task test_start_low();
        // Simulate start bit detection
        RxD = 0; // Start bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RxStart !== 1) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: RxStart should be high.");
        end
        RxD = 1; // End start bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
    endtask

    // Test start_high scenario
    task test_start_high();
        // Simulate end of start bit
        RxD = 1; // Back to idle
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RxStart !== 0) begin
            $fatal(1, "FAIL: [REQ_START_DETECTION] start_high: RxStart should be low.");
        end
    endtask

endmodule
