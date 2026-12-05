module tb_REQ_STOP_BITS;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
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
    
    // Task to reset DUT
    task reset_dut;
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
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len; // 0=7bits, 1=8bits
        input force_stop_error;
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [7:0] data_mask;
        begin
            // Configure DUT
            Len = data_len;
            NumStop = (stop_bits == 2) ? 1 : 0;
            ParEn = parity_en;
            Par = parity_type;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            data_to_send = data;
            if (data_len == 0) begin
                data_mask = 8'h7F; // 7-bit mask
            end else begin
                data_mask = 8'hFF; // 8-bit mask
            end
            
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity if enabled
            if (parity_en) begin
                // Calculate parity using fixed-width operations
                case (parity_type)
                    2'b00: begin
                        if (data_len == 1)
                            parity_bit = ^data_to_send[7:0];
                        else
                            parity_bit = ^data_to_send[6:0];
                    end
                    2'b01: begin
                        if (data_len == 1)
                            parity_bit = ~(^data_to_send[7:0]);
                        else
                            parity_bit = ~(^data_to_send[6:0]);
                    end
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bit(s)
            if (force_stop_error) begin
                RxD = 0; // Invalid stop bit
            end else begin
                RxD = 1; // Valid stop bit
            end
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit if configured
            if (stop_bits == 2) begin
                if (force_stop_error) begin
                    RxD = 0; // Invalid second stop bit
                end else begin
                    RxD = 1; // Valid second stop bit
                end
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: One stop bit mode - valid frame
    task test_one_stop_valid;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 1 stop bit
            send_frame(8'h55, 0, 2'b00, 1, 1, 0);
            
            // Check WE_RHR was asserted
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - WE_RHR not asserted");
            end
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - unexpected error");
            end
            
            // Check data
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - data mismatch");
            end
            
            // Check stop state was entered
            if (RxStop !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] One stop bit valid frame - RxStop not asserted");
            end
        end
    endtask
    
    // Test 2: Two stop bits mode - valid frame
    task test_two_stop_valid;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 2 stop bits
            send_frame(8'hAA, 0, 2'b00, 2, 1, 0);
            
            // Check WE_RHR was asserted
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - WE_RHR not asserted");
            end
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - unexpected error");
            end
            
            // Check data
            if (RD[7:0] !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Two stop bits valid frame - data mismatch");
            end
        end
    endtask
    
    // Test 3: First stop bit state check
    task test_first_stop_state;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check we're in stop state
            if (RxStop !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] First stop bit - RxStop not asserted");
            end
            
            // Check WE_RHR not yet asserted (waiting for second stop)
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] First stop bit - WE_RHR asserted too early");
            end
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR now asserted
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - WE_RHR not asserted");
            end
        end
    endtask
    
    // Test 4: Second stop bit state check
    task test_second_stop_state;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted after second stop
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - WE_RHR not asserted");
            end
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Second stop bit - unexpected error");
            end
        end
    endtask
    
    // Test 5: Valid stop bit - one stop mode
    task test_valid_stop_one;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 1 stop bit
            send_frame(8'h12, 0, 2'b00, 1, 1, 0);
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (1 stop) - error detected");
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (1 stop) - WE_RHR not asserted");
            end
        end
    endtask
    
    // Test 6: Valid stop bit - two stop mode
    task test_valid_stop_two;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send valid frame with 2 stop bits
            send_frame(8'h34, 0, 2'b00, 2, 1, 0);
            
            // Check no error
            if (RxError !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (2 stop) - error detected");
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid stop bit (2 stop) - WE_RHR not asserted");
            end
        end
    endtask
    
    // Test 7: Invalid stop bit - one stop mode
    task test_invalid_stop_one;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send frame with invalid stop bit (0 instead of 1)
            send_frame(8'h56, 0, 2'b00, 1, 1, 1);
            
            // Check error detected
            if (RxError !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit (1 stop) - error not detected");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid stop bit (1 stop) - WE_RHR asserted");
            end
        end
    endtask
    
    // Test 8: Invalid stop bit - two stop mode (first stop invalid)
    task test_invalid_stop_two_first;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Send frame with invalid first stop bit
            send_frame(8'h78, 0, 2'b00, 2, 1, 1);
            
            // Check error detected
            if (RxError !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid first stop bit (2 stop) - error not detected");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid first stop bit (2 stop) - WE_RHR asserted");
            end
        end
    endtask
    
    // Test 9: Invalid stop bit - two stop mode (second stop invalid)
    task test_invalid_stop_two_second;
        begin
            test_count = test_count + 1;
            reset_dut();
            
            // Configure for 2 stop bits
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            // Wait for idle
            wait(RxIdle);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send 8 data bits
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            RxD = 0; repeat(16) @(posedge Clk); #1;
            RxD = 1; repeat(16) @(posedge Clk); #1;
            
            // Send first stop bit (valid)
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send second stop bit (invalid)
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check error detected
            if (RxError !== 1) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid second stop bit (2 stop) - error not detected");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Invalid second stop bit (2 stop) - WE_RHR asserted");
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
        
        // Run all tests
        test_one_stop_valid();
        test_two_stop_valid();
        test_first_stop_state();
        test_second_stop_state();
        test_valid_stop_one();
        test_valid_stop_two();
        test_invalid_stop_one();
        test_invalid_stop_two_first();
        test_invalid_stop_two_second();
        
        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end
    
endmodule
