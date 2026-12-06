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
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;

        // Test reset behavior
        reset_asserted();
        reset_released();
        
        // End simulation
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to assert reset
    task reset_asserted;
        begin
            // Assert reset
            Rst = 1;
            #(CLK_PERIOD); // Wait one clock cycle

            // Check DUT outputs after reset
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
        end
    endtask

    // Task to release reset
    task reset_released;
        begin
            // Release reset
            Rst = 0;
            #(CLK_PERIOD); // Wait one clock cycle

            // Check DUT outputs after reset is released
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
        end
    endtask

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
        #(CE_16x_PERIOD * 2); // Wait for two CE_16x cycles

        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD); // Wait for one CE_16x cycle
        RxD = 1; // Data bit 0
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 1
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 2
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 3
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 4
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 5
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 6
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 7
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Check if WE_RHR is asserted
        if (!WE_RHR) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after receiving data."); end

        // Check received data
        if (RD !== 9'b000000001) // Expected data for this test
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received data mismatch."); end

        // Test case 2: Sampling disabled
        CE_16x = 0;
        #(CLK_PERIOD); // Wait for a clock cycle

        // Simulate receiving a start bit
        RxD = 0; // Start bit
        #(CE_16x_PERIOD); // Wait for one CE_16x cycle
        RxD = 1; // Data bit 0
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 1
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 2
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 3
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 4
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 5
        #(CE_16x_PERIOD);
        RxD = 1; // Data bit 6
        #(CE_16x_PERIOD);
        RxD = 0; // Data bit 7
        #(CE_16x_PERIOD);
        RxD = 1; // Stop bit
        #(CE_16x_PERIOD);

        // Check if WE_RHR is not asserted
        if (WE_RHR) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR asserted when sampling is disabled."); end

        // Test case 3: Terminal count
        CE_16x = 1;
        #(CE_16x_PERIOD * 8); // Wait for 8 CE_16x cycles

        // Check if the FSM has advanced
        if (!RxShift) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance to RxShift state after terminal count."); end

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
        // Wait for a start bit (RxD should be high)
        #(CLK_PERIOD * 10);
        if (RxWait !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] waiting_high: RxWait should be high."); end
        end
    endtask

    // Test idle_low scenario
    task test_idle_low();
        // Simulate idle low condition
        RxD = 0; // Start bit detected
        #(CLK_PERIOD * 2);
        if (RxIdle !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] idle_low: RxIdle should be low."); end
        end
    endtask

    // Test start_low scenario
    task test_start_low();
        // Simulate start bit detection
        RxD = 0; // Start bit
        #(CLK_PERIOD * 2);
        if (RxStart !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_low: RxStart should be high."); end
        end
    endtask

    // Test start_high scenario
    task test_start_high();
        // Simulate end of start bit
        RxD = 1; // Back to idle
        #(CLK_PERIOD * 2);
        if (RxStart !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start_high: RxStart should be low."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;     // Idle state for RxD
    localparam RXD_START = 0;    // Start bit for RxD
    localparam RXD_DATA_7 = 8'b0000000; // 7-bit data (0)
    localparam RXD_DATA_8 = 8'b00000001; // 8-bit data (1)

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
        Len = 0; // Start with 7-bit mode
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
        Len = 1; // Switch to 8-bit mode
        test_data_reception(1, RXD_DATA_8, 1);

        // End simulation
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test data reception
    task test_data_reception(input bit expected_data, input bit [7:0] data, input bit last_bit);
        integer i;
        // Start bit
        RxD = RXD_START;
        CE_16x = 1; // Enable clock for sampling
        #(CLK_PERIOD); // Wait for a clock cycle

        // Send data bits
        for (i = 0; i < (Len ? 8 : 7); i++) begin
            RxD = data[i]; // Send each bit
            #(CLK_PERIOD); // Wait for a clock cycle
        end

        // Stop bit(s)
        RxD = RXD_IDLE; // Send stop bit
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check output
        if (WE_RHR !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR not asserted for data reception."); end
        end

        if (RD[7:0] !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Received data mismatch. Expected: %b, Got: %b", data, RD[7:0]); end
        end

        // Reset for next test
        Rst = 1;
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;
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
        if (RD !== 9'b000000001) // Expecting 0x01
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Parity disabled test failed"); end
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
        if (RD !== 9'b000000001) // Expecting 0x01
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Odd mode test failed"); end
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
        if (RD !== 9'b000000001) // Expecting 0x01
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Even mode test failed"); end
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
        if (RD !== 9'b000000001) // Expecting 0x01
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode zero test failed"); end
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
        if (RD !== 9'b000000001) // Expecting 0x01
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Stick mode one test failed"); end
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
        RxD = 1; // Parity bit (should be odd, but set to even)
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

        // Check for no error
        if (RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] No parity error test failed"); end
    endtask

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam NUM_STOP_BITS_ONE = 1'b0; // One stop bit
    localparam NUM_STOP_BITS_TWO = 1'b1; // Two stop bits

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

    // Reset and stimulus generation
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
        #(CLK_PERIOD) Rst = 1;

        // Test scenarios for stop bits
        test_one_stop_bit();
        test_two_stop_bits();
        
        // End simulation
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test one stop bit
    task test_one_stop_bit();
        begin
            NumStop = NUM_STOP_BITS_ONE; // Set to one stop bit
            CE_16x = 1; // Enable clock

            // Simulate receiving a frame: Start bit, 8 data bits, 1 stop bit
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            RxD = 1; // Data bit 0
            #(CLK_PERIOD);
            RxD = 0; // Data bit 1
            #(CLK_PERIOD);
            RxD = 1; // Data bit 2
            #(CLK_PERIOD);
            RxD = 0; // Data bit 3
            #(CLK_PERIOD);
            RxD = 1; // Data bit 4
            #(CLK_PERIOD);
            RxD = 0; // Data bit 5
            #(CLK_PERIOD);
            RxD = 1; // Data bit 6
            #(CLK_PERIOD);
            RxD = 0; // Data bit 7
            #(CLK_PERIOD);
            RxD = 1; // Stop bit

            // Wait for the DUT to process
            #(CLK_PERIOD);
            if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop to be high for one stop bit."); end
            if (RxError) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Unexpected RxError for one stop bit."); end
        end
    endtask

    // Task to test two stop bits
    task test_two_stop_bits();
        begin
            NumStop = NUM_STOP_BITS_TWO; // Set to two stop bits
            CE_16x = 1; // Enable clock

            // Simulate receiving a frame: Start bit, 8 data bits, 2 stop bits
            RxD = 0; // Start bit
            #(CLK_PERIOD);
            RxD = 1; // Data bit 0
            #(CLK_PERIOD);
            RxD = 0; // Data bit 1
            #(CLK_PERIOD);
            RxD = 1; // Data bit 2
            #(CLK_PERIOD);
            RxD = 0; // Data bit 3
            #(CLK_PERIOD);
            RxD = 1; // Data bit 4
            #(CLK_PERIOD);
            RxD = 0; // Data bit 5
            #(CLK_PERIOD);
            RxD = 1; // Data bit 6
            #(CLK_PERIOD);
            RxD = 0; // Data bit 7
            #(CLK_PERIOD);
            RxD = 1; // Stop bit 1
            #(CLK_PERIOD);
            RxD = 1; // Stop bit 2

            // Wait for the DUT to process
            #(CLK_PERIOD);
            if (!RxStop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop to be high for two stop bits."); end
            if (RxError) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Unexpected RxError for two stop bits."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // Clock period in ns
    localparam RXD_IDLE = 1;    // Idle state for RxD
    localparam RXD_START = 0;   // Start bit for RxD
    localparam RXD_DATA_8 = 8'b10101010; // Example 8-bit data
    localparam RXD_DATA_7 = 7'b1010101;  // Example 7-bit data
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for framing error"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Expected RxError to be asserted for parity error"); end
        end

        // Check recovery to waiting state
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

        // End simulation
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
        RxD = 0; // Data bit 1
        #(CLK_PERIOD);
        RxD = 1; // Data bit 2
        #(CLK_PERIOD);
        RxD = 0; // Data bit 3
        #(CLK_PERIOD);
        RxD = 1; // Data bit 4
        #(CLK_PERIOD);
        RxD = 0; // Data bit 5
        #(CLK_PERIOD);
        RxD = 1; // Data bit 6
        #(CLK_PERIOD);
        RxD = 0; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Stop bit

        // Wait for WE_RHR to be asserted
        #(CLK_PERIOD);
        if (!WE_RHR) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output not enabled when data received"); end
    endtask

    task test_output_disabled();
        // Test case: Output disabled
        CE_16x = 0; // Disable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bit 0
        #(CLK_PERIOD);
        RxD = 0; // Data bit 1
        #(CLK_PERIOD);
        RxD = 1; // Data bit 2
        #(CLK_PERIOD);
        RxD = 0; // Data bit 3
        #(CLK_PERIOD);
        RxD = 1; // Data bit 4
        #(CLK_PERIOD);
        RxD = 0; // Data bit 5
        #(CLK_PERIOD);
        RxD = 1; // Data bit 6
        #(CLK_PERIOD);
        RxD = 0; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Stop bit

        // Wait for WE_RHR to be asserted
        #(CLK_PERIOD);
        if (WE_RHR) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Output enabled when it should be disabled"); end
    endtask

    task test_valid_output_zero();
        // Test case: Valid output zero
        CE_16x = 1; // Enable clock
        RxD = 0; // Start bit
        #(CLK_PERIOD);
        RxD = 1; // Data bits (all zeros)
        #(CLK_PERIOD);
        RxD = 1; // Stop bit

        // Wait for WE_RHR to be asserted
        #(CLK_PERIOD);
        if (RD !== 9'b000000000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RD to be zero"); end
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
        RxD = 1; // Data bit 4
        #(CLK_PERIOD);
        RxD = 0; // Data bit 5
        #(CLK_PERIOD);
        RxD = 1; // Data bit 6
        #(CLK_PERIOD);
        RxD = 0; // Data bit 7
        #(CLK_PERIOD);
        RxD = 1; // Stop bit

        // Wait for WE_RHR to be asserted
        #(CLK_PERIOD);
        if (RD !== 9'b000000001) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RD to be non-zero"); end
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
        RxD = 1; // Data bit 2 (error scenario)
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

        // Wait for WE_RHR to be asserted
        #(CLK_PERIOD);
        if (!RxError) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected RxError to be asserted for error scenario"); end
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
