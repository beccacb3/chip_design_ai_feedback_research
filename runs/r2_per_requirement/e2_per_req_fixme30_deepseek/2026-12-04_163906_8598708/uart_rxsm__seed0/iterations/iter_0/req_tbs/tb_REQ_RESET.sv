`timescale 1ns/1ps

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
            
            // Wait for clock edge and settle
            @(posedge Clk);
            #1;
            
            // Check all outputs are reset
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not reset to 0, got %0h", RD);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset to 0");
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 during reset");
            if (RxIdle !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 0 during reset");
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 during reset");
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 during reset");
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 during reset");
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 during reset");
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not 0 during reset");
        end
    endtask
    
    task check_reset_released;
        begin
            // Release reset
            Rst = 0;
            
            // Wait for clock edge and settle
            @(posedge Clk);
            #1;
            
            // Check state after reset release
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not 0 after reset release, got %0h", RD);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0 after reset release");
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release");
            if (RxIdle !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 0 after reset release");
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
        end
    endtask
    
    // Test to verify reset during active operation
    task check_reset_during_operation;
        begin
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
            @(posedge Clk);
            #1;
            
            // Check reset took effect
            if (RD !== 9'b0)
                $fatal(1, "FAIL: [REQ_RESET] RD not reset during operation, got %0h", RD);
            if (WE_RHR !== 0)
                $fatal(1, "FAIL: [REQ_RESET] WE_RHR not reset during operation");
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 during reset in operation");
            if (RxIdle !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 0 during reset in operation");
            if (RxStart !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 during reset in operation");
            if (RxShift !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 during reset in operation");
            if (RxParity !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 during reset in operation");
            if (RxStop !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 during reset in operation");
            if (RxError !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxError not 0 during reset in operation");
            
            // Release reset and verify recovery
            Rst = 0;
            @(posedge Clk);
            #1;
            
            if (RxWait !== 1)
                $fatal(1, "FAIL: [REQ_RESET] RxWait not 1 after reset release in operation");
            if (RxIdle !== 0)
                $fatal(1, "FAIL: [REQ_RESET] RxIdle not 0 after reset release in operation");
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
        
        // Wait for initial clock
        @(posedge Clk);
        #1;
        
        // Test 1: Reset asserted
        check_reset_asserted();
        
        // Test 2: Reset released
        check_reset_released();
        
        // Test 3: Reset during operation
        check_reset_during_operation();
        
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
