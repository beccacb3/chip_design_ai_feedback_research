module tb_UART_RXSM;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam CE_PERIOD = CLK_PERIOD / 16; // CE_16x period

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
        forever #(CE_PERIOD / 2) CE_16x = ~CE_16x;
    end

    // Test procedure
    initial begin
        // Reset DUT
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD * 5); // Allow time for DUT to stabilize

        // Check initial state after reset
        if (RD !== 9'b0) $fatal(1, "[REQ_RESET] FAIL: RD should be 0 after reset");
        if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR should be 0 after reset");
        
        // Test case: Start bit detection
        test_start_bit_detection();

        // Test case: Data reception
        test_data_reception();

        // Test case: Parity checking
        test_parity();

        // Test case: Stop bits validation
        test_stop_bits();

        // Test case: Error recovery
        test_error_recovery();

        // Test case: Output verification
        test_output_verification();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task for testing start bit detection
    task test_start_bit_detection();
        RxD = 1; // Idle state
        #(CLK_PERIOD);
        if (!RxWait) $fatal(1, "[REQ_START_DETECTION] FAIL: Should be waiting for start bit");

        // Simulate start bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        if (!RxStart) $fatal(1, "[REQ_START_DETECTION] FAIL: Start bit not detected");

        // Return to idle
        RxD = 1; // Idle state
        #(CLK_PERIOD);
    endtask

    // Task for testing data reception
    task test_data_reception();
        // Configure for 8-bit data
        Len = 1; // 8 bits
        RxD = 0; // Start bit
        #(CLK_PERIOD);

        // Send data bits (0b10101010)
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CLK_PERIOD);
        end

        // Simulate stop bit
        RxD = 1; // Stop bit
        #(CLK_PERIOD);
        
        // Check received data
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RD !== 9'b101010100) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Received data mismatch");
        if (!WE_RHR) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR should be asserted");
    endtask

    // Task for testing parity checking
    task test_parity();
        // Configure for parity checking
        ParEn = 1; // Enable parity
        Par = 2'b00; // Odd parity
        Len = 1; // 8 bits
        NumStop = 0; // 1 stop bit

        // Send data with odd parity (0b10101010 -> parity bit 1)
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Parity bit (1 for odd)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check for no parity error
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RxError) $fatal(1, "[REQ_PARITY] FAIL: Parity error detected incorrectly");

        // Test with incorrect parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CLK_PERIOD);
        end
        RxD = 0; // Incorrect parity bit (0 for odd)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check for parity error
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (!RxError) $fatal(1, "[REQ_PARITY] FAIL: Parity error not detected");
    endtask

    // Task for testing stop bits
    task test_stop_bits();
        // Configure for 2 stop bits
        NumStop = 1; // 2 stop bits
        Len = 1; // 8 bits
        ParEn = 0; // Disable parity

        // Send data (0b10101010)
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CLK_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CLK_PERIOD);
        RxD = 1; // Second stop bit
        #(CLK_PERIOD);

        // Check for valid stop bits
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (!RxStop) $fatal(1, "[REQ_STOP_BITS] FAIL: Stop bits not validated correctly");

        // Test with invalid stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CLK_PERIOD);
        end
        RxD = 0; // Invalid stop bit
        #(CLK_PERIOD);

        // Check for stop bit error
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (!RxError) $fatal(1, "[REQ_STOP_BITS] FAIL: Invalid stop bit not detected");
    endtask

    // Task for testing error recovery
    task test_error_recovery();
        // Simulate an error state
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD * 5); // Allow time for DUT to stabilize

        // Check if back to waiting state
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (!RxWait) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Should be waiting after error recovery");
    endtask

    // Task for testing output verification
    task test_output_verification();
        // Check output when data is valid
        #(CLK_PERIOD * 2); // Allow time for DUT to process
        if (RD !== 9'b101010100) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Output data mismatch");
        if (!WE_RHR) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should be asserted");

        // Check output when no data is valid
        #(CLK_PERIOD);
        if (WE_RHR) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should not be asserted");
    endtask

endmodule
