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
    
    // Task to check idle state (RxD high)
    task check_idle_state();
        begin
            if (RxIdle !== 1'b1)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxIdle should be high in idle state");
            if (RxWait !== 1'b1)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait should be high in idle state");
            if (RxStart !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should be low in idle state");
            if (RxShift !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxShift should be low in idle state");
            if (RxParity !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxParity should be low in idle state");
            if (RxStop !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStop should be low in idle state");
            if (RxError !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxError should be low in idle state");
            if (WE_RHR !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] WE_RHR should be low in idle state");
        end
    endtask
    
    // Task to check waiting state (RxD low, no CE_16x)
    task check_waiting_state();
        begin
            if (RxWait !== 1'b1)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait should be high when waiting for start bit");
            if (RxStart !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should be low when waiting for start bit");
            if (RxShift !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxShift should be low when waiting for start bit");
            if (RxParity !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxParity should be low when waiting for start bit");
            if (RxStop !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStop should be low when waiting for start bit");
            if (RxError !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxError should be low when waiting for start bit");
            if (WE_RHR !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] WE_RHR should be low when waiting for start bit");
        end
    endtask
    
    // Task to check start detection
    task check_start_detection();
        begin
            if (RxStart !== 1'b1)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should be high after start bit detection");
            if (RxIdle !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxIdle should be low after start bit detection");
            if (RxWait !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxWait should be low after start bit detection");
            if (RxShift !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxShift should be low during start bit");
            if (RxParity !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxParity should be low during start bit");
            if (RxStop !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStop should be low during start bit");
            if (RxError !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxError should be low during start bit");
            if (WE_RHR !== 1'b0)
                $fatal(1, "FAIL: [REQ_START_DETECTION] WE_RHR should be low during start bit");
        end
    endtask
    
    // Task to wait for start bit detection (with proper timing)
    task wait_for_start_detection();
        begin
            // Wait for start bit to be sampled and validated
            // At 16x oversampling, start bit is 16 clock cycles
            // Detection typically occurs at midpoint (8 cycles)
            wait_cycles(8);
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
    
    // Test 2: idle_low - RxD low but no CE_16x, should stay in waiting state
    task test_idle_low();
        begin
            $display("Test: idle_low");
            apply_reset();
            RxD = 0;
            CE_16x = 0;
            wait_cycles(5);
            check_waiting_state();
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
            wait_for_start_detection();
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
            wait_for_start_detection();
            check_start_detection();
            // Now set RxD high, should still be in start state
            RxD = 1;
            wait_cycles(2);
            if (RxStart !== 1'b1)
                $fatal(1, "FAIL: [REQ_START_DETECTION] RxStart should remain high during start bit");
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
            check_waiting_state();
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
            check_waiting_state();
            // Now enable CE_16x
            CE_16x = 1;
            wait_for_start_detection();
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
            wait_for_start_detection();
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
            wait_for_start_detection();
            check_start_detection();
            
            // Test with parity enabled
            apply_reset();
            ParEn = 1;
            Par = 2'b00;
            RxD = 0;
            CE_16x = 1;
            wait_for_start_detection();
            check_start_detection();
            
            // Test with two stop bits
            apply_reset();
            NumStop = 1;
            RxD = 0;
            CE_16x = 1;
            wait_for_start_detection();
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
            check_waiting_state();
            // Apply continuous CE_16x pulses
            CE_16x = 1;
            wait_for_start_detection();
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_START_DETECTION] Testbench timeout");
    end
    
endmodule
