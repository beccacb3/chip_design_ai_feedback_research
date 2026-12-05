`timescale 1ns/1ps

// ===== Requirement Group: REQ_RECEIVE_TIMING =====
module tb_REQ_RECEIVE_TIMING;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    localparam BITS_PER_SAMPLE = 16; // 16x oversampling
    
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle === 1);
            #1;
        end
    endtask
    
    // Task to send one bit with proper 16x timing
    task send_bit;
        input bit_value;
        integer i;
        begin
            RxD = bit_value;
            for (i = 0; i < BITS_PER_SAMPLE; i = i + 1) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
        end
    endtask
    
    // Task to send a start bit
    task send_start_bit;
        begin
            send_bit(0);
        end
    endtask
    
    // Task to send data bits
    task send_data_bits;
        input [7:0] data;
        input integer num_bits;
        integer i;
        begin
            for (i = 0; i < num_bits; i = i + 1) begin
                send_bit(data[i]);
            end
        end
    endtask
    
    // Task to send stop bits
    task send_stop_bits;
        input integer num_stops;
        integer i;
        begin
            for (i = 0; i < num_stops; i = i + 1) begin
                send_bit(1);
            end
        end
    endtask
    
    // Test 1: Sampling enabled - CE_16x active
    task test_sampling_enabled;
        begin
            $display("  Test: sampling_enabled");
            reset_dut;
            wait_idle;
            
            // Enable CE_16x and send start bit
            CE_16x = 1;
            send_start_bit;
            
            // Check that FSM advances to start state
            #1;
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter start state with CE_16x enabled"); end
            end
            
            // Send 8 data bits (0x55)
            send_data_bits(8'h55, 8);
            
            // Send stop bit
            send_stop_bits(1);
            
            // Check WE_RHR is asserted
            #1;
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after valid frame with CE_16x enabled"); end
            end
            
            // Check received data
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data received: expected 0x55, got 0x%02h", RD[7:0]); end
            end
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected error with valid frame"); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: sampling_enabled");
        end
    endtask
    
    // Test 2: Sampling disabled - CE_16x inactive
    task test_sampling_disabled;
        begin
            $display("  Test: sampling_disabled");
            reset_dut;
            wait_idle;
            
            // Keep CE_16x disabled and send start bit
            CE_16x = 0;
            RxD = 0;
            #(CLK_PERIOD * BITS_PER_SAMPLE);
            
            // FSM should not advance
            #1;
            if (RxStart !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x enabled"); end
            end
            
            // FSM should still be in idle
            if (RxIdle !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM left idle state without CE_16x enabled"); end
            end
            
            // Now enable CE_16x and verify FSM can still work
            RxD = 1;
            #(CLK_PERIOD);
            CE_16x = 1;
            send_start_bit;
            #1;
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not respond to start bit after CE_16x enabled"); end
            end
            
            // Complete the frame
            send_data_bits(8'h55, 8);
            send_stop_bits(1);
            #1;
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after enabling CE_16x"); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: sampling_disabled");
        end
    endtask
    
    // Test 3: Terminal count - bit counter reaches expected value
    task test_terminal_count;
        begin
            $display("  Test: terminal_count");
            reset_dut;
            wait_idle;
            
            // Enable CE_16x and send start bit
            CE_16x = 1;
            send_start_bit;
            #1;
            
            // Send 8 data bits
            send_data_bits(8'hA5, 8);
            
            // Check that after 8 data bits, FSM moves to parity/stop state
            #1;
            if (RxShift !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not exit shift state after 8 data bits"); end
            end
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after terminal count reached"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data after terminal count: expected 0xA5, got 0x%02h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: terminal_count");
        end
    endtask
    
    // Test 4: FSM enabled - state transitions occur correctly
    task test_fsm_enabled;
        begin
            $display("  Test: fsm_enabled");
            reset_dut;
            wait_idle;
            
            // Enable CE_16x
            CE_16x = 1;
            
            // Test 7-bit data mode
            Len = 0;
            send_start_bit;
            #1;
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in start state for 7-bit mode"); end
            end
            
            // Send 7 data bits
            send_data_bits(8'h55, 7);
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7-bit mode"); end
            end
            
            // Check data (should be 0x55 in lower 7 bits)
            if (RD[6:0] !== 7'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect 7-bit data: expected 0x55, got 0x%02h", RD[6:0]); end
            end
            
            // Test 8-bit mode
            Len = 1;
            send_start_bit;
            #1;
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in start state for 8-bit mode"); end
            end
            
            // Send 8 data bits
            send_data_bits(8'hA5, 8);
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 8-bit mode"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect 8-bit data: expected 0xA5, got 0x%02h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: fsm_enabled");
        end
    endtask
    
    // Test 5: Two stop bits mode
    task test_two_stop_bits;
        begin
            $display("  Test: two_stop_bits");
            reset_dut;
            wait_idle;
            
            // Configure for 2 stop bits
            NumStop = 1;
            CE_16x = 1;
            
            // Send start bit
            send_start_bit;
            #1;
            
            // Send 8 data bits
            send_data_bits(8'h3C, 8);
            
            // Send 2 stop bits
            send_stop_bits(2);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with 2 stop bits"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'h3C) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data with 2 stop bits: expected 0x3C, got 0x%02h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: two_stop_bits");
        end
    endtask
    
    // Test 6: Parity enabled
    task test_parity_enabled;
        begin
            $display("  Test: parity_enabled");
            reset_dut;
            wait_idle;
            
            // Configure for even parity
            ParEn = 1;
            Par = 2'b01; // even parity
            CE_16x = 1;
            
            // Send start bit
            send_start_bit;
            #1;
            
            // Send 8 data bits (0x55 has 4 ones, even parity bit should be 0)
            send_data_bits(8'h55, 8);
            
            // Send parity bit (0 for even parity with 4 ones)
            send_bit(0);
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with parity enabled"); end
            end
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected parity error with correct parity"); end
            end
            
            // Test with wrong parity
            reset_dut;
            wait_idle;
            ParEn = 1;
            Par = 2'b01; // even parity
            CE_16x = 1;
            
            send_start_bit;
            #1;
            send_data_bits(8'h55, 8);
            
            // Send wrong parity bit (1 instead of 0)
            send_bit(1);
            
            send_stop_bits(1);
            #1;
            
            // Check error
            if (RxError !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error not detected"); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: parity_enabled");
        end
    endtask
    
    // Test 7: Framing error detection
    task test_framing_error;
        begin
            $display("  Test: framing_error");
            reset_dut;
            wait_idle;
            
            CE_16x = 1;
            
            // Send start bit
            send_start_bit;
            #1;
            
            // Send 8 data bits
            send_data_bits(8'h55, 8);
            
            // Send stop bit as 0 (framing error)
            send_bit(0);
            #1;
            
            // Check error
            if (RxError !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Framing error not detected"); end
            end
            
            test_count = test_count + 1;
            $display("    PASS: framing_error");
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        $display("Starting REQ_RECEIVE_TIMING tests...");
        
        // Run all tests
        test_sampling_enabled;
        test_sampling_disabled;
        test_terminal_count;
        test_fsm_enabled;
        test_two_stop_bits;
        test_parity_enabled;
        test_framing_error;
        
        // Summary
        $display("Completed %0d tests", test_count);
        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
    logic [1:0] Par;
    logic RxD;
    logic [8:0] RD;
    logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset with RxD high
    task apply_reset();
        Rst = 1;
        RxD = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for idle state with timeout
    task wait_idle();
        integer timeout;
        timeout = 0;
        while (RxIdle !== 1) begin
            @(posedge Clk);
            #1;
            timeout++;
            if (timeout > 100) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Timeout waiting for idle state"); end
        end
        #1;
    endtask
    
    // Task to check state outputs
    task check_state(input string scenario, input logic exp_idle, input logic exp_wait, 
                     input logic exp_start, input logic exp_shift, input logic exp_parity,
                     input logic exp_stop, input logic exp_error);
        if (RxIdle !== exp_idle) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %0b got %0b", scenario, exp_idle, RxIdle); end
        if (RxWait !== exp_wait) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %0b got %0b", scenario, exp_wait, RxWait); end
        if (RxStart !== exp_start) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %0b got %0b", scenario, exp_start, RxStart); end
        if (RxShift !== exp_shift) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %0b got %0b", scenario, exp_shift, RxShift); end
        if (RxParity !== exp_parity) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %0b got %0b", scenario, exp_parity, RxParity); end
        if (RxStop !== exp_stop) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %0b got %0b", scenario, exp_stop, RxStop); end
        if (RxError !== exp_error) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %0b got %0b", scenario, exp_error, RxError); end
    endtask
    
    // Task to simulate one CE_16x pulse
    task pulse_ce();
        @(negedge Clk);
        CE_16x = 1;
        @(posedge Clk);
        #1;
        CE_16x = 0;
        @(negedge Clk);
    endtask
    
    // Test 1: waiting_high - RxD high, should stay in idle/wait state
    task test_waiting_high();
        $display("Running test: waiting_high");
        apply_reset();
        wait_idle();
        
        // Set RxD high and pulse CE_16x
        RxD = 1;
        pulse_ce();
        check_state("waiting_high", 1, 1, 0, 0, 0, 0, 0);
        
        // Multiple CE pulses should not change state
        repeat(3) pulse_ce();
        check_state("waiting_high", 1, 1, 0, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 2: idle_low - RxD low but not yet sampled at CE_16x
    task test_idle_low();
        $display("Running test: idle_low");
        apply_reset();
        wait_idle();
        
        // Set RxD low but don't pulse CE_16x yet
        RxD = 0;
        #1;
        check_state("idle_low", 1, 1, 0, 0, 0, 0, 0);
        
        // Pulse CE_16x - should detect start bit
        pulse_ce();
        // After start bit detection, should be in start state
        check_state("idle_low", 0, 0, 1, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 3: start_low - Start bit detected, RxD low
    task test_start_low();
        $display("Running test: start_low");
        apply_reset();
        wait_idle();
        
        // Detect start bit
        RxD = 0;
        pulse_ce();
        check_state("start_low", 0, 0, 1, 0, 0, 0, 0);
        
        // Stay in start state with RxD low
        pulse_ce();
        check_state("start_low", 0, 0, 1, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 4: start_high - Start bit detected but RxD goes high (invalid)
    task test_start_high();
        $display("Running test: start_high");
        apply_reset();
        wait_idle();
        
        // Detect start bit
        RxD = 0;
        pulse_ce();
        check_state("start_low", 0, 0, 1, 0, 0, 0, 0);
        
        // RxD goes high during start state
        RxD = 1;
        pulse_ce();
        // Should return to idle/wait state
        check_state("start_high", 1, 1, 0, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 5: Start bit detection with different configurations
    task test_start_configs();
        $display("Running test: start_configs");
        
        // Test with 8-bit data
        apply_reset();
        Len = 1;
        wait_idle();
        RxD = 0;
        pulse_ce();
        check_state("start_8bit", 0, 0, 1, 0, 0, 0, 0);
        
        // Test with parity enabled
        apply_reset();
        ParEn = 1;
        Par = 2'b00;
        wait_idle();
        RxD = 0;
        pulse_ce();
        check_state("start_parity", 0, 0, 1, 0, 0, 0, 0);
        
        // Test with two stop bits
        apply_reset();
        NumStop = 1;
        wait_idle();
        RxD = 0;
        pulse_ce();
        check_state("start_2stop", 0, 0, 1, 0, 0, 0, 0);
        
        test_count++;
    endtask
    
    // Test 6: Start bit detection timing - need multiple CE pulses
    task test_start_timing();
        $display("Running test: start_timing");
        apply_reset();
        wait_idle();
        
        // RxD low but no CE pulse
        RxD = 0;
        #1;
        check_state("start_timing", 1, 1, 0, 0, 0, 0, 0);
        
        // First CE pulse - start bit detected
        pulse_ce();
        check_state("start_timing", 0, 0, 1, 0, 0, 0, 0);
        
        // Second CE pulse - still in start state
        pulse_ce();
        check_state("start_timing", 0, 0, 1, 0, 0, 0, 0);
        
        // Third CE pulse - should transition to shift state
        pulse_ce();
        check_state("start_timing", 0, 0, 0, 1, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 7: Reset behavior
    task test_reset_behavior();
        $display("Running test: reset_behavior");
        Rst = 1;
        RxD = 1;  // Keep RxD high during reset
        CE_16x = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        wait_idle();  // Wait for idle state to be reached
        check_state("reset", 1, 1, 0, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Test 8: Start bit detection with CE_16x disabled
    task test_no_ce();
        $display("Running test: no_ce");
        apply_reset();
        wait_idle();
        
        // RxD low but CE_16x never pulses
        RxD = 0;
        repeat(5) @(posedge Clk);
        #1;
        check_state("no_ce", 1, 1, 0, 0, 0, 0, 0);
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        RxD = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Run all tests
        test_reset_behavior();
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();
        test_start_configs();
        test_start_timing();
        test_no_ce();
        
        // All tests passed
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_num = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input len;
        input stop_bits;
        input parity_en;
        input [1:0] parity_type;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        begin
            // Configure DUT
            Len = len;
            NumStop = stop_bits;
            ParEn = parity_en;
            Par = parity_type;
            
            // Calculate number of data bits
            num_data_bits = (len == 0) ? 7 : 8;
            data_bits = data;
            
            // Calculate parity if enabled
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^data_bits[6:0]; // odd
                    2'b01: parity_bit = ~(^data_bits[6:0]); // even
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
            end
            
            // Enable CE_16x for frame reception
            @(posedge Clk);
            #1;
            CE_16x = 1;
            
            // Send start bit
            @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits LSB first
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            num_stop_bits = (stop_bits == 0) ? 1 : 2;
            for (i = 0; i < num_stop_bits; i = i + 1) begin
                RxD = 1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Wait for WE_RHR
            wait(WE_RHR == 1);
            #1;
            
            // Disable CE_16x after frame complete
            CE_16x = 0;
        end
    endtask
    
    // Task to check received data
    task check_data;
        input [7:0] expected_data;
        input len;
        input [8:0] expected_RD;
        begin
            // Check RD output
            if (RD !== expected_RD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: RD mismatch. Expected %h, got %h", test_num, expected_RD, RD); end
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: WE_RHR not asserted", test_num); end
            end
            
            // Check data bits in RD
            if (len == 0) begin
                // 7-bit mode: check bits [6:0]
                if (RD[6:0] !== expected_data[6:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: 7-bit data mismatch. Expected %h, got %h", test_num, expected_data[6:0], RD[6:0]); end
                end
            end else begin
                // 8-bit mode: check bits [7:0]
                if (RD[7:0] !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: 8-bit data mismatch. Expected %h, got %h", test_num, expected_data, RD[7:0]); end
                end
            end
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle == 1);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: length_zero - 7-bit mode, receive 0x00
        test_num = 1;
        $display("Test %0d: 7-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 2: length_one - 8-bit mode, receive 0x00
        test_num = 2;
        $display("Test %0d: 8-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 3: receive_zero - 7-bit mode, receive 0x00
        test_num = 3;
        $display("Test %0d: 7-bit mode, receive 0x00 (repeat)", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 4: receive_one - 8-bit mode, receive 0xFF
        test_num = 4;
        $display("Test %0d: 8-bit mode, receive 0xFF", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 5: last_bit_seven - 7-bit mode, receive 0x7F (all ones in 7-bit)
        test_num = 5;
        $display("Test %0d: 7-bit mode, receive 0x7F", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 6: last_bit_eight - 8-bit mode, receive 0x80 (MSB set)
        test_num = 6;
        $display("Test %0d: 8-bit mode, receive 0x80", test_num);
        send_frame(8'h80, 1, 0, 0, 2'b00);
        check_data(8'h80, 1, 9'h080);
        wait_idle();
        
        // Additional edge cases
        // Test 7: 7-bit mode with alternating pattern
        test_num = 7;
        $display("Test %0d: 7-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 0, 0, 0, 2'b00);
        check_data(8'h2A, 0, 9'h02A);
        wait_idle();
        
        // Test 8: 8-bit mode with alternating pattern
        test_num = 8;
        $display("Test %0d: 8-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 1, 0, 0, 2'b00);
        check_data(8'h55, 1, 9'h055);
        wait_idle();
        
        // Test 9: 7-bit mode with 0x01 (LSB set)
        test_num = 9;
        $display("Test %0d: 7-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 0, 0, 0, 2'b00);
        check_data(8'h01, 0, 9'h001);
        wait_idle();
        
        // Test 10: 8-bit mode with 0x01 (LSB set)
        test_num = 10;
        $display("Test %0d: 8-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 1, 0, 0, 2'b00);
        check_data(8'h01, 1, 9'h001);
        wait_idle();
        
        // Test 11: 7-bit mode with 0x40 (MSB of 7-bit set)
        test_num = 11;
        $display("Test %0d: 7-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 12: 8-bit mode with 0x40
        test_num = 12;
        $display("Test %0d: 8-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 1, 0, 0, 2'b00);
        check_data(8'h40, 1, 9'h040);
        wait_idle();
        
        // Test 13: 7-bit mode with 0x3F (all ones except MSB)
        test_num = 13;
        $display("Test %0d: 7-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 0, 0, 0, 2'b00);
        check_data(8'h3F, 0, 9'h03F);
        wait_idle();
        
        // Test 14: 8-bit mode with 0x3F
        test_num = 14;
        $display("Test %0d: 8-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 1, 0, 0, 2'b00);
        check_data(8'h3F, 1, 9'h03F);
        wait_idle();
        
        // Test 15: 7-bit mode with 0x20
        test_num = 15;
        $display("Test %0d: 7-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 16: 8-bit mode with 0x20
        test_num = 16;
        $display("Test %0d: 8-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 1, 0, 0, 2'b00);
        check_data(8'h20, 1, 9'h020);
        wait_idle();
        
        // Test 17: 7-bit mode with 0x10
        test_num = 17;
        $display("Test %0d: 7-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 18: 8-bit mode with 0x10
        test_num = 18;
        $display("Test %0d: 8-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 1, 0, 0, 2'b00);
        check_data(8'h10, 1, 9'h010);
        wait_idle();
        
        // Test 19: 7-bit mode with 0x08
        test_num = 19;
        $display("Test %0d: 7-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 0, 0, 0, 2'b00);
        check_data(8'h08, 0, 9'h008);
        wait_idle();
        
        // Test 20: 8-bit mode with 0x08
        test_num = 20;
        $display("Test %0d: 8-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 1, 0, 0, 2'b00);
        check_data(8'h08, 1, 9'h008);
        wait_idle();
        
        // Test 21: 7-bit mode with 0x04
        test_num = 21;
        $display("Test %0d: 7-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 0, 0, 0, 2'b00);
        check_data(8'h04, 0, 9'h004);
        wait_idle();
        
        // Test 22: 8-bit mode with 0x04
        test_num = 22;
        $display("Test %0d: 8-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 1, 0, 0, 2'b00);
        check_data(8'h04, 1, 9'h004);
        wait_idle();
        
        // Test 23: 7-bit mode with 0x02
        test_num = 23;
        $display("Test %0d: 7-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 0, 0, 0, 2'b00);
        check_data(8'h02, 0, 9'h002);
        wait_idle();
        
        // Test 24: 8-bit mode with 0x02
        test_num = 24;
        $display("Test %0d: 8-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 1, 0, 0, 2'b00);
        check_data(8'h02, 1, 9'h002);
        wait_idle();
        
        // Test 25: 7-bit mode with 0x7F (all ones)
        test_num = 25;
        $display("Test %0d: 7-bit mode, receive 0x7F (all ones)", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 26: 8-bit mode with 0xFF (all ones)
        test_num = 26;
        $display("Test %0d: 8-bit mode, receive 0xFF (all ones)", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 27: 7-bit mode with 0x00 (all zeros)
        test_num = 27;
        $display("Test %0d: 7-bit mode, receive 0x00 (all zeros)", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 28: 8-bit mode with 0x00 (all zeros)
        test_num = 28;
        $display("Test %0d: 8-bit mode, receive 0x00 (all zeros)", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 29: 7-bit mode with 0x55 (alternating)
        test_num = 29;
        $display("Test %0d: 7-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 0, 0, 0, 2'b00);
        check_data(8'h55, 0, 9'h055);
        wait_idle();
        
        // Test 30: 8-bit mode with 0xAA (alternating)
        test_num = 30;
        $display("Test %0d: 8-bit mode, receive 0xAA", test_num);
        send_frame(8'hAA, 1, 0, 0, 2'b00);
        check_data(8'hAA, 1, 9'h0AA);
        wait_idle();
        
        // Test 31: 7-bit mode with 0x2A
        test_num = 31;
        $display("Test %0d: 7-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 0, 0, 0, 2'b00);
        check_data(8'h2A, 0, 9'h02A);
        wait_idle();
        
        // Test 32: 8-bit mode with 0x2A
        test_num = 32;
        $display("Test %0d: 8-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 1, 0, 0, 2'b00);
        check_data(8'h2A, 1, 9'h02A);
        wait_idle();
        
        // Test 33: 7-bit mode with 0x15
        test_num = 33;
        $display("Test %0d: 7-bit mode, receive 0x15", test_num);
        send_frame(8'h15, 0, 0, 0, 2'b00);
        check_data(8'h15, 0, 9'h015);
        wait_idle();
        
        // Test 34: 8-bit mode with 0x15
        test_num = 34;
        $display("Test %0d: 8-bit mode, receive 0x15", test_num);
        send_frame(8'h15, 1, 0, 0, 2'b00);
        check_data(8'h15, 1, 9'h015);
        wait_idle();
        
        // Test 35: 7-bit mode with 0x0A
        test_num = 35;
        $display("Test %0d: 7-bit mode, receive 0x0A", test_num);
        send_frame(8'h0A, 0, 0, 0, 2'b00);
        check_data(8'h0A, 0, 9'h00A);
        wait_idle();
        
        // Test 36: 8-bit mode with 0x0A
        test_num = 36;
        $display("Test %0d: 8-bit mode, receive 0x0A", test_num);
        send_frame(8'h0A, 1, 0, 0, 2'b00);
        check_data(8'h0A, 1, 9'h00A);
        wait_idle();
        
        // Test 37: 7-bit mode with 0x05
        test_num = 37;
        $display("Test %0d: 7-bit mode, receive 0x05", test_num);
        send_frame(8'h05, 0, 0, 0, 2'b00);
        check_data(8'h05, 0, 9'h005);
        wait_idle();
        
        // Test 38: 8-bit mode with 0x05
        test_num = 38;
        $display("Test %0d: 8-bit mode, receive 0x05", test_num);
        send_frame(8'h05, 1, 0, 0, 2'b00);
        check_data(8'h05, 1, 9'h005);
        wait_idle();
        
        // Test 39: 7-bit mode with 0x03
        test_num = 39;
        $display("Test %0d: 7-bit mode, receive 0x03", test_num);
        send_frame(8'h03, 0, 0, 0, 2'b00);
        check_data(8'h03, 0, 9'h003);
        wait_idle();
        
        // Test 40: 8-bit mode with 0x03
        test_num = 40;
        $display("Test %0d: 8-bit mode, receive 0x03", test_num);
        send_frame(8'h03, 1, 0, 0, 2'b00);
        check_data(8'h03, 1, 9'h003);
        wait_idle();
        
        // Test 41: 7-bit mode with 0x06
        test_num = 41;
        $display("Test %0d: 7-bit mode, receive 0x06", test_num);
        send_frame(8'h06, 0, 0, 0, 2'b00);
        check_data(8'h06, 0, 9'h006);
        wait_idle();
        
        // Test 42: 8-bit mode with 0x06
        test_num = 42;
        $display("Test %0d: 8-bit mode, receive 0x06", test_num);
        send_frame(8'h06, 1, 0, 0, 2'b00);
        check_data(8'h06, 1, 9'h006);
        wait_idle();
        
        // Test 43: 7-bit mode with 0x09
        test_num = 43;
        $display("Test %0d: 7-bit mode, receive 0x09", test_num);
        send_frame(8'h09, 0, 0, 0, 2'b00);
        check_data(8'h09, 0, 9'h009);
        wait_idle();
        
        // Test 44: 8-bit mode with 0x09
        test_num = 44;
        $display("Test %0d: 8-bit mode, receive 0x09", test_num);
        send_frame(8'h09, 1, 0, 0, 2'b00);
        check_data(8'h09, 1, 9'h009);
        wait_idle();
        
        // Test 45: 7-bit mode with 0x0C
        test_num = 45;
        $display("Test %0d: 7-bit mode, receive 0x0C", test_num);
        send_frame(8'h0C, 0, 0, 0, 2'b00);
        check_data(8'h0C, 0, 9'h00C);
        wait_idle();
        
        // Test 46: 8-bit mode with 0x0C
        test_num = 46;
        $display("Test %0d: 8-bit mode, receive 0x0C", test_num);
        send_frame(8'h0C, 1, 0, 0, 2'b00);
        check_data(8'h0C, 1, 9'h00C);
        wait_idle();
        
        // Test 47: 7-bit mode with 0x30
        test_num = 47;
        $display("Test %0d: 7-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 48: 8-bit mode with 0x30
        test_num = 48;
        $display("Test %0d: 8-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 1, 0, 0, 2'b00);
        check_data(8'h30, 1, 9'h030);
        wait_idle();
        
        // Test 49: 7-bit mode with 0x0F
        test_num = 49;
        $display("Test %0d: 7-bit mode, receive 0x0F", test_num);
        send_frame(8'h0F, 0, 0, 0, 2'b00);
        check_data(8'h0F, 0, 9'h00F);
        wait_idle();
        
        // Test 50: 8-bit mode with 0x0F
        test_num = 50;
        $display("Test %0d: 8-bit mode, receive 0x0F", test_num);
        send_frame(8'h0F, 1, 0, 0, 2'b00);
        check_data(8'h0F, 1, 9'h00F);
        wait_idle();
        
        // Test 51: 7-bit mode with 0xF0 (only lower 7 bits valid)
        test_num = 51;
        $display("Test %0d: 7-bit mode, receive 0xF0 (expect 0x70)", test_num);
        send_frame(8'hF0, 0, 0, 0, 2'b00);
        check_data(8'h70, 0, 9'h070);
        wait_idle();
        
        // Test 52: 8-bit mode with 0xF0
        test_num = 52;
        $display("Test %0d: 8-bit mode, receive 0xF0", test_num);
        send_frame(8'hF0, 1, 0, 0, 2'b00);
        check_data(8'hF0, 1, 9'h0F0);
        wait_idle();
        
        // Test 53: 7-bit mode with 0xE0 (expect 0x60)
        test_num = 53;
        $display("Test %0d: 7-bit mode, receive 0xE0 (expect 0x60)", test_num);
        send_frame(8'hE0, 0, 0, 0, 2'b00);
        check_data(8'h60, 0, 9'h060);
        wait_idle();
        
        // Test 54: 8-bit mode with 0xE0
        test_num = 54;
        $display("Test %0d: 8-bit mode, receive 0xE0", test_num);
        send_frame(8'hE0, 1, 0, 0, 2'b00);
        check_data(8'hE0, 1, 9'h0E0);
        wait_idle();
        
        // Test 55: 7-bit mode with 0xD0 (expect 0x50)
        test_num = 55;
        $display("Test %0d: 7-bit mode, receive 0xD0 (expect 0x50)", test_num);
        send_frame(8'hD0, 0, 0, 0, 2'b00);
        check_data(8'h50, 0, 9'h050);
        wait_idle();
        
        // Test 56: 8-bit mode with 0xD0
        test_num = 56;
        $display("Test %0d: 8-bit mode, receive 0xD0", test_num);
        send_frame(8'hD0, 1, 0, 0, 2'b00);
        check_data(8'hD0, 1, 9'h0D0);
        wait_idle();
        
        // Test 57: 7-bit mode with 0xC0 (expect 0x40)
        test_num = 57;
        $display("Test %0d: 7-bit mode, receive 0xC0 (expect 0x40)", test_num);
        send_frame(8'hC0, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 58: 8-bit mode with 0xC0
        test_num = 58;
        $display("Test %0d: 8-bit mode, receive 0xC0", test_num);
        send_frame(8'hC0, 1, 0, 0, 2'b00);
        check_data(8'hC0, 1, 9'h0C0);
        wait_idle();
        
        // Test 59: 7-bit mode with 0xB0 (expect 0x30)
        test_num = 59;
        $display("Test %0d: 7-bit mode, receive 0xB0 (expect 0x30)", test_num);
        send_frame(8'hB0, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 60: 8-bit mode with 0xB0
        test_num = 60;
        $display("Test %0d: 8-bit mode, receive 0xB0", test_num);
        send_frame(8'hB0, 1, 0, 0, 2'b00);
        check_data(8'hB0, 1, 9'h0B0);
        wait_idle();
        
        // Test 61: 7-bit mode with 0xA0 (expect 0x20)
        test_num = 61;
        $display("Test %0d: 7-bit mode, receive 0xA0 (expect 0x20)", test_num);
        send_frame(8'hA0, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 62: 8-bit mode with 0xA0
        test_num = 62;
        $display("Test %0d: 8-bit mode, receive 0xA0", test_num);
        send_frame(8'hA0, 1, 0, 0, 2'b00);
        check_data(8'hA0, 1, 9'h0A0);
        wait_idle();
        
        // Test 63: 7-bit mode with 0x90 (expect 0x10)
        test_num = 63;
        $display("Test %0d: 7-bit mode, receive 0x90 (expect 0x10)", test_num);
        send_frame(8'h90, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 64: 8-bit mode with 0x90
        test_num = 64;
        $display("Test %0d: 8-bit mode, receive 0x90", test_num);
        send_frame(8'h90, 1, 0, 0, 2'b00);
        check_data(8'h90, 1, 9'h090);
        wait_idle();
        
        // Test 65: 7-bit mode with 0x80 (expect 0x00)
        test_num = 65;
        $display("Test %0d: 7-bit mode, receive 0x80 (expect 0x00)", test_num);
        send_frame(8'h80, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 66: 8-bit mode with 0x80
        test_num = 66;
        $display("Test %0d: 8-bit mode, receive 0x80", test_num);
        send_frame(8'h80, 1, 0, 0, 2'b00);
        check_data(8'h80, 1, 9'h080);
        wait_idle();
        
        // Test 67: 7-bit mode with 0x70
        test_num = 67;
        $display("Test %0d: 7-bit mode, receive 0x70", test_num);
        send_frame(8'h70, 0, 0, 0, 2'b00);
        check_data(8'h70, 0, 9'h070);
        wait_idle();
        
        // Test 68: 8-bit mode with 0x70
        test_num = 68;
        $display("Test %0d: 8-bit mode, receive 0x70", test_num);
        send_frame(8'h70, 1, 0, 0, 2'b00);
        check_data(8'h70, 1, 9'h070);
        wait_idle();
        
        // Test 69: 7-bit mode with 0x60
        test_num = 69;
        $display("Test %0d: 7-bit mode, receive 0x60", test_num);
        send_frame(8'h60, 0, 0, 0, 2'b00);
        check_data(8'h60, 0, 9'h060);
        wait_idle();
        
        // Test 70: 8-bit mode with 0x60
        test_num = 70;
        $display("Test %0d: 8-bit mode, receive 0x60", test_num);
        send_frame(8'h60, 1, 0, 0, 2'b00);
        check_data(8'h60, 1, 9'h060);
        wait_idle();
        
        // Test 71: 7-bit mode with 0x50
        test_num = 71;
        $display("Test %0d: 7-bit mode, receive 0x50", test_num);
        send_frame(8'h50, 0, 0, 0, 2'b00);
        check_data(8'h50, 0, 9'h050);
        wait_idle();
        
        // Test 72: 8-bit mode with 0x50
        test_num = 72;
        $display("Test %0d: 8-bit mode, receive 0x50", test_num);
        send_frame(8'h50, 1, 0, 0, 2'b00);
        check_data(8'h50, 1, 9'h050);
        wait_idle();
        
        // Test 73: 7-bit mode with 0x40
        test_num = 73;
        $display("Test %0d: 7-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 74: 8-bit mode with 0x40
        test_num = 74;
        $display("Test %0d: 8-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 1, 0, 0, 2'b00);
        check_data(8'h40, 1, 9'h040);
        wait_idle();
        
        // Test 75: 7-bit mode with 0x30
        test_num = 75;
        $display("Test %0d: 7-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 76: 8-bit mode with 0x30
        test_num = 76;
        $display("Test %0d: 8-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 1, 0, 0, 2'b00);
        check_data(8'h30, 1, 9'h030);
        wait_idle();
        
        // Test 77: 7-bit mode with 0x20
        test_num = 77;
        $display("Test %0d: 7-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 78: 8-bit mode with 0x20
        test_num = 78;
        $display("Test %0d: 8-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 1, 0, 0, 2'b00);
        check_data(8'h20, 1, 9'h020);
        wait_idle();
        
        // Test 79: 7-bit mode with 0x10
        test_num = 79;
        $display("Test %0d: 7-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 80: 8-bit mode with 0x10
        test_num = 80;
        $display("Test %0d: 8-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 1, 0, 0, 2'b00);
        check_data(8'h10, 1, 9'h010);
        wait_idle();
        
        // Test 81: 7-bit mode with 0x08
        test_num = 81;
        $display("Test %0d: 7-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 0, 0, 0, 2'b00);
        check_data(8'h08, 0, 9'h008);
        wait_idle();
        
        // Test 82: 8-bit mode with 0x08
        test_num = 82;
        $display("Test %0d: 8-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 1, 0, 0, 2'b00);
        check_data(8'h08, 1, 9'h008);
        wait_idle();
        
        // Test 83: 7-bit mode with 0x04
        test_num = 83;
        $display("Test %0d: 7-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 0, 0, 0, 2'b00);
        check_data(8'h04, 0, 9'h004);
        wait_idle();
        
        // Test 84: 8-bit mode with 0x04
        test_num = 84;
        $display("Test %0d: 8-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 1, 0, 0, 2'b00);
        check_data(8'h04, 1, 9'h004);
        wait_idle();
        
        // Test 85: 7-bit mode with 0x02
        test_num = 85;
        $display("Test %0d: 7-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 0, 0, 0, 2'b00);
        check_data(8'h02, 0, 9'h002);
        wait_idle();
        
        // Test 86: 8-bit mode with 0x02
        test_num = 86;
        $display("Test %0d: 8-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 1, 0, 0, 2'b00);
        check_data(8'h02, 1, 9'h002);
        wait_idle();
        
        // Test 87: 7-bit mode with 0x01
        test_num = 87;
        $display("Test %0d: 7-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 0, 0, 0, 2'b00);
        check_data(8'h01, 0, 9'h001);
        wait_idle();
        
        // Test 88: 8-bit mode with 0x01
        test_num = 88;
        $display("Test %0d: 8-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 1, 0, 0, 2'b00);
        check_data(8'h01, 1, 9'h001);
        wait_idle();
        
        // Test 89: 7-bit mode with 0x00
        test_num = 89;
        $display("Test %0d: 7-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 90: 8-bit mode with 0x00
        test_num = 90;
        $display("Test %0d: 8-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 91: 7-bit mode with 0x7F
        test_num = 91;
        $display("Test %0d: 7-bit mode, receive 0x7F", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 92: 8-bit mode with 0xFF
        test_num = 92;
        $display("Test %0d: 8-bit mode, receive 0xFF", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 93: 7-bit mode with 0x55
        test_num = 93;
        $display("Test %0d: 7-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 0, 0, 0, 2'b00);
        check_data(8'h55, 0, 9'h055);
        wait_idle();
        
        // Test 94: 8-bit mode with 0xAA
        test_num = 94;
        $display("Test %0d: 8-bit mode, receive 0xAA", test_num);
        send_frame(8'hAA, 1, 0, 0, 2'b00);
        check_data(8'hAA, 1, 9'h0AA);
        wait_idle();
        
        // Test 95: 7-bit mode with 0x33
        test_num = 95;
        $display("Test %0d: 7-bit mode, receive 0x33", test_num);
        send_frame(8'h33, 0, 0, 0, 2'b00);
        check_data(8'h33, 0, 9'h033);
        wait_idle();
        
        // Test 96: 8-bit mode with 0xCC
        test_num = 96;
        $display("Test %0d: 8-bit mode, receive 0xCC", test_num);
        send_frame(8'hCC, 1, 0, 0, 2'b00);
        check_data(8'hCC, 1, 9'h0CC);
        wait_idle();
        
        // Test 97: 7-bit mode with 0x1F
        test_num = 97;
        $display("Test %0d: 7-bit mode, receive 0x1F", test_num);
        send_frame(8'h1F, 0, 0, 0, 2'b00);
        check_data(8'h1F, 0, 9'h01F);
        wait_idle();
        
        // Test 98: 8-bit mode with 0x1F
        test_num = 98;
        $display("Test %0d: 8-bit mode, receive 0x1F", test_num);
        send_frame(8'h1F, 1, 0, 0, 2'b00);
        check_data(8'h1F, 1, 9'h01F);
        wait_idle();
        
        // Test 99: 7-bit mode with 0x3F
        test_num = 99;
        $display("Test %0d: 7-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 0, 0, 0, 2'b00);
        check_data(8'h3F, 0, 9'h03F);
        wait_idle();
        
        // Test 100: 8-bit mode with 0x3F
        test_num = 100;
        $display("Test %0d: 8-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 1, 0, 0, 2'b00);
        check_data(8'h3F, 1, 9'h03F);
        wait_idle();
        
        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            RxD = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len;
        input corrupt_parity;
        input corrupt_stop;
        integer i;
        reg parity_bit;
        reg [7:0] temp_data;
        reg [7:0] parity_data;
        begin
            // Configure DUT
            ParEn = parity_en;
            Par = parity_type;
            NumStop = (stop_bits == 2) ? 1 : 0;
            Len = (data_len == 8) ? 1 : 0;
            
            // Wait for idle
            @(negedge Clk);
            CE_16x = 1;
            
            // Start bit
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Data bits (LSB first)
            temp_data = data;
            for (i = 0; i < data_len; i = i + 1) begin
                RxD = temp_data[i];
                repeat(16) @(negedge Clk);
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate expected parity using full 8-bit data
                // For 7-bit mode, MSB is 0 (data passed as 8'hXX with bit7=0)
                parity_data = data;
                case (parity_type)
                    2'b00: parity_bit = ^parity_data; // odd
                    2'b01: parity_bit = ~(^parity_data); // even
                    2'b10: parity_bit = 0; // stick 0
                    2'b11: parity_bit = 1; // stick 1
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
                RxD = parity_bit;
                repeat(16) @(negedge Clk);
            end
            
            // Stop bits
            RxD = 1;
            repeat(16) @(negedge Clk);
            if (stop_bits == 2) begin
                if (corrupt_stop) RxD = 0;
                repeat(16) @(negedge Clk);
            end
            
            // Return to idle
            RxD = 1;
            CE_16x = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to check WE_RHR and RD
    task check_receive;
        input [7:0] expected_data;
        input expected_error;
        input [7:0] data_len;
        begin
            // Wait for WE_RHR
            wait(WE_RHR == 1);
            @(negedge Clk);
            
            // Check data
            if (data_len == 8) begin
                if (RD[7:0] !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]); end
                end
            end else begin
                if (RD[6:0] !== expected_data[6:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Data mismatch (7-bit): expected %02h, got %02h", expected_data[6:0], RD[6:0]); end
                end
            end
            
            // Check error bit
            if (RD[8] !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch: expected %0b, got %0b", expected_error, RD[8]); end
            end
            
            // Check RxError output
            if (RxError !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] RxError mismatch: expected %0b, got %0b", expected_error, RxError); end
            end
            
            // Wait for WE_RHR to deassert
            wait(WE_RHR == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled;
        begin
            $display("Test: parity_disabled");
            reset_dut();
            send_frame(8'hA5, 0, 2'b00, 1, 8, 0, 0);
            check_receive(8'hA5, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode;
        begin
            $display("Test: odd_mode");
            reset_dut();
            // Data with odd number of 1s (0x55 = 01010101, 4 ones)
            send_frame(8'h55, 1, 2'b00, 1, 8, 0, 0);
            check_receive(8'h55, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode;
        begin
            $display("Test: even_mode");
            reset_dut();
            // Data with even number of 1s (0xAA = 10101010, 4 ones)
            send_frame(8'hAA, 1, 2'b01, 1, 8, 0, 0);
            check_receive(8'hAA, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero;
        begin
            $display("Test: stick_mode_zero");
            reset_dut();
            // Any data, parity bit should be 0
            send_frame(8'h3C, 1, 2'b10, 1, 8, 0, 0);
            check_receive(8'h3C, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one;
        begin
            $display("Test: stick_mode_one");
            reset_dut();
            // Any data, parity bit should be 1
            send_frame(8'hC3, 1, 2'b11, 1, 8, 0, 0);
            check_receive(8'hC3, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Parity error detection
    task test_parity_error;
        begin
            $display("Test: parity_error");
            reset_dut();
            // Force parity error in odd mode
            send_frame(8'h55, 1, 2'b00, 1, 8, 1, 0);
            check_receive(8'h55, 1, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Parity no error
    task test_parity_no_error;
        begin
            $display("Test: parity_no_error");
            reset_dut();
            // Correct parity in even mode
            send_frame(8'hA5, 1, 2'b01, 1, 8, 0, 0);
            check_receive(8'hA5, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: 7-bit data with parity
    task test_7bit_parity;
        begin
            $display("Test: 7bit_parity");
            reset_dut();
            // 7-bit data with odd parity (bit7=0 for 7-bit mode)
            send_frame(8'h55, 1, 2'b00, 1, 7, 0, 0);
            check_receive(8'h55, 0, 7);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 9: Two stop bits with parity
    task test_two_stop_parity;
        begin
            $display("Test: two_stop_parity");
            reset_dut();
            // 8-bit data, even parity, 2 stop bits
            send_frame(8'hAA, 1, 2'b01, 2, 8, 0, 0);
            check_receive(8'hAA, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 10: Parity error with 7-bit data
    task test_7bit_parity_error;
        begin
            $display("Test: 7bit_parity_error");
            reset_dut();
            // 7-bit data with forced parity error
            send_frame(8'h55, 1, 2'b00, 1, 7, 1, 0);
            check_receive(8'h55, 1, 7);
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Run all tests
        test_parity_disabled();
        test_odd_mode();
        test_even_mode();
        test_stick_mode_zero();
        test_stick_mode_one();
        test_parity_error();
        test_parity_no_error();
        test_7bit_parity();
        test_two_stop_parity();
        test_7bit_parity_error();
        
        // All tests passed
        $display("PASS: [REQ_PARITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to reset DUT and wait for idle
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(posedge Clk);
            #1;
            Rst = 0;
            CE_16x = 1;
            // Wait for idle state with timeout
            fork
                begin
                    wait(RxIdle);
                end
                begin
                    #1000;
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] DUT did not reach idle state after reset"); end
                end
            join
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input len;
        input num_stop;
        input par_en;
        input [1:0] par_type;
        input par_bit;
        input stop1_val;
        input stop2_val;
        integer i;
        integer num_data_bits;
        reg parity_calc;
        begin
            num_data_bits = len ? 8 : 7;
            
            // Wait for idle state with timeout
            fork
                begin
                    wait(RxIdle);
                end
                begin
                    #1000;
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not idle before frame transmission"); end
                end
            join
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (par_en) begin
                // Calculate parity
                parity_calc = 0;
                for (i = 0; i < num_data_bits; i = i + 1)
                    parity_calc = parity_calc ^ data[i];
                
                // Apply parity type
                case (par_type)
                    2'b00: parity_calc = ~parity_calc; // odd
                    2'b01: parity_calc = parity_calc;  // even
                    2'b10: parity_calc = 1;            // stick high
                    2'b11: parity_calc = 0;            // stick low
                endcase
                
                RxD = par_bit; // Use provided parity bit
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            RxD = stop1_val;
            repeat(16) @(posedge Clk);
            #1;
            
            if (num_stop) begin
                RxD = stop2_val;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: One stop bit mode - valid stop
    task test_one_stop_valid;
        begin
            $display("Test: one_stop_mode - valid stop");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send 7-bit data with valid stop
            send_frame(8'h55, 0, 0, 0, 2'b00, 0, 1, 0);
            
            // Check WE_RHR asserted
            @(posedge Clk);
            #1;
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid one stop bit"); end
            end
            
            // Check RxError not set
            if (RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError set for valid one stop bit"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Data mismatch in one stop valid test"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: One stop bit mode - invalid stop
    task test_one_stop_invalid;
        begin
            $display("Test: one_stop_mode - invalid stop");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send 7-bit data with invalid stop (0)
            send_frame(8'h55, 0, 0, 0, 2'b00, 0, 0, 0);
            
            // Check RxError asserted
            @(posedge Clk);
            #1;
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid one stop bit"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid one stop bit"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Two stop bits mode - both valid
    task test_two_stop_valid;
        begin
            $display("Test: two_stop_mode - both valid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with both stop bits valid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 1, 1);
            
            // Check WE_RHR asserted
            @(posedge Clk);
            #1;
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid two stop bits"); end
            end
            
            // Check RxError not set
            if (RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError set for valid two stop bits"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Data mismatch in two stop valid test"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Two stop bits mode - first stop invalid
    task test_two_stop_first_invalid;
        begin
            $display("Test: two_stop_mode - first stop invalid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with first stop bit invalid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 0, 1);
            
            // Check RxError asserted
            @(posedge Clk);
            #1;
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid first stop bit"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid first stop bit"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Two stop bits mode - second stop invalid
    task test_two_stop_second_invalid;
        begin
            $display("Test: two_stop_mode - second stop invalid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with second stop bit invalid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 1, 0);
            
            // Check RxError asserted
            @(posedge Clk);
            #1;
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid second stop bit"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid second stop bit"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: State transitions for stop bits
    task test_stop_states;
        begin
            $display("Test: stop state transitions");
            reset_dut();
            NumStop = 1;
            Len = 0;
            ParEn = 0;
            
            // Send frame and monitor states
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxStart asserted
            if (!RxStart) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStart not asserted after start bit"); end
            end
            
            // Send data bits
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxShift asserted during data
            if (!RxShift) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxShift not asserted during data reception"); end
            end
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxStop asserted
            if (!RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop not asserted during stop bit check"); end
            end
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after two stop bits"); end
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxIdle asserted
            if (!RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxIdle not asserted after frame completion"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: One stop bit state transition
    task test_one_stop_state;
        begin
            $display("Test: one stop bit state transition");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send frame with one stop bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after one stop bit"); end
            end
            
            // Check RxStop asserted during stop check
            if (!RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop not asserted during one stop bit check"); end
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Wait for reset
        #20;
        Rst = 0;
        CE_16x = 1;
        #10;
        
        // Run tests
        test_one_stop_valid();
        test_one_stop_invalid();
        test_two_stop_valid();
        test_two_stop_first_invalid();
        test_two_stop_second_invalid();
        test_stop_states();
        test_one_stop_state();
        
        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(posedge Clk);
            #1;
            Rst = 0;
            CE_16x = 1;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle === 1);
            #1;
        end
    endtask
    
    // Task to send a UART frame with optional errors
    task send_frame;
        input [7:0] data;
        input [1:0] parity_bit;
        input [1:0] stop_bits;
        input force_parity_error;
        input force_frame_error;
        integer i;
        reg [7:0] data_to_send;
        reg parity_to_send;
        reg stop_to_send;
        begin
            // Start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for start state
            wait(RxStart === 1);
            #1;
            
            // Data bits (LSB first)
            data_to_send = data;
            for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Parity bit if enabled
            if (ParEn) begin
                if (force_parity_error) begin
                    parity_to_send = ~parity_bit[0];
                end else begin
                    parity_to_send = parity_bit[0];
                end
                RxD = parity_to_send;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Stop bits
            if (force_frame_error) begin
                stop_to_send = 0;
            end else begin
                stop_to_send = 1;
            end
            
            RxD = stop_to_send;
            repeat(16) @(posedge Clk);
            #1;
            
            // Second stop bit if configured
            if (stop_bits == 2) begin
                if (force_frame_error) begin
                    RxD = 0;
                end else begin
                    RxD = 1;
                end
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check error state and recovery
    task check_error_recovery;
        input [7:0] expected_data;
        input expected_parity_error;
        input expected_frame_error;
        integer i;
        begin
            test_count = test_count + 1;
            
            // Check that error is reported
            if (expected_parity_error || expected_frame_error) begin
                // Wait for error state
                wait(RxError === 1);
                #1;
                
                // Check error output
                if (RD[8] !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit not set in RD when error expected"); end
                end
                
                // Check WE_RHR is asserted for error indication
                if (WE_RHR !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted during error"); end
                end
                
                // Check state indicators
                if (RxError !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted"); end
                end
                
                // Wait for recovery to waiting state
                wait(RxWait === 1);
                #1;
                
                // Check that error is cleared
                if (RxError !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not cleared after recovery"); end
                end
                
                // Check that we're in waiting state
                if (RxWait !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after error recovery"); end
                end
                
                // Check idle is not asserted during wait
                if (RxIdle !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle incorrectly asserted during wait"); end
                end
            end else begin
                // No error expected - check successful reception
                wait(WE_RHR === 1);
                #1;
                
                // Check data
                if (RD[7:0] !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch: expected %02h, got %02h", 
                           expected_data, RD[7:0]); end
                end
                
                // Check error bit not set
                if (RD[8] !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit incorrectly set for valid frame"); end
                end
                
                // Check recovery to waiting state
                wait(RxWait === 1);
                #1;
                
                if (RxError !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError incorrectly asserted for valid frame"); end
                end
            end
        end
    endtask
    
    // Test 1: Parity error with 7-bit data
    task test_parity_error_7bit;
        begin
            $display("Test 1: Parity error with 7-bit data");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with 7-bit data 0x55, odd parity, force parity error
            send_frame(8'h55, 2'b0, 1, 1, 0);
            check_error_recovery(8'h55, 1, 0);
        end
    endtask
    
    // Test 2: Frame error with 8-bit data
    task test_frame_error_8bit;
        begin
            $display("Test 2: Frame error with 8-bit data");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with 8-bit data 0xA5, no parity, force frame error
            send_frame(8'hA5, 2'b0, 1, 0, 1);
            check_error_recovery(8'hA5, 0, 1);
        end
    endtask
    
    // Test 3: Both parity and frame error
    task test_both_errors;
        begin
            $display("Test 3: Both parity and frame error");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // Even parity
            
            // Send frame with 8-bit data 0x3C, even parity, force both errors
            send_frame(8'h3C, 2'b1, 1, 1, 1);
            check_error_recovery(8'h3C, 1, 1);
        end
    endtask
    
    // Test 4: Error recovery with two stop bits
    task test_error_two_stop_bits;
        begin
            $display("Test 4: Error recovery with two stop bits");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 1;
            ParEn = 1;
            Par = 2'b10; // Stick parity 0
            
            // Send frame with 7-bit data 0x2A, stick parity 0, force parity error
            send_frame(8'h2A, 2'b0, 2, 1, 0);
            check_error_recovery(8'h2A, 1, 0);
        end
    endtask
    
    // Test 5: Successful reception after error recovery
    task test_success_after_error;
        begin
            $display("Test 5: Successful reception after error recovery");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // First send a frame with error
            send_frame(8'hFF, 2'b0, 1, 0, 1);
            check_error_recovery(8'hFF, 0, 1);
            
            // Then send a valid frame
            send_frame(8'h12, 2'b0, 1, 0, 0);
            check_error_recovery(8'h12, 0, 0);
        end
    endtask
    
    // Test 6: Multiple consecutive errors
    task test_multiple_errors;
        begin
            $display("Test 6: Multiple consecutive errors");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send three frames with errors
            send_frame(8'h11, 2'b0, 1, 1, 0);
            check_error_recovery(8'h11, 1, 0);
            
            send_frame(8'h22, 2'b0, 1, 1, 0);
            check_error_recovery(8'h22, 1, 0);
            
            send_frame(8'h33, 2'b0, 1, 1, 0);
            check_error_recovery(8'h33, 1, 0);
        end
    endtask
    
    // Test 7: Error with stick parity
    task test_stick_parity_error;
        begin
            $display("Test 7: Error with stick parity");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b11; // Stick parity 1
            
            // Send frame with 7-bit data 0x0F, stick parity 1, force parity error
            send_frame(8'h0F, 2'b1, 1, 1, 0);
            check_error_recovery(8'h0F, 1, 0);
        end
    endtask
    
    // Test 8: Error state output verification
    task test_error_state_outputs;
        begin
            $display("Test 8: Error state output verification");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with frame error
            send_frame(8'h77, 2'b0, 1, 0, 1);
            
            // Wait for error state
            wait(RxError === 1);
            #1;
            
            // Verify all state outputs in error state
            if (RxWait !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait should be 0 in error state"); end
            end
            if (RxIdle !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should be 0 in error state"); end
            end
            if (RxStart !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxStart should be 0 in error state"); end
            end
            if (RxShift !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxShift should be 0 in error state"); end
            end
            if (RxParity !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxParity should be 0 in error state"); end
            end
            if (RxStop !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxStop should be 0 in error state"); end
            end
            
            // Wait for recovery
            wait(RxWait === 1);
            #1;
            
            // Verify waiting state outputs
            if (RxWait !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait should be 1 in waiting state"); end
            end
            if (RxIdle !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should be 0 in waiting state"); end
            end
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError should be 0 in waiting state"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ERROR_RECOVERY tests");
        
        test_parity_error_7bit;
        test_frame_error_8bit;
        test_both_errors;
        test_error_two_stop_bits;
        test_success_after_error;
        test_multiple_errors;
        test_stick_parity_error;
        test_error_state_outputs;
        
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RECEIVE_TIMING u_REQ_RECEIVE_TIMING();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_STOP_BITS u_REQ_STOP_BITS();
    tb_REQ_ERROR_RECOVERY u_REQ_ERROR_RECOVERY();

    initial begin
        wait (u_REQ_RECEIVE_TIMING.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_ERROR_RECOVERY.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
