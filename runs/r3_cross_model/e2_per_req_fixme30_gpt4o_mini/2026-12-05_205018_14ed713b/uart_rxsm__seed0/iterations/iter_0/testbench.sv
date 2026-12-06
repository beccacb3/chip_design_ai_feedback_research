`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;

        // Assert reset
        @(posedge Clk);
        #1; // Wait for a clock edge
        if (RD !== 9'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD should be 0 after reset."); end
        if (WE_RHR !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR should be 0 after reset."); end
        if (RxWait !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait should be 1 after reset."); end
        if (RxIdle !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle should be 1 after reset."); end
        if (RxStart !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart should be 0 after reset."); end
        if (RxShift !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift should be 0 after reset."); end
        if (RxParity !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity should be 0 after reset."); end
        if (RxStop !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop should be 0 after reset."); end
        if (RxError !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError should be 0 after reset."); end

        // Release reset
        Rst = 0;
        @(posedge Clk);
        #1; // Wait for a clock edge

        // Check that outputs remain unchanged after reset is released
        if (RD !== 9'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD should remain 0 after reset is released."); end
        if (WE_RHR !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR should remain 0 after reset is released."); end
        if (RxWait !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait should remain 1 after reset is released."); end
        if (RxIdle !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle should remain 1 after reset is released."); end
        if (RxStart !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart should remain 0 after reset is released."); end
        if (RxShift !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift should remain 0 after reset is released."); end
        if (RxParity !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity should remain 0 after reset is released."); end
        if (RxStop !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop should remain 0 after reset is released."); end
        if (RxError !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError should remain 0 after reset is released."); end

        // End of test
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_TIMING =====
module tb_REQ_RECEIVE_TIMING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam CE_16x_PERIOD = CLK_PERIOD / 16; // CE_16x period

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
        Len = 0; // 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test case 1: Sampling enabled
        CE_16x = 1;
        #(CE_16x_PERIOD);
        if (!RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxWait should be high when sampling enabled."); end

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CE_16x_PERIOD);
        if (RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxWait should be low when sampling disabled."); end

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 16); // Wait for 16 cycles
        if (!RxIdle) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxIdle should be high after terminal count."); end

        // Test case 4: FSM enabled
        CE_16x = 1;
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart should be high after detecting start bit."); end

        // Complete the reception process
        // Simulate receiving 8 data bits (for simplicity, using a fixed pattern)
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Simulate stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStop should be high after receiving stop bit."); end

        // Check for valid data reception
        #(CE_16x_PERIOD);
        if (!WE_RHR) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR should be high after valid data reception."); end

        // End of tests
        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RESET_TIME = 40; // Reset time in ns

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
        Len = 0; // 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Apply reset
        #(RESET_TIME);
        Rst = 0;
        #(RESET_TIME);

        // Test scenarios
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();

        // End simulation
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test waiting high scenario
    task test_waiting_high();
        // Ensure RxWait is high when RxD is high
        RxD = 1; // Idle state
        #(CLK_PERIOD);
        if (!RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high in waiting_high scenario"); end

        // Ensure RxIdle is high when RxD is high
        if (!RxIdle) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxIdle to be high in waiting_high scenario"); end
    endtask

    // Test idle low scenario
    task test_idle_low();
        // Simulate idle low condition
        RxD = 0; // Start bit detected
        #(CLK_PERIOD);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high in idle_low scenario"); end

        // Return to idle
        RxD = 1; // Back to idle
        #(CLK_PERIOD);
        if (!RxIdle) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxIdle to be high after returning to idle"); end
    endtask

    // Test start low scenario
    task test_start_low();
        // Simulate start bit detection
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high in start_low scenario"); end

        // Simulate receiving data bits
        CE_16x = 1; // Enable clock for data reception
        #(CLK_PERIOD * 8); // Wait for 8 data bits
        CE_16x = 0; // Disable clock
    endtask

    // Test start high scenario
    task test_start_high();
        // Simulate start bit detection
        RxD = 1; // No start bit
        #(CLK_PERIOD);
        if (RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be low in start_high scenario"); end

        // Ensure RxWait is high
        if (!RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high in start_high scenario"); end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Write Enable not asserted for valid data reception."); end
        end

        if (RD !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Received data mismatch. Expected: %b, Got: %b", expected_data, RD); end
        end

        if (RxError !== expected_error) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error signal mismatch. Expected: %b, Got: %b", expected_error, RxError); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Parity disabled test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Odd mode test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Even mode test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode zero test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode one test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Parity error test failed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] No parity error test failed"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError = %0d, got %0d", expected_error, RxError); end
            end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError = 1 for invalid stop bit, got %0d", RxError); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;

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

        // Test case 2: Parity error
        send_data(8'b10101011, 0); // Send data with incorrect parity
        check_parity_error();

        // Test case 3: Framing error (wrong stop bit)
        send_data(8'b10101010, 1); // Send data with correct parity but wrong stop bit
        check_framing_error();

        // Test case 4: Valid data reception after error recovery
        send_data(8'b11001100, 0); // Send valid data after error
        check_no_error();

        // End of tests
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected no error but RxError is asserted."); end
        end
    endtask

    // Check for parity error
    task check_parity_error();
        #(CLK_PERIOD);
        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected parity error but RxError is not asserted."); end
        end
    endtask

    // Check for framing error
    task check_framing_error();
        #(CLK_PERIOD);
        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected framing error but RxError is not asserted."); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_RECEIVE_TIMING u_REQ_RECEIVE_TIMING();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_STOP_BITS u_REQ_STOP_BITS();
    tb_REQ_ERROR_RECOVERY u_REQ_ERROR_RECOVERY();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RECEIVE_TIMING.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_ERROR_RECOVERY.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
