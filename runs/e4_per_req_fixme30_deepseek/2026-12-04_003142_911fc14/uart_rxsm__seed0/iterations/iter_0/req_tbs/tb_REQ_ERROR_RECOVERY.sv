module tb_REQ_ERROR_RECOVERY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
    
    // Clock generation: 100MHz
    always #5 Clk = ~Clk;
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input [1:0] parity_bits;  // {parity_value, parity_valid}
        input [1:0] stop_bits;    // {stop_value, stop_valid}
        input [1:0] start_bits;   // {start_value, start_valid}
        integer i;
        begin
            // Start bit
            if (start_bits[1]) begin
                RxD = start_bits[0];
                @(posedge Clk);
                repeat(16) @(posedge Clk);
            end
            
            // Data bits (LSB first)
            for (i = 0; i < 8; i++) begin
                RxD = data[i];
                @(posedge Clk);
                repeat(16) @(posedge Clk);
            end
            
            // Parity bit if enabled
            if (parity_bits[1]) begin
                RxD = parity_bits[0];
                @(posedge Clk);
                repeat(16) @(posedge Clk);
            end
            
            // Stop bits
            if (stop_bits[1]) begin
                RxD = stop_bits[0];
                @(posedge Clk);
                repeat(16) @(posedge Clk);
            end
        end
    endtask
    
    // Task to wait for specific state
    task wait_for_state;
        input [3:0] state;
        input integer timeout;
        integer count;
        begin
            count = 0;
            while (count < timeout) begin
                @(posedge Clk);
                if (RxError && state == 4'hF) return;
                if (RxWait && state == 4'h0) return;
                if (RxIdle && state == 4'h1) return;
                if (RxStart && state == 4'h2) return;
                if (RxShift && state == 4'h3) return;
                if (RxParity && state == 4'h4) return;
                if (RxStop && state == 4'h5) return;
                count++;
            end
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for state %0d", state);
        end
    endtask
    
    // Test 1: Parity error detection and recovery
    task test_parity_error;
        begin
            $display("Test 1: Parity error detection and recovery");
            
            // Reset
            Rst = 1;
            @(posedge Clk);
            Rst = 0;
            @(posedge Clk);
            
            // Configure: 8 data bits, 1 stop bit, parity enabled, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01;  // even parity
            
            // Send frame with wrong parity (data 0x55, even parity should be 0, send 1)
            send_frame(8'h55, 2'b11, 2'b10, 2'b10);
            
            // Wait for error state
            wait_for_state(4'hF, 1000);
            
            // Check error output
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after parity error");
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on parity error");
            end
            
            // Wait for recovery to waiting state
            wait_for_state(4'h0, 1000);
            
            // Verify we're in waiting state
            if (!RxWait) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after error recovery");
            end
            
            // Send valid frame to verify recovery
            send_frame(8'hA5, 2'b00, 2'b10, 2'b10);  // even parity for 0xA5 is 0
            
            // Wait for data ready
            wait_for_state(4'h5, 1000);
            
            // Check data
            if (RD[7:0] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after recovery: expected 0xA5, got %h", RD[7:0]);
            end
            
            test_count++;
        end
    endtask
    
    // Test 2: Framing error detection and recovery
    task test_framing_error;
        begin
            $display("Test 2: Framing error detection and recovery");
            
            // Reset
            Rst = 1;
            @(posedge Clk);
            Rst = 0;
            @(posedge Clk);
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with wrong stop bit (stop bit = 0 instead of 1)
            send_frame(8'h3C, 2'b00, 2'b00, 2'b10);
            
            // Wait for error state
            wait_for_state(4'hF, 1000);
            
            // Check error output
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after framing error");
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on framing error");
            end
            
            // Wait for recovery to waiting state
            wait_for_state(4'h0, 1000);
            
            // Verify we're in waiting state
            if (!RxWait) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after framing error recovery");
            end
            
            // Send valid frame to verify recovery
            send_frame(8'hC3, 2'b00, 2'b10, 2'b10);
            
            // Wait for data ready
            wait_for_state(4'h5, 1000);
            
            // Check data
            if (RD[7:0] !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after framing error recovery: expected 0xC3, got %h", RD[7:0]);
            end
            
            test_count++;
        end
    endtask
    
    // Test 3: Multiple errors and recovery
    task test_multiple_errors;
        begin
            $display("Test 3: Multiple errors and recovery");
            
            // Reset
            Rst = 1;
            @(posedge Clk);
            Rst = 0;
            @(posedge Clk);
            
            // Configure: 8 data bits, 1 stop bit, parity enabled, odd parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00;  // odd parity
            
            // Send three frames with errors
            // Frame 1: parity error
            send_frame(8'h11, 2'b10, 2'b10, 2'b10);  // wrong parity
            wait_for_state(4'hF, 1000);
            wait_for_state(4'h0, 1000);
            
            // Frame 2: framing error
            send_frame(8'h22, 2'b00, 2'b00, 2'b10);  // wrong stop bit
            wait_for_state(4'hF, 1000);
            wait_for_state(4'h0, 1000);
            
            // Frame 3: parity error
            send_frame(8'h33, 2'b10, 2'b10, 2'b10);  // wrong parity
            wait_for_state(4'hF, 1000);
            wait_for_state(4'h0, 1000);
            
            // Send valid frame to verify recovery
            send_frame(8'h44, 2'b00, 2'b10, 2'b10);  // odd parity for 0x44 is 0
            
            // Wait for data ready
            wait_for_state(4'h5, 1000);
            
            // Check data
            if (RD[7:0] !== 8'h44) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch after multiple errors: expected 0x44, got %h", RD[7:0]);
            end
            
            test_count++;
        end
    endtask
    
    // Test 4: Error output behavior
    task test_error_output;
        begin
            $display("Test 4: Error output behavior");
            
            // Reset
            Rst = 1;
            @(posedge Clk);
            Rst = 0;
            @(posedge Clk);
            
            // Configure: 8 data bits, 1 stop bit, parity enabled, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01;  // even parity
            
            // Send frame with parity error
            send_frame(8'h66, 2'b11, 2'b10, 2'b10);  // wrong parity
            
            // Wait for error state
            wait_for_state(4'hF, 1000);
            
            // Check all error-related outputs
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
            end
            
            // Check that data outputs are not valid
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should be 0 during error");
            end
            
            // Check that RD error bit is set
            if (!RD[8]) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set");
            end
            
            // Wait for recovery
            wait_for_state(4'h0, 1000);
            
            // Check that error output is cleared after recovery
            if (RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError still asserted after recovery");
            end
            
            test_count++;
        end
    endtask
    
    // Test 5: Error recovery with different configurations
    task test_error_recovery_configs;
        begin
            $display("Test 5: Error recovery with different configurations");
            
            // Test with 7-bit data
            // Reset
            Rst = 1;
            @(posedge Clk);
            Rst = 0;
            @(posedge Clk);
            
            // Configure: 7 data bits, 2 stop bits, parity enabled, even parity
            Len = 0;
            NumStop = 1;
            ParEn = 1;
            Par = 2'b01;  // even parity
            
            // Send frame with parity error (7-bit data 0x55, even parity should be 0, send 1)
            send_frame(8'h55, 2'b11, 2'b10, 2'b10);
            
            // Wait for error state
            wait_for_state(4'hF, 1000);
            
            // Check error
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted for 7-bit config");
            end
            
            // Wait for recovery
            wait_for_state(4'h0, 1000);
            
            // Send valid frame to verify recovery
            send_frame(8'h2A, 2'b00, 2'b11, 2'b10);  // even parity for 0x2A is 0, 2 stop bits
            
            // Wait for data ready
            wait_for_state(4'h5, 1000);
            
            // Check data (only 7 bits valid)
            if (RD[6:0] !== 7'h2A) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch for 7-bit config: expected 0x2A, got %h", RD[6:0]);
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 1;
        CE_16x = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;  // idle high
        
        // Wait for reset
        @(posedge Clk);
        @(posedge Clk);
        Rst = 0;
        @(posedge Clk);
        
        // Run tests
        test_parity_error();
        test_framing_error();
        test_multiple_errors();
        test_error_output();
        test_error_recovery_configs();
        
        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Global timeout");
    end
    
endmodule
