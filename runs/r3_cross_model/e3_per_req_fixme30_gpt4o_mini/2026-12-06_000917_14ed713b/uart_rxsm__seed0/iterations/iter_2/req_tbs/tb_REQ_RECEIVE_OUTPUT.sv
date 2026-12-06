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

        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

    // Test tasks
    task test_output_enabled();
        // Test case: Output enabled
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        send_data(8'b00000001); // Data bits
        #(CLK_PERIOD);
        // Check output
        if (WE_RHR !== 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output not enabled");
        if (RD !== 9'b000000001) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data");
    endtask

    task test_output_disabled();
        // Test case: Output disabled
        CE_16x = 0; // Disable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        send_data(8'b00000001); // Data bits
        #(CLK_PERIOD);
        // Check output
        if (WE_RHR !== 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output should be disabled");
    endtask

    task test_valid_output_zero();
        // Test case: Valid output zero
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        send_data(8'b00000000); // Data bits
        #(CLK_PERIOD);
        // Check output
        if (RD !== 9'b000000000) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data for zero");
    endtask

    task test_valid_output_nonzero();
        // Test case: Valid output non-zero
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        send_data(8'b00000001); // Data bits
        #(CLK_PERIOD);
        // Check output
        if (RD !== 9'b000000001) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data for non-zero");
    endtask

    task test_error_output_enabled();
        // Test case: Error output enabled
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        send_data(8'b00000001); // Data bits
        RxD = 0; // Invalid stop bit
        #(CLK_PERIOD);
        // Wait for DUT to process
        #(CLK_PERIOD);
        // Check output
        if (RxError !== 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error not detected");
    endtask

    task send_data(input logic [7:0] data);
        // Send 8 data bits
        for (int i = 0; i < 8; i++) begin
            RxD = data[i]; // Send each bit
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
    endtask

endmodule
