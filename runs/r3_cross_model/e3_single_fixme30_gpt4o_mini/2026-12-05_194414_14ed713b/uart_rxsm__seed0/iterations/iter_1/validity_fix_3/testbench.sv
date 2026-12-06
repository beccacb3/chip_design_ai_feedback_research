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
        #(CLK_PERIOD);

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

    // Test tasks
    task test_reset();
        // Assert reset
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Check initial states
        if (RD !== 9'b0) $fatal(1, "[REQ_RESET] FAIL: RD should be 0 after reset");
        if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR should be 0 after reset");
        if (RxWait !== 1) $fatal(1, "[REQ_RESET] FAIL: RxWait should be high after reset");
        if (RxIdle !== 1) $fatal(1, "[REQ_RESET] FAIL: RxIdle should be high after reset");
    endtask

    task test_receive_timing();
        // Enable sampling
        CE_16x = 1;
        #(CLK_PERIOD * 10); // Wait for some time

        // Check if FSM is enabled
        if (RxWait !== 1) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: FSM should be waiting for start bit");
    endtask

    task test_start_detection();
        // Simulate idle state
        RxD = 1; // Idle high
        #(CLK_PERIOD * 10);

        // Simulate start bit
        RxD = 0; // Start bit low
        #(CE_16x_PERIOD);
        if (RxStart !== 1) $fatal(1, "[REQ_START_DETECTION] FAIL: Start bit not detected");

        // Return to idle
        RxD = 1; // Idle high
        #(CE_16x_PERIOD);
    endtask

    task test_data_reception();
        // Configure for 8-bit data
        Len = 1; // 8 bits
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);

        // Send 8 bits of data (0xA5)
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end

        // Simulate stop bits
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        
        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (WE_RHR !== 1) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR should be high after data reception");
        if (RD !== 9'b101001011) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: RD should be 0xA5");
    endtask

    task test_parity();
        // Test with parity enabled
        ParEn = 1; // Enable parity
        Par = 2'b00; // Odd parity
        Len = 1; // 8 bits
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);

        // Send data with odd parity (0xA5)
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end

        // Send parity bit (should be 1 for odd parity)
        RxD = 1; // Parity bit
        #(CE_16x_PERIOD);
        // Send stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 0) $fatal(1, "[REQ_PARITY] FAIL: No parity error expected");
        
        // Test with parity error
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 0; // Incorrect parity bit
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 1) $fatal(1, "[REQ_PARITY] FAIL: Parity error expected");
    endtask

    task test_stop_bits();
        // Test with one stop bit
        NumStop = 0; // One stop bit
        Len = 1; // 8 bits
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);

        // Send data (0xA5)
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: No stop bit error expected");

        // Test with two stop bits
        NumStop = 1; // Two stop bits
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);

        // Send data (0xA5)
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CE_16x_PERIOD);
        RxD = 1; // Second stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: No stop bit error expected");

        // Test invalid stop bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 0; // Invalid stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 1) $fatal(1, "[REQ_STOP_BITS] FAIL: Stop bit error expected");
    endtask

    task test_error_recovery();
        // Simulate an error state
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 0; // Invalid parity
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (RxError !== 1) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error should be detected");

        // Check recovery to waiting state
        if (RxWait !== 1) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Should be waiting after error");
    endtask

    task test_receive_output();
        // Check output after valid reception
        Len = 1; // 8 bits
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = (8'hA5 >> i) & 1'b1; // Send bits from LSB to MSB
            #(CE_16x_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Wait for the DUT to process the data
        #(CLK_PERIOD);
        
        if (WE_RHR !== 1) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should be high after data reception");
        if (RD !== 9'b101001011) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: RD should be 0xA5");
    endtask

endmodule
