module tb_REQ_START_DETECTION;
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
        .RxShift(RxShift),
        .RxParity(RxParity),
        .RxStop(RxStop),
        .RxError(RxError)
    );
    
    // Testbench variables
    integer test_count = 0;
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
            RxD = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(negedge Clk);
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        integer wait_count;
        begin
            wait_count = 0;
            while (!RxIdle && wait_count < 100) begin
                @(negedge Clk);
                wait_count++;
            end
            if (!RxIdle)
                $fatal(1, "FAIL: [REQ_START_DETECTION] DUT did not enter idle state after reset");
        end
    endtask
    
    // Task to check state outputs
    task check_state;
        input [7:0] state_id;
        input expected_idle;
        input expected_wait;
        input expected_start;
        input expected_shift;
        input expected_parity;
        input expected_stop;
        input expected_error;
        begin
            if (RxIdle !== expected_idle)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxIdle mismatch in state %0d", state_id);
            if (RxWait !== expected_wait)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait mismatch in state %0d", state_id);
            if (RxStart !== expected_start)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart mismatch in state %0d", state_id);
            if (RxShift !== expected_shift)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxShift mismatch in state %0d", state_id);
            if (RxParity !== expected_parity)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxParity mismatch in state %0d", state_id);
            if (RxStop !== expected_stop)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStop mismatch in state %0d", state_id);
            if (RxError !== expected_error)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxError mismatch in state %0d", state_id);
        end
    endtask
    
    // Task to apply CE_16x pulse
    task apply_ce_pulse;
        begin
            @(negedge Clk);
            CE_16x = 1;
            @(negedge Clk);
            CE_16x = 0;
        end
    endtask
    
    // Test 1: waiting_high - RxD high, should stay in idle/waiting
    task test_waiting_high;
        begin
            $display("  Test waiting_high: RxD stays high");
            apply_reset();
            wait_idle();
            RxD = 1;
            
            // Apply multiple CE_16x pulses
            repeat (5) begin
                apply_ce_pulse();
                check_state(1, 1, 1, 0, 0, 0, 0, 0);
            end
            test_count++;
        end
    endtask
    
    // Test 2: idle_low - RxD low while idle, should not start reception
    task test_idle_low;
        begin
            $display("  Test idle_low: RxD low in idle state");
            apply_reset();
            wait_idle();
            RxD = 0;
            
            // Apply CE_16x pulse - should still be in idle
            apply_ce_pulse();
            check_state(2, 1, 1, 0, 0, 0, 0, 0);
            
            // Restore RxD high
            RxD = 1;
            apply_ce_pulse();
            check_state(3, 1, 1, 0, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 3: start_low - RxD low with CE_16x, should detect start bit
    task test_start_low;
        begin
            $display("  Test start_low: RxD low with CE_16x detects start");
            apply_reset();
            wait_idle();
            RxD = 0;
            
            // Apply CE_16x pulse to detect start
            apply_ce_pulse();
            
            // Should be in start state
            check_state(4, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 4: start_high - RxD high after start detection, should stay in start
    task test_start_high;
        begin
            $display("  Test start_high: RxD high after start detection");
            apply_reset();
            wait_idle();
            RxD = 0;
            
            // Detect start
            apply_ce_pulse();
            check_state(5, 0, 0, 1, 0, 0, 0, 0);
            
            // RxD goes high but should stay in start state
            RxD = 1;
            apply_ce_pulse();
            check_state(6, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 5: Start bit validation - need multiple CE_16x pulses to confirm
    task test_start_validation;
        begin
            $display("  Test start_validation: Multiple CE_16x pulses for start confirmation");
            apply_reset();
            wait_idle();
            RxD = 0;
            
            // Apply multiple CE_16x pulses
            repeat (3) begin
                apply_ce_pulse();
            end
            
            // Should still be in start state (not yet shifted to data)
            check_state(7, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 6: No start detection without CE_16x
    task test_no_ce_start;
        begin
            $display("  Test no_ce_start: No start detection without CE_16x");
            apply_reset();
            wait_idle();
            RxD = 0;
            
            // Wait without CE_16x
            repeat (5) @(negedge Clk);
            
            // Should still be in idle
            check_state(8, 1, 1, 0, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 7: Start bit detection with different configurations
    task test_start_configs;
        integer config;
        reg [2:0] config_bits;
        begin
            $display("  Test start_configs: Start detection with different configs");
            
            for (config = 0; config < 8; config = config + 1) begin
                config_bits = config[2:0];
                apply_reset();
                wait_idle();
                
                // Set different configurations
                Len = config_bits[0];
                NumStop = config_bits[1];
                ParEn = config_bits[2];
                Par = 2'b00;
                
                RxD = 0;
                apply_ce_pulse();
                
                // Should detect start regardless of config
                check_state(9, 0, 0, 1, 0, 0, 0, 0);
            end
            test_count++;
        end
    endtask
    
    // Test 8: Start bit detection with parity enabled
    task test_start_parity;
        begin
            $display("  Test start_parity: Start detection with parity enabled");
            apply_reset();
            wait_idle();
            
            ParEn = 1;
            Par = 2'b00; // Odd parity
            RxD = 0;
            
            apply_ce_pulse();
            check_state(10, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 9: Start bit detection with stick parity
    task test_start_stick_parity;
        begin
            $display("  Test start_stick_parity: Start detection with stick parity");
            apply_reset();
            wait_idle();
            
            ParEn = 1;
            Par = 2'b10; // Stick parity 0
            RxD = 0;
            
            apply_ce_pulse();
            check_state(11, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 10: Start bit detection with 8-bit data
    task test_start_8bit;
        begin
            $display("  Test start_8bit: Start detection with 8-bit data");
            apply_reset();
            wait_idle();
            
            Len = 1; // 8-bit data
            RxD = 0;
            
            apply_ce_pulse();
            check_state(12, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 11: Start bit detection with two stop bits
    task test_start_2stop;
        begin
            $display("  Test start_2stop: Start detection with two stop bits");
            apply_reset();
            wait_idle();
            
            NumStop = 1; // Two stop bits
            RxD = 0;
            
            apply_ce_pulse();
            check_state(13, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 12: Start bit detection after reset
    task test_start_after_reset;
        begin
            $display("  Test start_after_reset: Start detection immediately after reset");
            apply_reset();
            
            // Should be in idle state
            check_state(14, 1, 1, 0, 0, 0, 0, 0);
            
            RxD = 0;
            apply_ce_pulse();
            check_state(15, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 13: Start bit detection with CE_16x high continuously
    task test_continuous_ce;
        begin
            $display("  Test continuous_ce: Start detection with continuous CE_16x");
            apply_reset();
            wait_idle();
            
            RxD = 0;
            CE_16x = 1;
            
            // Wait a few clock cycles
            repeat (3) @(negedge Clk);
            
            // Should be in start state
            check_state(16, 0, 0, 1, 0, 0, 0, 0);
            
            CE_16x = 0;
            test_count++;
        end
    endtask
    
    // Test 14: Start bit detection with glitch on RxD
    task test_start_glitch;
        begin
            $display("  Test start_glitch: Start detection with RxD glitch");
            apply_reset();
            wait_idle();
            
            // Glitch: RxD goes low then high quickly
            RxD = 0;
            @(negedge Clk);
            RxD = 1;
            @(negedge Clk);
            
            // Should still be in idle
            check_state(17, 1, 1, 0, 0, 0, 0, 0);
            
            // Now apply CE_16x with RxD low
            RxD = 0;
            apply_ce_pulse();
            check_state(18, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 15: Start bit detection with CE_16x pulse timing
    task test_ce_timing;
        begin
            $display("  Test ce_timing: Start detection with CE_16x pulse timing");
            apply_reset();
            wait_idle();
            
            RxD = 0;
            
            // Apply CE_16x at different times
            @(negedge Clk);
            CE_16x = 1;
            @(posedge Clk);
            CE_16x = 0;
            
            // Should detect start
            check_state(19, 0, 0, 1, 0, 0, 0, 0);
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        $display("Starting REQ_START_DETECTION tests");
        
        // Run all tests
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();
        test_start_validation();
        test_no_ce_start();
        test_start_configs();
        test_start_parity();
        test_start_stick_parity();
        test_start_8bit();
        test_start_2stop();
        test_start_after_reset();
        test_continuous_ce();
        test_start_glitch();
        test_ce_timing();
        
        $display("Completed %0d tests", test_count);
        $display("PASS: [REQ_START_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_START_DETECTION] Testbench timeout");
    end

endmodule
