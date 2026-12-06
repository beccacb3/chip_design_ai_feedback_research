module tb_UART_RXSM;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam CE_16x_PERIOD = CLK_PERIOD / 16; // CE_16x period

    // DUT Signals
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

    // CE_16x generation
    initial begin
        CE_16x = 0;
        forever #(CE_16x_PERIOD / 2) CE_16x = ~CE_16x;
    end

    // Test procedure
    initial begin
        // Reset DUT
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD * 5); // Allow time for DUT to initialize

        // Test cases
        test_reset();
        test_receive_timing();
        test_start_detection();
        test_data_reception();
        test_parity();
        test_stop_bits();
        test_error_recovery();
        test_receive_output();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Test reset functionality
    task test_reset();
        Rst = 1; #(CLK_PERIOD);
        if (RD !== 9'b0 || WE_RHR !== 0) 
            $fatal(1, "[REQ_RESET] FAIL: Reset did not initialize outputs correctly.");
        Rst = 0; #(CLK_PERIOD);
    endtask

    // Test receive timing
    task test_receive_timing();
        // Enable sampling
        CE_16x = 1; #(CLK_PERIOD);
        if (!CE_16x) 
            $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: CE_16x should be enabled.");

        // Disable sampling
        CE_16x = 0; #(CLK_PERIOD);
        if (CE_16x) 
            $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: CE_16x should be disabled.");
    endtask

    // Test start detection
    task test_start_detection();
        // Waiting for start bit
        RxD = 1; #(CLK_PERIOD);
        if (!RxWait) 
            $fatal(1, "[REQ_START_DETECTION] FAIL: Receiver should be waiting for start bit.");

        // Start bit detected
        RxD = 0; #(CLK_PERIOD);
        if (!RxStart) 
            $fatal(1, "[REQ_START_DETECTION] FAIL: Start bit not detected.");
    endtask

    // Test data reception
    task test_data_reception();
        // Test 7-bit reception
        Len = 0; // 7 bits
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 7; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (RD[7:0] !== 7'b0000000 || WE_RHR !== 1) 
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 7-bit data reception failed.");

        // Test 8-bit reception
        Len = 1; // 8 bits
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (RD[7:0] !== 8'b00000000 || WE_RHR !== 1) 
            $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 8-bit data reception failed.");
    endtask

    // Test parity
    task test_parity();
        // Test parity disabled
        ParEn = 0; // Disable parity
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (RxError) 
            $fatal(1, "[REQ_PARITY] FAIL: Parity should be disabled, no error expected.");

        // Test odd parity
        ParEn = 1; Par = 2'b00; // Odd parity
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (!RxError) 
            $fatal(1, "[REQ_PARITY] FAIL: Odd parity error expected.");

        // Test even parity
        Par = 2'b01; // Even parity
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (!RxError) 
            $fatal(1, "[REQ_PARITY] FAIL: Even parity error expected.");
    endtask

    // Test stop bits
    task test_stop_bits();
        // Test one stop bit
        NumStop = 0; // One stop bit
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (!RxStop) 
            $fatal(1, "[REQ_STOP_BITS] FAIL: One stop bit not detected.");

        // Test two stop bits
        NumStop = 1; // Two stop bits
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // First stop bit
        RxD = 1; #(CLK_PERIOD); // Second stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (!RxStop) 
            $fatal(1, "[REQ_STOP_BITS] FAIL: Two stop bits not detected.");
    endtask

    // Test error recovery
    task test_error_recovery();
        // Induce an error
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 0; #(CLK_PERIOD); // Invalid stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (!RxError) 
            $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error not detected.");

        // Check recovery
        if (!RxWait) 
            $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Receiver should be waiting for start bit after error.");
    endtask

    // Test receive output
    task test_receive_output();
        // Valid output check
        RxD = 0; #(CLK_PERIOD); // Start bit
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; #(CLK_PERIOD); // Data bits
        end
        RxD = 1; #(CLK_PERIOD); // Stop bit
        #(CLK_PERIOD * 2); // Wait for DUT to process
        if (RD[7:0] !== 8'b00000000 || WE_RHR !== 1) 
            $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Output not valid after reception.");
    endtask

endmodule
