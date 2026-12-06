module tb_REQ_DATA_RECEPTION;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;     // Idle state for RxD
    localparam RXD_START = 0;    // Start bit for RxD
    localparam RXD_DATA_7 = 8'b0000000; // 7-bit data (0)
    localparam RXD_DATA_8 = 8'b00000001; // 8-bit data (1)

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
        Len = 0; // Start with 7-bit mode
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = RXD_IDLE;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test 7-bit data reception
        test_data_reception(0, RXD_DATA_7, 0);

        // Test 8-bit data reception
        Len = 1; // Switch to 8-bit mode
        test_data_reception(1, RXD_DATA_8, 1);

        // End simulation
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

    // Task to test data reception
    task test_data_reception(input bit expected_data, input bit [7:0] data, input bit last_bit);
        integer i;
        // Start bit
        RxD = RXD_START;
        CE_16x = 1; // Enable clock for sampling
        #(CLK_PERIOD); // Wait for a clock cycle

        // Send data bits
        for (i = 0; i < (Len ? 8 : 7); i++) begin
            RxD = data[i]; // Send each bit
            #(CLK_PERIOD); // Wait for a clock cycle
        end

        // Stop bit(s)
        RxD = RXD_IDLE; // Send stop bit
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check output after allowing time for processing
        #(CLK_PERIOD); // Additional wait for DUT to process

        if (WE_RHR !== 1) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR not asserted for data reception.");
        end

        if (RD[7:0] !== data) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Received data mismatch. Expected: %b, Got: %b", data, RD[7:0]);
        end

        // Reset for next test
        Rst = 1;
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;
    endtask

endmodule
