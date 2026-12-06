module tb_REQ_RECEIVE_OUTPUT;

    // Parameters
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
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Run tests
        test_output_enabled();
        test_output_disabled();
        test_valid_output_zero();
        test_valid_output_nonzero();
        test_error_output_enabled();

        // End simulation
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

    // Test tasks
    task test_output_enabled();
        // Test case: Output enabled
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD); // Wait for clock to stabilize
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for start bit detection
        send_data(8'b00000001); // Send data 1
        #(CLK_PERIOD); // Wait for data reception
        if (!WE_RHR) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output not enabled when data received");
    endtask

    task test_output_disabled();
        // Test case: Output disabled
        CE_16x = 0; // Disable clock
        #(CLK_PERIOD); // Wait for clock to stabilize
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for start bit detection
        send_data(8'b00000001); // Send data 1
        #(CLK_PERIOD); // Wait for data reception
        if (WE_RHR) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output enabled when it should be disabled");
    endtask

    task test_valid_output_zero();
        // Test case: Valid output zero
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD); // Wait for clock to stabilize
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for start bit detection
        send_data(8'b00000000); // Send all zeros
        #(CLK_PERIOD); // Wait for data reception
        if (RD !== 9'b000000000) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RD to be zero");
    endtask

    task test_valid_output_nonzero();
        // Test case: Valid output non-zero
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD); // Wait for clock to stabilize
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for start bit detection
        send_data(8'b00000001); // Send data 1
        #(CLK_PERIOD); // Wait for data reception
        if (RD !== 9'b000000001) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RD to be non-zero");
    endtask

    task test_error_output_enabled();
        // Test case: Error output enabled
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD); // Wait for clock to stabilize
        RxD = 0; // Start bit
        #(CLK_PERIOD); // Wait for start bit detection
        send_data(8'b11111111); // Send data that causes an error
        #(CLK_PERIOD); // Wait for data reception
        if (!RxError) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RxError to be asserted for error scenario");
    endtask

    // Helper task to send data bits
    task send_data(input logic [7:0] data);
        for (int i = 0; i < 8; i++) begin
            RxD = data[i]; // Send each data bit
            #(CLK_PERIOD); // Wait for each bit to be sampled
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD); // Wait for stop bit to be processed
    endtask

endmodule
