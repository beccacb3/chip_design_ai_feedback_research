`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Task to check reset state
    task check_reset_state;
        input string context;
        begin
            // Wait for reset to propagate through sequential logic
            repeat (2) @(posedge Clk);
            #1;
            
            if (RD !== 9'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not reset to 0 (%s)", context); end
            if (WE_RHR !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset to 0 (%s)", context); end
            if (RxWait !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not set to 1 (%s)", context); end
            if (RxIdle !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not set to 1 (%s)", context); end
            if (RxStart !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not reset to 0 (%s)", context); end
            if (RxShift !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not reset to 0 (%s)", context); end
            if (RxParity !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not reset to 0 (%s)", context); end
            if (RxStop !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not reset to 0 (%s)", context); end
            if (RxError !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not reset to 0 (%s)", context); end
        end
    endtask
    
    // Task to check idle state after reset release
    task check_idle_state;
        input string context;
        begin
            // Wait for state to settle after reset release
            repeat (2) @(posedge Clk);
            #1;
            
            if (RxWait !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release (%s)", context); end
            if (RxIdle !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after reset release (%s)", context); end
            if (RxStart !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release (%s)", context); end
            if (RxShift !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release (%s)", context); end
            if (RxParity !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release (%s)", context); end
            if (RxStop !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release (%s)", context); end
            if (RxError !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release (%s)", context); end
            if (WE_RHR !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 after reset release (%s)", context); end
            if (RD !== 9'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not 0 after reset release (%s)", context); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Wait for initial stabilization
        #10;
        
        // Test 1: Reset asserted from initial state
        Rst = 1;
        check_reset_state("initial reset");
        
        // Test 2: Reset released - should remain idle
        Rst = 0;
        check_idle_state("after initial reset release");
        
        // Test 3: Reset asserted during activity
        // First, simulate some activity
        CE_16x = 1;
        RxD = 0; // Start bit
        repeat (2) @(posedge Clk);
        #1;
        
        // Now assert reset during activity
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        check_reset_state("reset during activity");
        
        // Test 4: Reset released after activity
        Rst = 0;
        check_idle_state("after activity reset release");
        
        // Test 5: Verify reset works with different configurations
        // Test with 8-bit data, 2 stop bits, even parity
        Rst = 1;
        Len = 1;
        NumStop = 1;
        ParEn = 1;
        Par = 2'b01;
        check_reset_state("reset with different config");
        
        Rst = 0;
        check_idle_state("after config reset release");
        
        // Test 6: Verify reset clears any partial reception
        // Start a reception
        CE_16x = 1;
        RxD = 0; // Start bit
        repeat (3) @(posedge Clk);
        #1;
        
        // Assert reset mid-reception
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        check_reset_state("reset mid-reception");
        
        // Release reset and verify clean state
        Rst = 0;
        check_idle_state("after mid-reception reset release");
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_TIMING =====
module tb_REQ_RECEIVE_TIMING;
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
    
    // Task to wait for specific state (no break statement)
    task wait_for_state;
        input [3:0] expected_state;
        input integer timeout;
        integer i;
        reg found;
        begin
            found = 0;
            for (i = 0; i < timeout; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (dut.RxSM == expected_state) begin
                    found = 1;
                    i = timeout; // exit loop
                end
            end
            if (!found) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Timeout waiting for state %0d, current state %0d", expected_state, dut.RxSM); end
            end
        end
    endtask
    
    // Task to check sampling enabled behavior
    task check_sampling_enabled;
        integer i;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Sampling enabled - CE_16x active", test_num);
            
            reset_dut();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Start bit detection
            RxD = 0;
            CE_16x = 1;
            
            // Wait for start state
            wait_for_state(4'd1, 100); // pRcvStart state
            
            // Verify RxStart is asserted
            if (!RxStart) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted in start state"); end
            end
            
            // Check that CE_16x enables sampling
            // Send 8 data bits (0x55 = 01010101)
            // Each bit should be sampled when CE_16x is high
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (CE_16x) begin
                    // Verify bit counter increments (check after first bit)
                    if (i == 0) begin
                        if (dut.BCnt != 1) begin
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Bit counter not incrementing with CE_16x"); end
                        end
                    end
                end
            end
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            $display("  Sampling enabled test passed");
        end
    endtask
    
    // Task to check sampling disabled behavior
    task check_sampling_disabled;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Sampling disabled - CE_16x inactive", test_num);
            
            reset_dut();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Start bit detection
            RxD = 0;
            CE_16x = 0;
            
            // Wait a few clocks - should not enter start state
            repeat(5) @(posedge Clk);
            #1;
            
            if (dut.RxSM != 4'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x enabled"); end
            end
            
            // Now enable CE_16x
            CE_16x = 1;
            wait_for_state(4'd1, 100); // Should enter start state
            
            // Verify RxStart is asserted
            if (!RxStart) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after CE_16x enabled"); end
            end
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            $display("  Sampling disabled test passed");
        end
    endtask
    
    // Task to check terminal count behavior
    task check_terminal_count;
        integer i;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Terminal count behavior", test_num);
            
            reset_dut();
            
            // Configure: 7 data bits, 1 stop bit, no parity
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Start bit detection
            RxD = 0;
            CE_16x = 1;
            
            // Wait for start state
            wait_for_state(4'd1, 100);
            
            // Send 7 data bits (0x55 = 1010101)
            for (i = 0; i < 7; i = i + 1) begin
                @(posedge Clk);
                #1;
            end
            
            // Check that terminal count is reached after 7 bits
            if (!dut.TC_BCnt) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Terminal count not reached after 7 data bits"); end
            end
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            $display("  Terminal count test passed");
        end
    endtask
    
    // Task to check FSM enabled behavior
    task check_fsm_enabled;
        integer i;
        begin
            test_num = test_num + 1;
            $display("Test %0d: FSM enabled behavior", test_num);
            
            reset_dut();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Start bit detection
            RxD = 0;
            CE_16x = 1;
            
            // Wait for start state
            wait_for_state(4'd1, 100);
            
            // Verify FSM transitions through states
            // Send data bits
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
            end
            
            // Should be in shift state
            if (dut.RxSM != 4'd2) begin // pRcvShift state
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in shift state after data bits"); end
            end
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            // Should be back to idle
            if (dut.RxSM != 4'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not back to idle after frame complete"); end
            end
            
            $display("  FSM enabled test passed");
        end
    endtask
    
    // Task to check CE_16x gating of FSM advancement
    task check_ce_gating;
        begin
            test_num = test_num + 1;
            $display("Test %0d: CE_16x gating of FSM advancement", test_num);
            
            reset_dut();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Start bit detection
            RxD = 0;
            CE_16x = 1;
            
            // Wait for start state
            wait_for_state(4'd1, 100);
            
            // Disable CE_16x
            CE_16x = 0;
            
            // Try to advance FSM
            repeat(5) @(posedge Clk);
            #1;
            
            // FSM should not advance
            if (dut.RxSM != 4'd1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x"); end
            end
            
            // Re-enable CE_16x
            CE_16x = 1;
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            $display("  CE_16x gating test passed");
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
        check_sampling_enabled();
        check_sampling_disabled();
        check_terminal_count();
        check_fsm_enabled();
        check_ce_gating();
        
        // All tests passed
        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Global timeout"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s", message); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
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
    
    // Task to generate one CE_16x pulse
    task pulse_ce;
        begin
            @(negedge Clk);
            CE_16x = 1;
            @(posedge Clk);
            #1;
            CE_16x = 0;
        end
    endtask
    
    // Task to send one UART frame
    // data: data to send (7 or 8 bits)
    // len: 0 for 7-bit, 1 for 8-bit
    task send_frame;
        input [7:0] data;
        input len;
        integer i;
        reg [7:0] expected_data;
        integer timeout_count;
        begin
            // Wait for idle state with timeout
            timeout_count = 0;
            while (RxIdle !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxIdle"); end
                end
            end
            #1;
            
            // Send start bit (falling edge)
            RxD = 0;
            // Wait for start bit detection
            timeout_count = 0;
            while (RxStart !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxStart"); end
                end
            end
            
            // Send data bits LSB first
            for (i = 0; i < (len ? 8 : 7); i = i + 1) begin
                RxD = data[i];
                // Wait for shift state
                timeout_count = 0;
                while (RxShift !== 1) begin
                    pulse_ce;
                    timeout_count = timeout_count + 1;
                    if (timeout_count > 100) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxShift"); end
                    end
                end
                // Advance through the bit
                repeat(15) pulse_ce;
            end
            
            // Send stop bit(s)
            RxD = 1;
            // Wait for stop state
            timeout_count = 0;
            while (RxStop !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxStop"); end
                end
            end
            // Complete the stop bit
            repeat(15) pulse_ce;
            
            if (NumStop) begin
                // Second stop bit
                repeat(16) pulse_ce;
            end
            
            // Wait for WE_RHR to assert with timeout
            timeout_count = 0;
            while (WE_RHR !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR"); end
                end
            end
            #1;
            
            // Check received data
            expected_data = len ? data : (data & 7'h7F);
            if (RD[7:0] !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]); end
            end
            
            // Check RD[8] (error bit) should be 0 for valid frame
            if (RD[8] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error bit set for valid frame"); end
            end
            
            // Wait for WE_RHR to deassert with timeout
            timeout_count = 0;
            while (WE_RHR !== 0) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR deassert"); end
                end
            end
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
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
        reset_dut;
        
        // Test length_zero: 7-bit mode
        $display("Testing 7-bit mode (length_zero)");
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        
        // Test receive_zero: all zeros
        send_frame(8'h00, 0);
        
        // Test receive_one: all ones
        send_frame(8'h7F, 0);
        
        // Test last_bit_seven: last bit (bit 6) set
        send_frame(8'h40, 0);
        
        // Test length_one: 8-bit mode
        $display("Testing 8-bit mode (length_one)");
        Len = 1;
        
        // Test receive_zero: all zeros
        send_frame(8'h00, 1);
        
        // Test receive_one: all ones
        send_frame(8'hFF, 1);
        
        // Test last_bit_eight: last bit (bit 7) set
        send_frame(8'h80, 1);
        
        // Test with two stop bits
        $display("Testing with two stop bits");
        NumStop = 1;
        Len = 0;
        send_frame(8'h55, 0);
        Len = 1;
        send_frame(8'hAA, 1);
        
        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
    integer error_count;
    integer test_num;
    
    // DUT instantiation
    UART_RXSM dut (
        .Rst(Rst), .Clk(Clk), .CE_16x(CE_16x), .Len(Len), .NumStop(NumStop),
        .ParEn(ParEn), .Par(Par), .RxD(RxD), .RD(RD), .WE_RHR(WE_RHR),
        .RxWait(RxWait), .RxIdle(RxIdle), .RxStart(RxStart), .RxShift(RxShift),
        .RxParity(RxParity), .RxStop(RxStop), .RxError(RxError)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    // data: 7 or 8 bits data
    // parity_en: 0/1
    // parity_type: 2'b00=odd, 2'b01=even, 2'b10=stick0, 2'b11=stick1
    // data_bits: number of data bits (7 or 8)
    // stop_bits: 1 or 2
    // corrupt_parity: 1 to force parity error
    // corrupt_stop: 1 to force framing error
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input data_bits;
        input stop_bits;
        input corrupt_parity;
        input corrupt_stop;
        reg [7:0] frame;
        integer i;
        reg parity_bit;
        reg [7:0] data_mask;
        begin
            // Build frame: start bit (0), data bits LSB first, parity, stop bits
            frame = data;
            
            // Calculate parity using full 8-bit frame, mask for data bits
            if (data_bits == 7) begin
                data_mask = 8'h7F;
            end else begin
                data_mask = 8'hFF;
            end
            
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^(frame & data_mask); // odd
                    2'b01: parity_bit = ~(^(frame & data_mask)); // even
                    2'b10: parity_bit = 0; // stick 0
                    2'b11: parity_bit = 1; // stick 1
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
            end
            
            // Send start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Send data bits LSB first
            for (i = 0; i < data_bits; i++) begin
                RxD = frame[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            if (corrupt_stop) begin
                RxD = 0; // framing error
            end else begin
                RxD = 1;
            end
            repeat (16) @(posedge Clk);
            #1;
            
            if (stop_bits == 2) begin
                if (corrupt_stop) begin
                    RxD = 0;
                end else begin
                    RxD = 1;
                end
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check WE_RHR and RD
    task check_receive;
        input [7:0] expected_data;
        input expected_error;
        input data_bits;
        reg [7:0] data_mask;
        reg [7:0] received_data;
        begin
            // Wait for WE_RHR to assert
            wait (WE_RHR == 1);
            #1;
            
            // Build mask based on data_bits
            if (data_bits == 7) begin
                data_mask = 8'h7F;
            end else begin
                data_mask = 8'hFF;
            end
            
            // Extract received data bits
            received_data = RD[7:0] & data_mask;
            
            // Check data
            if (received_data !== (expected_data & data_mask)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Data mismatch: expected %0d, got %0d", 
                       (expected_data & data_mask), received_data); end
            end
            
            // Check error bit (bit 8)
            if (RD[8] !== expected_error) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch: expected %0d, got %0d",
                       expected_error, RD[8]); end
            end
            
            // Wait for WE_RHR to deassert
            wait (WE_RHR == 0);
            #1;
        end
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled;
        begin
            $display("Test: parity_disabled");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 0; // parity disabled
            Par = 2'b00;
            
            // Send 7-bit data 0x55 with no parity
            send_frame(8'h55, 0, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with no parity
            send_frame(8'h2A, 0, 2'b00, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1; // 8 bits
            send_frame(8'hA5, 0, 2'b00, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode;
        begin
            $display("Test: odd_mode");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 (odd number of 1s, parity=0)
            send_frame(8'h55, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A (even number of 1s, parity=1)
            send_frame(8'h2A, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b00, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode;
        begin
            $display("Test: even_mode");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b01; // even parity
            
            // Send 7-bit data 0x55 (odd number of 1s, parity=1)
            send_frame(8'h55, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A (even number of 1s, parity=0)
            send_frame(8'h2A, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b01, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero;
        begin
            $display("Test: stick_mode_zero");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b10; // stick 0 parity
            
            // Send 7-bit data 0x55 with parity=0
            send_frame(8'h55, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with parity=0
            send_frame(8'h2A, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b10, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one;
        begin
            $display("Test: stick_mode_one");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b11; // stick 1 parity
            
            // Send 7-bit data 0x55 with parity=1
            send_frame(8'h55, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with parity=1
            send_frame(8'h2A, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b11, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 6: Parity error detection
    task test_parity_error;
        begin
            $display("Test: parity_error");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 with wrong parity (should be 0, send 1)
            send_frame(8'h55, 1, 2'b00, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
            
            // Test even parity error
            Par = 2'b01; // even parity
            send_frame(8'h2A, 1, 2'b01, 7, 1, 1, 0);
            check_receive(8'h2A, 1, 7); // expect error bit set
            
            // Test stick 0 parity error
            Par = 2'b10; // stick 0
            send_frame(8'h55, 1, 2'b10, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
            
            // Test stick 1 parity error
            Par = 2'b11; // stick 1
            send_frame(8'h55, 1, 2'b11, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
        end
    endtask
    
    // Test 7: Parity no error (already covered in other tests, but explicit)
    task test_parity_no_error;
        begin
            $display("Test: parity_no_error");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 with correct parity
            send_frame(8'h55, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
            
            // Test even parity no error
            Par = 2'b01;
            send_frame(8'h2A, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7); // no error expected
            
            // Test stick 0 no error
            Par = 2'b10;
            send_frame(8'h55, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
            
            // Test stick 1 no error
            Par = 2'b11;
            send_frame(8'h55, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
        end
    endtask
    
    // Main test sequence
    initial begin
        error_count = 0;
        test_num = 0;
        
        // Run all tests
        test_parity_disabled;
        test_odd_mode;
        test_even_mode;
        test_stick_mode_zero;
        test_stick_mode_one;
        test_parity_error;
        test_parity_no_error;
        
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
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len; // 0=7bits, 1=8bits
        input force_stop_error;
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [7:0] data_mask;
        begin
            // Configure DUT
            Len = data_len;
            NumStop = (stop_bits == 2) ? 1 : 0;
            ParEn = parity_en;
            Par = parity_type;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            data_to_send = data;
            if (data_len == 0) begin
                data_mask = 8'h7F; // 7-bit mask
            end else begin
                data_mask = 8'hFF; // 8-bit mask
            end
            
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity if enabled
            if (parity_en) begin
                // Calculate parity using fixed-width operations
                case (parity_type)
                    2'b00: begin
                        if (data_len == 1)
                            parity_bit = ^data_to_send[7:0];
                        else
                            parity_bit = ^data_to_send[6:0];
                    end
                    2'b01: begin
                        if (data_len == 1)
                            parity_bit = ~(^data_to_send[7:0]);
                        else
                            parity_bit = ~(^data_to_send[6:0]);
                    end
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bit(s)
            if (force_stop_error) begin
                RxD = 0; // Invalid stop bit
            end else begin
                RxD = 1; // Valid stop bit
            end
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit if configured
            if (stop_bits == 2) begin
                if (force_stop_error) begin
                    RxD = 0; // Invalid second stop bit
                end else begin
                    RxD = 1; // Valid second stop bit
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
    
    // Test 1: One stop bit mode - valid frame
    task test_one_stop_valid;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 1 stop bit
            send_frame(8'h55, 0, 2'b00, 1, 1, 0);
            
            // Check WE_RHR was asserted
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - WE_RHR not asserted"); end
            end
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - unexpected error"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - data mismatch"); end
            end
            
            // Check stop state was entered
            if (RxStop !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - RxStop not asserted"); end
            end
        end
    endtask
    
    // Test 2: Two stop bits mode - valid frame
    task test_two_stop_valid;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 2 stop bits
            send_frame(8'hAA, 0, 2'b00, 2, 1, 0);
            
            // Check WE_RHR was asserted
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - WE_RHR not asserted"); end
            end
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - unexpected error"); end
            end
            
            // Check data
            if (RD[7:0] !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - data mismatch"); end
            end
        end
    endtask
    
    // Test 3: First stop bit state check
    task test_first_stop_state;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check we're in stop state
            if (RxStop !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] First stop bit - RxStop not asserted"); end
            end
            
            // Check WE_RHR not yet asserted (waiting for second stop)
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] First stop bit - WE_RHR asserted too early"); end
            end
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR now asserted
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - WE_RHR not asserted"); end
            end
        end
    endtask
    
    // Test 4: Second stop bit state check
    task test_second_stop_state;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted after second stop
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - WE_RHR not asserted"); end
            end
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - unexpected error"); end
            end
        end
    endtask
    
    // Test 5: Valid stop bit - one stop mode
    task test_valid_stop_one;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 1 stop bit
            send_frame(8'h12, 0, 2'b00, 1, 1, 0);
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (1 stop) - error detected"); end
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (1 stop) - WE_RHR not asserted"); end
            end
        end
    endtask
    
    // Test 6: Valid stop bit - two stop mode
    task test_valid_stop_two;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 2 stop bits
            send_frame(8'h34, 0, 2'b00, 2, 1, 0);
            
            // Check no error
            if (RxError !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (2 stop) - error detected"); end
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (2 stop) - WE_RHR not asserted"); end
            end
        end
    endtask
    
    // Test 7: Invalid stop bit - one stop mode
    task test_invalid_stop_one;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send frame with invalid stop bit (0 instead of 1)
            send_frame(8'h56, 0, 2'b00, 1, 1, 1);
            
            // Check error detected
            if (RxError !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit (1 stop) - error not detected"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit (1 stop) - WE_RHR asserted"); end
            end
        end
    endtask
    
    // Test 8: Invalid stop bit - two stop mode (first stop invalid)
    task test_invalid_stop_two_first;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send frame with invalid first stop bit
            send_frame(8'h78, 0, 2'b00, 2, 1, 1);
            
            // Check error detected
            if (RxError !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid first stop bit (2 stop) - error not detected"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid first stop bit (2 stop) - WE_RHR asserted"); end
            end
        end
    endtask
    
    // Test 9: Invalid stop bit - two stop mode (second stop invalid)
    task test_invalid_stop_two_second;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit (valid)
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit (invalid)
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check error detected
            if (RxError !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid second stop bit (2 stop) - error not detected"); end
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid second stop bit (2 stop) - WE_RHR asserted"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Run all tests
        test_one_stop_valid();
        test_two_stop_valid();
        test_first_stop_state();
        test_second_stop_state();
        test_valid_stop_one();
        test_valid_stop_two();
        test_invalid_stop_one();
        test_invalid_stop_two_first();
        test_invalid_stop_two_second();
        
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
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input integer parity_mode; // 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
        input integer stop_bits;
        input integer corrupt_parity;
        input integer corrupt_stop;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        begin
            num_data_bits = (Len == 0) ? 7 : 8;
            data_bits = data & ((Len == 0) ? 8'h7F : 8'hFF);
            
            // Start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Data bits (LSB first)
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Parity bit if enabled
            if (ParEn) begin
                case (parity_mode)
                    1: parity_bit = ^data_bits; // odd
                    2: parity_bit = ~(^data_bits); // even
                    3: parity_bit = 0; // stick 0
                    4: parity_bit = 1; // stick 1
                    default: parity_bit = 0;
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
                RxD = parity_bit;
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Stop bits
            RxD = 1;
            repeat (16 * stop_bits) @(posedge Clk);
            if (corrupt_stop) begin
                RxD = 0;
                repeat (16) @(posedge Clk);
                RxD = 1;
            end
            #1;
        end
    endtask
    
    // Task to wait for specific state
    task wait_for_state;
        input integer state; // 0=idle, 1=start, 2=shift, 3=parity, 4=stop, 5=error
        integer timeout;
        integer found;
        begin
            found = 0;
            timeout = 0;
            while (timeout < 1000 && !found) begin
                #1;
                if (state == 0 && RxIdle) found = 1;
                if (state == 1 && RxStart) found = 1;
                if (state == 2 && RxShift) found = 1;
                if (state == 3 && RxParity) found = 1;
                if (state == 4 && RxStop) found = 1;
                if (state == 5 && RxError) found = 1;
                if (!found) begin
                    @(posedge Clk);
                    timeout = timeout + 1;
                end
            end
            if (!found) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for state %0d", state); end
            end
        end
    endtask
    
    // Test 1: Parity error detection and recovery
    task test_parity_error;
        begin
            $display("Test 1: Parity error detection and recovery");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            
            // Send frame with corrupted parity
            send_frame(8'hA5, 2, 1, 1, 0);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check error output
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after parity error"); end
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on parity error"); end
            end
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Verify recovery
            if (!RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not recovered to idle after parity error"); end
            end
            
            // Send valid frame to verify recovery
            send_frame(8'h5A, 2, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after valid frame post-error"); end
            end
            
            if (RD[7:0] !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after recovery: %h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Framing error detection and recovery
    task test_framing_error;
        begin
            $display("Test 2: Framing error detection and recovery");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with corrupted stop bit
            send_frame(8'h3C, 0, 1, 0, 1);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check error output
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after framing error"); end
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on framing error"); end
            end
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Verify recovery
            if (!RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not recovered to idle after framing error"); end
            end
            
            // Send valid frame to verify recovery
            send_frame(8'hC3, 0, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after valid frame post-error"); end
            end
            
            if (RD[7:0] !== 8'hC3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after recovery: %h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Multiple errors and recovery
    task test_multiple_errors;
        begin
            $display("Test 3: Multiple errors and recovery");
            apply_reset;
            
            // Configure: 7 data bits, 2 stop bits, odd parity
            Len = 0;
            NumStop = 1;
            ParEn = 1;
            Par = 2'b00; // odd parity
            
            // Send frame with parity error
            send_frame(8'h2D, 1, 2, 1, 0);
            wait_for_state(5);
            wait_for_state(0);
            #1;
            
            // Send frame with framing error
            send_frame(8'h4E, 1, 2, 0, 1);
            wait_for_state(5);
            wait_for_state(0);
            #1;
            
            // Send valid frame to verify recovery
            send_frame(8'h6F, 1, 2, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after multiple errors"); end
            end
            
            if (RD[6:0] !== 7'h2D) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after multiple errors: %h", RD[6:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Error state output verification
    task test_error_output;
        begin
            $display("Test 4: Error state output verification");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            
            // Send frame with parity error
            send_frame(8'h11, 2, 1, 1, 0);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check all state outputs in error state
            if (RxIdle || RxStart || RxShift || RxParity || RxStop) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Multiple state outputs active in error state"); end
            end
            
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted in error state"); end
            end
            
            // Wait for recovery
            wait_for_state(0);
            #1;
            
            // Check idle state outputs
            if (!RxIdle || RxStart || RxShift || RxParity || RxStop || RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect state outputs in idle after error"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Waiting state after error
    task test_waiting_state;
        begin
            $display("Test 5: Waiting state after error");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with framing error
            send_frame(8'hFF, 0, 1, 0, 1);
            
            // Wait for error state
            wait_for_state(5);
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Check waiting state
            if (!RxWait) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not asserted after recovery"); end
            end
            
            // Verify can receive new frame
            send_frame(8'h00, 0, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after waiting state"); end
            end
            
            if (RD[7:0] !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after waiting state: %h", RD[7:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_parity_error();
        test_framing_error();
        test_multiple_errors();
        test_error_output();
        test_waiting_state();
        
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Global timeout"); end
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
    reg [8:0] expected_RD;
    reg expected_WE;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input [1:0] parity_type;
        input parity_enable;
        input [1:0] stop_bits;
        input data_len;
        input [8:0] expected_data;
        input expected_we;
        input [1:0] test_id;
        reg [7:0] temp_data;
        integer i;
        begin
            // Reset state
            @(negedge Clk);
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            @(negedge Clk);
            Rst = 0;
            
            // Wait for idle
            repeat(2) @(negedge Clk);
            
            // Configure
            Len = data_len;
            NumStop = stop_bits[0];
            ParEn = parity_enable;
            Par = parity_type;
            
            // Send start bit
            @(negedge Clk);
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Send data bits
            temp_data = data;
            for (i = 0; i < (data_len ? 8 : 7); i++) begin
                @(negedge Clk);
                RxD = temp_data[i];
                repeat(16) @(negedge Clk);
            end
            
            // Send parity bit if enabled
            if (parity_enable) begin
                @(negedge Clk);
                case (parity_type)
                    2'b00: RxD = ^data;  // odd
                    2'b01: RxD = ~^data; // even
                    2'b10: RxD = 1;      // stick high
                    2'b11: RxD = 0;      // stick low
                endcase
                repeat(16) @(negedge Clk);
            end
            
            // Send stop bits
            @(negedge Clk);
            RxD = 1;
            repeat(16) @(negedge Clk);
            if (stop_bits[0]) begin
                repeat(16) @(negedge Clk);
            end
            
            // Sample output
            @(negedge Clk);
            expected_RD = expected_data;
            expected_WE = expected_we;
            
            // Check output
            if (RD !== expected_RD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD mismatch. Expected %h, got %h", test_id, expected_RD, RD); end
            end
            if (WE_RHR !== expected_WE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR mismatch. Expected %b, got %b", test_id, expected_WE, WE_RHR); end
            end
            
            // Wait for state to clear
            repeat(4) @(negedge Clk);
        end
    endtask
    
    // Test 1: output_enabled - normal reception with valid data
    initial begin
        // Initialize
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        #20;
        Rst = 0;
        #20;
        
        // Test 1: 7-bit data, no parity, 1 stop bit
        send_frame(8'h2A, 2'b00, 0, 2'b00, 0, 9'h02A, 1, 1);
        
        // Test 2: output_disabled - should not output when no valid frame
        @(negedge Clk);
        expected_RD = 9'h000;
        expected_WE = 0;
        if (WE_RHR !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 2: WE_RHR should be 0 when idle"); end
        end
        
        // Test 3: valid_output_zero - data of all zeros
        send_frame(8'h00, 2'b00, 0, 2'b00, 0, 9'h000, 1, 3);
        
        // Test 4: valid_output_nonzero - data with all ones
        send_frame(8'h7F, 2'b00, 0, 2'b00, 0, 9'h07F, 1, 4);
        
        // Test 5: error_output_enabled - parity error should still output data with error bit
        send_frame(8'h55, 2'b00, 1, 2'b00, 0, 9'h155, 1, 5);
        
        // Test 6: 8-bit data with even parity
        send_frame(8'hA5, 2'b01, 1, 2'b00, 1, 9'h0A5, 1, 6);
        
        // Test 7: 8-bit data with odd parity
        send_frame(8'h5A, 2'b00, 1, 2'b00, 1, 9'h05A, 1, 7);
        
        // Test 8: 8-bit data with stick parity high
        send_frame(8'hC3, 2'b10, 1, 2'b00, 1, 9'h0C3, 1, 8);
        
        // Test 9: 8-bit data with stick parity low
        send_frame(8'h3C, 2'b11, 1, 2'b00, 1, 9'h03C, 1, 9);
        
        // Test 10: 7-bit data with two stop bits
        send_frame(8'h1B, 2'b00, 0, 2'b01, 0, 9'h01B, 1, 10);
        
        // Test 11: 8-bit data with two stop bits and parity
        send_frame(8'hE7, 2'b01, 1, 2'b01, 1, 9'h0E7, 1, 11);
        
        // Test 12: framing error - wrong stop bit
        // Send frame with stop bit = 0
        @(negedge Clk);
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        @(negedge Clk);
        Rst = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Start bit
        @(negedge Clk);
        RxD = 0;
        repeat(16) @(negedge Clk);
        
        // Data bits (0x55)
        for (int i = 0; i < 7; i++) begin
            @(negedge Clk);
            RxD = 8'h55[i];
            repeat(16) @(negedge Clk);
        end
        
        // Stop bit = 0 (framing error)
        @(negedge Clk);
        RxD = 0;
        repeat(16) @(negedge Clk);
        
        // Check error output
        @(negedge Clk);
        if (RD !== 9'h155) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 12: Framing error RD mismatch. Expected %h, got %h", 9'h155, RD); end
        end
        if (WE_RHR !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 12: Framing error WE_RHR mismatch"); end
        end
        
        // Test 13: output_disabled after reset
        @(negedge Clk);
        Rst = 1;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        if (WE_RHR !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 13: WE_RHR should be 0 after reset"); end
        end
        
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected errors
    always @(posedge Clk) begin
        if (RxError && WE_RHR) begin
            // Error is expected in some tests, just verify RD has error bit set
            if (!RD[8]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error bit not set in RD when RxError asserted"); end
            end
        end
    end
    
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
