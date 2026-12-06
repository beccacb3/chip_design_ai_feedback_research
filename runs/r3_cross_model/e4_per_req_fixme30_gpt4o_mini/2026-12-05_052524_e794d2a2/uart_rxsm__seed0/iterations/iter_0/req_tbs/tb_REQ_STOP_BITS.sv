module tb_REQ_STOP_BITS;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_STOP_BITS_ONE = 1'b0; // One stop bit
    localparam NUM_STOP_BITS_TWO = 1'b1; // Two stop bits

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

    // Reset and stimulus generation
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
        #(CLK_PERIOD) Rst = 1;

        // Test scenarios for stop bits
        test_one_stop_bit();
        test_two_stop_bits();
        
        // End simulation
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

    // Task to test one stop bit
    task test_one_stop_bit();
        begin
            NumStop = NUM_STOP_BITS_ONE; // Set to one stop bit
            CE_16x = 1; // Enable clock

            // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            RxD = 1; // Data bit 0
            #(CLK_PERIOD);
            RxD = 0; // Data bit 1
            #(CLK_PERIOD);
            RxD = 1; // Data bit 2
            #(CLK_PERIOD);
            RxD = 0; // Data bit 3
            #(CLK_PERIOD);
            RxD = 1; // Data bit 4
            #(CLK_PERIOD);
            RxD = 0; // Data bit 5
            #(CLK_PERIOD);
            RxD = 1; // Data bit 6
            #(CLK_PERIOD);
            RxD = 0; // Data bit 7
            #(CLK_PERIOD);
            RxD = 1; // Stop bit

            // Wait for the DUT to process
            #(CLK_PERIOD);
            if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop to be high for one stop bit.");
            if (RxError) $fatal(1, "FAIL: [REQ_STOP_BITS] Unexpected RxError for one stop bit.");
        end
    endtask

    // Task to test two stop bits
    task test_two_stop_bits();
        begin
            NumStop = NUM_STOP_BITS_TWO; // Set to two stop bits
            CE_16x = 1; // Enable clock

            // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            RxD = 1; // Data bit 0
            #(CLK_PERIOD);
            RxD = 0; // Data bit 1
            #(CLK_PERIOD);
            RxD = 1; // Data bit 2
            #(CLK_PERIOD);
            RxD = 0; // Data bit 3
            #(CLK_PERIOD);
            RxD = 1; // Data bit 4
            #(CLK_PERIOD);
            RxD = 0; // Data bit 5
            #(CLK_PERIOD);
            RxD = 1; // Data bit 6
            #(CLK_PERIOD);
            RxD = 0; // Data bit 7
            #(CLK_PERIOD);
            RxD = 1; // Stop bit 1
            #(CLK_PERIOD);
            RxD = 1; // Stop bit 2

            // Wait for the DUT to process
            #(CLK_PERIOD);
            if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop to be high for two stop bits.");
            if (RxError) $fatal(1, "FAIL: [REQ_STOP_BITS] Unexpected RxError for two stop bits.");
        end
    endtask

endmodule
