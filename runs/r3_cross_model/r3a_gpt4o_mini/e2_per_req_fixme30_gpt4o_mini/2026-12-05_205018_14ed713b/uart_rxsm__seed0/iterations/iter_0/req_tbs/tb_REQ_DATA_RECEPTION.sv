module tb_REQ_DATA_RECEPTION;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_DATA_7 = 8'b10101010; // Example 7-bit data
    localparam RXD_DATA_8 = 8'b11011011; // Example 8-bit data

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE_16x;
    reg Len; // 0 for 7 bits, 1 for 8 bits
    reg NumStop; // 0 for 1 stop bit, 1 for 2 stop bits
    reg ParEn; // Parity enable
    reg [1:0] Par; // Parity type
    reg RxD; // Received data line
    wire [8:0] RD; // Received data
    wire WE_RHR; // Write enable for receiver holding register
    wire RxWait; // Receiver waiting for start bit
    wire RxIdle; // Receiver idle
    wire RxStart; // Receiver detected start bit
    wire RxShift; // Receiver in data shifting phase
    wire RxParity; // Receiver checking parity
    wire RxStop; // Receiver checking stop bits
    wire RxError; // Reception error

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
        Len = 0; // Start with 7 bits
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
        test_data_reception(1, RXD_DATA_8, 0);

        // Test 7-bit data reception with error (wrong stop bit)
        test_data_reception(0, RXD_DATA_7, 1);

        // Test 8-bit data reception with error (wrong stop bit)
        test_data_reception(1, RXD_DATA_8, 1);

        // End simulation
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

    // Task to test data reception
    task test_data_reception(input bit length, input bit [7:0] data, input bit error);
        integer i;
        bit expected_data;
        bit expected_error;

        // Set length and stop bits
        Len = length;
        NumStop = error;

        // Send start bit
        RxD = RXD_START;
        #(CLK_PERIOD);
        RxD = data[0]; // Send first data bit

        // Shift in data bits
        for (i = 1; i < (length + 1); i++) begin
            #(CLK_PERIOD) RxD = data[i];
        end

        // Send parity bit if enabled
        if (ParEn) begin
            // Calculate expected parity (not implemented in this example)
            // expected_parity = calculate_parity(data, length);
            // RxD = expected_parity;
            #(CLK_PERIOD);
        end

        // Send stop bits
        RxD = RXD_IDLE; // Send stop bit
        #(CLK_PERIOD);

        // Check outputs
        expected_data = {data, 1'b0}; // Assuming no error
        expected_error = error;

        if (WE_RHR !== 1) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Write Enable not asserted for valid data reception.");
        end

        if (RD !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Received data mismatch. Expected: %b, Got: %b", expected_data, RD);
        end

        if (RxError !== expected_error) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error signal mismatch. Expected: %b, Got: %b", expected_error, RxError);
        end
    endtask

endmodule
