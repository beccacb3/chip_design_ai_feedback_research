module tb_REQ_RESET;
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
                $fatal(1, "FAIL: [REQ_RESET] RD not reset to 0 (%s)", context);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset to 0 (%s)", context);
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not set to 1 (%s)", context);
            if (RxIdle !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not set to 1 (%s)", context);
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not reset to 0 (%s)", context);
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not reset to 0 (%s)", context);
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not reset to 0 (%s)", context);
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not reset to 0 (%s)", context);
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not reset to 0 (%s)", context);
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
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release (%s)", context);
            if (RxIdle !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after reset release (%s)", context);
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release (%s)", context);
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release (%s)", context);
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release (%s)", context);
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release (%s)", context);
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release (%s)", context);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 after reset release (%s)", context);
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not 0 after reset release (%s)", context);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_RESET] Test timeout");
    end

endmodule
