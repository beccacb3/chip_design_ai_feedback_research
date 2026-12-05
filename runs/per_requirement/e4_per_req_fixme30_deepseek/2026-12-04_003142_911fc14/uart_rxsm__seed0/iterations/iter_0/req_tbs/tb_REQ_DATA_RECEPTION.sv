module tb_REQ_DATA_RECEPTION;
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
    
    // Task to send a UART frame
    // data: data to send (7 or 8 bits)
    // len: 0 for 7-bit, 1 for 8-bit
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // par_en: parity enable
    // par_type: parity type
    // expected_data: expected received data
    // expected_error: expected error bit in RD[8]
    task send_frame;
        input [7:0] data;
        input len;
        input num_stop;
        input par_en;
        input [1:0] par_type;
        input [7:0] expected_data;
        input expected_error;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        begin
            // Configure DUT
            Len = len;
            NumStop = num_stop;
            ParEn = par_en;
            Par = par_type;
            
            // Wait for idle state
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit (falling edge)
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // Wait for start bit detection
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            num_data_bits = len ? 8 : 7;
            data_bits = data;
            for (i = 0; i < num_data_bits; i++) begin
                RxD = data_bits[i];
                // Wait for shift state
                wait(RxShift);
                @(posedge Clk);
                #1;
                // Wait for bit to be sampled
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (par_en) begin
                // Calculate parity
                parity_bit = 0;
                for (i = 0; i < num_data_bits; i++) begin
                    parity_bit = parity_bit ^ data_bits[i];
                end
                // Apply parity type
                case (par_type)
                    2'b00: parity_bit = ~parity_bit; // odd
                    2'b01: parity_bit = parity_bit;  // even
                    2'b10: parity_bit = 1;           // stick 1
                    2'b11: parity_bit = 0;           // stick 0
                endcase
                RxD = parity_bit;
                // Wait for parity state
                wait(RxParity);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            num_stop_bits = num_stop ? 2 : 1;
            for (i = 0; i < num_stop_bits; i++) begin
                RxD = 1;
                // Wait for stop state
                wait(RxStop);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check received data
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]);
            end
            
            // Check error bit
            if (RD[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error bit mismatch: expected %b, got %b", expected_error, RD[8]);
            end
            
            // Wait for idle
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: length_zero - 7-bit mode, receive 0x00
        send_frame(8'h00, 0, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 2: length_zero - 7-bit mode, receive 0x7F
        send_frame(8'h7F, 0, 0, 0, 2'b00, 8'h7F, 0);
        
        // Test 3: length_one - 8-bit mode, receive 0x00
        send_frame(8'h00, 1, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 4: length_one - 8-bit mode, receive 0xFF
        send_frame(8'hFF, 1, 0, 0, 2'b00, 8'hFF, 0);
        
        // Test 5: receive_zero - 7-bit mode, receive 0x00
        send_frame(8'h00, 0, 0, 0, 2'b00, 8'h00, 0);
        
        // Test 6: receive_one - 7-bit mode, receive 0x01
        send_frame(8'h01, 0, 0, 0, 2'b00, 8'h01, 0);
        
        // Test 7: last_bit_seven - 7-bit mode, receive 0x40 (last bit set)
        send_frame(8'h40, 0, 0, 0, 2'b00, 8'h40, 0);
        
        // Test 8: last_bit_eight - 8-bit mode, receive 0x80 (last bit set)
        send_frame(8'h80, 1, 0, 0, 2'b00, 8'h80, 0);
        
        // Test 9: 7-bit mode with 2 stop bits
        send_frame(8'h55, 0, 1, 0, 2'b00, 8'h55, 0);
        
        // Test 10: 8-bit mode with 2 stop bits
        send_frame(8'hAA, 1, 1, 0, 2'b00, 8'hAA, 0);
        
        // Test 11: 7-bit mode with even parity
        send_frame(8'h55, 0, 0, 1, 2'b01, 8'h55, 0);
        
        // Test 12: 8-bit mode with odd parity
        send_frame(8'hAA, 1, 0, 1, 2'b00, 8'hAA, 0);
        
        // Test 13: 7-bit mode with stick parity 1
        send_frame(8'h33, 0, 0, 1, 2'b10, 8'h33, 0);
        
        // Test 14: 8-bit mode with stick parity 0
        send_frame(8'hCC, 1, 0, 1, 2'b11, 8'hCC, 0);
        
        // Test 15: 7-bit mode with parity error (should set error bit)
        // Send data with wrong parity
        begin
            Len = 0;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data 0x55 (odd number of 1s)
            RxD = 1; // bit 0
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 1
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 2
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 3
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 4
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 0; // bit 5
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            RxD = 1; // bit 6
            wait(RxShift);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send wrong parity (0 instead of 1 for even parity)
            RxD = 0;
            wait(RxParity);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send stop bit
            RxD = 1;
            wait(RxStop);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check error bit is set
            if (RD[8] !== 1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Parity error not detected");
            end
            
            // Check data is still received
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch with parity error: expected %02h, got %02h", 8'h55, RD[7:0]);
            end
            
            wait(RxIdle);
            @(posedge Clk);
            #1;
            test_count = test_count + 1;
        end
        
        // Test 16: 8-bit mode with framing error (stop bit = 0)
        begin
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            wait(RxIdle);
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            @(posedge Clk);
            #1;
            wait(RxStart);
            @(posedge Clk);
            #1;
            
            // Send data 0xAA
            for (integer i = 0; i < 8; i++) begin
                RxD = (8'hAA >> i) & 1;
                wait(RxShift);
                @(posedge Clk);
                #1;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bit as 0 (framing error)
            RxD = 0;
            wait(RxStop);
            @(posedge Clk);
            #1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for data ready
            wait(WE_RHR);
            @(posedge Clk);
            #1;
            
            // Check error bit is set
            if (RD[8] !== 1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Framing error not detected");
            end
            
            // Check data is still received
            if (RD[7:0] !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch with framing error: expected %02h, got %02h", 8'hAA, RD[7:0]);
            end
            
            wait(RxIdle);
            @(posedge Clk);
            #1;
            test_count = test_count + 1;
        end
        
        // Test 17: 7-bit mode with all ones
        send_frame(8'h7F, 0, 0, 0, 2'b00, 8'h7F, 0);
        
        // Test 18: 8-bit mode with alternating pattern
        send_frame(8'h55, 1, 0, 0, 2'b00, 8'h55, 0);
        
        // Test 19: 7-bit mode with 2 stop bits and parity
        send_frame(8'h2A, 0, 1, 1, 2'b00, 8'h2A, 0);
        
        // Test 20: 8-bit mode with 2 stop bits and parity
        send_frame(8'hD5, 1, 1, 1, 2'b01, 8'hD5, 0);
        
        // Display results
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end
    
endmodule
