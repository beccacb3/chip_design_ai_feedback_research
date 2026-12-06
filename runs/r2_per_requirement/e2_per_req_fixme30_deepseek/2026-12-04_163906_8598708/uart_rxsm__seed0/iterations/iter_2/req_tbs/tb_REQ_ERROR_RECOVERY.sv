`timescale 1ns/1ps

module tb_REQ_ERROR_RECOVERY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    integer ce_count = 0;
    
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
    
    // CE_16x generation - pulse every 16 clock cycles
    always @(posedge Clk) begin
        if (Rst) begin
            CE_16x <= 0;
            ce_count <= 0;
        end else begin
            if (ce_count == 15) begin
                CE_16x <= 1;
                ce_count <= 0;
            end else begin
                CE_16x <= 0;
                ce_count <= ce_count + 1;
            end
        end
    end
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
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
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle === 1);
            #1;
        end
    endtask
    
    // Task to wait for one bit period (16 CE_16x pulses)
    task wait_bit_period;
        integer i;
        begin
            for (i = 0; i < 16; i = i + 1) begin
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Task to send a UART frame with optional errors
    task send_frame;
        input [7:0] data;
        input [1:0] parity_bit;
        input [1:0] stop_bits;
        input force_parity_error;
        input force_frame_error;
        integer i;
        reg [7:0] data_to_send;
        reg parity_to_send;
        reg stop_to_send;
        begin
            // Start bit
            RxD = 0;
            wait_bit_period;
            
            // Data bits (LSB first)
            data_to_send = data;
            for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
                RxD = data_to_send[i];
                wait_bit_period;
            end
            
            // Parity bit if enabled
            if (ParEn) begin
                if (force_parity_error) begin
                    parity_to_send = ~parity_bit[0];
                end else begin
                    parity_to_send = parity_bit[0];
                end
                RxD = parity_to_send;
                wait_bit_period;
            end
            
            // Stop bits
            if (force_frame_error) begin
                stop_to_send = 0;
            end else begin
                stop_to_send = 1;
            end
            
            RxD = stop_to_send;
            wait_bit_period;
            
            // Second stop bit if configured
            if (stop_bits == 2) begin
                if (force_frame_error) begin
                    RxD = 0;
                end else begin
                    RxD = 1;
                end
                wait_bit_period;
            end
            
            // Return to idle
            RxD = 1;
            wait_bit_period;
        end
    endtask
    
    // Task to check error state and recovery
    task check_error_recovery;
        input [7:0] expected_data;
        input expected_parity_error;
        input expected_frame_error;
        integer i;
        begin
            test_count = test_count + 1;
            
            // Check that error is reported
            if (expected_parity_error || expected_frame_error) begin
                // Wait for error state
                wait(RxError === 1);
                #1;
                
                // Check error output
                if (RD[8] !== 1) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit not set in RD when error expected");
                end
                
                // Check WE_RHR is asserted for error indication
                if (WE_RHR !== 1) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted during error");
                end
                
                // Check state indicators
                if (RxError !== 1) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
                end
                
                // Wait for recovery to waiting state
                wait(RxWait === 1);
                #1;
                
                // Check that error is cleared
                if (RxError !== 0) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not cleared after recovery");
                end
                
                // Check that we're in waiting state
                if (RxWait !== 1) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after error recovery");
                end
                
                // Check idle is not asserted during wait
                if (RxIdle !== 0) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle incorrectly asserted during wait");
                end
            end else begin
                // No error expected - check successful reception
                wait(WE_RHR === 1);
                #1;
                
                // Check data
                if (RD[7:0] !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Data mismatch: expected %02h, got %02h", 
                           expected_data, RD[7:0]);
                end
                
                // Check error bit not set
                if (RD[8] !== 0) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit incorrectly set for valid frame");
                end
                
                // Check recovery to waiting state
                wait(RxWait === 1);
                #1;
                
                if (RxError !== 0) begin
                    $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError incorrectly asserted for valid frame");
                end
            end
        end
    endtask
    
    // Test 1: Parity error with 7-bit data
    task test_parity_error_7bit;
        begin
            $display("Test 1: Parity error with 7-bit data");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with 7-bit data 0x55, odd parity, force parity error
            send_frame(8'h55, 2'b0, 1, 1, 0);
            check_error_recovery(8'h55, 1, 0);
        end
    endtask
    
    // Test 2: Frame error with 8-bit data
    task test_frame_error_8bit;
        begin
            $display("Test 2: Frame error with 8-bit data");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with 8-bit data 0xA5, no parity, force frame error
            send_frame(8'hA5, 2'b0, 1, 0, 1);
            check_error_recovery(8'hA5, 0, 1);
        end
    endtask
    
    // Test 3: Both parity and frame error
    task test_both_errors;
        begin
            $display("Test 3: Both parity and frame error");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // Even parity
            
            // Send frame with 8-bit data 0x3C, even parity, force both errors
            send_frame(8'h3C, 2'b1, 1, 1, 1);
            check_error_recovery(8'h3C, 1, 1);
        end
    endtask
    
    // Test 4: Error recovery with two stop bits
    task test_error_two_stop_bits;
        begin
            $display("Test 4: Error recovery with two stop bits");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 1;
            ParEn = 1;
            Par = 2'b10; // Stick parity 0
            
            // Send frame with 7-bit data 0x2A, stick parity 0, force parity error
            send_frame(8'h2A, 2'b0, 2, 1, 0);
            check_error_recovery(8'h2A, 1, 0);
        end
    endtask
    
    // Test 5: Successful reception after error recovery
    task test_success_after_error;
        begin
            $display("Test 5: Successful reception after error recovery");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // First send a frame with error
            send_frame(8'hFF, 2'b0, 1, 0, 1);
            check_error_recovery(8'hFF, 0, 1);
            
            // Then send a valid frame
            send_frame(8'h12, 2'b0, 1, 0, 0);
            check_error_recovery(8'h12, 0, 0);
        end
    endtask
    
    // Test 6: Multiple consecutive errors
    task test_multiple_errors;
        begin
            $display("Test 6: Multiple consecutive errors");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send three frames with errors
            send_frame(8'h11, 2'b0, 1, 1, 0);
            check_error_recovery(8'h11, 1, 0);
            
            send_frame(8'h22, 2'b0, 1, 1, 0);
            check_error_recovery(8'h22, 1, 0);
            
            send_frame(8'h33, 2'b0, 1, 1, 0);
            check_error_recovery(8'h33, 1, 0);
        end
    endtask
    
    // Test 7: Error with stick parity
    task test_stick_parity_error;
        begin
            $display("Test 7: Error with stick parity");
            apply_reset;
            wait_idle;
            
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b11; // Stick parity 1
            
            // Send frame with 7-bit data 0x0F, stick parity 1, force parity error
            send_frame(8'h0F, 2'b1, 1, 1, 0);
            check_error_recovery(8'h0F, 1, 0);
        end
    endtask
    
    // Test 8: Error state output verification
    task test_error_state_outputs;
        begin
            $display("Test 8: Error state output verification");
            apply_reset;
            wait_idle;
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with frame error
            send_frame(8'h77, 2'b0, 1, 0, 1);
            
            // Wait for error state
            wait(RxError === 1);
            #1;
            
            // Verify all state outputs in error state
            if (RxWait !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait should be 0 in error state");
            end
            if (RxIdle !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should be 0 in error state");
            end
            if (RxStart !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxStart should be 0 in error state");
            end
            if (RxShift !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxShift should be 0 in error state");
            end
            if (RxParity !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxParity should be 0 in error state");
            end
            if (RxStop !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxStop should be 0 in error state");
            end
            
            // Wait for recovery
            wait(RxWait === 1);
            #1;
            
            // Verify waiting state outputs
            if (RxWait !== 1) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait should be 1 in waiting state");
            end
            if (RxIdle !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should be 0 in waiting state");
            end
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError should be 0 in waiting state");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ERROR_RECOVERY tests");
        
        test_parity_error_7bit;
        test_frame_error_8bit;
        test_both_errors;
        test_error_two_stop_bits;
        test_success_after_error;
        test_multiple_errors;
        test_stick_parity_error;
        test_error_state_outputs;
        
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Testbench timeout");
    end

endmodule
