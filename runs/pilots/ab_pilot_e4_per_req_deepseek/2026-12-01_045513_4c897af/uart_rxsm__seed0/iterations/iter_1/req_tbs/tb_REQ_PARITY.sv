`timescale 1ns/1ps

module tb_REQ_PARITY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer error_count;
    integer test_num;
    
    // DUT instantiation
    UART_RXSM dut (
        .Rst(Rst), .Clk(Clk), .CE_16x(CE_16x), .Len(Len), .NumStop(NumStop),
        .ParEn(ParEn), .Par(Par), .RxD(RxD), .RD(RD), .WE_RHR(WE_RHR),
        .RxWait(RxWait), .RxIdle(RxIdle), .RxStart(RxStart), .RxShift(RxShift),
        .RxParity(RxParity), .RxStop(RxStop), .RxError(RxError)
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
    // data: 7 or 8 bits data
    // parity_en: 0/1
    // parity_type: 2'b00=odd, 2'b01=even, 2'b10=stick0, 2'b11=stick1
    // data_bits: number of data bits (7 or 8)
    // stop_bits: 1 or 2
    // corrupt_parity: 1 to force parity error
    // corrupt_stop: 1 to force framing error
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input data_bits;
        input stop_bits;
        input corrupt_parity;
        input corrupt_stop;
        reg [7:0] frame;
        integer i;
        reg parity_bit;
        reg [7:0] data_mask;
        begin
            // Build frame: start bit (0), data bits LSB first, parity, stop bits
            frame = data;
            
            // Calculate parity using full 8-bit frame, mask for data bits
            if (data_bits == 7) begin
                data_mask = 8'h7F;
            end else begin
                data_mask = 8'hFF;
            end
            
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^(frame & data_mask); // odd
                    2'b01: parity_bit = ~(^(frame & data_mask)); // even
                    2'b10: parity_bit = 0; // stick 0
                    2'b11: parity_bit = 1; // stick 1
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
            end
            
            // Send start bit
            RxD = 0;
            repeat (16) @(posedge Clk);
            #1;
            
            // Send data bits LSB first
            for (i = 0; i < data_bits; i++) begin
                RxD = frame[i];
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            if (corrupt_stop) begin
                RxD = 0; // framing error
            end else begin
                RxD = 1;
            end
            repeat (16) @(posedge Clk);
            #1;
            
            if (stop_bits == 2) begin
                if (corrupt_stop) begin
                    RxD = 0;
                end else begin
                    RxD = 1;
                end
                repeat (16) @(posedge Clk);
                #1;
            end
            
            // Return to idle
            RxD = 1;
            repeat (16) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check WE_RHR and RD
    task check_receive;
        input [7:0] expected_data;
        input expected_error;
        input data_bits;
        reg [7:0] data_mask;
        reg [7:0] received_data;
        begin
            // Wait for WE_RHR to assert
            wait (WE_RHR == 1);
            #1;
            
            // Build mask based on data_bits
            if (data_bits == 7) begin
                data_mask = 8'h7F;
            end else begin
                data_mask = 8'hFF;
            end
            
            // Extract received data bits
            received_data = RD[7:0] & data_mask;
            
            // Check data
            if (received_data !== (expected_data & data_mask)) begin
                $fatal(1, "FAIL: [REQ_PARITY] Data mismatch: expected %0d, got %0d", 
                       (expected_data & data_mask), received_data);
            end
            
            // Check error bit (bit 8)
            if (RD[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch: expected %0d, got %0d",
                       expected_error, RD[8]);
            end
            
            // Wait for WE_RHR to deassert
            wait (WE_RHR == 0);
            #1;
        end
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled;
        begin
            $display("Test: parity_disabled");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 0; // parity disabled
            Par = 2'b00;
            
            // Send 7-bit data 0x55 with no parity
            send_frame(8'h55, 0, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with no parity
            send_frame(8'h2A, 0, 2'b00, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1; // 8 bits
            send_frame(8'hA5, 0, 2'b00, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode;
        begin
            $display("Test: odd_mode");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 (odd number of 1s, parity=0)
            send_frame(8'h55, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A (even number of 1s, parity=1)
            send_frame(8'h2A, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b00, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode;
        begin
            $display("Test: even_mode");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b01; // even parity
            
            // Send 7-bit data 0x55 (odd number of 1s, parity=1)
            send_frame(8'h55, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A (even number of 1s, parity=0)
            send_frame(8'h2A, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b01, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero;
        begin
            $display("Test: stick_mode_zero");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b10; // stick 0 parity
            
            // Send 7-bit data 0x55 with parity=0
            send_frame(8'h55, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with parity=0
            send_frame(8'h2A, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b10, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one;
        begin
            $display("Test: stick_mode_one");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b11; // stick 1 parity
            
            // Send 7-bit data 0x55 with parity=1
            send_frame(8'h55, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7);
            
            // Send 7-bit data 0x2A with parity=1
            send_frame(8'h2A, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7);
            
            // Test 8-bit mode
            Len = 1;
            send_frame(8'hA5, 1, 2'b11, 8, 1, 0, 0);
            check_receive(8'hA5, 0, 8);
        end
    endtask
    
    // Test 6: Parity error detection
    task test_parity_error;
        begin
            $display("Test: parity_error");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 with wrong parity (should be 0, send 1)
            send_frame(8'h55, 1, 2'b00, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
            
            // Test even parity error
            Par = 2'b01; // even parity
            send_frame(8'h2A, 1, 2'b01, 7, 1, 1, 0);
            check_receive(8'h2A, 1, 7); // expect error bit set
            
            // Test stick 0 parity error
            Par = 2'b10; // stick 0
            send_frame(8'h55, 1, 2'b10, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
            
            // Test stick 1 parity error
            Par = 2'b11; // stick 1
            send_frame(8'h55, 1, 2'b11, 7, 1, 1, 0);
            check_receive(8'h55, 1, 7); // expect error bit set
        end
    endtask
    
    // Test 7: Parity no error (already covered in other tests, but explicit)
    task test_parity_no_error;
        begin
            $display("Test: parity_no_error");
            reset_dut;
            Len = 0; // 7 bits
            NumStop = 0; // 1 stop bit
            ParEn = 1; // parity enabled
            Par = 2'b00; // odd parity
            
            // Send 7-bit data 0x55 with correct parity
            send_frame(8'h55, 1, 2'b00, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
            
            // Test even parity no error
            Par = 2'b01;
            send_frame(8'h2A, 1, 2'b01, 7, 1, 0, 0);
            check_receive(8'h2A, 0, 7); // no error expected
            
            // Test stick 0 no error
            Par = 2'b10;
            send_frame(8'h55, 1, 2'b10, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
            
            // Test stick 1 no error
            Par = 2'b11;
            send_frame(8'h55, 1, 2'b11, 7, 1, 0, 0);
            check_receive(8'h55, 0, 7); // no error expected
        end
    endtask
    
    // Main test sequence
    initial begin
        error_count = 0;
        test_num = 0;
        
        // Run all tests
        test_parity_disabled;
        test_odd_mode;
        test_even_mode;
        test_stick_mode_zero;
        test_stick_mode_one;
        test_parity_error;
        test_parity_no_error;
        
        // All tests passed
        $display("PASS: [REQ_PARITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PARITY] Testbench timeout");
    end

endmodule
