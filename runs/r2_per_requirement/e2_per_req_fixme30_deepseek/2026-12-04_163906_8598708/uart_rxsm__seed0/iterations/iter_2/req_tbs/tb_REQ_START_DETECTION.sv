module tb_REQ_START_DETECTION;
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
        // Wait for FSM to settle into idle state
        repeat(2) @(posedge Clk);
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
                $fatal(1, "FAIL: [REQ_START_DETECTION] Timeout waiting for idle state");
        end
        #1;
    endtask
    
    // Task to check state outputs
    task check_state(input string scenario, input logic exp_idle, input logic exp_wait, 
                     input logic exp_start, input logic exp_shift, input logic exp_parity,
                     input logic exp_stop, input logic exp_error);
        if (RxIdle !== exp_idle) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %0b got %0b", scenario, exp_idle, RxIdle);
        if (RxWait !== exp_wait) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %0b got %0b", scenario, exp_wait, RxWait);
        if (RxStart !== exp_start) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %0b got %0b", scenario, exp_start, RxStart);
        if (RxShift !== exp_shift) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %0b got %0b", scenario, exp_shift, RxShift);
        if (RxParity !== exp_parity) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %0b got %0b", scenario, exp_parity, RxParity);
        if (RxStop !== exp_stop) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %0b got %0b", scenario, exp_stop, RxStop);
        if (RxError !== exp_error) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %0b got %0b", scenario, exp_error, RxError);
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
        // Ensure RxD is high before and during reset
        Rst = 1;
        RxD = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        @(posedge Clk);
        #1;
        // Check reset state (all outputs should be low/zero)
        check_state("reset_active", 0, 0, 0, 0, 0, 0, 0);
        
        Rst = 0;
        // Wait for FSM to settle into idle state
        repeat(2) @(posedge Clk);
        #1;
        wait_idle();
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_START_DETECTION] Testbench timeout");
    end

endmodule
