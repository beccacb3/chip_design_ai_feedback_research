`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // Testbench control
    integer errors;
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are in reset state
            if (RD !== 9'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RD not zero after reset, got %0h", test_name, RD); end
            end
            if (WE_RHR !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - WE_RHR not zero after reset, got %0b", test_name, WE_RHR); end
            end
            if (RxWait !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxWait not high after reset, got %0b", test_name, RxWait); end
            end
            if (RxIdle !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxIdle not high after reset, got %0b", test_name, RxIdle); end
            end
            if (RxStart !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxStart not zero after reset, got %0b", test_name, RxStart); end
            end
            if (RxShift !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxShift not zero after reset, got %0b", test_name, RxShift); end
            end
            if (RxParity !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxParity not zero after reset, got %0b", test_name, RxParity); end
            end
            if (RxStop !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxStop not zero after reset, got %0b", test_name, RxStop); end
            end
            if (RxError !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s - RxError not zero after reset, got %0b", test_name, RxError); end
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1'b1;
            #(CLK_PERIOD);
            Rst = 1'b0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to initialize inputs
    task init_inputs;
        begin
            CE_16x = 1'b0;
            Len = 1'b0;
            NumStop = 1'b0;
            ParEn = 1'b0;
            Par = 2'b00;
            RxD = 1'b1; // Idle high
        end
    endtask
    
    // Test 1: Reset asserted
    task test_reset_asserted;
        begin
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            Rst = 1'b1;
            #(CLK_PERIOD);
            
            // Check reset state
            check_reset_state("reset_asserted");
            
            // Keep reset asserted for multiple cycles
            #(CLK_PERIOD * 2);
            check_reset_state("reset_asserted_multi_cycle");
            
            // Release reset
            Rst = 1'b0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Test 2: Reset released - verify state remains reset
    task test_reset_released;
        begin
            // After reset release, state should still be reset
            check_reset_state("reset_released");
            
            // Apply some clock cycles with no activity
            #(CLK_PERIOD * 2);
            check_reset_state("reset_released_after_cycles");
            
            // Try to start a reception with CE_16x
            CE_16x = 1'b1;
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD);
            
            // Should still be in reset state (no start bit detected)
            check_reset_state("reset_released_no_start");
        end
    endtask
    
    // Test 3: Reset during operation
    task test_reset_during_operation;
        begin
            // Start a reception sequence
            CE_16x = 1'b1;
            RxD = 1'b0; // Start bit
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Assert reset during reception
            Rst = 1'b1;
            #(CLK_PERIOD);
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            // Release reset
            Rst = 1'b0;
            #(CLK_PERIOD);
            check_reset_state("reset_released_after_operation");
        end
    endtask
    
    // Test 4: Reset with different configurations
    task test_reset_configurations;
        begin
            // Test with different configurations
            Len = 1'b1;
            NumStop = 1'b1;
            ParEn = 1'b1;
            Par = 2'b01;
            
            // Apply reset
            Rst = 1'b1;
            #(CLK_PERIOD);
            check_reset_state("reset_with_config");
            
            Rst = 1'b0;
            #(CLK_PERIOD);
            check_reset_state("reset_released_with_config");
            
            // Try different parity settings
            Par = 2'b10;
            #(CLK_PERIOD);
            check_reset_state("reset_with_stick_parity");
            
            // Reset again
            Rst = 1'b1;
            #(CLK_PERIOD);
            check_reset_state("reset_again_with_stick_parity");
            Rst = 1'b0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Test 5: Reset clears any pending data
    task test_reset_clears_data;
        begin
            // Simulate a complete reception
            init_inputs();
            Rst = 1'b0;
            #(CLK_PERIOD);
            
            // Send start bit
            CE_16x = 1'b1;
            RxD = 1'b0;
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Send some data bits
            RxD = 1'b1;
            #(CLK_PERIOD * 2);
            RxD = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Assert reset
            Rst = 1'b1;
            #(CLK_PERIOD);
            
            // Check that data is cleared
            check_reset_state("reset_clears_data");
            
            // Release reset
            Rst = 1'b0;
            #(CLK_PERIOD);
            check_reset_state("reset_released_after_data");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 0;
        errors = 0;
        
        // Run tests
        test_reset_asserted();
        test_reset_released();
        test_reset_during_operation();
        test_reset_configurations();
        test_reset_clears_data();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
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
        .RxStop(RxStop),
        .RxShift(RxShift),
        .RxParity(RxParity),
        .RxError(RxError)
    );
    
    // Testbench control
    integer test_count = 0;
    
    // Task to apply reset
    task apply_reset();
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
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i++) begin
                @(negedge Clk);
            end
        end
    endtask
    
    // Task to check idle state
    task check_idle_state();
        begin
            if (RxIdle !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxIdle should be high in idle state"); end
            if (RxWait !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait should be high in idle state"); end
            if (RxStart !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should be low in idle state"); end
            if (RxShift !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxShift should be low in idle state"); end
            if (RxParity !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxParity should be low in idle state"); end
            if (RxStop !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxStop should be low in idle state"); end
            if (RxError !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxError should be low in idle state"); end
            if (WE_RHR !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] WE_RHR should be low in idle state"); end
        end
    endtask
    
    // Task to check start detection
    task check_start_detection();
        begin
            if (RxStart !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should be high after start bit detection"); end
            if (RxIdle !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxIdle should be low after start bit detection"); end
            if (RxWait !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait should be low after start bit detection"); end
        end
    endtask
    
    // Test 1: waiting_high - RxD high, should stay in idle
    task test_waiting_high();
        begin
            $display("Test: waiting_high");
            apply_reset();
            RxD = 1;
            CE_16x = 1;
            wait_cycles(5);
            check_idle_state();
            test_count++;
        end
    endtask
    
    // Test 2: idle_low - RxD low but no CE_16x, should stay in idle
    task test_idle_low();
        begin
            $display("Test: idle_low");
            apply_reset();
            RxD = 0;
            CE_16x = 0;
            wait_cycles(5);
            check_idle_state();
            test_count++;
        end
    endtask
    
    // Test 3: start_low - RxD low with CE_16x, should detect start
    task test_start_low();
        begin
            $display("Test: start_low");
            apply_reset();
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            test_count++;
        end
    endtask
    
    // Test 4: start_high - RxD high after start detection, should remain in start state
    task test_start_high();
        begin
            $display("Test: start_high");
            apply_reset();
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            // Now set RxD high, should still be in start state
            RxD = 1;
            wait_cycles(2);
            if (RxStart !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should remain high during start bit"); end
            test_count++;
        end
    endtask
    
    // Test 5: Verify no false start detection with CE_16x low
    task test_no_false_start();
        begin
            $display("Test: no_false_start");
            apply_reset();
            RxD = 0;
            CE_16x = 0;
            wait_cycles(5);
            check_idle_state();
            test_count++;
        end
    endtask
    
    // Test 6: Verify start detection requires CE_16x
    task test_start_requires_ce();
        begin
            $display("Test: start_requires_ce");
            apply_reset();
            RxD = 0;
            CE_16x = 0;
            wait_cycles(3);
            check_idle_state();
            // Now enable CE_16x
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            test_count++;
        end
    endtask
    
    // Test 7: Verify reset clears start detection
    task test_reset_clears_start();
        begin
            $display("Test: reset_clears_start");
            apply_reset();
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            // Apply reset
            Rst = 1;
            wait_cycles(2);
            Rst = 0;
            wait_cycles(2);
            check_idle_state();
            test_count++;
        end
    endtask
    
    // Test 8: Verify RxD high after reset stays idle
    task test_high_after_reset();
        begin
            $display("Test: high_after_reset");
            apply_reset();
            RxD = 1;
            CE_16x = 1;
            wait_cycles(5);
            check_idle_state();
            test_count++;
        end
    endtask
    
    // Test 9: Verify start detection with different configurations
    task test_start_different_configs();
        begin
            $display("Test: start_different_configs");
            // Test with 8-bit data
            apply_reset();
            Len = 1;
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            
            // Test with parity enabled
            apply_reset();
            ParEn = 1;
            Par = 2'b00;
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            
            // Test with two stop bits
            apply_reset();
            NumStop = 1;
            RxD = 0;
            CE_16x = 1;
            wait_cycles(2);
            check_start_detection();
            test_count++;
        end
    endtask
    
    // Test 10: Verify start detection timing (needs CE_16x edge)
    task test_start_timing();
        begin
            $display("Test: start_timing");
            apply_reset();
            RxD = 0;
            CE_16x = 0;
            wait_cycles(2);
            check_idle_state();
            // Apply CE_16x pulse
            CE_16x = 1;
            @(negedge Clk);
            CE_16x = 0;
            wait_cycles(2);
            check_start_detection();
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();
        test_no_false_start();
        test_start_requires_ce();
        test_reset_clears_start();
        test_high_after_reset();
        test_start_different_configs();
        test_start_timing();
        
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
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
    
    // Task to send a UART frame
    // data: data to send (7 or 8 bits)
    // len: 0 for 7-bit, 1 for 8-bit
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // par_en: parity enable
    // par_type: parity type
    // expected_data: expected received data
    // expected_error: expected error bit in RD[8]
    task send_frame;
        input [7:0] data;
        input len;
        input num_stop;
        input par_en;
        input [1:0] par_type;
        input [7:0] expected_data;
        input expected_error;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        begin
            // Configure DUT
            Len = len;
            NumStop = num_stop;
            ParEn = par_en;
            Par = par_type;
            
            // Wait for idle state
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit (falling edge)
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Wait for start bit detection
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            num_data_bits = len ? 8 : 7;
            data_bits = data;
            for (i = 0; i < num_data_bits; i++) begin
                RxD = data_bits[i];
                // Wait for shift state
                wait(RxShift);
                @(posedge Clk);
                #1;
                // Wait for bit to be sampled
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (par_en) begin
                // Calculate parity
                parity_bit = 0;
                for (i = 0; i < num_data_bits; i++) begin
                    parity_bit = parity_bit ^ data_bits[i];
                end
                // Apply parity type
                case (par_type)
                    2'b00: parity_bit = ~parity_bit; // odd
                    2'b01: parity_bit = parity_bit;  // even
                    2'b10: parity_bit = 1;           // stick 1
                    2'b11: parity_bit = 0;           // stick 0
                endcase
                RxD = parity_bit;
                // Wait for parity state
                wait(RxParity);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            num_stop_bits = num_stop ? 2 : 1;
            for (i = 0; i < num_stop_bits; i++) begin
                RxD = 1;
                // Wait for stop state
                wait(RxStop);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check received data
            if (RD[7:0] !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]); end
            end
            
            // Check error bit
            if (RD[8] !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error bit mismatch: expected %b, got %b", expected_error, RD[8]); end
            end
            
            // Wait for idle
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: length_zero - 7-bit mode, receive 0x00
        send_frame(8'h00, 0, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 2: length_zero - 7-bit mode, receive 0x7F
        send_frame(8'h7F, 0, 0, 0, 2'b00, 8'h7F, 0);
        
        // Test 3: length_one - 8-bit mode, receive 0x00
        send_frame(8'h00, 1, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 4: length_one - 8-bit mode, receive 0xFF
        send_frame(8'hFF, 1, 0, 0, 2'b00, 8'hFF, 0);
        
        // Test 5: receive_zero - 7-bit mode, receive 0x00
        send_frame(8'h00, 0, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 6: receive_one - 7-bit mode, receive 0x01
        send_frame(8'h01, 0, 0, 0, 2'b00, 8'h01, 0);
        
        // Test 7: last_bit_seven - 7-bit mode, receive 0x40 (last bit set)
        send_frame(8'h40, 0, 0, 0, 2'b00, 8'h40, 0);
        
        // Test 8: last_bit_eight - 8-bit mode, receive 0x80 (last bit set)
        send_frame(8'h80, 1, 0, 0, 2'b00, 8'h80, 0);
        
        // Test 9: 7-bit mode with 2 stop bits
        send_frame(8'h55, 0, 1, 0, 2'b00, 8'h55, 0);
        
        // Test 10: 8-bit mode with 2 stop bits
        send_frame(8'hAA, 1, 1, 0, 2'b00, 8'hAA, 0);
        
        // Test 11: 7-bit mode with even parity
        send_frame(8'h55, 0, 0, 1, 2'b01, 8'h55, 0);
        
        // Test 12: 8-bit mode with odd parity
        send_frame(8'hAA, 1, 0, 1, 2'b00, 8'hAA, 0);
        
        // Test 13: 7-bit mode with stick parity 1
        send_frame(8'h33, 0, 0, 1, 2'b10, 8'h33, 0);
        
        // Test 14: 8-bit mode with stick parity 0
        send_frame(8'hCC, 1, 0, 1, 2'b11, 8'hCC, 0);
        
        // Test 15: 7-bit mode with parity error (should set error bit)
        // Send data with wrong parity
        begin
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data 0x55 (odd number of 1s)
            RxD = 1; // bit 0
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 1
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 2
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 3
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 4
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 5
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 6
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send wrong parity (0 instead of 1 for even parity)
            RxD = 0;
            wait(RxParity);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send stop bit
            RxD = 1;
            wait(RxStop);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check error bit is set
            if (RD[8] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Parity error not detected"); end
            end
            
            // Check data is still received
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch with parity error: expected %02h, got %02h", 8'h55, RD[7:0]); end
            end
            
            wait(RxIdle);
            @(posedge Clk);
            #1;
            test_count = test_count + 1;
        end
        
        // Test 16: 8-bit mode with framing error (stop bit = 0)
        begin
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data 0xAA
            for (integer i = 0; i < 8; i++) begin
                RxD = (8'hAA >> i) & 1;
                wait(RxShift);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bit as 0 (framing error)
            RxD = 0;
            wait(RxStop);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check error bit is set
            if (RD[8] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Framing error not detected"); end
            end
            
            // Check data is still received
            if (RD[7:0] !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch with framing error: expected %02h, got %02h", 8'hAA, RD[7:0]); end
            end
            
            wait(RxIdle);
            @(posedge Clk);
            #1;
            test_count = test_count + 1;
        end
        
        // Test 17: 7-bit mode with all ones
        send_frame(8'h7F, 0, 0, 0, 2'b00, 8'h7F, 0);
        
        // Test 18: 8-bit mode with alternating pattern
        send_frame(8'h55, 1, 0, 0, 2'b00, 8'h55, 0);
        
        // Test 19: 7-bit mode with 2 stop bits and parity
        send_frame(8'h2A, 0, 1, 1, 2'b00, 8'h2A, 0);
        
        // Test 20: 8-bit mode with 2 stop bits and parity
        send_frame(8'hD5, 1, 1, 1, 2'b01, 8'hD5, 0);
        
        // Display results
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
    logic [1:0] Par;
    logic RxD;
    logic [8:0] RD;
    logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to send one UART frame
    // data: 7 or 8 bits (based on len_param)
    // parity_en: 0/1
    // parity_type: 00=odd, 01=even, 10=stick0, 11=stick1
    // stop_bits: 0=1 stop, 1=2 stops
    // data_bits: actual data to send
    // expected_parity_error: 1 if we expect parity error
    task send_frame(
        input logic len_param,
        input logic parity_en,
        input logic [1:0] parity_type,
        input logic stop_bits,
        input logic [7:0] data_bits,
        input logic expected_parity_error
    );
        integer i;
        logic [7:0] data_to_send;
        logic parity_bit;
        logic [7:0] data_mask;
        logic [7:0] actual_data;
        logic expected_parity;
        
        // Configure DUT
        Len = len_param;
        ParEn = parity_en;
        Par = parity_type;
        NumStop = stop_bits;
        
        // Wait for idle
        @(posedge Clk);
        #1;
        if (!RxIdle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] DUT not idle before frame"); end
        end
        
        // Prepare data
        data_mask = len_param ? 8'hFF : 8'h7F;
        data_to_send = data_bits & data_mask;
        actual_data = data_to_send;
        
        // Calculate expected parity
        if (parity_en) begin
            case (parity_type)
                2'b00: expected_parity = ^actual_data; // odd
                2'b01: expected_parity = ~^actual_data; // even
                2'b10: expected_parity = 0; // stick 0
                2'b11: expected_parity = 1; // stick 1
                default: expected_parity = 0;
            endcase
        end else begin
            expected_parity = 0;
        end
        
        // Send start bit
        RxD = 0;
        repeat (16) @(posedge Clk);
        #1;
        
        // Send data bits LSB first
        for (i = 0; i < (len_param ? 8 : 7); i++) begin
            RxD = data_to_send[i];
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Send parity bit if enabled
        if (parity_en) begin
            // If expecting parity error, flip the bit
            if (expected_parity_error) begin
                RxD = ~expected_parity;
            end else begin
                RxD = expected_parity;
            end
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Send stop bit(s)
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
        if (stop_bits) begin
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Wait for WE_RHR
        wait (WE_RHR == 1);
        @(posedge Clk);
        #1;
        
        // Check received data
        if (RD[7:0] !== actual_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Data mismatch. Expected %02h, got %02h", actual_data, RD[7:0]); end
        end
        
        // Check error bit
        if (expected_parity_error) begin
            if (RD[8] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Expected parity error not detected"); end
            end
        end else begin
            if (RD[8] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Unexpected parity error detected"); end
            end
        end
        
        // Check RxError output
        if (expected_parity_error) begin
            if (RxError !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] RxError not asserted for parity error"); end
            end
        end else begin
            if (RxError !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] RxError asserted without parity error"); end
            end
        end
        
        // Wait for return to idle
        wait (RxIdle == 1);
        @(posedge Clk);
        #1;
        
        test_count++;
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled();
        // Test with 8-bit data, no parity
        send_frame(1, 0, 2'b00, 0, 8'hA5, 0);
        send_frame(1, 0, 2'b01, 0, 8'h5A, 0);
        send_frame(1, 0, 2'b10, 0, 8'hFF, 0);
        send_frame(1, 0, 2'b11, 0, 8'h00, 0);
        
        // Test with 7-bit data, no parity
        send_frame(0, 0, 2'b00, 0, 8'h2A, 0);
        send_frame(0, 0, 2'b01, 0, 8'h55, 0);
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode();
        // Data with odd number of 1s (parity bit should be 0)
        send_frame(1, 1, 2'b00, 0, 8'h01, 0); // 1 one -> odd, parity=0
        send_frame(1, 1, 2'b00, 0, 8'h03, 0); // 2 ones -> even, parity=1
        send_frame(1, 1, 2'b00, 0, 8'hFF, 0); // 8 ones -> even, parity=1
        send_frame(1, 1, 2'b00, 0, 8'h00, 0); // 0 ones -> even, parity=1
        
        // 7-bit data
        send_frame(0, 1, 2'b00, 0, 8'h01, 0);
        send_frame(0, 1, 2'b00, 0, 8'h02, 0);
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode();
        // Data with even number of 1s (parity bit should be 0)
        send_frame(1, 1, 2'b01, 0, 8'h00, 0); // 0 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'h03, 0); // 2 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'hFF, 0); // 8 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'h01, 0); // 1 one -> odd, parity=1
        
        // 7-bit data
        send_frame(0, 1, 2'b01, 0, 8'h00, 0);
        send_frame(0, 1, 2'b01, 0, 8'h01, 0);
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero();
        // Parity bit should always be 0
        send_frame(1, 1, 2'b10, 0, 8'h00, 0);
        send_frame(1, 1, 2'b10, 0, 8'hFF, 0);
        send_frame(1, 1, 2'b10, 0, 8'h55, 0);
        send_frame(1, 1, 2'b10, 0, 8'hAA, 0);
        
        // 7-bit data
        send_frame(0, 1, 2'b10, 0, 8'h00, 0);
        send_frame(0, 1, 2'b10, 0, 8'h7F, 0);
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one();
        // Parity bit should always be 1
        send_frame(1, 1, 2'b11, 0, 8'h00, 0);
        send_frame(1, 1, 2'b11, 0, 8'hFF, 0);
        send_frame(1, 1, 2'b11, 0, 8'h55, 0);
        send_frame(1, 1, 2'b11, 0, 8'hAA, 0);
        
        // 7-bit data
        send_frame(0, 1, 2'b11, 0, 8'h00, 0);
        send_frame(0, 1, 2'b11, 0, 8'h7F, 0);
    endtask
    
    // Test 6: Parity errors
    task test_parity_errors();
        // Odd parity error
        send_frame(1, 1, 2'b00, 0, 8'h01, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b00, 0, 8'h03, 1); // Should have parity=1, send 0
        
        // Even parity error
        send_frame(1, 1, 2'b01, 0, 8'h00, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b01, 0, 8'h03, 1); // Should have parity=0, send 1
        
        // Stick 0 parity error
        send_frame(1, 1, 2'b10, 0, 8'h00, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b10, 0, 8'hFF, 1); // Should have parity=0, send 1
        
        // Stick 1 parity error
        send_frame(1, 1, 2'b11, 0, 8'h00, 1); // Should have parity=1, send 0
        send_frame(1, 1, 2'b11, 0, 8'hFF, 1); // Should have parity=1, send 0
        
        // 7-bit data parity errors
        send_frame(0, 1, 2'b00, 0, 8'h01, 1);
        send_frame(0, 1, 2'b01, 0, 8'h00, 1);
    endtask
    
    // Test 7: Parity no error (already covered in modes, but add more)
    task test_parity_no_error();
        // Various combinations with correct parity
        send_frame(1, 1, 2'b00, 0, 8'h10, 0);
        send_frame(1, 1, 2'b01, 0, 8'h20, 0);
        send_frame(1, 1, 2'b10, 0, 8'h30, 0);
        send_frame(1, 1, 2'b11, 0, 8'h40, 0);
        
        // With 2 stop bits
        send_frame(1, 1, 2'b00, 1, 8'h50, 0);
        send_frame(1, 1, 2'b01, 1, 8'h60, 0);
        send_frame(1, 1, 2'b10, 1, 8'h70, 0);
        send_frame(1, 1, 2'b11, 1, 8'h80, 0);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Enable clock enable
        CE_16x = 1;
        
        // Run all tests
        test_parity_disabled();
        test_odd_mode();
        test_even_mode();
        test_stick_mode_zero();
        test_stick_mode_one();
        test_parity_errors();
        test_parity_no_error();
        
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
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
            CE_16x = 0;
            RxD = 1;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to send one clock enable pulse
    task send_ce;
        begin
            @(negedge Clk);
            CE_16x = 1;
            @(negedge Clk);
            CE_16x = 0;
        end
    endtask
    
    // Task to send a complete UART frame
    // data: 7 or 8 bits based on Len
    // parity: 0 for none, 1 for odd, 2 for even, 3 for stick 0, 4 for stick 1
    // stop: 0 for 1 stop bit, 1 for 2 stop bits
    // Returns 1 if frame valid, 0 if error expected
    task send_uart_frame;
        input [7:0] data;
        input parity_mode; // 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
        input stop_bits;   // 0=1 stop, 1=2 stop
        input expect_error; // 1 if expecting error
        output reg frame_valid;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        reg [8:0] expected_rd;
        reg expected_we;
        reg expected_error;
        begin
            // Wait for idle state
            wait(RxIdle);
            
            // Send start bit
            @(negedge Clk);
            RxD = 0;
            send_ce; // Sample start bit
            
            // Send data bits
            data_bits = (Len == 0) ? {1'b0, data[6:0]} : data;
            for (i = 0; i < (Len == 0 ? 7 : 8); i = i + 1) begin
                @(negedge Clk);
                RxD = data_bits[i];
                send_ce;
            end
            
            // Send parity bit if enabled
            if (ParEn) begin
                // Calculate parity
                case (parity_mode)
                    1: parity_bit = ^data_bits[6:0]; // odd
                    2: parity_bit = ~^data_bits[6:0]; // even
                    3: parity_bit = 0; // stick 0
                    4: parity_bit = 1; // stick 1
                    default: parity_bit = 0;
                endcase
                @(negedge Clk);
                RxD = parity_bit;
                send_ce;
            end
            
            // Send stop bits
            if (stop_bits == 0) begin
                // One stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check stop state
                if (!RxStop) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during stop bit"); end
                end
                // Check WE_RHR after stop bit
                @(negedge Clk);
                if (expect_error) begin
                    if (WE_RHR) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on error"); end
                    end
                end else begin
                    if (!WE_RHR) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after valid stop bit"); end
                    end
                end
            end else begin
                // Two stop bits
                // First stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check first stop state
                if (!RxStop) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during first stop bit"); end
                end
                // Second stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check still in stop state
                if (!RxStop) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during second stop bit"); end
                end
                // Check WE_RHR after second stop bit
                @(negedge Clk);
                if (expect_error) begin
                    if (WE_RHR) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on error"); end
                    end
                end else begin
                    if (!WE_RHR) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after valid stop bits"); end
                    end
                end
            end
            
            // Check error flag
            if (expect_error) begin
                if (!RxError) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError to be asserted"); end
                end
            end else begin
                if (RxError) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxError should not be asserted for valid frame"); end
                end
            end
            
            frame_valid = !expect_error;
        end
    endtask
    
    // Test 1: One stop bit mode with valid stop
    task test_one_stop_valid;
        reg frame_valid;
        begin
            $display("Test: one_stop_mode valid");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            send_uart_frame(8'h55, 0, 0, 0, frame_valid);
            if (!frame_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid one-stop frame reported as error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Two stop bits mode with valid stop
    task test_two_stop_valid;
        reg frame_valid;
        begin
            $display("Test: two_stop_mode valid");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            send_uart_frame(8'hAA, 0, 1, 0, frame_valid);
            if (!frame_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid two-stop frame reported as error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: One stop bit mode with invalid stop (0 instead of 1)
    task test_one_stop_invalid;
        reg frame_valid;
        integer i;
        begin
            $display("Test: one_stop_mode invalid");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            // Send frame with invalid stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send invalid stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid stop bit"); end
            end
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Two stop bits mode with invalid first stop
    task test_two_stop_invalid_first;
        reg frame_valid;
        integer i;
        begin
            $display("Test: two_stop_mode invalid first stop");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send frame with invalid first stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send invalid first stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid first stop bit"); end
            end
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Two stop bits mode with invalid second stop
    task test_two_stop_invalid_second;
        reg frame_valid;
        integer i;
        begin
            $display("Test: two_stop_mode invalid second stop");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send frame with invalid second stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send first stop bit (valid)
            @(negedge Clk);
            RxD = 1;
            send_ce;
            
            // Send invalid second stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid second stop bit"); end
            end
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Check state transitions during stop bits
    task test_stop_state_transitions;
        integer i;
        begin
            $display("Test: stop state transitions");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            // Send valid frame and check states
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            
            // Check we're in stop state
            if (!RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during stop bit"); end
            end
            
            // Check WE_RHR is asserted
            @(negedge Clk);
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after stop bit"); end
            end
            
            // Check we return to idle
            @(negedge Clk);
            if (!RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Not returned to idle after frame"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Check first_stop_state and second_stop_state for two stop bits
    task test_two_stop_states;
        integer i;
        begin
            $display("Test: two stop states");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send valid frame with two stop bits
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // First stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            if (!RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during first stop bit"); end
            end
            
            // Second stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            if (!RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during second stop bit"); end
            end
            
            // Check WE_RHR after second stop
            @(negedge Clk);
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after two stop bits"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: Check valid_stop with parity enabled
    task test_valid_stop_with_parity;
        reg frame_valid;
        begin
            $display("Test: valid stop with parity");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with odd parity
            send_uart_frame(8'h55, 1, 0, 0, frame_valid);
            if (!frame_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid frame with parity reported as error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 9: Check invalid_stop with parity enabled
    task test_invalid_stop_with_parity;
        integer i;
        begin
            $display("Test: invalid stop with parity");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with invalid stop
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send parity bit (odd for 0x55)
            @(negedge Clk);
            RxD = ^8'h55; // Odd parity
            send_ce;
            
            // Send invalid stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error with parity enabled"); end
            end
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 10: Check 7-bit data mode with stop bits
    task test_7bit_data_stop;
        reg frame_valid;
        begin
            $display("Test: 7-bit data with stop bits");
            reset_dut;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            
            // Send 7-bit frame
            send_uart_frame(8'h55, 0, 0, 0, frame_valid);
            if (!frame_valid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid 7-bit frame reported as error"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Wait for reset
        #(CLK_PERIOD*2);
        Rst = 0;
        #(CLK_PERIOD*2);
        
        // Run all tests
        test_one_stop_valid;
        test_two_stop_valid;
        test_one_stop_invalid;
        test_two_stop_invalid_first;
        test_two_stop_invalid_second;
        test_stop_state_transitions;
        test_two_stop_states;
        test_valid_stop_with_parity;
        test_invalid_stop_with_parity;
        test_7bit_data_stop;
        
        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_OUTPUT =====
module tb_REQ_RECEIVE_OUTPUT;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to send a UART frame
    // data: 7 or 8 bits based on Len
    // parity_en: enable parity
    // parity_type: 00=odd, 01=even, 10/11=stick
    // stop_bits: 1 or 2
    // expected_rd: expected RD output
    // expected_we: expected WE_RHR
    task send_frame;
        input [7:0] data;
        input len_bit;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input [8:0] expected_rd;
        input expected_we;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        begin
            num_data_bits = len_bit ? 8 : 7;
            num_stop_bits = stop_bits ? 2 : 1;
            data_bits = data & (len_bit ? 8'hFF : 8'h7F);
            
            // Calculate parity if enabled
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^data_bits; // odd
                    2'b01: parity_bit = ~(^data_bits); // even
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
            end else begin
                parity_bit = 0;
            end
            
            // Wait for idle state
            wait(RxIdle);
            @(negedge Clk);
            
            // Send start bit
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Send data bits LSB first
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                repeat(16) @(negedge Clk);
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                repeat(16) @(negedge Clk);
            end
            
            // Send stop bits
            RxD = 1;
            repeat(16 * num_stop_bits) @(negedge Clk);
            
            // Check outputs after frame complete
            @(negedge Clk);
            test_count = test_count + 1;
            
            if (WE_RHR !== expected_we) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR mismatch: expected %0d, got %0d", expected_we, WE_RHR); end
            end
            
            if (expected_we && (RD !== expected_rd)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD mismatch: expected %0h, got %0h", expected_rd, RD); end
            end
            
            // Wait for WE_RHR to deassert
            @(negedge Clk);
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR not deasserted after frame"); end
            end
        end
    endtask
    
    // Test 1: output_enabled - normal reception with data output
    task test_output_enabled;
        begin
            $display("Test: output_enabled");
            reset_dut;
            send_frame(8'h55, 1'b1, 1'b0, 2'b00, 1'b0, 9'h155, 1'b1);
        end
    endtask
    
    // Test 2: output_disabled - no data output when WE_RHR not asserted
    task test_output_disabled;
        begin
            $display("Test: output_disabled");
            reset_dut;
            // Send frame with error to prevent WE_RHR assertion
            // Force framing error by sending wrong stop bit
            @(negedge Clk);
            RxD = 0; // start bit
            repeat(16) @(negedge Clk);
            // Send 8 data bits
            for (integer i = 0; i < 8; i = i + 1) begin
                RxD = 1;
                repeat(16) @(negedge Clk);
            end
            // Send stop bit as 0 (framing error)
            RxD = 0;
            repeat(16) @(negedge Clk);
            @(negedge Clk);
            test_count = test_count + 1;
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 0 on framing error"); end
            end
            if (RD !== 9'h000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should be 0 when no valid data"); end
            end
        end
    endtask
    
    // Test 3: valid_output_zero - data output of all zeros
    task test_valid_output_zero;
        begin
            $display("Test: valid_output_zero");
            reset_dut;
            send_frame(8'h00, 1'b1, 1'b0, 2'b00, 1'b0, 9'h000, 1'b1);
        end
    endtask
    
    // Test 4: valid_output_nonzero - data output of non-zero value
    task test_valid_output_nonzero;
        begin
            $display("Test: valid_output_nonzero");
            reset_dut;
            send_frame(8'hA5, 1'b1, 1'b0, 2'b00, 1'b0, 9'h0A5, 1'b1);
        end
    endtask
    
    // Test 5: error_output_enabled - error bit set in RD
    task test_error_output_enabled;
        begin
            $display("Test: error_output_enabled");
            reset_dut;
            // Send frame with parity error
            // Configure parity enabled, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            @(negedge Clk);
            
            // Send frame with wrong parity
            RxD = 0; // start bit
            repeat(16) @(negedge Clk);
            // Send data 0x55 (odd number of 1s)
            for (integer i = 0; i < 8; i = i + 1) begin
                RxD = (8'h55 >> i) & 1;
                repeat(16) @(negedge Clk);
            end
            // Send parity bit (should be 0 for even parity, send 1 to cause error)
            RxD = 1;
            repeat(16) @(negedge Clk);
            // Send stop bit
            RxD = 1;
            repeat(16) @(negedge Clk);
            @(negedge Clk);
            test_count = test_count + 1;
            
            // Check that WE_RHR is asserted and RD has error bit set
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 1 even with parity error"); end
            end
            // RD[8] should be 1 for parity error
            if (RD[8] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error bit should be set in RD"); end
            end
            // Data bits should still be received
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Data bits mismatch in error case"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 1;
        CE_16x = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Wait for reset
        #100;
        Rst = 0;
        #100;
        
        // Run tests
        test_output_enabled;
        test_output_disabled;
        test_valid_output_zero;
        test_valid_output_nonzero;
        test_error_output_enabled;
        
        // All tests passed
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_STOP_BITS u_REQ_STOP_BITS();
    tb_REQ_RECEIVE_OUTPUT u_REQ_RECEIVE_OUTPUT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_RECEIVE_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
