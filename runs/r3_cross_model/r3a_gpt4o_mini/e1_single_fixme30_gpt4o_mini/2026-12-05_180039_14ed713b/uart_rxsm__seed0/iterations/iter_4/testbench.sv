module tb_UART_RXSM;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam BAUD_RATE = 9600; // Baud rate
    localparam CE_16x_PERIOD = CLK_PERIOD / 16; // Clock enable period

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

    // Clock enable generation
    initial begin
        CE_16x = 0;
        forever #(CE_16x_PERIOD / 2) CE_16x = ~CE_16x;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        Len = 1; // 8 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;
        #(CLK_PERIOD); // Wait for reset to settle

        // Test cases
        test_receive_data(8'b10101010, 0, 1); // 1 stop bit
        test_receive_data(8'b11110000, 0, 1); // 1 stop bit

        // Test case 2: Receive 8-bit data with even parity
        Len = 1; // 8 bits
        ParEn = 1; // Enable parity
        Par = 2'b01; // Even parity
        test_receive_data(8'b10101010, 1, 1); // 1 stop bit
        test_receive_data(8'b11110000, 1, 1); // 1 stop bit

        // Test case 3: Receive 7-bit data without parity
        Len = 0; // 7 bits
        ParEn = 0; // No parity
        test_receive_data(7'b1010101, 0, 1); // 1 stop bit

        // Test case 4: Receive data with framing error (wrong stop bit)
        test_receive_data(8'b10101010, 0, 0); // 0 stop bits (should fail)

        // Test case 5: Receive data with parity error
        Len = 1; // 8 bits
        ParEn = 1; // Enable parity
        Par = 2'b01; // Even parity
        test_receive_data(8'b10101011, 1, 1); // 1 stop bit (should fail)

        // End simulation
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to simulate receiving data
    task test_receive_data(input [7:0] data, input parity_error, input stop_bits);
        integer i;
        reg expected_parity;
        begin
            // Start bit
            RxD = 0; // Start bit
            #(CE_16x_PERIOD * 2); // Wait for 2 CE cycles

            // Send data bits
            for (i = 0; i < 8; i++) begin
                RxD = data[i];
                #(CE_16x_PERIOD); // Wait for 1 CE cycle
            end

            // Calculate expected parity bit if enabled
            if (ParEn) begin
                expected_parity = (parity_error) ? ~^data : ^data; // Parity bit
                RxD = expected_parity; // Send parity bit
                #(CE_16x_PERIOD); // Wait for 1 CE cycle
            end

            // Send stop bits
            if (stop_bits) begin
                RxD = 1; // Stop bit
                #(CE_16x_PERIOD); // Wait for 1 CE cycle
            end

            // Check outputs
            #(CE_16x_PERIOD); // Wait for outputs to settle
            if (WE_RHR !== 1) $fatal(1, "FAIL: WE_RHR not asserted for valid data");
            if (RD !== {parity_error, data}) $fatal(1, "FAIL: Received data mismatch");
        end
    endtask

endmodule
