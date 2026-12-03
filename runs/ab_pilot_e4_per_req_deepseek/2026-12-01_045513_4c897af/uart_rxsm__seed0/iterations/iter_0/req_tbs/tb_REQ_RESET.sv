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
    
    // Test task to check reset behavior
    task check_reset_asserted;
        begin
            // Apply reset
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            
            // Wait for reset to take effect
            @(posedge Clk);
            #1;
            
            // Check all outputs are reset
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not reset to 0");
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset to 0");
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not set to 1 after reset");
            if (RxIdle !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not set to 1 after reset");
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not reset to 0");
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not reset to 0");
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not reset to 0");
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not reset to 0");
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not reset to 0");
        end
    endtask
    
    task check_reset_released;
        begin
            // Release reset
            Rst = 0;
            
            // Wait a few clock cycles
            repeat (2) @(posedge Clk);
            #1;
            
            // Check state remains in idle/wait
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release");
            if (RxIdle !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after reset release");
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release");
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release");
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release");
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release");
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release");
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 after reset release");
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not 0 after reset release");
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
        
        // Test reset asserted
        check_reset_asserted;
        
        // Test reset released
        check_reset_released;
        
        // Test reset re-assertion after some activity
        // First, simulate some activity
        Rst = 0;
        CE_16x = 1;
        RxD = 0; // Start bit
        repeat (2) @(posedge Clk);
        #1;
        
        // Now assert reset
        Rst = 1;
        @(posedge Clk);
        #1;
        
        // Check reset values again
        if (RD !== 9'b0)
            $fatal(1, "FAIL: [REQ_RESET] RD not reset to 0 after activity");
        if (WE_RHR !== 0)
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset to 0 after activity");
        if (RxWait !== 1)
            $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after activity reset");
        if (RxIdle !== 1)
            $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after activity reset");
        if (RxStart !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after activity reset");
        if (RxShift !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after activity reset");
        if (RxParity !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after activity reset");
        if (RxStop !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after activity reset");
        if (RxError !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after activity reset");
        
        // Test reset release after activity
        Rst = 0;
        repeat (2) @(posedge Clk);
        #1;
        
        // Check state remains idle
        if (RxWait !== 1)
            $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after final reset release");
        if (RxIdle !== 1)
            $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 after final reset release");
        if (RxStart !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after final reset release");
        if (RxShift !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after final reset release");
        if (RxParity !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after final reset release");
        if (RxStop !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after final reset release");
        if (RxError !== 0)
            $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after final reset release");
        if (WE_RHR !== 0)
            $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 after final reset release");
        if (RD !== 9'b0)
            $fatal(1, "FAIL: [REQ_RESET] RD not 0 after final reset release");
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Test timeout");
    end

endmodule
