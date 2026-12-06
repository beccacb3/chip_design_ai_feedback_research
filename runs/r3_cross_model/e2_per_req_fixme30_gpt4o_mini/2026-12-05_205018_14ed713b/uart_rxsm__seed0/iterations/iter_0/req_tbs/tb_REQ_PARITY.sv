module tb_REQ_PARITY;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_TESTS = 7;   // Total number of tests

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
        NumStop = 0; // 1 stop bit
        ParEn = 0; // Disable parity
        Par = 2'b00; // Not used when ParEn is 0
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Run tests
        test_parity_disabled();
        test_odd_mode();
        test_even_mode();
        test_stick_mode_zero();
        test_stick_mode_one();
        test_parity_error();
        test_parity_no_error();

        $display("PASS: [REQ_PARITY]");
        $finish;
    end

    // Test tasks
    task test_parity_disabled();
        // Test case: Parity disabled
        ParEn = 0;
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (WE_RHR !== 1 || RD !== 9'b101010101) begin
            $fatal(1, "FAIL: [REQ_PARITY] Parity disabled test failed");
        end
    endtask

    task test_odd_mode();
        // Test case: Odd parity
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 0; // Parity bit (should be odd)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (WE_RHR !== 1 || RD !== 9'b101010101) begin
            $fatal(1, "FAIL: [REQ_PARITY] Odd mode test failed");
        end
    endtask

    task test_even_mode();
        // Test case: Even parity
        ParEn = 1;
        Par = 2'b01; // Even parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Parity bit (should be even)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (WE_RHR !== 1 || RD !== 9'b101010101) begin
            $fatal(1, "FAIL: [REQ_PARITY] Even mode test failed");
        end
    endtask

    task test_stick_mode_zero();
        // Test case: Stick parity zero
        ParEn = 1;
        Par = 2'b10; // Stick parity zero
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 0; // Parity bit (should be zero)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (WE_RHR !== 1 || RD !== 9'b101010101) begin
            $fatal(1, "FAIL: [REQ_PARITY] Stick mode zero test failed");
        end
    endtask

    task test_stick_mode_one();
        // Test case: Stick parity one
        ParEn = 1;
        Par = 2'b11; // Stick parity one
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Parity bit (should be one)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (WE_RHR !== 1 || RD !== 9'b101010101) begin
            $fatal(1, "FAIL: [REQ_PARITY] Stick mode one test failed");
        end
    endtask

    task test_parity_error();
        // Test case: Parity error
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Parity bit (should be odd, but send even)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RxError !== 1) begin
            $fatal(1, "FAIL: [REQ_PARITY] Parity error test failed");
        end
    endtask

    task test_parity_no_error();
        // Test case: No parity error
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 0; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 0; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 0; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 0; // Parity bit (should be odd)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RxError !== 0) begin
            $fatal(1, "FAIL: [REQ_PARITY] No parity error test failed");
        end
    endtask

endmodule
