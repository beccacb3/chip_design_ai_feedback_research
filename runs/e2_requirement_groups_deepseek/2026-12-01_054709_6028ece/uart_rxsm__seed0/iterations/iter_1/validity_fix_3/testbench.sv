module tb_UART_RXSM;

    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            @(negedge Clk);
            @(negedge Clk);
            Rst = 0;
            CE_16x = 1;  // Enable CE_16x after reset
            @(negedge Clk);
        end
    endtask
    
    // Task to send a UART frame
    task send_uart_frame;
        input [7:0] data;
        input [1:0] parity_bits;
        input use_parity;
        input integer stop_bits;
        input integer data_len;
        input force_error;
        integer i;
        reg parity_bit;
        begin
            // Ensure idle state
            RxD = 1;
            repeat(4) @(negedge Clk);
            
            // Start bit
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Data bits
            for(i = 0; i < data_len; i = i + 1) begin
                RxD = data[i];
                repeat(16) @(negedge Clk);
            end
            
            // Parity bit if enabled
            if(use_parity) begin
                // Calculate parity using loop to avoid non-constant part-select
                parity_bit = 0;
                for(i = 0; i < data_len; i = i + 1) begin
                    parity_bit = parity_bit ^ data[i];
                end
                if(parity_bits[0]) parity_bit = ~parity_bit; // odd
                if(force_error) parity_bit = ~parity_bit;
                RxD = parity_bit;
                repeat(16) @(negedge Clk);
            end
            
            // Stop bits
            RxD = 1;
            repeat(16) @(negedge Clk);
            if(stop_bits == 2) begin
                repeat(16) @(negedge Clk);
            end
            
            // Idle
            RxD = 1;
        end
    endtask
    
    // Test 1: Reset behavior [REQ_RESET]
    task test_reset;
        begin
            test_count++;
            apply_reset();
            
            // Check reset values
            if(RD !== 9'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: RD not zero after reset");
            end
            if(WE_RHR !== 0) begin
                $fatal(1, "[REQ_RESET] FAIL: WE_RHR not zero after reset");
            end
            if(!RxWait) begin
                $fatal(1, "[REQ_RESET] FAIL: RxWait not asserted after reset");
            end
            if(RxIdle || RxStart || RxShift || RxParity || RxStop || RxError) begin
                $fatal(1, "[REQ_RESET] FAIL: Other state signals not deasserted after reset");
            end
            $display("Test %0d [REQ_RESET] PASSED", test_count);
        end
    endtask
    
    // Test 2: Start detection [REQ_START_DETECTION]
    task test_start_detection;
        begin
            test_count++;
            apply_reset();
            
            // Test waiting for start bit with high RxD
            RxD = 1;
            repeat(10) @(negedge Clk);
            if(!RxWait) begin
                $fatal(1, "[REQ_START_DETECTION] FAIL: Not waiting for start bit");
            end
            
            // Test start bit detection with proper idle-to-low transition
            RxD = 0;
            // Wait for start detection (need 16 CE_16x cycles for full bit period)
            repeat(32) @(posedge Clk);
            if(!RxStart) begin
                $fatal(1, "[REQ_START_DETECTION] FAIL: Start bit not detected");
            end
            
            // Test start bit high (invalid - should remain waiting)
            apply_reset();
            RxD = 1;
            repeat(10) @(negedge Clk);
            if(!RxWait) begin
                $fatal(1, "[REQ_START_DETECTION] FAIL: Should be waiting with high RxD");
            end
            $display("Test %0d [REQ_START_DETECTION] PASSED", test_count);
        end
    endtask
    
    // Test 3: Data reception 7-bit mode [REQ_DATA_RECEPTION]
    task test_data_7bit;
        reg [7:0] test_data;
        begin
            test_count++;
            apply_reset();
            
            Len = 0; // 7-bit mode
            NumStop = 0; // 1 stop bit
            ParEn = 0; // No parity
            
            // Send 7-bit data
            test_data = 8'b01010101;
            send_uart_frame(test_data, 2'b00, 0, 1, 7, 0);
            
            // Wait for output
            wait(WE_RHR);
            @(negedge Clk);
            
            // Check received data
            if(RD[6:0] !== test_data[6:0]) begin
                $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 7-bit data mismatch. Expected %h, got %h", 
                       test_data[6:0], RD[6:0]);
            end
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit not zero for valid frame");
            end
            $display("Test %0d [REQ_DATA_RECEPTION] 7-bit PASSED", test_count);
        end
    endtask
    
    // Test 4: Data reception 8-bit mode [REQ_DATA_RECEPTION]
    task test_data_8bit;
        reg [7:0] test_data;
        begin
            test_count++;
            apply_reset();
            
            Len = 1; // 8-bit mode
            NumStop = 0; // 1 stop bit
            ParEn = 0; // No parity
            
            // Send 8-bit data
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 0, 1, 8, 0);
            
            // Wait for output
            wait(WE_RHR);
            @(negedge Clk);
            
            // Check received data
            if(RD[7:0] !== test_data) begin
                $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 8-bit data mismatch. Expected %h, got %h", 
                       test_data, RD[7:0]);
            end
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit not zero for valid frame");
            end
            $display("Test %0d [REQ_DATA_RECEPTION] 8-bit PASSED", test_count);
        end
    endtask
    
    // Test 5: Parity modes [REQ_PARITY]
    task test_parity;
        reg [7:0] test_data;
        reg parity_bit;
        integer i;
        begin
            // Test odd parity
            test_count++;
            apply_reset();
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            test_data = 8'b10101010;
            parity_bit = 0;
            for(i = 0; i < 8; i = i + 1) begin
                parity_bit = parity_bit ^ test_data[i];
            end
            if(parity_bit == 0) parity_bit = 1; // Make odd
            send_uart_frame(test_data, {1'b0, parity_bit}, 1, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_PARITY] FAIL: Odd parity error not detected");
            end
            $display("Test %0d [REQ_PARITY] Odd PASSED", test_count);
            
            // Test even parity
            test_count++;
            apply_reset();
            Par = 2'b01; // Even parity
            
            test_data = 8'b10101010;
            parity_bit = 0;
            for(i = 0; i < 8; i = i + 1) begin
                parity_bit = parity_bit ^ test_data[i];
            end
            send_uart_frame(test_data, {1'b0, parity_bit}, 1, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_PARITY] FAIL: Even parity error not detected");
            end
            $display("Test %0d [REQ_PARITY] Even PASSED", test_count);
            
            // Test stick parity 0
            test_count++;
            apply_reset();
            Par = 2'b10; // Stick parity 0
            
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 1, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_PARITY] FAIL: Stick parity 0 error not detected");
            end
            $display("Test %0d [REQ_PARITY] Stick 0 PASSED", test_count);
            
            // Test stick parity 1
            test_count++;
            apply_reset();
            Par = 2'b11; // Stick parity 1
            
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b01, 1, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_PARITY] FAIL: Stick parity 1 error not detected");
            end
            $display("Test %0d [REQ_PARITY] Stick 1 PASSED", test_count);
            
            // Test parity error
            test_count++;
            apply_reset();
            Par = 2'b00; // Odd parity
            
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 1, 1, 8, 1); // Force error
            
            wait(RxError);
            @(negedge Clk);
            if(RD[8] !== 1) begin
                $fatal(1, "[REQ_PARITY] FAIL: Parity error not flagged");
            end
            $display("Test %0d [REQ_PARITY] Error detection PASSED", test_count);
        end
    endtask
    
    // Test 6: Stop bits [REQ_STOP_BITS]
    task test_stop_bits;
        reg [7:0] test_data;
        begin
            // Test 1 stop bit
            test_count++;
            apply_reset();
            Len = 1;
            NumStop = 0; // 1 stop bit
            ParEn = 0;
            
            test_data = 8'b11001100;
            send_uart_frame(test_data, 2'b00, 0, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_STOP_BITS] FAIL: 1 stop bit frame error");
            end
            $display("Test %0d [REQ_STOP_BITS] 1 stop PASSED", test_count);
            
            // Test 2 stop bits
            test_count++;
            apply_reset();
            NumStop = 1; // 2 stop bits
            
            test_data = 8'b11001100;
            send_uart_frame(test_data, 2'b00, 0, 2, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_STOP_BITS] FAIL: 2 stop bits frame error");
            end
            $display("Test %0d [REQ_STOP_BITS] 2 stop PASSED", test_count);
            
            // Test invalid stop bit (framing error)
            test_count++;
            apply_reset();
            NumStop = 0; // 1 stop bit
            
            // Send frame with stop bit = 0
            test_data = 8'b11001100;
            send_uart_frame(test_data, 2'b00, 0, 1, 8, 0);
            // Force stop bit to 0
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            wait(RxError);
            @(negedge Clk);
            if(RD[8] !== 1) begin
                $fatal(1, "[REQ_STOP_BITS] FAIL: Framing error not detected");
            end
            $display("Test %0d [REQ_STOP_BITS] Error detection PASSED", test_count);
        end
    endtask
    
    // Test 7: Error recovery [REQ_ERROR_RECOVERY]
    task test_error_recovery;
        reg [7:0] test_data;
        begin
            test_count++;
            apply_reset();
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with parity error
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 1, 1, 8, 1); // Force error
            
            wait(RxError);
            @(negedge Clk);
            
            // Check error state
            if(!RxError) begin
                $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not in error state");
            end
            
            // Wait for recovery
            wait(RxWait);
            @(negedge Clk);
            
            // Send valid frame
            test_data = 8'b01010101;
            send_uart_frame(test_data, 2'b00, 1, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Recovery failed");
            end
            $display("Test %0d [REQ_ERROR_RECOVERY] PASSED", test_count);
        end
    endtask
    
    // Test 8: Output enable/disable [REQ_RECEIVE_OUTPUT]
    task test_output;
        reg [7:0] test_data;
        begin
            // Test valid output
            test_count++;
            apply_reset();
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            test_data = 8'b11110000;
            send_uart_frame(test_data, 2'b00, 0, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[7:0] !== test_data) begin
                $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Output data mismatch");
            end
            if(RD[8] !== 0) begin
                $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error bit not zero");
            end
            $display("Test %0d [REQ_RECEIVE_OUTPUT] Valid PASSED", test_count);
            
            // Test error output
            test_count++;
            apply_reset();
            ParEn = 1;
            Par = 2'b00;
            
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 1, 1, 8, 1); // Force error
            
            wait(RxError);
            @(negedge Clk);
            if(RD[8] !== 1) begin
                $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error bit not set");
            end
            $display("Test %0d [REQ_RECEIVE_OUTPUT] Error PASSED", test_count);
        end
    endtask
    
    // Test 9: CE_16x timing [REQ_RECEIVE_TIMING]
    task test_timing;
        reg [7:0] test_data;
        begin
            test_count++;
            apply_reset();
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            // Test with CE_16x disabled
            CE_16x = 0;
            RxD = 1;
            repeat(4) @(negedge Clk);
            RxD = 0;
            repeat(10) @(negedge Clk);
            if(RxStart) begin
                $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Start detected with CE_16x disabled");
            end
            
            // Enable CE_16x
            CE_16x = 1;
            repeat(32) @(posedge Clk);
            if(!RxStart) begin
                $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Start not detected with CE_16x enabled");
            end
            
            // Complete frame
            test_data = 8'b10101010;
            send_uart_frame(test_data, 2'b00, 0, 1, 8, 0);
            
            wait(WE_RHR);
            @(negedge Clk);
            if(RD[7:0] !== test_data) begin
                $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Data mismatch with timing");
            end
            $display("Test %0d [REQ_RECEIVE_TIMING] PASSED", test_count);
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Run all tests
        test_reset;
        test_start_detection;
        test_data_7bit;
        test_data_8bit;
        test_parity;
        test_stop_bits;
        test_error_recovery;
        test_output;
        test_timing;
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
