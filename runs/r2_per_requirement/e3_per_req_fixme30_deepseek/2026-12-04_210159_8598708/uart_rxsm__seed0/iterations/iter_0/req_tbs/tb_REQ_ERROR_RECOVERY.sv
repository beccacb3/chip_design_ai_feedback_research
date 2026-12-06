`timescale 1ns/1ps

module tb_REQ_ERROR_RECOVERY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer error_count = 0;
    integer test_num = 0;
    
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
    
    // Clock generation - 100MHz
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
    
    // Task to wait for specific state
    task wait_for_state;
        input [3:0] state;
        input [3:0] expected;
        begin
            // Wait for state transition
            repeat(10) @(posedge Clk);
        end
    endtask
    
    // Task to send a UART frame with specific data and parity
    // Returns 1 if error expected, 0 if no error
    task send_uart_frame;
        input [7:0] data;
        input [1:0] parity_type;
        input parity_enable;
        input data_len; // 0=7bit, 1=8bit
        input stop_bits; // 0=1 stop, 1=2 stop
        input force_parity_error;
        input force_frame_error;
        output reg error_detected;
        integer i;
        reg [7:0] tx_data;
        reg parity_bit;
        reg [1:0] stop_count;
        begin
            error_detected = 0;
            tx_data = data;
            
            // Configure DUT
            Len = data_len;
            NumStop = stop_bits;
            ParEn = parity_enable;
            Par = parity_type;
            
            // Wait for idle state
            @(posedge Clk);
            #1;
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] DUT not in idle state before frame");
            end
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check start bit detected
            if (!RxStart) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Start bit not detected");
            end
            
            // Send data bits
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = tx_data[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Check shift state
            if (!RxShift) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in shift state during data reception");
            end
            
            // Send parity bit if enabled
            if (parity_enable) begin
                // Calculate parity
                if (parity_type == 2'b00) begin // Odd
                    parity_bit = ^tx_data[data_len ? 7 : 6:0] ^ 1'b1;
                end else if (parity_type == 2'b01) begin // Even
                    parity_bit = ^tx_data[data_len ? 7 : 6:0];
                end else if (parity_type == 2'b10) begin // Stick 0
                    parity_bit = 0;
                end else begin // Stick 1
                    parity_bit = 1;
                end
                
                if (force_parity_error) begin
                    parity_bit = ~parity_bit;
                end
                
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
                
                // Check parity state
                if (!RxParity) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in parity state during parity reception");
                end
            end
            
            // Send stop bits
            stop_count = stop_bits ? 2 : 1;
            for (i = 0; i < stop_count; i = i + 1) begin
                if (force_frame_error && i == 0) begin
                    RxD = 0; // Force frame error
                end else begin
                    RxD = 1;
                end
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Check for error
            #1;
            if (force_parity_error || force_frame_error) begin
                if (!RxError) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error not detected for forced error");
                end
                error_detected = 1;
            end else begin
                if (RxError) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Unexpected error detected");
                end
            end
            
            // Wait for recovery to idle
            repeat(20) @(posedge Clk);
            #1;
            
            // Check recovery to idle/wait state
            if (!RxIdle && !RxWait) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] DUT did not recover to idle/wait state after error");
            end
        end
    endtask
    
    // Test 1: Parity error with 8-bit data, even parity, 1 stop bit
    task test_parity_error_8bit_even;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity error with 8-bit data, even parity", test_num);
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 2: Parity error with 7-bit data, odd parity, 2 stop bits
    task test_parity_error_7bit_odd;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity error with 7-bit data, odd parity", test_num);
            send_uart_frame(8'h55, 2'b00, 1, 0, 1, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 3: Frame error with 8-bit data, no parity, 1 stop bit
    task test_frame_error_8bit;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Frame error with 8-bit data, no parity", test_num);
            send_uart_frame(8'h3C, 2'b00, 0, 1, 0, 0, 1, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 4: Frame error with 7-bit data, no parity, 2 stop bits
    task test_frame_error_7bit;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Frame error with 7-bit data, no parity", test_num);
            send_uart_frame(8'h2D, 2'b00, 0, 0, 1, 0, 1, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 5: Stick parity 0 error
    task test_stick0_parity_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Stick 0 parity error", test_num);
            send_uart_frame(8'hA5, 2'b10, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Stick 0 parity error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 6: Stick 1 parity error
    task test_stick1_parity_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Stick 1 parity error", test_num);
            send_uart_frame(8'h5A, 2'b11, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Stick 1 parity error not detected in test %0d", test_num);
            end
        end
    endtask
    
    // Test 7: Recovery after error - send valid frame after error
    task test_recovery_after_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Recovery after error - valid frame follows", test_num);
            
            // Send frame with parity error
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num);
            end
            
            // Send valid frame
            send_uart_frame(8'h5A, 2'b01, 1, 1, 0, 0, 0, error_detected);
            if (error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Valid frame after error incorrectly flagged in test %0d", test_num);
            end
            
            // Check WE_RHR was asserted for valid frame
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame after error in test %0d", test_num);
            end
        end
    endtask
    
    // Test 8: Error output state check
    task test_error_output;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Error output state check", test_num);
            
            // Send frame with frame error
            send_uart_frame(8'hA5, 2'b00, 0, 1, 0, 0, 1, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num);
            end
            
            // Check error state signals
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted in error state in test %0d", test_num);
            end
            
            // Check that WE_RHR is not asserted during error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR incorrectly asserted during error in test %0d", test_num);
            end
        end
    endtask
    
    // Test 9: Waiting state after error
    task test_waiting_state;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Waiting state after error", test_num);
            
            // Send frame with parity error
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num);
            end
            
            // Check waiting state
            if (!RxWait && !RxIdle) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting/idle state after error in test %0d", test_num);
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
        
        // Apply reset
        apply_reset;
        
        // Run tests
        test_parity_error_8bit_even;
        test_parity_error_7bit_odd;
        test_frame_error_8bit;
        test_frame_error_7bit;
        test_stick0_parity_error;
        test_stick1_parity_error;
        test_recovery_after_error;
        test_error_output;
        test_waiting_state;
        
        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge Clk) begin
        if (RxError && !Rst) begin
            // Error detected - this is expected in error tests
            // But we should verify recovery
        end
    end
    
endmodule
