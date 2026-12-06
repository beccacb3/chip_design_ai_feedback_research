module tb_REQ_STOP_BITS;

    // Parameters for the testbench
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
        Len = 1; // 8 bits
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        test_one_stop_mode();
        test_two_stop_mode();
        test_first_stop_state();
        test_second_stop_state();
        test_valid_stop();
        test_invalid_stop();

        // If all tests pass
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

    // Task to test one stop bit mode
    task test_one_stop_mode();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check outputs
        if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit not detected");
    endtask

    // Task to test two stop bit mode
    task test_two_stop_mode();
        // Configure for two stop bits
        NumStop = 1; // Two stop bits
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CLK_PERIOD); // Allow time for DUT to process
        RxD = 1; // Second stop bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check outputs
        if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits not detected");
    endtask

    // Task to test first stop state
    task test_first_stop_state();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check first stop state
        if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] First stop state not detected");
    endtask

    // Task to test second stop state
    task test_second_stop_state();
        // Configure for two stop bits
        NumStop = 1; // Two stop bits
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CLK_PERIOD); // Allow time for DUT to process
        RxD = 1; // Second stop bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check second stop state
        if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop state not detected");
    endtask

    // Task to test valid stop
    task test_valid_stop();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check valid stop
        if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit not detected");
    endtask

    // Task to test invalid stop
    task test_invalid_stop();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, invalid stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 0; // Invalid stop bit (should be 1)
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        
        // Check for error
        if (!RxError) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit not detected");
    endtask

endmodule
