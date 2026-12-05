module tb_REQ_RECEIVE_TIMING;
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
    
    // Task to wait for a specific state
    task wait_for_state(input [3:0] state, input integer timeout);
        integer count;
        reg found;
        begin
            count = 0;
            found = 0;
            while (count < timeout && !found) begin
                @(posedge Clk);
                #1;
                if (dut.RxSM == state) begin
                    found = 1;
                end
                count = count + 1;
            end
            if (!found) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Timeout waiting for state %0d", state);
            end
        end
    endtask
    
    // Test 1: Sampling enabled - CE_16x high allows FSM advancement
    task test_sampling_enabled;
        begin
            $display("Test: sampling_enabled");
            apply_reset();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Enable sampling
            CE_16x = 1;
            
            // Generate start bit (falling edge)
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Check that FSM advances to start state
            if (dut.RxSM !== 4'b0001) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not enter start state with CE_16x enabled");
            end
            
            // Check status outputs
            if (!RxStart) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted in start state");
            end
            
            // Advance through start bit (16 cycles)
            repeat (15) @(posedge Clk);
            #1;
            
            // Check we're in shift state
            if (dut.RxSM !== 4'b0010) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance to shift state");
            end
            
            test_count++;
        end
    endtask
    
    // Test 2: Sampling disabled - CE_16x low prevents FSM advancement
    task test_sampling_disabled;
        begin
            $display("Test: sampling_disabled");
            apply_reset();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Disable sampling
            CE_16x = 0;
            
            // Generate start bit (falling edge)
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Check that FSM stays in idle state
            if (dut.RxSM !== 4'b0000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced with CE_16x disabled");
            end
            
            // Wait several cycles
            repeat (20) @(posedge Clk);
            #1;
            
            // FSM should still be in idle
            if (dut.RxSM !== 4'b0000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced with CE_16x disabled after multiple cycles");
            end
            
            test_count++;
        end
    endtask
    
    // Test 3: Terminal count - BCnt reaches expected value
    task test_terminal_count;
        begin
            $display("Test: terminal_count");
            apply_reset();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Enable sampling
            CE_16x = 1;
            
            // Generate start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Wait for start state
            wait_for_state(4'b0001, 10);
            
            // Advance through start bit (16 cycles)
            repeat (15) @(posedge Clk);
            #1;
            
            // Check BCnt value after start bit
            if (dut.BCnt !== 4'b0000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] BCnt not reset after start bit");
            end
            
            // Send 8 data bits (0x55 = 01010101)
            // LSB first
            RxD = 1; // bit 0
            @(posedge Clk);
            #1;
            RxD = 0; // bit 1
            @(posedge Clk);
            #1;
            RxD = 1; // bit 2
            @(posedge Clk);
            #1;
            RxD = 0; // bit 3
            @(posedge Clk);
            #1;
            RxD = 1; // bit 4
            @(posedge Clk);
            #1;
            RxD = 0; // bit 5
            @(posedge Clk);
            #1;
            RxD = 1; // bit 6
            @(posedge Clk);
            #1;
            RxD = 0; // bit 7
            @(posedge Clk);
            #1;
            
            // Check BCnt reached terminal count (8 for 8 data bits)
            if (dut.BCnt !== 4'b1000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] BCnt did not reach terminal count, got %0d", dut.BCnt);
            end
            
            // Check TC_BCnt is asserted
            if (!dut.TC_BCnt) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] TC_BCnt not asserted at terminal count");
            end
            
            test_count++;
        end
    endtask
    
    // Test 4: FSM enabled - CE_RxSM controls state transitions
    task test_fsm_enabled;
        begin
            $display("Test: fsm_enabled");
            apply_reset();
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Enable sampling
            CE_16x = 1;
            
            // Generate start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Check CE_RxSM is asserted in start state
            if (!dut.CE_RxSM) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] CE_RxSM not asserted in start state");
            end
            
            // Advance through start bit
            repeat (15) @(posedge Clk);
            #1;
            
            // Check CE_RxSM is asserted in shift state
            if (!dut.CE_RxSM) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] CE_RxSM not asserted in shift state");
            end
            
            // Disable CE_16x
            CE_16x = 0;
            
            // Try to advance
            RxD = 1;
            @(posedge Clk);
            #1;
            
            // FSM should not advance without CE_16x
            if (dut.RxSM !== 4'b0010) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced with CE_16x disabled");
            end
            
            // Re-enable CE_16x
            CE_16x = 1;
            
            // Complete the frame
            // Send remaining data bits
            RxD = 1; // bit 0
            @(posedge Clk);
            #1;
            RxD = 0; // bit 1
            @(posedge Clk);
            #1;
            RxD = 1; // bit 2
            @(posedge Clk);
            #1;
            RxD = 0; // bit 3
            @(posedge Clk);
            #1;
            RxD = 1; // bit 4
            @(posedge Clk);
            #1;
            RxD = 0; // bit 5
            @(posedge Clk);
            #1;
            RxD = 1; // bit 6
            @(posedge Clk);
            #1;
            RxD = 0; // bit 7
            @(posedge Clk);
            #1;
            
            // Send stop bit
            RxD = 1;
            @(posedge Clk);
            #1;
            
            // Check FSM advances to stop state
            if (dut.RxSM !== 4'b0100) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not advance to stop state");
            end
            
            // Check RxStop is asserted
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStop not asserted in stop state");
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RECEIVE_TIMING tests");
        
        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Testbench timeout");
    end
    
endmodule
