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
    
    // Task to reset DUT and wait for idle
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            repeat(4) @(posedge Clk);
            #1;
            Rst = 0;
            CE_16x = 1;
            // Wait for idle state with longer timeout
            fork
                begin
                    wait(RxIdle);
                end
                begin
                    #5000;
                    $fatal(1, "FAIL: [REQ_STOP_BITS] DUT did not reach idle state after reset");
                end
            join
            repeat(2) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input len;
        input num_stop;
        input par_en;
        input [1:0] par_type;
        input par_bit;
        input stop1_val;
        input stop2_val;
        integer i;
        integer num_data_bits;
        reg parity_calc;
        begin
            num_data_bits = len ? 8 : 7;
            
            // Wait for idle state with timeout
            fork
                begin
                    wait(RxIdle);
                end
                begin
                    #5000;
                    $fatal(1, "FAIL: [REQ_STOP_BITS] DUT not idle before frame transmission");
                end
            join
            repeat(2) @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (par_en) begin
                // Calculate parity
                parity_calc = 0;
                for (i = 0; i < num_data_bits; i = i + 1)
                    parity_calc = parity_calc ^ data[i];
                
                // Apply parity type
                case (par_type)
                    2'b00: parity_calc = ~parity_calc; // odd
                    2'b01: parity_calc = parity_calc;  // even
                    2'b10: parity_calc = 1;            // stick high
                    2'b11: parity_calc = 0;            // stick low
                endcase
                
                RxD = par_bit; // Use provided parity bit
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            RxD = stop1_val;
            repeat(16) @(posedge Clk);
            #1;
            
            if (num_stop) begin
                RxD = stop2_val;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: One stop bit mode - valid stop
    task test_one_stop_valid;
        begin
            $display("Test: one_stop_mode - valid stop");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send 7-bit data with valid stop
            send_frame(8'h55, 0, 0, 0, 2'b00, 0, 1, 0);
            
            // Check WE_RHR asserted
            repeat(2) @(posedge Clk);
            #1;
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid one stop bit");
            end
            
            // Check RxError not set
            if (RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxError set for valid one stop bit");
            end
            
            // Check data
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Data mismatch in one stop valid test");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: One stop bit mode - invalid stop
    task test_one_stop_invalid;
        begin
            $display("Test: one_stop_mode - invalid stop");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send 7-bit data with invalid stop (0)
            send_frame(8'h55, 0, 0, 0, 2'b00, 0, 0, 0);
            
            // Check RxError asserted
            repeat(2) @(posedge Clk);
            #1;
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid one stop bit");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid one stop bit");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Two stop bits mode - both valid
    task test_two_stop_valid;
        begin
            $display("Test: two_stop_mode - both valid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with both stop bits valid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 1, 1);
            
            // Check WE_RHR asserted
            repeat(2) @(posedge Clk);
            #1;
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted for valid two stop bits");
            end
            
            // Check RxError not set
            if (RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxError set for valid two stop bits");
            end
            
            // Check data
            if (RD[7:0] !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Data mismatch in two stop valid test");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Two stop bits mode - first stop invalid
    task test_two_stop_first_invalid;
        begin
            $display("Test: two_stop_mode - first stop invalid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with first stop bit invalid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 0, 1);
            
            // Check RxError asserted
            repeat(2) @(posedge Clk);
            #1;
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid first stop bit");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid first stop bit");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Two stop bits mode - second stop invalid
    task test_two_stop_second_invalid;
        begin
            $display("Test: two_stop_mode - second stop invalid");
            reset_dut();
            NumStop = 1;
            Len = 1;
            ParEn = 0;
            
            // Send 8-bit data with second stop bit invalid
            send_frame(8'hAA, 1, 1, 0, 2'b00, 0, 1, 0);
            
            // Check RxError asserted
            repeat(2) @(posedge Clk);
            #1;
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxError not set for invalid second stop bit");
            end
            
            // Check WE_RHR not asserted
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR asserted for invalid second stop bit");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: State transitions for stop bits
    task test_stop_states;
        begin
            $display("Test: stop state transitions");
            reset_dut();
            NumStop = 1;
            Len = 0;
            ParEn = 0;
            
            // Send frame and monitor states
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxStart asserted
            if (!RxStart) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxStart not asserted after start bit");
            end
            
            // Send data bits
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxShift asserted during data
            if (!RxShift) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxShift not asserted during data reception");
            end
            
            // Send first stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxStop asserted
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop not asserted during stop bit check");
            end
            
            // Send second stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after two stop bits");
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check RxIdle asserted
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxIdle not asserted after frame completion");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: One stop bit state transition
    task test_one_stop_state;
        begin
            $display("Test: one stop bit state transition");
            reset_dut();
            NumStop = 0;
            Len = 0;
            ParEn = 0;
            
            // Send frame with one stop bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check WE_RHR asserted
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after one stop bit");
            end
            
            // Check RxStop asserted during stop check
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop not asserted during one stop bit check");
            end
            
            // Return to idle
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Wait for reset
        #20;
        Rst = 0;
        CE_16x = 1;
        #10;
        
        // Run tests
        test_one_stop_valid();
        test_one_stop_invalid();
        test_two_stop_valid();
        test_two_stop_first_invalid();
        test_two_stop_second_invalid();
        test_stop_states();
        test_one_stop_state();
        
        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end
    
endmodule
