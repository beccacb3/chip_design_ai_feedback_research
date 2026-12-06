module tb_REQ_RECEIVE_OUTPUT;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_DATA_8 = 8'b10101010; // Example data for testing
    localparam RXD_DATA_7 = 7'b1010101;   // Example 7-bit data
    localparam RXD_PARITY_ODD = 1; // Odd parity bit
    localparam RXD_PARITY_EVEN = 0; // Even parity bit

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
        RxD = RXD_IDLE;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Enable clock for data reception
        CE_16x = 1;

        // Test cases
        test_output_enabled(RXD_DATA_8, 1'b0, 1'b0); // No error
        test_output_enabled(RXD_DATA_7, 1'b0, 1'b0); // No error
        test_output_disabled();
        test_valid_output_zero();
        test_valid_output_nonzero();
        test_error_output_enabled();

        // End simulation
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

    // Task to test output enabled
    task test_output_enabled(input [7:0] data, input parity, input error);
        begin
            // Simulate start bit
            RxD = RXD_START;
            #(CLK_PERIOD);
            // Simulate data bits
            for (int i = 0; i < 8; i++) begin
                RxD = data[i];
                #(CLK_PERIOD);
            end
            // Simulate parity bit if enabled
            if (ParEn) begin
                RxD = parity;
                #(CLK_PERIOD);
            end
            // Simulate stop bit
            RxD = RXD_IDLE;
            #(CLK_PERIOD);

            // Check outputs
            #(CLK_PERIOD); // Wait for DUT to process
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be high for valid data.");
            end
            if (RD !== {error, data}) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD does not match expected value.");
            end
        end
    endtask

    // Task to test output disabled
    task test_output_disabled();
        begin
            // Simulate start bit
            RxD = RXD_START;
            #(CLK_PERIOD);
            // Simulate data bits
            for (int i = 0; i < 8; i++) begin
                RxD = RXD_DATA_8[i];
                #(CLK_PERIOD);
            end
            // Simulate stop bit
            RxD = RXD_IDLE;
            #(CLK_PERIOD);

            // Check outputs
            #(CLK_PERIOD); // Wait for DUT to process
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be low when output is disabled.");
            end
        end
    endtask

    // Task to test valid output zero
    task test_valid_output_zero();
        begin
            // Simulate start bit
            RxD = RXD_START;
            #(CLK_PERIOD);
            // Simulate data bits (zero)
            for (int i = 0; i < 8; i++) begin
                RxD = 1'b0;
                #(CLK_PERIOD);
            end
            // Simulate stop bit
            RxD = RXD_IDLE;
            #(CLK_PERIOD);

            // Check outputs
            #(CLK_PERIOD); // Wait for DUT to process
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be high for valid zero data.");
            end
            if (RD !== 9'b000000000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should be zero for valid zero data.");
            end
        end
    endtask

    // Task to test valid output non-zero
    task test_valid_output_nonzero();
        begin
            // Simulate start bit
            RxD = RXD_START;
            #(CLK_PERIOD);
            // Simulate data bits (non-zero)
            for (int i = 0; i < 8; i++) begin
                RxD = RXD_DATA_8[i];
                #(CLK_PERIOD);
            end
            // Simulate stop bit
            RxD = RXD_IDLE;
            #(CLK_PERIOD);

            // Check outputs
            #(CLK_PERIOD); // Wait for DUT to process
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be high for valid non-zero data.");
            end
            if (RD !== {1'b0, RXD_DATA_8}) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD does not match expected non-zero value.");
            end
        end
    endtask

    // Task to test error output enabled
    task test_error_output_enabled();
        begin
            // Simulate start bit
            RxD = RXD_START;
            #(CLK_PERIOD);
            // Simulate data bits (valid)
            for (int i = 0; i < 8; i++) begin
                RxD = RXD_DATA_8[i];
                #(CLK_PERIOD);
            end
            // Simulate parity error
            RxD = ~RXD_PARITY_ODD; // Incorrect parity
            #(CLK_PERIOD);
            // Simulate stop bit
            RxD = RXD_IDLE;
            #(CLK_PERIOD);

            // Check outputs
            #(CLK_PERIOD); // Wait for DUT to process
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be high even with error.");
            end
            if (RD !== {1'b1, RXD_DATA_8}) begin // Error bit set
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should indicate error.");
            end
        end
    endtask

endmodule
