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
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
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
        input num_stop;
        input parity_en;
        input [1:0] parity_type;
        input bit_length;
        input stop_bit_value;
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [7:0] temp_data;
        begin
            // Configure DUT
            Len = bit_length;
            NumStop = num_stop;
            ParEn = parity_en;
            Par = parity_type;
            
            // Wait for idle
            @(posedge Clk);
            #1;
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not idle before frame");
            end
            
            // Send start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Send data bits
            data_to_send = data;
            for (i = 0; i < (bit_length ? 8 : 7); i++) begin
                temp_data = data_to_send;
                RxD = temp_data[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send parity if enabled
            if (parity_en) begin
                // Calculate parity
                temp_data = data_to_send;
                parity_bit = ^temp_data[6:0];
                if (parity_type == 2'b01) parity_bit = ~parity_bit;
                else if (parity_type == 2'b10) parity_bit = 1;
                else if (parity_type == 2'b11) parity_bit = 0;
                RxD = parity_bit;
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send stop bit(s)
            RxD = stop_bit_value;
            repeat (16) @(posedge Clk);
            #1;
            
            // Check first stop bit state
            if (num_stop == 0) begin
                // Single stop bit - should be in stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Not in stop state for single stop bit");
                end
                // Check WE_RHR should be asserted
                if (!WE_RHR) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid single stop bit");
                end
            end else begin
                // Two stop bits - check first stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Not in first stop state for two stop bits");
                end
                // Send second stop bit
                repeat (16) @(posedge Clk);
                #1;
                // Check second stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Not in second stop state");
                end
                // Check WE_RHR should be asserted
                if (!WE_RHR) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid two stop bits");
                end
            end
            
            // Wait for frame completion
            repeat (16) @(posedge Clk);
            #1;
            
            // Check error status
            if (stop_bit_value == 0) begin
                if (!RxError) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Error not detected for invalid stop bit");
                end
            end else begin
                if (RxError) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Error detected for valid stop bit");
                end
            end
            
            // Return to idle
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not returned to idle");
            end
        end
    endtask
    
    // Test 1: One stop bit mode with valid stop
    task test_one_stop_valid;
        begin
            $display("Test: one_stop_mode with valid stop");
            reset_dut();
            send_frame(8'h55, 0, 0, 2'b00, 1, 1);
            test_count++;
        end
    endtask
    
    // Test 2: One stop bit mode with invalid stop
    task test_one_stop_invalid;
        begin
            $display("Test: one_stop_mode with invalid stop");
            reset_dut();
            send_frame(8'h55, 0, 0, 2'b00, 1, 0);
            test_count++;
        end
    endtask
    
    // Test 3: Two stop bits mode with valid stops
    task test_two_stop_valid;
        begin
            $display("Test: two_stop_mode with valid stops");
            reset_dut();
            send_frame(8'hAA, 1, 0, 2'b00, 1, 1);
            test_count++;
        end
    endtask
    
    // Test 4: Two stop bits mode with invalid first stop
    task test_two_stop_invalid_first;
        begin
            $display("Test: two_stop_mode with invalid first stop");
            reset_dut();
            send_frame(8'hAA, 1, 0, 2'b00, 1, 0);
            test_count++;
        end
    endtask
    
    // Test 5: Two stop bits mode with invalid second stop
    task test_two_stop_invalid_second;
        integer i;
        reg [7:0] temp_data;
        begin
            $display("Test: two_stop_mode with invalid second stop");
            reset_dut();
            // Send frame with valid first stop, then invalid second
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            Par = 2'b00;
            
            @(posedge Clk);
            #1;
            if (!RxIdle) $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not idle");
            
            // Start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Data bits
            temp_data = 8'hAA;
            for (i = 0; i < 8; i++) begin
                RxD = temp_data[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // First stop bit (valid)
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in first stop state");
            
            // Second stop bit (invalid)
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxError) $fatal(1, "FAIL: [REQ_STOP_BITS] Error not detected for invalid second stop");
            
            // Return to idle
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxIdle) $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not returned to idle");
            test_count++;
        end
    endtask
    
    // Test 6: Verify state transitions for stop bits
    task test_stop_states;
        integer i;
        reg [7:0] temp_data;
        begin
            $display("Test: stop state transitions");
            reset_dut();
            
            // Configure for one stop bit
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            @(posedge Clk);
            #1;
            
            // Start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxStart) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in start state");
            
            // Data bits
            temp_data = 8'h55;
            for (i = 0; i < 8; i++) begin
                RxD = temp_data[i];
                repeat (16) @(posedge Clk);
                #1;
                if (!RxShift) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in shift state");
            end
            
            // Stop bit
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxStop) $fatal(1, "FAIL: [REQ_STOP_BITS] Not in stop state");
            
            // Check WE_RHR
            if (!WE_RHR) $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted");
            
            // Return to idle
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
            if (!RxIdle) $fatal(1, "FAIL: [REQ_STOP_BITS] Not returned to idle");
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_STOP_BITS tests");
        test_one_stop_valid();
        test_one_stop_invalid();
        test_two_stop_valid();
        test_two_stop_invalid_first();
        test_two_stop_invalid_second();
        test_stop_states();
        
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_STOP_BITS] Test timeout");
    end

endmodule
