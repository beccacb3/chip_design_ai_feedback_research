`timescale 1ns/1ps

module tb_REQ_RECEIVE_TIMING;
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Timeout waiting for state %0d, current state %0d", expected_state, dut.RxSM);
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted in start state");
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
                            $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Bit counter not incrementing with CE_16x");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x enabled");
            end
            
            // Now enable CE_16x
            CE_16x = 1;
            wait_for_state(4'd1, 100); // Should enter start state
            
            // Verify RxStart is asserted
            if (!RxStart) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after CE_16x enabled");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Terminal count not reached after 7 data bits");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in shift state after data bits");
            end
            
            // Complete the frame
            RxD = 1; // Stop bit
            repeat(20) @(posedge Clk);
            #1;
            
            // Should be back to idle
            if (dut.RxSM != 4'd0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not back to idle after frame complete");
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
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Global timeout");
    end

endmodule
