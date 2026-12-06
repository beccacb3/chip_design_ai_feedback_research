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
        Len = 0; // Default to 7 bits
        NumStop = 0; // Default to 1 stop bit
        ParEn = 0; // Default to no parity
        Par = 2'b00; // Default parity type
        RxD = 1; // Idle state for RxD

        // Assert reset
        @(posedge Clk);
        Rst = 1;

        // Check reset state
        @(posedge Clk);
        if (RD !== 9'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD should be 0 after reset"); end
        if (WE_RHR !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR should be 0 after reset"); end
        if (RxWait !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait should be 1 after reset"); end
        if (RxIdle !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle should be 1 after reset"); end
        if (RxStart !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart should be 0 after reset"); end
        if (RxShift !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift should be 0 after reset"); end
        if (RxParity !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity should be 0 after reset"); end
        if (RxStop !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop should be 0 after reset"); end
        if (RxError !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError should be 0 after reset"); end

        // Release reset
        @(posedge Clk);
        Rst = 0;

        // Check state after reset is released
        @(posedge Clk);
        if (RD !== 9'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD should still be 0 after reset released"); end
        if (WE_RHR !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR should still be 0 after reset released"); end
        if (RxWait !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait should still be 1 after reset released"); end
        if (RxIdle !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle should still be 1 after reset released"); end
        if (RxStart !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart should still be 0 after reset released"); end
        if (RxShift !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift should still be 0 after reset released"); end
        if (RxParity !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity should still be 0 after reset released"); end
        if (RxStop !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop should still be 0 after reset released"); end
        if (RxError !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError should still be 0 after reset released"); end

        // If all checks pass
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
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test case 1: Sampling enabled
        CE_16x = 1;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Check if FSM is enabled and sampling is happening
        if (!RxIdle) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should be idle after reset."); end
        
        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Start bit not detected."); end

        // Simulate receiving data bits (e.g., '10101010' for 8 bits)
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Simulate receiving stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Stop bit not detected."); end

        // Check if data is written
        if (!WE_RHR) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Write enable not asserted after reception."); end

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Check if FSM is not advancing
        if (RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should not detect start bit when sampling is disabled."); end

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 10); // Wait for some cycles

        // Simulate receiving a start bit again
        RxD = 0; // Start bit
        #(CE_16x_PERIOD);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Start bit not detected."); end

        // Simulate receiving data bits
        for (int i = 0; i < 8; i++) begin
            RxD = i % 2; // Alternating bits
            #(CE_16x_PERIOD);
        end

        // Check terminal count
        if (RxShift) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM should not be in shift state after terminal count."); end

        // Simulate receiving stop bit
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Stop bit not detected."); end

        // Final checks
        if (RxError) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected reception error."); end

        // All tests passed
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

        // Test scenarios
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();

        // End simulation
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test waiting_high scenario
    task test_waiting_high();
        // Wait for a start bit while RxD is high
        @(posedge Clk);
        if (!RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be high during waiting_high."); end
    endtask

    // Test idle_low scenario
    task test_idle_low();
        // Simulate idle low condition
        @(posedge Clk);
        RxD = 0; // Start bit detected
        @(posedge Clk);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during idle_low."); end
        RxD = 1; // Return to idle
    endtask

    // Test start_low scenario
    task test_start_low();
        // Simulate start bit detection
        @(posedge Clk);
        RxD = 0; // Start bit
        @(posedge Clk);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during start_low."); end
        RxD = 1; // End of start bit
    endtask

    // Test start_high scenario
    task test_start_high();
        // Simulate start bit followed by high
        @(posedge Clk);
        RxD = 0; // Start bit
        @(posedge Clk);
        if (!RxStart) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxStart to be high during start_high."); end
        @(posedge Clk);
        RxD = 1; // End of start bit
        @(posedge Clk);
        if (RxWait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Expected RxWait to be low after start_high."); end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_STOP = 1;    // Stop bit for RxD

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
        Len = 0; // Start with 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = RXD_IDLE;

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        test_length_zero();
        test_length_one();

        // End simulation
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test 7-bit data reception
    task test_length_zero();
        // Test receiving 7 bits: 0b1010101
        Len = 0; // 7 bits
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD) RxD = RXD_START; // Start bit
        #(CLK_PERIOD) RxD = 1; // Bit 0
        #(CLK_PERIOD) RxD = 0; // Bit 1
        #(CLK_PERIOD) RxD = 1; // Bit 2
        #(CLK_PERIOD) RxD = 0; // Bit 3
        #(CLK_PERIOD) RxD = 1; // Bit 4
        #(CLK_PERIOD) RxD = 0; // Bit 5
        #(CLK_PERIOD) RxD = 1; // Bit 6
        #(CLK_PERIOD) RxD = RXD_STOP; // Stop bit

        // Wait for data to be processed
        #(CLK_PERIOD);
        if (RD !== 9'b101010100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Expected RD = 9'b101010100, got RD = %b", RD); end
        end
        if (!WE_RHR) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR should be asserted."); end
        end
    endtask

    // Task to test 8-bit data reception
    task test_length_one();
        // Test receiving 8 bits: 0b11001100
        Len = 1; // 8 bits
        CE_16x = 1; // Enable clock
        #(CLK_PERIOD) RxD = RXD_START; // Start bit
        #(CLK_PERIOD) RxD = 0; // Bit 0
        #(CLK_PERIOD) RxD = 1; // Bit 1
        #(CLK_PERIOD) RxD = 1; // Bit 2
        #(CLK_PERIOD) RxD = 0; // Bit 3
        #(CLK_PERIOD) RxD = 0; // Bit 4
        #(CLK_PERIOD) RxD = 1; // Bit 5
        #(CLK_PERIOD) RxD = 1; // Bit 6
        #(CLK_PERIOD) RxD = 0; // Bit 7
        #(CLK_PERIOD) RxD = RXD_STOP; // Stop bit

        // Wait for data to be processed
        #(CLK_PERIOD);
        if (RD !== 9'b110011000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Expected RD = 9'b110011000, got RD = %b", RD); end
        end
        if (!WE_RHR) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR should be asserted."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_TESTS = 6;   // Number of tests to run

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
        if (RD !== 9'b000000001) // Expecting 1 (0x01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Parity disabled test failed"); end
    endtask

    task test_odd_mode();
        // Test case: Odd parity
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1; // Parity bit (1 for odd)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RD !== 9'b000000001) // Expecting 1 (0x01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Odd mode test failed"); end
    endtask

    task test_even_mode();
        // Test case: Even parity
        ParEn = 1;
        Par = 2'b01; // Even parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 0; // Parity bit (0 for even)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RD !== 9'b000000001) // Expecting 1 (0x01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Even mode test failed"); end
    endtask

    task test_stick_mode_zero();
        // Test case: Stick parity zero
        ParEn = 1;
        Par = 2'b10; // Stick parity zero
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 0; // Parity bit (0 for stick)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RD !== 9'b000000001) // Expecting 1 (0x01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode zero test failed"); end
    endtask

    task test_stick_mode_one();
        // Test case: Stick parity one
        ParEn = 1;
        Par = 2'b11; // Stick parity one
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1; // Parity bit (1 for stick)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check output
        if (RD !== 9'b000000001) // Expecting 1 (0x01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode one test failed"); end
    endtask

    task test_parity_error();
        // Test case: Parity error
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 0; // Incorrect parity bit (0 instead of 1)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check for error
        if (!RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Parity error test failed"); end
    endtask

    task test_parity_no_error();
        // Test case: No parity error
        ParEn = 1;
        Par = 2'b00; // Odd parity
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1;
        #(CLK_PERIOD);
        RxD = 0;
        #(CLK_PERIOD);
        RxD = 1; // Correct parity bit (1)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit
        #(CLK_PERIOD);

        // Check for no error
        if (RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] No parity error test failed"); end
    endtask

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
    reg __req_done = 1'b0;

    // Parameters for the testbench
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_TESTS = 6;   // Number of tests to run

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
        ParEn = 0; // No parity
        Par = 2'b00; // Not used
        RxD = 1; // Idle state

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        test_one_stop_mode();
        test_two_stop_mode();
        test_first_stop_state();
        test_second_stop_state();
        test_valid_stop();
        test_invalid_stop();

        // If all tests pass
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test one stop bit mode
    task test_one_stop_mode();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD);
        
        // Check outputs
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit not detected"); end
    endtask

    // Task to test two stop bit mode
    task test_two_stop_mode();
        // Configure for two stop bits
        NumStop = 1; // Two stop bits
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CLK_PERIOD);
        RxD = 1; // Second stop bit
        #(CLK_PERIOD);
        
        // Check outputs
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits not detected"); end
    endtask

    // Task to test first stop state
    task test_first_stop_state();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD);
        
        // Check first stop state
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] First stop state not detected"); end
    endtask

    // Task to test second stop state
    task test_second_stop_state();
        // Configure for two stop bits
        NumStop = 1; // Two stop bits
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // First stop bit
        #(CLK_PERIOD);
        RxD = 1; // Second stop bit
        #(CLK_PERIOD);
        
        // Check second stop state
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop state not detected"); end
    endtask

    // Task to test valid stop
    task test_valid_stop();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 1; // Stop bit
        #(CLK_PERIOD);
        
        // Check valid stop
        if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit not detected"); end
    endtask

    // Task to test invalid stop
    task test_invalid_stop();
        // Configure for one stop bit
        NumStop = 0; // One stop bit
        #(CLK_PERIOD);
        
        // Simulate receiving a frame: Start bit, 8 data bits, invalid stop bit
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = i[0]; // Data bits
            #(CLK_PERIOD);
        end
        RxD = 0; // Invalid stop bit (should be 1)
        #(CLK_PERIOD);
        
        // Check for error
        if (!RxError) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit not detected"); end
    endtask

endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_DATA_8 = 8'b10101010; // Example data for 8 bits
    localparam RXD_DATA_7 = 7'b1010101;  // Example data for 7 bits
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RD to be %b, got %b", {1'b0, RXD_DATA_8}, RD); end
        end
        if (!WE_RHR) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should be asserted"); end
        end

        // Test case 2: Reception with parity error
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

        // Check for error indication
        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for parity error"); end
        end

        // Check state recovery
        if (!RxWait) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxWait to be asserted after error"); end
        end

        // Test case 3: Reception with framing error
        CE_16x = 1;
        RxD = RXD_START; // Start bit
        #(CLK_PERIOD);
        for (int i = 0; i < 8; i++) begin
            RxD = RXD_DATA_8[i]; // Send data bits
            #(CLK_PERIOD);
        end
        RxD = RXD_PARITY_ODD; // Send correct parity bit
        #(CLK_PERIOD);
        RxD = 1'b1; // Incorrect stop bit
        #(CLK_PERIOD);

        // Check for error indication
        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for framing error"); end
        end

        // Check state recovery
        if (!RxWait) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxWait to be asserted after error"); end
        end

        // End of tests
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_OUTPUT =====
module tb_REQ_RECEIVE_OUTPUT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_TESTS = 5;   // Number of tests to run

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test tasks
    task test_output_enabled();
        // Test case: Output enabled
        CE_16x = 1; // Enable clock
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

        // Check output
        #(CLK_PERIOD);
        if (WE_RHR !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output not enabled"); end
        if (RD !== 9'b000000001) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data"); end
    endtask

    task test_output_disabled();
        // Test case: Output disabled
        CE_16x = 0; // Disable clock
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

        // Check output
        #(CLK_PERIOD);
        if (WE_RHR !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output should be disabled"); end
    endtask

    task test_valid_output_zero();
        // Test case: Valid output zero
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 0; // Data bit 0
        #(CLK_PERIOD);
        RxD = 1; // Data bit 1
        #(CLK_PERIOD);
        RxD = 1; // Data bit 2
        #(CLK_PERIOD);
        RxD = 1; // Data bit 3
        #(CLK_PERIOD);
        RxD = 1; // Data bit 4
        #(CLK_PERIOD);
        RxD = 1; // Data bit 5
        #(CLK_PERIOD);
        RxD = 1; // Data bit 6
        #(CLK_PERIOD);
        RxD = 1; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Stop bit

        // Check output
        #(CLK_PERIOD);
        if (RD !== 9'b000000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data for zero"); end
    endtask

    task test_valid_output_nonzero();
        // Test case: Valid output non-zero
        CE_16x = 1; // Enable clock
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

        // Check output
        #(CLK_PERIOD);
        if (RD !== 9'b000000001) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Incorrect output data for non-zero"); end
    endtask

    task test_error_output_enabled();
        // Test case: Error output enabled
        CE_16x = 1; // Enable clock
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
        RxD = 0; // Invalid stop bit

        // Check output
        #(CLK_PERIOD);
        if (RxError !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error not detected"); end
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
    tb_REQ_RECEIVE_OUTPUT u_REQ_RECEIVE_OUTPUT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RECEIVE_TIMING.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_ERROR_RECOVERY.__req_done && u_REQ_RECEIVE_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
