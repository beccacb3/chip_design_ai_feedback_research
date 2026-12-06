module tb_REQ_DATA_RECEPTION;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_STOP = 1;    // Stop bit for RxD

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
        Len = 0; // Start with 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = RXD_IDLE;

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        test_length_zero();
        test_length_one();

        // End simulation
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

    // Task to test 7-bit data reception
    task test_length_zero();
        // Test receiving 7 bits: 0b1010101
        Len = 0; // 7 bits
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD) RxD = RXD_START; // Start bit
        #(CLK_PERIOD) RxD = 0; // Bit 0
        #(CLK_PERIOD) RxD = 1; // Bit 1
        #(CLK_PERIOD) RxD = 0; // Bit 2
        #(CLK_PERIOD) RxD = 1; // Bit 3
        #(CLK_PERIOD) RxD = 0; // Bit 4
        #(CLK_PERIOD) RxD = 1; // Bit 5
        #(CLK_PERIOD) RxD = 0; // Bit 6
        #(CLK_PERIOD) RxD = RXD_STOP; // Stop bit

        // Wait for data to be processed
        #(CLK_PERIOD);
        if (RD !== 9'b01010100) begin // Expected value
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Expected RD = 9'b01010100, got RD = %b", RD);
        end
        if (!WE_RHR) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR should be asserted.");
        end

        // Reset DUT for next test
        Rst = 1;
        #(CLK_PERIOD) Rst = 0;
    endtask

    // Task to test 8-bit data reception
    task test_length_one();
        // Test receiving 8 bits: 0b11001100
        Len = 1; // 8 bits
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD) RxD = RXD_START; // Start bit
        #(CLK_PERIOD) RxD = 0; // Bit 0
        #(CLK_PERIOD) RxD = 1; // Bit 1
        #(CLK_PERIOD) RxD = 1; // Bit 2
        #(CLK_PERIOD) RxD = 0; // Bit 3
        #(CLK_PERIOD) RxD = 0; // Bit 4
        #(CLK_PERIOD) RxD = 1; // Bit 5
        #(CLK_PERIOD) RxD = 1; // Bit 6
        #(CLK_PERIOD) RxD = 0; // Bit 7
        #(CLK_PERIOD) RxD = RXD_STOP; // Stop bit

        // Wait for data to be processed
        #(CLK_PERIOD);
        if (RD !== 9'b011001100) begin // Expected value
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Expected RD = 9'b011001100, got RD = %b", RD);
        end
        if (!WE_RHR) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR should be asserted.");
        end

        // Reset DUT for next test
        Rst = 1;
        #(CLK_PERIOD) Rst = 0;
    endtask

endmodule
