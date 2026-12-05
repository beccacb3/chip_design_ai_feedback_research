`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Test phase indicator for error messages
    integer test_phase;
    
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
        input integer phase;
        begin
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not 0 (phase %0d), got %0h", phase, RD);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 (phase %0d)", phase);
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 (phase %0d), got %0b", phase, RxWait);
            if (RxIdle !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 0 (phase %0d), got %0b", phase, RxIdle);
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 (phase %0d), got %0b", phase, RxStart);
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 (phase %0d), got %0b", phase, RxShift);
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 (phase %0d), got %0b", phase, RxParity);
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 (phase %0d), got %0b", phase, RxStop);
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not 0 (phase %0d), got %0b", phase, RxError);
        end
    endtask
    
    // Test 1: Reset asserted
    task test_reset_asserted;
        begin
            test_phase = 1;
            // Apply reset with all inputs at default
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for multiple clock edges to ensure reset propagates
            repeat (3) @(posedge Clk);
            #1;
            
            check_reset_state(test_phase);
        end
    endtask
    
    // Test 2: Reset released
    task test_reset_released;
        begin
            test_phase = 2;
            // Keep reset asserted, then release
            Rst = 1;
            repeat (2) @(posedge Clk);
            Rst = 0;
            
            // Wait for state machine to settle in idle
            repeat (3) @(posedge Clk);
            #1;
            
            check_reset_state(test_phase);
        end
    endtask
    
    // Test 3: Reset during operation
    task test_reset_during_operation;
        begin
            test_phase = 3;
            // Setup for a data reception scenario
            Rst = 0;
            CE_16x = 1;
            Len = 1;  // 8 data bits
            NumStop = 0;  // 1 stop bit
            ParEn = 0;  // No parity
            Par = 2'b00;
            RxD = 1;  // Idle line
            
            // Wait for idle state
            repeat (5) @(posedge Clk);
            #1;
            
            // Start a frame (falling edge)
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Assert reset during reception
            Rst = 1;
            repeat (3) @(posedge Clk);
            #1;
            
            check_reset_state(test_phase);
            
            // Release reset and verify recovery
            Rst = 0;
            repeat (3) @(posedge Clk);
            #1;
            
            check_reset_state(test_phase);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        test_phase = 0;
        
        // Wait for initial clock
        @(posedge Clk);
        #1;
        
        // Test 1: Reset asserted
        test_reset_asserted();
        
        // Test 2: Reset released
        test_reset_released();
        
        // Test 3: Reset during operation
        test_reset_during_operation();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Test timeout");
    end

endmodule
