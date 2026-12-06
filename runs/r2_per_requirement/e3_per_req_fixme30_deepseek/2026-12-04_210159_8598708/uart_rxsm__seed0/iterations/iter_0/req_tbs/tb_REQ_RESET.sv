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
    
    // Test task to check reset state
    task check_reset_state;
        input [31:0] test_id;
        begin
            // Check RD is zero
            if (RD !== 9'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RD not reset to 0, got %09b", test_id, RD);
            end
            
            // Check WE_RHR is zero
            if (WE_RHR !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: WE_RHR not reset to 0, got %b", test_id, WE_RHR);
            end
            
            // Check status signals
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxWait not 1 after reset, got %b", test_id, RxWait);
            end
            
            if (RxIdle !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxIdle not 1 after reset, got %b", test_id, RxIdle);
            end
            
            if (RxStart !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStart not 0 after reset, got %b", test_id, RxStart);
            end
            
            if (RxShift !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxShift not 0 after reset, got %b", test_id, RxShift);
            end
            
            if (RxParity !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxParity not 0 after reset, got %b", test_id, RxParity);
            end
            
            if (RxStop !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStop not 0 after reset, got %b", test_id, RxStop);
            end
            
            if (RxError !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxError not 0 after reset, got %b", test_id, RxError);
            end
        end
    endtask
    
    // Test 1: Reset asserted
    initial begin
        // Initialize all inputs
        Rst = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Apply reset
        @(posedge Clk);
        #1;
        check_reset_state(1);
        
        // Hold reset for multiple cycles
        repeat (5) @(posedge Clk);
        #1;
        check_reset_state(1);
        
        // Test 2: Reset released
        Rst = 0;
        @(posedge Clk);
        #1;
        
        // After reset release, should still be in idle state
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 2: RxWait not 1 after reset release, got %b", RxWait);
        end
        
        if (RxIdle !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 2: RxIdle not 1 after reset release, got %b", RxIdle);
        end
        
        if (RD !== 9'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 2: RD not 0 after reset release, got %09b", RD);
        end
        
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 2: WE_RHR not 0 after reset release, got %b", WE_RHR);
        end
        
        // Test 3: Reset during operation
        // First, start a reception sequence
        Rst = 0;
        CE_16x = 1;
        RxD = 1;
        
        // Wait a few cycles
        repeat (3) @(posedge Clk);
        
        // Assert reset during potential operation
        Rst = 1;
        @(posedge Clk);
        #1;
        check_reset_state(3);
        
        // Test 4: Reset with different configurations
        Rst = 1;
        Len = 1;
        NumStop = 1;
        ParEn = 1;
        Par = 2'b01;
        RxD = 0;
        
        @(posedge Clk);
        #1;
        check_reset_state(4);
        
        // Test 5: Reset release with different configs
        Rst = 0;
        @(posedge Clk);
        #1;
        
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 5: RxWait not 1 after reset release with config, got %b", RxWait);
        end
        
        if (RxIdle !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 5: RxIdle not 1 after reset release with config, got %b", RxIdle);
        end
        
        // Test 6: Multiple reset cycles
        repeat (3) begin
            Rst = 1;
            @(posedge Clk);
            #1;
            check_reset_state(6);
            
            Rst = 0;
            @(posedge Clk);
            #1;
            
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] Test 6: RxWait not 1 after reset cycle, got %b", RxWait);
            end
        end
        
        // Test 7: Reset with CE_16x active
        Rst = 1;
        CE_16x = 1;
        @(posedge Clk);
        #1;
        check_reset_state(7);
        
        // Test 8: Reset with RxD low (potential start bit)
        Rst = 1;
        RxD = 0;
        @(posedge Clk);
        #1;
        check_reset_state(8);
        
        // Test 9: Verify reset overrides any state
        // Try to get into a non-idle state first
        Rst = 0;
        CE_16x = 1;
        RxD = 0; // Start bit condition
        
        // Wait for potential state change
        repeat (5) @(posedge Clk);
        
        // Now apply reset
        Rst = 1;
        @(posedge Clk);
        #1;
        check_reset_state(9);
        
        // Test 10: Reset while WE_RHR might be high
        // Simulate a complete reception first
        Rst = 0;
        CE_16x = 1;
        Len = 0; // 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        RxD = 1;
        
        // Send start bit
        @(posedge Clk);
        RxD = 0;
        repeat (16) @(posedge Clk);
        
        // Send 7 data bits (0x55 = 1010101)
        RxD = 1; // bit 0
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 1
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 2
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 3
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 4
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 5
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 6
        repeat (16) @(posedge Clk);
        
        // Stop bit
        RxD = 1;
        repeat (16) @(posedge Clk);
        
        // Check if WE_RHR was asserted
        if (WE_RHR !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 10: WE_RHR not asserted after reception, got %b", WE_RHR);
        end
        
        // Now apply reset
        Rst = 1;
        @(posedge Clk);
        #1;
        check_reset_state(10);
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout");
    end

endmodule
