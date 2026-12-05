`timescale 1ns/1ps

module tb_REQ_RECEIVE_TIMING;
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter start state with CE_16x enabled");
            end
            
            // Send 8 data bits (0x55)
            send_data_bits(8'h55, 8);
            
            // Send stop bit
            send_stop_bits(1);
            
            // Check WE_RHR is asserted
            #1;
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after valid frame with CE_16x enabled");
            end
            
            // Check received data
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data received: expected 0x55, got 0x%02h", RD[7:0]);
            end
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected error with valid frame");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x enabled");
            end
            
            // FSM should still be in idle
            if (RxIdle !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM left idle state without CE_16x enabled");
            end
            
            // Now enable CE_16x and verify FSM can still work
            RxD = 1;
            #(CLK_PERIOD);
            CE_16x = 1;
            send_start_bit;
            #1;
            if (RxStart !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not respond to start bit after CE_16x enabled");
            end
            
            // Complete the frame
            send_data_bits(8'h55, 8);
            send_stop_bits(1);
            #1;
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after enabling CE_16x");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not exit shift state after 8 data bits");
            end
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after terminal count reached");
            end
            
            // Check data
            if (RD[7:0] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data after terminal count: expected 0xA5, got 0x%02h", RD[7:0]);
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in start state for 7-bit mode");
            end
            
            // Send 7 data bits
            send_data_bits(8'h55, 7);
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7-bit mode");
            end
            
            // Check data (should be 0x55 in lower 7 bits)
            if (RD[6:0] !== 7'h55) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect 7-bit data: expected 0x55, got 0x%02h", RD[6:0]);
            end
            
            // Test 8-bit mode
            Len = 1;
            send_start_bit;
            #1;
            if (RxStart !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in start state for 8-bit mode");
            end
            
            // Send 8 data bits
            send_data_bits(8'hA5, 8);
            
            // Send stop bit
            send_stop_bits(1);
            #1;
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 8-bit mode");
            end
            
            // Check data
            if (RD[7:0] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect 8-bit data: expected 0xA5, got 0x%02h", RD[7:0]);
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with 2 stop bits");
            end
            
            // Check data
            if (RD[7:0] !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect data with 2 stop bits: expected 0x3C, got 0x%02h", RD[7:0]);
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with parity enabled");
            end
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected parity error with correct parity");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error not detected");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Framing error not detected");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Simulation timeout");
    end

endmodule
