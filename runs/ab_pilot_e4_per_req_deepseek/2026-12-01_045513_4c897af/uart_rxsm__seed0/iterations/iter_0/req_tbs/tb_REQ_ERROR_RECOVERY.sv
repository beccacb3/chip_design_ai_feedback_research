`timescale 1ns/1ps

module tb_REQ_ERROR_RECOVERY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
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
    
    // Clock generation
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
    
    // Task to send a UART frame
    // data: 7 or 8 bits data
    // parity_bit: 0 for none, 1 for odd, 2 for even, 3 for stick low, 4 for stick high
    // stop_bits: 1 or 2
    // corrupt_parity: 1 to force parity error
    // corrupt_stop: 1 to force framing error
    task send_frame;
        input [7:0] data;
        input integer parity_mode; // 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
        input integer stop_bits;
        input integer corrupt_parity;
        input integer corrupt_stop;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        begin
            num_data_bits = (Len == 0) ? 7 : 8;
            data_bits = data & ((Len == 0) ? 8'h7F : 8'hFF);
            
            // Start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Data bits (LSB first)
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Parity bit if enabled
            if (ParEn) begin
                case (parity_mode)
                    1: parity_bit = ^data_bits; // odd
                    2: parity_bit = ~(^data_bits); // even
                    3: parity_bit = 0; // stick 0
                    4: parity_bit = 1; // stick 1
                    default: parity_bit = 0;
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
                RxD = parity_bit;
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Stop bits
            RxD = 1;
            repeat (16 * stop_bits) @(posedge Clk);
            if (corrupt_stop) begin
                RxD = 0;
                repeat (16) @(posedge Clk);
                RxD = 1;
            end
            #1;
        end
    endtask
    
    // Task to wait for specific state
    task wait_for_state;
        input integer state; // 0=idle, 1=start, 2=shift, 3=parity, 4=stop, 5=error
        integer timeout;
        begin
            timeout = 0;
            while (timeout < 1000) begin
                #1;
                if (state == 0 && RxIdle) return;
                if (state == 1 && RxStart) return;
                if (state == 2 && RxShift) return;
                if (state == 3 && RxParity) return;
                if (state == 4 && RxStop) return;
                if (state == 5 && RxError) return;
                @(posedge Clk);
                timeout = timeout + 1;
            end
            $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for state %0d", state);
        end
    endtask
    
    // Test 1: Parity error detection and recovery
    task test_parity_error;
        begin
            $display("Test 1: Parity error detection and recovery");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            
            // Send frame with corrupted parity
            send_frame(8'hA5, 2, 1, 1, 0);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check error output
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after parity error");
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on parity error");
            end
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Verify recovery
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not recovered to idle after parity error");
            end
            
            // Send valid frame to verify recovery
            send_frame(8'h5A, 2, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after valid frame post-error");
            end
            
            if (RD[7:0] !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after recovery: %h", RD[7:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Framing error detection and recovery
    task test_framing_error;
        begin
            $display("Test 2: Framing error detection and recovery");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with corrupted stop bit
            send_frame(8'h3C, 0, 1, 0, 1);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check error output
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted after framing error");
            end
            
            // Check WE_RHR should not be asserted on error
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR asserted on framing error");
            end
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Verify recovery
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not recovered to idle after framing error");
            end
            
            // Send valid frame to verify recovery
            send_frame(8'hC3, 0, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after valid frame post-error");
            end
            
            if (RD[7:0] !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after recovery: %h", RD[7:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Multiple errors and recovery
    task test_multiple_errors;
        begin
            $display("Test 3: Multiple errors and recovery");
            apply_reset;
            
            // Configure: 7 data bits, 2 stop bits, odd parity
            Len = 0;
            NumStop = 1;
            ParEn = 1;
            Par = 2'b00; // odd parity
            
            // Send frame with parity error
            send_frame(8'h2D, 1, 2, 1, 0);
            wait_for_state(5);
            wait_for_state(0);
            #1;
            
            // Send frame with framing error
            send_frame(8'h4E, 1, 2, 0, 1);
            wait_for_state(5);
            wait_for_state(0);
            #1;
            
            // Send valid frame to verify recovery
            send_frame(8'h6F, 1, 2, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after multiple errors");
            end
            
            if (RD[6:0] !== 7'h2D) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after multiple errors: %h", RD[6:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Error state output verification
    task test_error_output;
        begin
            $display("Test 4: Error state output verification");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            
            // Send frame with parity error
            send_frame(8'h11, 2, 1, 1, 0);
            
            // Wait for error state
            wait_for_state(5);
            #1;
            
            // Check all state outputs in error state
            if (RxIdle || RxStart || RxShift || RxParity || RxStop) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Multiple state outputs active in error state");
            end
            
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted in error state");
            end
            
            // Wait for recovery
            wait_for_state(0);
            #1;
            
            // Check idle state outputs
            if (!RxIdle || RxStart || RxShift || RxParity || RxStop || RxError) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect state outputs in idle after error");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Waiting state after error
    task test_waiting_state;
        begin
            $display("Test 5: Waiting state after error");
            apply_reset;
            
            // Configure: 8 data bits, 1 stop bit, no parity
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            // Send frame with framing error
            send_frame(8'hFF, 0, 1, 0, 1);
            
            // Wait for error state
            wait_for_state(5);
            
            // Wait for recovery to idle
            wait_for_state(0);
            #1;
            
            // Check waiting state
            if (!RxWait) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not asserted after recovery");
            end
            
            // Verify can receive new frame
            send_frame(8'h00, 0, 1, 0, 0);
            wait_for_state(4); // stop state
            wait_for_state(0); // back to idle
            #1;
            
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted after waiting state");
            end
            
            if (RD[7:0] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Incorrect data after waiting state: %h", RD[7:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_parity_error();
        test_framing_error();
        test_multiple_errors();
        test_error_output();
        test_waiting_state();
        
        $display("PASS: [REQ_ERROR_RECOVERY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Global timeout");
    end

endmodule
