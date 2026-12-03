module tb_REQ_START_DETECTION;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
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
    
    // Clock generation (100MHz)
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset and initialize
    task apply_reset;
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
            // Provide CE_16x pulses to let FSM settle into idle state
            repeat (4) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
        end
    endtask
    
    // Task to wait for a specific number of clock cycles with CE_16x pulses
    task wait_cycles_with_ce(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
        end
    endtask
    
    // Task to check a condition
    task check_condition(input bit condition, input [255:0] message);
        begin
            test_count = test_count + 1;
            if (!condition) begin
                $fatal(1, "FAIL: [REQ_START_DETECTION] %s", message);
            end
        end
    endtask
    
    // Task to simulate one CE_16x pulse
    task pulse_ce;
        begin
            @(posedge Clk);
            #1;
            CE_16x = 1;
            @(posedge Clk);
            #1;
            CE_16x = 0;
        end
    endtask
    
    // Test 1: waiting_high - RxD high, should stay in idle/wait state
    task test_waiting_high;
        begin
            $display("  Testing waiting_high scenario...");
            apply_reset();
            
            // Set configuration
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for a few cycles with RxD high
            wait_cycles_with_ce(5);
            
            // Check that we're in idle/wait state
            check_condition(RxIdle === 1, "RxIdle should be high when RxD is high");
            check_condition(RxWait === 1, "RxWait should be high when waiting for start bit");
            check_condition(RxStart === 0, "RxStart should be low when no start bit detected");
            check_condition(RxShift === 0, "RxShift should be low in idle state");
            check_condition(RxParity === 0, "RxParity should be low in idle state");
            check_condition(RxStop === 0, "RxStop should be low in idle state");
            check_condition(RxError === 0, "RxError should be low in idle state");
            check_condition(WE_RHR === 0, "WE_RHR should be low in idle state");
        end
    endtask
    
    // Test 2: idle_low - RxD goes low but not confirmed as start bit
    task test_idle_low;
        begin
            $display("  Testing idle_low scenario...");
            apply_reset();
            
            // Set configuration
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for idle state
            wait_cycles_with_ce(2);
            
            // Drive RxD low
            RxD = 0;
            
            // Wait a few cycles (start bit not yet confirmed)
            wait_cycles_with_ce(3);
            
            // Check that we're still in idle/wait state (start bit not yet confirmed)
            check_condition(RxIdle === 1, "RxIdle should be high when start bit not confirmed");
            check_condition(RxWait === 1, "RxWait should be high when waiting for start bit");
            check_condition(RxStart === 0, "RxStart should be low before start bit confirmation");
            check_condition(RxShift === 0, "RxShift should be low before start bit confirmation");
            check_condition(RxError === 0, "RxError should be low before start bit confirmation");
        end
    endtask
    
    // Test 3: start_low - Start bit detected and confirmed
    task test_start_low;
        begin
            $display("  Testing start_low scenario...");
            apply_reset();
            
            // Set configuration
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for idle state
            wait_cycles_with_ce(2);
            
            // Drive RxD low to start a frame
            RxD = 0;
            
            // Wait for start bit detection (need CE_16x pulses)
            repeat (8) pulse_ce();
            
            // Check that start bit has been detected
            check_condition(RxStart === 1, "RxStart should be high after start bit detection");
            check_condition(RxIdle === 0, "RxIdle should be low after start bit detection");
            check_condition(RxWait === 0, "RxWait should be low after start bit detection");
            check_condition(RxShift === 0, "RxShift should be low during start bit");
            check_condition(RxError === 0, "RxError should be low during start bit");
        end
    endtask
    
    // Test 4: start_high - Start bit detected but RxD goes high (false start)
    task test_start_high;
        begin
            $display("  Testing start_high scenario...");
            apply_reset();
            
            // Set configuration
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for idle state
            wait_cycles_with_ce(2);
            
            // Drive RxD low to start a frame
            RxD = 0;
            
            // Wait for start bit detection
            repeat (8) pulse_ce();
            
            // Check start bit detected
            check_condition(RxStart === 1, "RxStart should be high after start bit detection");
            
            // Now drive RxD high (simulating false start)
            RxD = 1;
            
            // Wait a few cycles
            wait_cycles_with_ce(2);
            
            // Check that we return to idle state
            check_condition(RxIdle === 1, "RxIdle should be high after false start");
            check_condition(RxWait === 1, "RxWait should be high after false start");
            check_condition(RxStart === 0, "RxStart should be low after false start");
            check_condition(RxError === 0, "RxError should be low after false start");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_START_DETECTION tests...");
        
        // Run all test scenarios
        test_waiting_high();
        test_idle_low();
        test_start_low();
        test_start_high();
        
        // All tests passed
        $display("PASS: [REQ_START_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_START_DETECTION] Testbench timeout");
    end
    
endmodule
