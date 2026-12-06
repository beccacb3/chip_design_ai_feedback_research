module tb_REQ_STOP_BITS;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_TESTS = 6;   // Number of tests for stop bits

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
        CE_16x = 1;
        Len = 1; // 8 bits
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Run tests
        test_stop_bits(0); // Test with 1 stop bit
        test_stop_bits(1); // Test with 2 stop bits

        // End simulation
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

    // Task to test stop bits
    task test_stop_bits(input bit num_stop);
        integer i;
        bit expected_error;

        // Set the number of stop bits
        NumStop = num_stop;

        // Test valid stop bits
        for (i = 0; i < (num_stop + 1); i++) begin
            // Simulate start bit
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            RxD = 1; // Data bits (dummy data)
            #(CLK_PERIOD);
            RxD = 1; // Stop bit(s)
            #(CLK_PERIOD);

            // Check for valid stop bit
            expected_error = (i < num_stop) ? 0 : 1; // Error if we have more stop bits than expected
            if (RxError !== expected_error) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError = %0d, got %0d", expected_error, RxError);
            end

            // Reset DUT for next iteration
            #(CLK_PERIOD) Rst = 1;
            #(CLK_PERIOD) Rst = 0;
            #(CLK_PERIOD) Rst = 1;
            #(CLK_PERIOD); // Allow time for DUT to stabilize
        end

        // Test invalid stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits (dummy data)
        #(CLK_PERIOD);
        RxD = 0; // Invalid stop bit (should be high)
        #(CLK_PERIOD);

        // Check for error
        if (RxError !== 1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError = 1 for invalid stop bit, got %0d", RxError);
        end
    endtask

endmodule
