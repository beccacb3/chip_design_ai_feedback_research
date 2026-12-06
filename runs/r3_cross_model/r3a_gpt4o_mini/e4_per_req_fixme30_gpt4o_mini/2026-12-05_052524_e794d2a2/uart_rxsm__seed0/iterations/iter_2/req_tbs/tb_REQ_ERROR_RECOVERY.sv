module tb_REQ_ERROR_RECOVERY;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_DATA_8 = 8'b10101010; // Example 8-bit data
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
        ParEn = 1; // Enable parity
        Par = 2'b00; // Odd parity
        RxD = RXD_IDLE;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test case 1: Valid reception with odd parity
        CE_16x = 1;
        RxD = RXD_START; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = RXD_DATA_8[i]; // Send data bits
            #(CLK_PERIOD);
        end
        RxD = RXD_PARITY_ODD; // Send parity bit
        #(CLK_PERIOD);
        RxD = RXD_IDLE; // Send stop bit
        #(CLK_PERIOD);
        
        // Check for valid data reception
        if (RD !== {1'b0, RXD_DATA_8}) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RD to be %b, got %b", {1'b0, RXD_DATA_8}, RD);
        end
        if (!WE_RHR) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should be asserted");
        end

        // Test case 2: Reception with framing error (missing stop bit)
        CE_16x = 1;
        RxD = RXD_START; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = RXD_DATA_8[i]; // Send data bits
            #(CLK_PERIOD);
        end
        RxD = RXD_PARITY_ODD; // Send parity bit
        #(CLK_PERIOD);
        // No stop bit sent
        #(CLK_PERIOD);
        
        // Check for error indication
        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for framing error");
        end
        
        // Check that RD retains the last valid data
        if (RD !== {1'b0, RXD_DATA_8}) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RD to remain unchanged after framing error, got %b", RD);
        end

        // Allow time for DUT to recover to waiting state
        #(CLK_PERIOD);
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxWait to be asserted after error");
        end

        // Test case 3: Reception with parity error
        CE_16x = 1;
        RxD = RXD_START; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = RXD_DATA_8[i]; // Send data bits
            #(CLK_PERIOD);
        end
        RxD = ~RXD_PARITY_ODD; // Send incorrect parity bit
        #(CLK_PERIOD);
        RxD = RXD_IDLE; // Send stop bit
        #(CLK_PERIOD);
        
        // Check for parity error indication
        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for parity error");
        end

        // Check that RD retains the last valid data
        if (RD !== {1'b0, RXD_DATA_8}) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RD to remain unchanged after parity error, got %b", RD);
        end

        // Allow time for DUT to recover to waiting state
        #(CLK_PERIOD);
        if (!RxWait) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxWait to be asserted after error");
        end

        // End of tests
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end

endmodule
