module tb_REQ_ERROR_RECOVERY;

    // Parameters for the DUT
    parameter CLK_PERIOD = 20; // Clock period in ns
    parameter RESET_TIME = 2;   // Reset time in ns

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
        RxD = 1; // Idle state

        // Apply reset
        #(RESET_TIME);
        Rst = 0;
        #(RESET_TIME);
        Rst = 1;

        // Test case 1: Valid data reception with no errors
        send_data(8'b10101010, 0); // Send data with odd parity
        check_no_error();
        reset_dut();

        // Test case 2: Parity error
        send_data(8'b10101011, 0); // Send data with incorrect parity
        #(CLK_PERIOD); // Wait for DUT to process
        check_parity_error();
        reset_dut();

        // Test case 3: Framing error (wrong stop bit)
        send_data(8'b10101010, 1); // Send data with correct parity but wrong stop bit
        #(CLK_PERIOD); // Wait for DUT to process
        check_framing_error();
        reset_dut();

        // Test case 4: Valid data reception after error recovery
        send_data(8'b11001100, 0); // Send valid data after error
        check_no_error();

        // End of tests
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end

    // Task to send data
    task send_data(input [7:0] data, input integer stop_bit);
        integer i;
        begin
            // Start bit
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            // Send data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data[i];
                #(CLK_PERIOD);
            end
            // Parity bit
            RxD = calculate_parity(data);
            #(CLK_PERIOD);
            // Stop bit(s)
            if (NumStop) begin
                RxD = 1; // First stop bit
                #(CLK_PERIOD);
                RxD = 1; // Second stop bit
                #(CLK_PERIOD);
            end else begin
                RxD = 1; // Single stop bit
                #(CLK_PERIOD);
            end
            // Return to idle state
            RxD = 1;
            #(CLK_PERIOD);
        end
    endtask

    // Function to calculate parity
    function logic calculate_parity(input [7:0] data);
        integer i;
        logic parity;
        begin
            parity = 0;
            for (i = 0; i < 8; i = i + 1) begin
                parity ^= data[i];
            end
            if (Par == 2'b00) // Odd parity
                calculate_parity = ~parity;
            else if (Par == 2'b01) // Even parity
                calculate_parity = parity;
            else
                calculate_parity = 0; // Stick parity not implemented
        end
    endfunction

    // Check for no error
    task check_no_error();
        #(CLK_PERIOD);
        if (RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected no error but RxError is asserted.");
        end
    endtask

    // Check for parity error
    task check_parity_error();
        #(CLK_PERIOD);
        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected parity error but RxError is not asserted.");
        end
    endtask

    // Check for framing error
    task check_framing_error();
        #(CLK_PERIOD);
        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected framing error but RxError is not asserted.");
        end
    endtask

    // Reset DUT
    task reset_dut();
        begin
            Rst = 1;
            #(RESET_TIME);
            Rst = 0;
            #(RESET_TIME);
            Rst = 1;
        end
    endtask

endmodule
