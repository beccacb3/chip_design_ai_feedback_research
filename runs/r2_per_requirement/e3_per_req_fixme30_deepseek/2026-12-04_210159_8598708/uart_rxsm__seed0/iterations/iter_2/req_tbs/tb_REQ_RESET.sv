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
    
    // Task to check reset state (only checks signals specified in REQ_RESET)
    task check_reset_state;
        input [31:0] test_id;
        begin
            // Wait for negedge to ensure outputs have settled
            @(negedge Clk);
            #1;
            
            // Check RD is zero (output data reset)
            if (RD !== 9'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RD not reset to 0, got %09b", test_id, RD);
            end
            
            // Check WE_RHR is zero (write enable reset)
            if (WE_RHR !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: WE_RHR not reset to 0, got %b", test_id, WE_RHR);
            end
            
            // Check that no reception activity is indicated (all phase signals low)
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
    
    // Task to apply reset and verify reset state
    task apply_reset;
        input [31:0] test_id;
        begin
            Rst = 1;
            // Hold reset for multiple clock cycles
            repeat (3) @(posedge Clk);
            check_reset_state(test_id);
        end
    endtask
    
    // Task to release reset and verify no spurious activity
    task release_reset;
        input [31:0] test_id;
        begin
            Rst = 0;
            // Wait for negedge to ensure outputs settle
            @(negedge Clk);
            #1;
            
            // After reset release, RD and WE_RHR should still be zero
            if (RD !== 9'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RD not 0 after reset release, got %09b", test_id, RD);
            end
            
            if (WE_RHR !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: WE_RHR not 0 after reset release, got %b", test_id, WE_RHR);
            end
            
            // No reception phase should be active
            if (RxStart !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStart not 0 after reset release, got %b", test_id, RxStart);
            end
            
            if (RxShift !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxShift not 0 after reset release, got %b", test_id, RxShift);
            end
            
            if (RxParity !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxParity not 0 after reset release, got %b", test_id, RxParity);
            end
            
            if (RxStop !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStop not 0 after reset release, got %b", test_id, RxStop);
            end
            
            if (RxError !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxError not 0 after reset release, got %b", test_id, RxError);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        Rst = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Test 1: Reset asserted (initial)
        apply_reset(1);
        
        // Test 2: Reset released
        release_reset(2);
        
        // Test 3: Reset during operation
        // Start a reception sequence
        CE_16x = 1;
        RxD = 0; // Start bit condition
        
        // Wait for potential state change
        repeat (5) @(posedge Clk);
        
        // Assert reset during operation
        apply_reset(3);
        
        // Test 4: Reset with different configurations
        Len = 1;
        NumStop = 1;
        ParEn = 1;
        Par = 2'b01;
        RxD = 0;
        
        apply_reset(4);
        
        // Test 5: Reset release with different configs
        release_reset(5);
        
        // Test 6: Multiple reset cycles
        repeat (3) begin
            apply_reset(6);
            release_reset(6);
        end
        
        // Test 7: Reset with CE_16x active
        CE_16x = 1;
        apply_reset(7);
        
        // Test 8: Reset with RxD low (potential start bit)
        RxD = 0;
        apply_reset(8);
        
        // Test 9: Verify reset overrides any state
        // Try to get into a non-idle state first
        Rst = 0;
        CE_16x = 1;
        RxD = 0; // Start bit condition
        
        // Wait for potential state change
        repeat (5) @(posedge Clk);
        
        // Now apply reset
        apply_reset(9);
        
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
        @(negedge Clk);
        #1;
        if (WE_RHR !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Test 10: WE_RHR not asserted after reception, got %b", WE_RHR);
        end
        
        // Now apply reset
        apply_reset(10);
        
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
